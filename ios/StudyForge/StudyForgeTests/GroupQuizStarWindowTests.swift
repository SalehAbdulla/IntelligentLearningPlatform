//
//  GroupQuizStarWindowTests.swift
//  StudyForgeTests
//
//  F16 → F13 — a competition's stars wait for the seven-day rating window.
//
//  WHY THIS IS ITS OWN FILE
//  ------------------------
//  `RewardRatingStoreTests` pins the store's own rules and `StarRewardsTests` pins the star rule.
//  These cases pin the SEAM between them: the date the group quiz flow records, the rule's reading of
//  it, and the fact that a re-registration cannot restart a clock that is already running.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F16 competition star window")
@MainActor
struct GroupQuizStarWindowTests {

    private let ended = Date(timeIntervalSince1970: 1_700_000_000)

    private func directory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("star-window-\(UUID().uuidString)", isDirectory: true)
    }

    /// Five Plus raters giving five stars: the ordinary quorum, worth the 25-star cap.
    private func rated(_ item: RewardItem) -> RewardItem {
        RewardItem(
            key: item.key,
            ownerUID: item.ownerUID,
            otherPaidMembers: 6,
            ratings: (1...5).map {
                RewardItem.Rating(raterUID: "rater-\($0)", stars: 5, raterPlan: .plus)
            },
            title: item.title,
            competitionEndedAt: item.competitionEndedAt,
            publishedAt: item.publishedAt
        )
    }

    @Test("Stars stay pending inside the seven days and are awarded after them")
    func starsWaitForTheWindow() async throws {
        let store = InMemoryRewardRatingStore()
        try await store.registerPublication(
            itemID: "quiz-1",
            authorUID: "author",
            title: "Cell biology",
            course: "Biology",
            otherPaidMembers: 6,
            publishedAt: ended,
            competitionEndedAt: ended
        )

        let published = try await store.items(for: "author")
        let item = rated(try #require(published.first))
        let sixthDay = ended.addingTimeInterval(6 * 86_400)
        let eighthDay = ended.addingTimeInterval(8 * 86_400)

        #expect(StarRewards.state(of: item, at: sixthDay) == .pending)
        #expect(StarRewards.stars(from: [item], at: sixthDay) == 0, "nothing is awarded early")
        #expect(StarRewards.state(of: item, at: eighthDay) == .awarded(stars: 25))
        #expect(StarRewards.stars(from: [item], at: eighthDay) == 25)
    }

    @Test("A re-registration keeps the first date, so the window cannot be restarted")
    func reregistrationKeepsTheFirstDate() async throws {
        let store = InMemoryRewardRatingStore()
        try await store.registerPublication(
            itemID: "quiz-1",
            authorUID: "author",
            title: "Cell biology",
            course: "Biology",
            otherPaidMembers: 6,
            publishedAt: ended,
            competitionEndedAt: ended
        )
        let muchLater = ended.addingTimeInterval(30 * 86_400)
        try await store.registerPublication(
            itemID: "quiz-1",
            authorUID: "author",
            title: "Cell biology (fixed)",
            course: "Biology",
            otherPaidMembers: 6,
            publishedAt: muchLater,
            competitionEndedAt: muchLater
        )

        let item = try await store.items(for: "author").first

        #expect(item?.competitionEndedAt == ended)
        #expect(item?.title == "Cell biology (fixed)", "the rest of a re-publication still lands")
    }

    @Test("Restarting the app does not reset the date")
    func restartKeepsTheDate() async throws {
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = FileRewardRatingStore(directory: directory)
        try await first.registerPublication(
            itemID: "quiz-1",
            authorUID: "author",
            title: "Cell biology",
            course: "Biology",
            otherPaidMembers: 6,
            publishedAt: ended,
            competitionEndedAt: ended
        )

        // A second instance reading the same file is what a relaunch looks like.
        let restarted = FileRewardRatingStore(directory: directory)
        let item = try await restarted.items(for: "author").first

        #expect(item?.competitionEndedAt == ended)
    }

    @Test("A record saved before the window existed still loads, and is judged at once")
    func legacyRecordStillLoads() async throws {
        let legacy = """
        {"records":[{"itemID":"quiz-1","authorUID":"author","title":"T","course":"C",
         "otherPaidMembers":6,"publishedAt":700000000,"ratings":[]}]}
        """
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(legacy.utf8).write(to: directory.appendingPathComponent("reward-ratings.json"))

        let store = FileRewardRatingStore(directory: directory)
        let records = try await store.records()

        #expect(records.count == 1)
        #expect(records.first?.competitionEndedAt == nil)
    }
}
