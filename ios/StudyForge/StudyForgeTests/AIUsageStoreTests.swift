//
//  AIUsageStoreTests.swift
//  StudyForgeTests
//
//  The AI usage counter, per account and per CALENDAR MONTH.
//
//  WHAT THIS PINS
//  --------------
//  The counter used to live only in memory, so killing the app handed the account a fresh
//  allowance — the Free ceiling of 15 could be spent again by relaunching. These tests hold the
//  properties that fix depends on: the count SURVIVES a restart, it belongs to ONE account, it
//  resets on the 1st rather than by elapsed time, and a plan change does not reset it.
//
//  Every test drives the clock explicitly (the `TestClock` pattern from
//  `AICostGovernorResetTests`), so nothing here waits for a month boundary.
//
//  Values are bound to a `let` before each `#expect` on purpose: an awaited call inside the macro
//  is harder to read and hides which store call produced a failure.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI usage store (F13)")
struct AIUsageStoreTests {

    /// A controllable clock, so crossing the 1st does not require waiting for it.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    /// A fresh temporary directory per test, so no test can see another's file.
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("ai-usage-\(UUID().uuidString)", isDirectory: true)
    }

    /// The start of a fixed month, so the suite behaves the same whichever month it runs in.
    private let monthStart = AIUsageMonth.start(of: Date(timeIntervalSince1970: 1_700_000_000))

    // MARK: File round trip

    @Test("A count written by one file store is read back by the next one — it survives a launch")
    func fileRoundTrip() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = FileAIUsageStore(directory: directory)
        try await first.increment(uid: "u1", month: monthStart)
        try await first.increment(uid: "u1", month: monthStart)
        let written = try await first.used(uid: "u1", month: monthStart)
        #expect(written == 2)

        // A second instance over the same directory stands in for the next app launch: nothing is
        // carried in memory between them.
        let second = FileAIUsageStore(directory: directory)
        let reloaded = try await second.used(uid: "u1", month: monthStart)
        #expect(reloaded == 2, "the count is on disk, not in the object that wrote it")
    }

    // MARK: Per account, per month

    @Test("Two accounts keep separate counts")
    func accountsAreSeparate() async throws {
        let store = InMemoryAIUsageStore()

        try await store.increment(uid: "u1", month: monthStart)
        try await store.increment(uid: "u1", month: monthStart)
        try await store.increment(uid: "u2", month: monthStart)

        let first = try await store.used(uid: "u1", month: monthStart)
        let second = try await store.used(uid: "u2", month: monthStart)
        let unknown = try await store.used(uid: "u3", month: monthStart)

        #expect(first == 2)
        #expect(second == 1)
        #expect(unknown == 0, "an unknown account starts at 0")
    }

    @Test("Concurrent increments are not lost")
    func concurrentIncrements() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = FileAIUsageStore(directory: directory)
        let count = 25
        let month = monthStart

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<count {
                group.addTask { _ = try? await store.increment(uid: "u1", month: month) }
            }
        }

        let total = try await store.used(uid: "u1", month: month)
        #expect(total == count,
                "an actor's read-modify-write cannot interleave, so no increment is dropped")
    }

    @Test("Last month's row is untouched when a new month starts")
    func aNewMonthGetsItsOwnRow() async throws {
        let store = InMemoryAIUsageStore()
        let nextMonth = AIUsageMonth.nextStart(after: monthStart)
        let monthAfter = AIUsageMonth.nextStart(after: nextMonth)

        try await store.increment(uid: "u1", month: monthStart)
        try await store.increment(uid: "u1", month: monthStart)
        try await store.increment(uid: "u1", month: nextMonth)

        let lastMonth = try await store.used(uid: "u1", month: monthStart)
        let thisMonth = try await store.used(uid: "u1", month: nextMonth)
        let untouched = try await store.used(uid: "u1", month: monthAfter)

        #expect(lastMonth == 2, "the old month keeps its own count")
        #expect(thisMonth == 1, "the new month starts from zero")
        #expect(untouched == 0)
    }

    // MARK: The governor over a real store

    @Test("A relaunch resumes the count instead of restoring the allowance")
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
        #expect(firstRun.usedThisMonth == 3)

        // The next launch: a brand-new governor and a brand-new store object over the same file.
        let secondRun = AICostGovernor(
            plan: .free, usageStore: FileAIUsageStore(directory: directory)
        )
        await secondRun.adopt(uid: "u1", plan: .free)

        #expect(secondRun.usedThisMonth == 3, "the allowance does not come back by relaunching")
        #expect(secondRun.remaining == 12)
    }

    @Test("Two users on one device keep separate counts, and neither inherits the other's")
    func twoUsersKeepSeparateCounts() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = AICostGovernor(plan: .free, usageStore: FileAIUsageStore(directory: directory))
        await first.adopt(uid: "u1", plan: .free)
        first.record(tier: .firebaseAI, task: .summarize)
        first.record(tier: .firebaseAI, task: .summarize)
        await first.flushUsage()
        #expect(first.usedThisMonth == 2)

        // u2 signs in on the same device: their own row is empty.
        await first.adopt(uid: "u2", plan: .free)
        #expect(first.usedThisMonth == 0, "u2 has spent nothing, whatever u1 did")
        first.record(tier: .firebaseAI, task: .summarize)
        await first.flushUsage()
        #expect(first.usedThisMonth == 1)

        // And u1's count is still theirs when they sign back in — from disk, not from u2's session.
        let relaunched = AICostGovernor(
            plan: .free, usageStore: FileAIUsageStore(directory: directory)
        )
        await relaunched.adopt(uid: "u1", plan: .free)
        #expect(relaunched.usedThisMonth == 2)
        #expect(relaunched.remaining == 13)
    }

    @Test("Signing out clears the in-memory count so the next student starts clean")
    func signOutClearsTheCounter() async throws {
        let governor = AICostGovernor(plan: .plus, usageStore: InMemoryAIUsageStore())

        await governor.adopt(uid: "u1", plan: .plus)
        governor.record(tier: .firebaseAI, task: .summarize)
        #expect(governor.usedThisMonth == 1)

        await governor.adopt(uid: nil, plan: .free)

        #expect(governor.usedThisMonth == 0)
        #expect(governor.plan == .free)
    }

    @Test("A stored count is adopted rather than replaced")
    func adoptsTheStoredCount() async throws {
        // The store already says 5 for this account and month.
        let store = InMemoryAIUsageStore(
            seed: [AIUsageMonth.key(uid: "u1", month: monthStart): 5]
        )
        let clock = TestClock(monthStart.addingTimeInterval(3_600))
        let governor = AICostGovernor(plan: .free, clock: { clock.now }, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        #expect(governor.usedThisMonth == 5, "the stored count is adopted")

        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()
        #expect(governor.usedThisMonth == 6, "and a generation adds to it")
    }

    @Test("A new month restores the allowance and keeps writing to the new month's row")
    func aNewMonthRestoresTheAllowance() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let evening = monthStart.addingTimeInterval(27 * 86_400)   // late in the month
        let clock = TestClock(evening)
        let store = FileAIUsageStore(directory: directory)
        let governor = AICostGovernor(plan: .free, clock: { clock.now }, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        for _ in 0..<3 {
            governor.record(tier: .firebaseAI, task: .summarize)
        }
        await governor.flushUsage()

        let nextMonth = AIUsageMonth.nextStart(after: monthStart)
        clock.now = nextMonth.addingTimeInterval(1)                // 00:00:01 on the 1st

        #expect(governor.remaining == governor.limit,
                "the new allowance resets on the reading of the clock")
        governor.record(tier: .firebaseAI, task: .summarize)
        await governor.flushUsage()

        let lastMonth = try await store.used(uid: "u1", month: monthStart)
        let thisMonth = try await store.used(uid: "u1", month: nextMonth)
        #expect(lastMonth == 3, "last month's row is untouched")
        #expect(thisMonth == 1, "the 1st starts a row of its own")
    }

    @Test("Changing plan keeps the count — the allowance belongs to the account, not the tier")
    func planChangeKeepsTheCount() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let clock = TestClock(monthStart.addingTimeInterval(3_600))
        let store = FileAIUsageStore(directory: directory)
        let governor = AICostGovernor(plan: .free, clock: { clock.now }, usageStore: store)

        await governor.adopt(uid: "u1", plan: .free)
        for _ in 0..<4 {
            governor.record(tier: .firebaseAI, task: .summarize)
        }
        await governor.flushUsage()
        #expect(governor.usedThisMonth == 4)

        // An upgrade, arriving the way the real app delivers one: through the session.
        await governor.adopt(uid: "u1", plan: .plus)
        #expect(governor.usedThisMonth == 4, "an upgrade does not hand back a fresh allowance")
        #expect(governor.limit == 100)

        // And a downgrade does not either — otherwise it would be a way to farm free calls.
        await governor.adopt(uid: "u1", plan: .free)
        #expect(governor.usedThisMonth == 4, "a downgrade does not reset the count")

        let stored = try await store.used(uid: "u1", month: monthStart)
        #expect(stored == 4, "and nothing was rewritten on the way through the plan change")
    }
}

