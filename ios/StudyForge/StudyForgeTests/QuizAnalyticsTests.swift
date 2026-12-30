import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz analytics (F05)")
struct QuizAnalyticsTests {

    private func question(_ id: String, topic: String) -> QuizQuestion {
        QuizQuestion(
            id: id,
            stem: "Question \(id)",
            options: ["Right", "Wrong"],
            correctOptionIndex: 0,
            explanation: "Because.",
            topic: topic,
            provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)
        )
    }

    private func quiz() -> Quiz {
        Quiz(
            title: "Databases",
            materialId: "m",
            questionType: .multipleChoice,
            questions: [
                question("a1", topic: "Joins"),
                question("a2", topic: "Joins"),
                question("b1", topic: "Keys"),
                question("b2", topic: "Keys"),
                question("c1", topic: "Indexes")
            ],
            timerMinutes: 10
        )
    }

    private func response(_ id: String, _ selected: Int?) -> QuizResponse {
        QuizResponse(questionId: id, selectedOptionIndex: selected, isCorrect: selected == 0)
    }

    private func attempt() -> QuizAttempt {
        QuizAttempt(responses: [
            response("a1", 0),
            response("a2", 0),
            response("b1", 1),
            response("b2", 0),
            response("c1", nil)
        ], durationSeconds: 95)
    }

    @Test("Topic scores keep the order topics first appear in")
    func topicScoresKeepOrder() {
        let scores = quiz().topicScores(for: attempt())

        #expect(scores.map(\.topic) == ["Joins", "Keys", "Indexes"])
        #expect(scores.map(\.correct) == [2, 1, 0])
        #expect(scores.map(\.total) == [2, 2, 1])
    }

    @Test("Weak topics are those under the threshold, weakest first")
    func weakTopicsAreSorted() {
        let weak = quiz().weakTopics(for: attempt())

        #expect(weak.map(\.topic) == ["Indexes", "Keys"])
    }

    @Test("A perfect attempt has no weak topics")
    func perfectAttemptHasNoWeakTopics() {
        let perfect = QuizAttempt(responses: quiz().questions.map { response($0.id, 0) })

        #expect(quiz().weakTopics(for: perfect).isEmpty)
    }

    @Test("Missed topics include skipped questions and appear once each")
    func missedTopicsIncludeSkipped() {
        #expect(quiz().missedTopics(for: attempt()) == ["Keys", "Indexes"])
    }

    @Test("Answered and skipped counts add up to the total")
    func answeredAndSkippedCounts() {
        let attempt = attempt()

        #expect(attempt.answeredCount == 4)
        #expect(attempt.skippedCount == 1)
        #expect(attempt.correctCount == 3)
        #expect(attempt.durationSeconds == 95)
    }

    @Test("A retake keeps only the chosen topics and starts fresh")
    func retakeKeepsChosenTopics() throws {
        let original = quiz()
        let retake = try #require(original.retake(topics: ["Keys", "Indexes"]))

        #expect(retake.id != original.id)
        #expect(retake.questions.map(\.id) == ["b1", "b2", "c1"])
        #expect(retake.attempts.isEmpty)
        #expect(retake.timerMinutes == nil)
        #expect(retake.materialId == original.materialId)
    }

    @Test("A retake with no matching topic is nil")
    func retakeWithNoMatchIsNil() {
        #expect(quiz().retake(topics: ["Triggers"]) == nil)
    }
}
