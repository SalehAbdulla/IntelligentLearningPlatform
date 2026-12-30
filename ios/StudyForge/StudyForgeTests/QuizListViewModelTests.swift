import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz list (F05)")
@MainActor
struct QuizListViewModelTests {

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

    private func quiz(materialId: String?, score: [Bool]) -> Quiz {
        let questions = score.indices.map { question("q\($0)", topic: "Topic \($0)") }
        let responses = zip(questions, score).map { QuizResponse(questionId: $0.id, selectedOptionIndex: $1 ? 0 : 1, isCorrect: $1) }
        return Quiz(
            title: "Quiz",
            materialId: materialId,
            questionType: .multipleChoice,
            questions: questions,
            attempts: [QuizAttempt(responses: responses)]
        )
    }

    @Test("Each quiz shows the title of the material it came from")
    func sourceTitlesComeFromMaterials() async {
        let material = Material(title: "Lecture 4", source: .text, text: "Text")
        let linked = quiz(materialId: material.id, score: [true])
        let orphan = quiz(materialId: "gone", score: [true])
        let viewModel = QuizListViewModel(
            store: InMemoryQuizStore(seededWith: [linked, orphan]),
            materials: InMemoryMaterialStore(seededWith: [material])
        )

        await viewModel.load()

        #expect(viewModel.sourceTitle(linked) == "Lecture 4")
        #expect(viewModel.sourceTitle(orphan) == nil)
    }

    @Test("The average uses each quiz's latest score")
    func averageUsesLatestScores() async {
        let viewModel = QuizListViewModel(store: InMemoryQuizStore(seededWith: [
            quiz(materialId: nil, score: [true, true]),
            quiz(materialId: nil, score: [true, false])
        ]))

        await viewModel.load()

        #expect(viewModel.averageScore == 75)
    }

    @Test("No attempts means no average")
    func noAttemptsNoAverage() async {
        let untaken = Quiz(title: "New", questionType: .multipleChoice, questions: [question("q", topic: "T")])
        let viewModel = QuizListViewModel(store: InMemoryQuizStore(seededWith: [untaken]))

        await viewModel.load()

        #expect(viewModel.averageScore == nil)
        #expect(viewModel.missedTopics(untaken).isEmpty)
    }

    @Test("At most three missed topics are shown")
    func missedTopicsAreCapped() async {
        let quiz = quiz(materialId: nil, score: [false, false, false, false, true])
        let viewModel = QuizListViewModel(store: InMemoryQuizStore(seededWith: [quiz]))

        await viewModel.load()

        #expect(viewModel.missedTopics(quiz) == ["Topic 0", "Topic 1", "Topic 2"])
    }
}
