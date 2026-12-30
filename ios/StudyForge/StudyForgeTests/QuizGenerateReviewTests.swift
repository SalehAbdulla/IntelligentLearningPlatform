import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz generation review (F05)")
@MainActor
struct QuizGenerateReviewTests {

    private let sampleText = """
    Third normal form (3NF) is a database normalisation level used in relational design. \
    A relation is in 3NF when it is already in second normal form and has no transitive dependencies. \
    Reaching 3NF reduces data redundancy and prevents update anomalies at the cost of additional joins. \
    First normal form requires atomic values so each column holds a single value. \
    Second normal form removes partial dependencies on part of a composite key.
    """

    private func model(quizStore: any QuizStore = InMemoryQuizStore()) -> QuizGenerateViewModel {
        let material = Material(title: "Lecture 4", source: .text, text: sampleText)
        return QuizGenerateViewModel(
            initialMaterial: material,
            materialStore: InMemoryMaterialStore(seededWith: [material]),
            quizStore: quizStore,
            router: AIRouter(
                providers: [.firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero)],
                governor: AICostGovernor()
            )
        )
    }

    @Test("A question can be removed before saving")
    func removeQuestionDropsIt() async throws {
        let viewModel = model()

        await viewModel.generate()
        let removed = try #require(viewModel.questions.first)
        viewModel.removeQuestion(id: removed.id)
        await viewModel.saveQuiz()

        #expect(viewModel.questions.count == 9)
        #expect(!viewModel.questions.contains { $0.id == removed.id })
        #expect(viewModel.savedQuiz?.questions.count == 9)
    }

    @Test("Every generated question has a topic and a valid answer")
    func generatedQuestionsAreUsable() async {
        let viewModel = model()

        await viewModel.generate()

        #expect(viewModel.questions.allSatisfy { !$0.topic.isEmpty })
        #expect(viewModel.questions.allSatisfy { $0.options.indices.contains($0.correctOptionIndex) })
        #expect(viewModel.error == nil)
    }
}
