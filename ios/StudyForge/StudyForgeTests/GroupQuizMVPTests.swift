import Foundation
import Testing
@testable import StudyForge

@Suite("Group quiz MVP")
@MainActor
struct GroupQuizMVPTests {

    @Test("Catalog selection is carried into the existing competition")
    func selectedQuizStarts() async {
        let quiz = Quiz(
            id: "local-quiz-code",
            title: "Cell biology",
            questionType: .multipleChoice,
            questions: [
                QuizQuestion(
                    stem: "Which organelle?",
                    options: ["Nucleus", "Ribosome", "Golgi", "Lysosome"],
                    correctOptionIndex: 0,
                    explanation: "The nucleus contains DNA.",
                    topic: "Cells",
                    provenance: AIProvenance(materialId: "local-material", pageNumbers: [1], confidence: .high)
                ),
            ]
        )
        let viewModel = LiveQuizViewModel(
            group: StudyGroup(name: "Biology", members: [GroupMember(name: "Sara", isOwner: true)]),
            me: "Sara",
            quizStore: InMemoryQuizStore(seededWith: [quiz]),
            initialQuizId: quiz.id
        )

        await viewModel.load()
        viewModel.start()

        #expect(viewModel.session?.quiz.id == quiz.id)
        #expect(viewModel.phase == .question)
    }
}