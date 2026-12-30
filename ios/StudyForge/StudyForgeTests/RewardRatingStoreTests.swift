//
//  RewardRatingStoreTests.swift
//  StudyForgeTests
//
//  F13 — the ratings this device records: the two calls that write, the two refusals that keep the
//  list honest, and the provider the star rule reads them through.
//
//  Every case pins its own date, so nothing depends on the day the suite runs.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Reward ratings (F13)")
struct RewardRatingStoreTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func publish(
        _ store: any RewardRatingStore,
        id: String = "quiz-1",
        author: String = "author",
        otherPaidMembers: Int = 5
    ) async throws {
        try await store.registerPublication(
            itemID: id,
            authorUID: author,
            title: "Cell biology quiz",
            course: "BIOL101",
            otherPaidMembers: otherPaidMembers,
            publishedAt: now
        )
    }

    // MARK: The two calls

    @Test("A publication registers, and reads back as an item the star rule understands")
    func registerPublication() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)

        let records = try await store.records()
        #expect(records.count == 1)
        #expect(records.first?.itemID == "quiz-1")
        #expect(records.first?.authorUID == "author")
        #expect(records.first?.course == "BIOL101")
        #expect(records.first?.otherPaidMembers == 5)
        #expect(records.first?.ratings.isEmpty == true)

        let items = try await store.items(for: "author")
        #expect(items.count == 1)
        #expect(items.first?.key == "quiz-1")
        #expect(items.first?.ownerUID == "author")
        #expect(items.first?.title == "Cell biology quiz")
        #expect(items.first?.competitionEndedAt == nil, "a published quiz has no competition")
        #expect(items.first?.publishedAt == now, "and carries the date it was published")
    }

    @Test("Registering the same quiz again keeps the ratings it has already collected")
    func republishingKeepsRatings() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)
        try await store.recordRating(itemID: "quiz-1", raterUID: "r1", raterPlan: .plus, stars: 5)

        try await store.registerPublication(
            itemID: "quiz-1", authorUID: "author", title: "Cell biology quiz (fixed)",
            course: "BIOL101", otherPaidMembers: 7, publishedAt: now
        )

        let records = try await store.records()
        #expect(records.count == 1, "one item, not two")
        #expect(records.first?.title == "Cell biology quiz (fixed)")
        #expect(records.first?.otherPaidMembers == 7)
        #expect(records.first?.ratings.count == 1, "the opinion is not the publisher's to reset")
    }

    @Test("A rating is recorded, and the latest rating from one person replaces the earlier one")
    func latestRatingWins() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)

        #expect(try await store.recordRating(
            itemID: "quiz-1", raterUID: "r1", raterPlan: .plus, stars: 2
        ))
        #expect(try await store.recordRating(
            itemID: "quiz-1", raterUID: "r2", raterPlan: .pro, stars: 5
        ))
        #expect(try await store.recordRating(
            itemID: "quiz-1", raterUID: "r1", raterPlan: .plus, stars: 5
        ))

        let ratings = try await store.records().first?.ratings ?? []
        #expect(ratings.count == 2, "one entry per person")
        #expect(ratings.filter { $0.raterUID == "r1" }.map(\.stars) == [5], "the later answer won")
        #expect(ratings.map(\.raterUID) == ["r1", "r2"], "order of first appearance")
    }

    // MARK: The two refusals

    @Test("The author cannot rate their own work, and nothing is written")
    func authorRatingIsRefused() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)

        #expect(try await store.recordRating(
            itemID: "quiz-1", raterUID: "author", raterPlan: .pro, stars: 5
        ) == false)
        #expect(try await store.records().first?.ratings.isEmpty == true)
    }

    @Test("A FREE account's rating is refused, and nothing is written")
    func freeRatingIsRefused() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)

        #expect(try await store.recordRating(
            itemID: "quiz-1", raterUID: "free-rater", raterPlan: .free, stars: 5
        ) == false)
        #expect(try await store.records().first?.ratings.isEmpty == true)
    }

    @Test("A rating for an unknown item is refused rather than creating one")
    func unknownItemIsRefused() async throws {
        let store = InMemoryRewardRatingStore()

        #expect(try await store.recordRating(
            itemID: "nope", raterUID: "r1", raterPlan: .plus, stars: 5
        ) == false)
        #expect(try await store.records().isEmpty)
    }

    // MARK: What the rule reads

    @Test("Five Plus and Pro ratings of a published quiz are worth 25 stars")
    func recordedRatingsReachTheRule() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store)

        for index in 0..<5 {
            try await store.recordRating(
                itemID: "quiz-1",
                raterUID: "r\(index)",
                raterPlan: index.isMultiple(of: 2) ? .plus : .pro,
                stars: 5
            )
        }

        let items = try await store.items(for: "author")
        #expect(StarRewards.countedRatings(of: items[0]).count == 5)
        #expect(StarRewards.value(of: items[0]) == 25)
        #expect(StarRewards.stars(from: items, at: now) == 25)
        #expect(items[0].isSample == false, "a recorded item is never labelled a sample")
        #expect(StarRewards.stars(from: items, earnedInMonthOf: now) == 25, "published this month")
    }

    @Test("The provider reads the store, and falls back only when the account has nothing")
    func providerFallsBackOnlyWhenEmpty() async throws {
        let store = InMemoryRewardRatingStore()
        let debug = StoredRewardItemProvider(store: store, fallback: SampleRewardItemProvider())

        // Nothing recorded: the labelled samples stand in, so the screens can still be demonstrated.
        let fallbackItems = try await debug.rewardItems(for: "author")
        #expect(fallbackItems.allSatisfy { $0.isSample })

        // One real publication: the samples are gone, and the balance is the recorded one.
        try await publish(store)
        let real = try await debug.rewardItems(for: "author")
        #expect(real.count == 1)
        #expect(real.allSatisfy { $0.isSample == false })

        // Release ships no fallback at all, so an empty account reads as empty.
        let release = StoredRewardItemProvider(store: store, fallback: EmptyRewardItemProvider())
        #expect(try await release.rewardItems(for: "someone-else").isEmpty)
    }

    @Test("One account's items never include another account's publications")
    func readsAreScopedToTheAuthor() async throws {
        let store = InMemoryRewardRatingStore()
        try await publish(store, id: "mine", author: "author")
        try await publish(store, id: "theirs", author: "other")

        #expect(try await store.items(for: "author").map(\.key) == ["mine"])
        #expect(try await store.items(for: "other").map(\.key) == ["theirs"])
    }

    // MARK: The store

    @Test("The file store survives a new instance")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("reward-rating-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let first = FileRewardRatingStore(directory: directory)
        try await first.registerPublication(
            itemID: "quiz-1", authorUID: "author", title: "T", course: "C",
            otherPaidMembers: 5, publishedAt: now
        )
        try await first.recordRating(
            itemID: "quiz-1", raterUID: "r1", raterPlan: .plus, stars: 4
        )

        let reloaded = FileRewardRatingStore(directory: directory)
        let records = try await reloaded.records()
        #expect(records.count == 1)
        #expect(records.first?.ratings.map(\.stars) == [4])
    }
}
