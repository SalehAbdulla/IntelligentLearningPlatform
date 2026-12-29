import Foundation
import Testing
@testable import StudyForge

@Suite("F17 learner-scoped Recall settings persistence")
struct RecallFeaturePersistenceTests {

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("recall-user-settings-\(UUID().uuidString)", isDirectory: true)
    }

    @Test("Settings survive a fresh store instance and remain isolated per learner")
    func settingsArePersistentAndUserScoped() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let learnerSettings = RecallSettings(
            learningStepMinutes: [2, 8, 15],
            newCardsPerDay: 7,
            maxReviewsPerDay: 45,
            graduatingIntervalDays: 3,
            matureAfterDays: 30
        )
        try await FileRecallSettingsStore(userID: "learner-a", directory: directory)
            .save(learnerSettings)

        let reloadedA = try await FileRecallSettingsStore(userID: "learner-a", directory: directory)
            .settings()
        let untouchedB = try await FileRecallSettingsStore(userID: "learner-b", directory: directory)
            .settings()

        #expect(reloadedA == learnerSettings)
        #expect(untouchedB == .default)
    }

    @Test("All settings fields round-trip through the learner's store")
    func allSettingsFieldsPersist() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let settings = RecallSettings(
            learningStepMinutes: [1, 6, 12],
            newCardsPerDay: 18,
            maxReviewsPerDay: 120,
            graduatingIntervalDays: 2,
            matureAfterDays: 28
        )

        let firstStore = FileRecallSettingsStore(userID: "learner-a", directory: directory)
        try await firstStore.save(settings)
        let secondStore = FileRecallSettingsStore(userID: "learner-a", directory: directory)

        #expect(try await secondStore.settings() == settings)
    }
}
