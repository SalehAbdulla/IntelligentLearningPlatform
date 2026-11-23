import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion mastery and path (F15)")
@MainActor
struct CompanionPathTests {

    @Test("Mastery merges quiz and card topics, weakest first")
    func mastery() {
        let scores = CompanionMastery.merge(
            quizTopics: [QuizTopicResult(topic: "Balancing", earned: 1, total: 4), QuizTopicResult(topic: "Traversal", earned: 3, total: 3)],
            cardTopics: [FlashcardTopicMastery(topic: "balancing", score: 0.75, cards: 2, reviews: 2, lastReviewedAt: .now)]
        )

        #expect(scores.map(\.topic) == ["Balancing", "Traversal"])
        #expect(abs(scores[0].mastery - 0.5) < 0.0001)
        #expect(CompanionMastery.weakTopics(scores).map(\.topic) == ["Balancing"])
    }

    @Test("The path is built from weak topics and can be added to the plan")
    func path() async throws {
        let plans = InMemoryStudyPlanStore()
        let now = Date(timeIntervalSince1970: 2_000_000_000)
        let model = CompanionPathModel(mastery: { [TopicScore(topic: "Balancing", mastery: 0.2)] }, plans: plans, clock: { now })

        await model.load()
        #expect(model.isBuiltFromWeakTopics)
        #expect(model.steps.first?.step.topic == "Balancing")
        #expect(model.steps.map(\.number) == Array(1...model.steps.count))
        #expect(model.totalMinutes > 0)

        await model.addAll()
        await model.addAll()
        let stored = try await plans.all()
        #expect(stored.count == 1)
        #expect(stored.first?.sessions.count == model.steps.count)
        #expect(stored.first?.sessions.first?.subject == CompanionCopy.stepTitle(model.steps[0].step))
        #expect(model.added)
    }

    @Test("With no topics there is no path")
    func emptyPath() async {
        let model = CompanionPathModel(mastery: { [] }, plans: InMemoryStudyPlanStore())
        await model.load()
        #expect(model.isEmpty)
    }
}
