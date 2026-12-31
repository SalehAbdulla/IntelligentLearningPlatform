//
//  GroupQuizRatingBridgeTests.swift
//  StudyForgeTests
//
//  F16 → F13 — a competition rating has to reach the store the stars card reads, or the star rule
//  has nothing real to judge and the rewards screen would be showing zeroes forever.
//
//  WHAT IS PINNED HERE
//  -------------------
//  One call, `LiveQuizViewModel.saveRating`, and the three outcomes the star rule distinguishes: a
//  paid rater's stars are recorded, a Free rater's are refused, and the author's own are refused. A
//  refusal is a RULE, so the screen must stay silent about it — no error banner, and the quiz keeps
//  the rating it was given.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F16 competition ratings reach the star rule")
@MainActor
struct GroupQuizRatingBridgeTests {

    private let authorUID = "owner-1"
    private let reviewerUID = "reviewer-1"

    private func quiz() -> Quiz {
        Quiz(
            id: "q1",
            title: "Cell biology",
            questionType: .multipleChoice,
            questions: [],
            ownerUid: authorUID
        )
    }

    /// Registers the quiz as published, which is what `recordRating` requires to exist first.
    private func publish(_ quiz: Quiz, to store: InMemoryRewardRatingStore) async throws {
        try await store.registerPublication(
            itemID: quiz.id,
            authorUID: authorUID,
            title: quiz.title,
            course: "Biology",
            otherPaidMembers: 2,
            publishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }

    private func rater(
        quiz: Quiz,
        quizStore: InMemoryQuizStore,
        stars store: InMemoryRewardRatingStore,
        plan: SubscriptionPlan,
        uid: String? = nil
    ) -> LiveQuizViewModel {
        let viewModel = LiveQuizViewModel(
            group: StudyGroup(name: "Biology", members: [GroupMember(name: "Sara")]),
            me: "Sara",
            quizStore: quizStore,
            initialQuizId: quiz.id,
            meUid: uid ?? reviewerUID
        )
        viewModel.rewardRatings = store
        viewModel.raterPlan = plan
        return viewModel
    }

    @Test("A Plus rater's stars reach the store the stars card reads")
    func paidRatingIsRecorded() async throws {
        let quiz = quiz()
        let quizStore = InMemoryQuizStore(seededWith: [quiz])
        let rewards = InMemoryRewardRatingStore()
        try await publish(quiz, to: rewards)
        let viewModel = rater(quiz: quiz, quizStore: quizStore, stars: rewards, plan: .plus)

        await viewModel.load()
        await viewModel.saveRating(5)

        let record = try await rewards.records().first { $0.itemID == quiz.id }
        #expect(record?.ratings.count == 1)
        #expect(record?.ratings.first?.raterUID == reviewerUID)
        #expect(record?.ratings.first?.stars == 5)
        #expect(record?.ratings.first?.raterPlan == .plus)
    }

    @Test("A Free account's stars are refused, and the screen says nothing")
    func freeRatingIsRefused() async throws {
        let quiz = quiz()
        let quizStore = InMemoryQuizStore(seededWith: [quiz])
        let rewards = InMemoryRewardRatingStore()
        try await publish(quiz, to: rewards)
        let viewModel = rater(quiz: quiz, quizStore: quizStore, stars: rewards, plan: .free)

        await viewModel.load()
        await viewModel.saveRating(4)

        #expect(try await rewards.records().first { $0.itemID == quiz.id }?.ratings.isEmpty == true)
        #expect(viewModel.error == nil, "a refused star is a rule, not a failure to report")
        #expect(
            try await quizStore.quiz(id: quiz.id)?.ratings.count == 1,
            "the quiz itself still keeps the rating it was given"
        )
    }

    @Test("The author's own stars are withheld")
    func authorRatingEarnsNoStar() async throws {
        let quiz = quiz()
        let quizStore = InMemoryQuizStore(seededWith: [quiz])
        let rewards = InMemoryRewardRatingStore()
        try await publish(quiz, to: rewards)
        let viewModel = rater(
            quiz: quiz, quizStore: quizStore, stars: rewards, plan: .pro, uid: authorUID
        )

        await viewModel.load()
        await viewModel.saveRating(5)

        #expect(viewModel.error == .notPermitted)
        #expect(try await rewards.records().first { $0.itemID == quiz.id }?.ratings.isEmpty == true)
    }

    @Test("Re-rating replaces the star instead of counting twice")
    func reratingReplacesTheStar() async throws {
        let quiz = quiz()
        let quizStore = InMemoryQuizStore(seededWith: [quiz])
        let rewards = InMemoryRewardRatingStore()
        try await publish(quiz, to: rewards)
        let viewModel = rater(quiz: quiz, quizStore: quizStore, stars: rewards, plan: .plus)

        await viewModel.load()
        await viewModel.saveRating(5)
        await viewModel.saveRating(2)

        let ratings = try await rewards.records().first { $0.itemID == quiz.id }?.ratings
        #expect(ratings?.count == 1)
        #expect(ratings?.first?.stars == 2)
    }
}
