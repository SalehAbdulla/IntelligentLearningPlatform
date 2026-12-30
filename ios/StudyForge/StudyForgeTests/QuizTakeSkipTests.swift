import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz skip and time taken (F05)")
@MainActor
struct QuizTakeSkipTests {

    private final class TestClock {
        var now = Date(timeIntervalSince1970: 1_000)
    }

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
            title: "Quiz",
            questionType: .multipleChoice,
            questions: [question("q1", topic: "Joins"), question("q2", topic: "Keys"), question("q3", topic: "Keys")]
        )
    }

    @Test("Skipping records an unanswered response and moves on")
    func skipMovesOn() async {
        let viewModel = QuizTakeViewModel(quiz: quiz(), store: InMemoryQuizStore())

        await viewModel.skip()

        #expect(viewModel.currentIndex == 1)
        #expect(viewModel.phase == .question)
        #expect(viewModel.skippedCount == 1)
        #expect(viewModel.answeredCount == 0)
    }

    @Test("Skipping the last question asks to submit")
    func skipLastAsksToSubmit() async {
        let viewModel = QuizTakeViewModel(quiz: quiz(), store: InMemoryQuizStore())

        viewModel.select(0)
        await viewModel.next()
        viewModel.select(0)
        await viewModel.next()
        await viewModel.skip()

        #expect(viewModel.isConfirmingSubmit)
    }

    @Test("Skip does nothing while feedback is showing")
    func skipIgnoredDuringFeedback() async {
        let viewModel = QuizTakeViewModel(quiz: quiz(), store: InMemoryQuizStore())

        viewModel.select(1)
        await viewModel.skip()

        #expect(viewModel.currentIndex == 0)
        #expect(viewModel.responses.count == 1)
    }

    @Test("Submitting early fills the rest as not answered and records the time taken")
    func submitRecordsDuration() async throws {
        let clock = TestClock()
        let store = InMemoryQuizStore()
        try await store.add(quiz())
        let viewModel = QuizTakeViewModel(quiz: quiz(), store: store, clock: { clock.now })

        viewModel.select(0)
        clock.now = clock.now.addingTimeInterval(125)
        await viewModel.submit()

        #expect(viewModel.phase == .scorecard)
        #expect(viewModel.durationSeconds == 125)
        #expect(viewModel.totalCount == 3)
        #expect(viewModel.answeredCount == 1)

        let saved = try #require(try await store.quiz(id: viewModel.quiz.id))
        #expect(saved.attempts.first?.durationSeconds == 125)
        #expect(saved.attempts.first?.skippedCount == 2)
    }

    @Test("Weak topics lead to a retake of just those questions")
    func weakTopicsGiveRetake() async throws {
        let viewModel = QuizTakeViewModel(quiz: quiz(), store: InMemoryQuizStore())

        viewModel.select(0)
        await viewModel.next()
        viewModel.select(1)
        await viewModel.next()
        await viewModel.skip()
        await viewModel.confirmSubmit()

        #expect(viewModel.weakTopics.map(\.topic) == ["Keys"])
        let retake = try #require(viewModel.retakeWeakQuiz)
        #expect(retake.questions.map(\.id) == ["q2", "q3"])
    }
}
