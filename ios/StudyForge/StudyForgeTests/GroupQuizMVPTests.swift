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

    @Test("A reviewer rating is persisted once and author rating is refused")
    func ratingPersistsAndAuthorCannotRate() async throws {
        let quiz = Quiz(
            id: "q1",
            title: "Cell biology",
            questionType: .multipleChoice,
            questions: [],
            ownerUid: "owner-1"
        )
        let store = InMemoryQuizStore(seededWith: [quiz])

        let reviewer = LiveQuizViewModel(
            group: StudyGroup(name: "Biology", members: [GroupMember(name: "Sara")]),
            me: "Sara",
            quizStore: store,
            initialQuizId: quiz.id,
            meUid: "reviewer-1"
        )
        await reviewer.load()
        await reviewer.saveRating(5)
        let saved = try await store.quiz(id: quiz.id)
        #expect(saved?.ratings.first?.reviewerUid == "reviewer-1")
        #expect(saved?.ratings.first?.rating == 5)

        await reviewer.saveRating(3)
        let updated = try await store.quiz(id: quiz.id)
        #expect(updated?.ratings.count == 1)
        #expect(updated?.ratings.first?.reviewerUid == "reviewer-1")
        #expect(updated?.ratings.first?.rating == 3)

        let author = LiveQuizViewModel(
            group: StudyGroup(name: "Biology", members: [GroupMember(name: "Owner", isOwner: true)]),
            me: "Owner",
            quizStore: store,
            initialQuizId: quiz.id,
            meUid: "owner-1"
        )
        await author.load()
        await author.saveRating(5)
        #expect(author.error == .notPermitted)
    }
}