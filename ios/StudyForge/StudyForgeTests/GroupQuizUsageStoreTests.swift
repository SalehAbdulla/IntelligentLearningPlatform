import Foundation
import Testing
@testable import StudyForge

@Suite("Group quiz monthly usage")
struct GroupQuizUsageStoreTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func directory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("group-quiz-usage-\(UUID().uuidString)", isDirectory: true)
    }

    @Test("Plus allows ten starts in a calendar month")
    func plusLimit() async throws {
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GroupQuizUsageStore(userID: "learner-a", directory: directory)

        for _ in 0..<10 {
            #expect(try await store.recordStart(plan: .plus, now: now))
        }
        let eleventh = try await store.recordStart(plan: .plus, now: now)
        #expect(eleventh == false)
    }

    @Test("Pro remains unlimited and Free is blocked")
    func proAndFree() async throws {
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GroupQuizUsageStore(userID: "learner-a", directory: directory)

        let freeAllowed = try await store.canStart(plan: .free, now: now)
        let proAllowed = try await store.canStart(plan: .pro, now: now)
        #expect(freeAllowed == false)
        #expect(proAllowed == true)
    }

    @Test("Usage survives relaunch and resets for a new calendar month")
    func relaunchAndMonthRollover() async throws {
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let december = Date(timeIntervalSince1970: 1_800_000_000)
        let january = december.addingTimeInterval(35 * 24 * 60 * 60)

        let firstStore = GroupQuizUsageStore(userID: "learner-a", directory: directory)
        for _ in 0..<10 {
            #expect(try await firstStore.recordStart(plan: .plus, now: december))
        }

        let relaunchStore = GroupQuizUsageStore(userID: "learner-a", directory: directory)
        let eleventh = try await relaunchStore.recordStart(plan: .plus, now: december)
        #expect(eleventh == false)

        let decemberUsage = try await firstStore.usage(now: december)
        let nextMonth = try await relaunchStore.usage(now: january)
        #expect(nextMonth.month != decemberUsage.month)
        let januaryAllowed = try await relaunchStore.recordStart(plan: .plus, now: january)
        #expect(januaryAllowed)
    }
}
