//
//  AIUsageStoreTests.swift
//  StudyForgeTests
//
//  The AI usage counter, per account and per calendar day.
//
//  WHAT THIS PINS
//  --------------
//  The counter used to live only in memory, so killing the app handed the account a fresh
//  allowance — the Free ceiling of 15 could be spent again by relaunching. These tests hold the
//  properties that fix depends on: the count SURVIVES a restart, it belongs to ONE account, and it
//  resets by DAY rather than by elapsed time.
//
//  Every test drives the clock explicitly (the `TestClock` pattern from
//  `AICostGovernorResetTests`), so nothing here waits for midnight.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI usage store (F13)")
struct AIUsageStoreTests {

    /// A controllable clock, so crossing midnight does not require waiting for it.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    /// A fresh temporary directory per test, so no test can see another's file.
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("ai-usage-\(UUID().uuidString)", isDirectory: true)
    }

    private let dayStart = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_700_000_000))

    // MARK: File round trip

    @Test("A count written by one file store is read back by the next one — it survives a launch")
    func fileRoundTrip() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = FileAIUsageStore(directory: directory)
        try await first.increment(uid: "u1", day: dayStart)
        try await first.increment(uid: "u1", day: dayStart)
        #expect(try await first.used(uid: "u1", day: dayStart) == 2)

        // A second instance over the same directory stands in for the next app launch: nothing is
        // carried in memory between them.
        let second = FileAIUsageStore(directory: directory)
        #expect(try await second.used(uid: "u1", day: dayStart) == 2)
    }

    // MARK: Per account, per day

    @Test("Two accounts keep separate counts")
    func accountsAreSeparate() async throws {
        let store = InMemoryAIUsageStore()

        try await store.increment(uid: "u1", day: dayStart)
        try await store.increment(uid: "u1", day: dayStart)
        try await store.increment(uid: "u2", day: dayStart)

        #expect(try await store.used(uid: "u1", day: dayStart) == 2)
        #expect(try await store.used(uid: "u2", day: dayStart) == 1)
        #expect(try await store.used(uid: "u3", day: dayStart) == 0, "an unknown account starts at 0")
    }

    @Test("Concurrent increments are not lost")
    func concurrentIncrements() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = FileAIUsageStore(directory: directory)
        let count = 25
        let day = dayStart

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<count {
                group.addTask { _ = try? await store.increment(uid: "u1", day: day) }
            }
        }

        #expect(try await store.used(uid: "u1", day: day) == count,
                "an actor's read-modify-write cannot interleave, so no increment is dropped")
    }

    @Test("Yesterday's row is untouched when the day rolls over at midnight")
    func midnightStartsANewRow() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let evening = dayStart.addingTimeInterval(82_800)              // 23:00 on day one
        let clock = TestClock(evening)
        let store = FileAIUsageStore(directory: directory)
        let governor = AICostGovernor(plan: .free, clock: { clock.now }, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        governor.record(tier: .firebaseAI, task: .summarize)
        governor.record(tier: .firebaseAI, task: .summarize)
        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()

        let tomorrowStart = dayStart.addingTimeInterval(86_400)
        clock.now = tomorrowStart.addingTimeInterval(1)                // 00:00:01 on day two

        #expect(governor.remaining == governor.limit,
                "the new allowance resets on the reading of the clock")
        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()

        #expect(try await store.used(uid: "u1", day: dayStart) == 3, "yesterday's row is untouched")
        #expect(try await store.used(uid: "u1", day: tomorrowStart) == 1, "today has its own row")
    }

    // MARK: Accounts on one device

    @Test("Switching accounts does not inherit the previous count")
    func switchingAccountsStartsClean() async throws {
        let store = InMemoryAIUsageStore()
        let governor = AICostGovernor(plan: .free, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        governor.record(tier: .firebaseAI, task: .summarize)
        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()
        #expect(governor.usedToday == 2)

        await governor.adopt(uid: "u2", plan: .plus)

        #expect(governor.usedToday == 0, "u2 has spent nothing, whatever u1 did")
        #expect(governor.plan == .plus, "and the ceiling moves with the account")
    }

    @Test("Signing out clears the in-memory count so the next student starts clean")
    func signOutClearsTheCounter() async throws {
        let governor = AICostGovernor(plan: .plus)

        await governor.adopt(uid: "u1", plan: .plus)
        governor.record(tier: .firebaseAI, task: .summarize)
        #expect(governor.usedToday == 1)

        await governor.adopt(uid: nil, plan: .free)

        #expect(governor.usedToday == 0)
        #expect(governor.plan == .free)
    }

    @Test("A fresh governor over the same store and account resumes that account's count")
    func relaunchResumesTheCount() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let firstRun = AICostGovernor(
            plan: .free, usageStore: FileAIUsageStore(directory: directory)
        )
        await firstRun.adopt(uid: "u1", plan: .free)
        firstRun.record(tier: .firebaseAI, task: .summarize)
        firstRun.record(tier: .firebaseAI, task: .summarize)
        firstRun.record(tier: .firebaseAI, task: .summarize)
        await firstRun.flushUsage()
        #expect(firstRun.usedToday == 3)

        // The next launch: a brand-new governor and a brand-new store object over the same file.
        let secondRun = AICostGovernor(
            plan: .free, usageStore: FileAIUsageStore(directory: directory)
        )
        await secondRun.adopt(uid: "u1", plan: .free)

        #expect(secondRun.usedToday == 3, "the allowance does not come back by relaunching")
        #expect(secondRun.remaining == 12)
    }

    @Test("A stored count is adopted rather than replaced")
    func adoptsTheStoredCount() async throws {
        // The store already says 5 for this account and day.
        let store = InMemoryAIUsageStore(
            seed: [AIUsageDay.key(uid: "u1", day: dayStart): 5]
        )
        let clock = TestClock(dayStart.addingTimeInterval(60))
        let governor = AICostGovernor(plan: .free, clock: { clock.now }, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        #expect(governor.usedToday == 5, "the stored count is adopted")

        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()
        #expect(governor.usedToday == 6, "and a generation adds to it")
    }
}
