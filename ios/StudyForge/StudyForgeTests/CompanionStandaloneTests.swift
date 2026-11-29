import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion on develop data (F15)")
@MainActor
struct CompanionStandaloneTests {

    private let now = Date(timeIntervalSince1970: 2_000_000_000)

    private var provenance: AIProvenance {
        AIProvenance(materialId: "m", pageNumbers: [3], confidence: .high)
    }

    private func question(_ id: String, topic: String, answer: String = "Rotations restore balance") -> QuizQuestion {
        QuizQuestion(
            id: id,
            stem: "What does an AVL tree do after an insert?",
            options: [answer, "Nothing", "Deletes the root", "Sorts the keys"],
            correctOptionIndex: 0,
            explanation: "Page 3.",
            topic: topic,
            provenance: provenance
        )
    }

    @Test("Mastery comes from the latest quiz attempt and from reviewed or lapsed cards")
    func masteryFromDevelopData() async {
        var quiz = Quiz(id: "quiz", title: "Trees", questionType: .multipleChoice, questions: [
            question("q1", topic: "Balancing"),
            question("q2", topic: "Traversal")
        ])
        quiz.attempts = [QuizAttempt(
            responses: [
                QuizResponse(questionId: "q1", selectedOptionIndex: 1, isCorrect: false),
                QuizResponse(questionId: "q2", selectedOptionIndex: 0, isCorrect: true)
            ],
            createdAt: now
        )]
        let lapsed = Flashcard(front: "LL case?", back: "Single right rotation", tags: ["Balancing"], provenance: provenance,
                               sr: SpacedRepetitionState(interval: 0, dueAt: now, reps: 0, lapses: 1))
        let unseen = Flashcard(front: "Height?", back: "Edges on the longest path", tags: ["Height"], provenance: provenance)
        let deck = Deck(title: "Trees", cards: [lapsed, unseen], createdAt: now, updatedAt: now)

        let scores = await CompanionMastery.load(
            quizzes: InMemoryQuizStore(seededWith: [quiz]),
            decks: InMemoryDeckStore(seededWith: [deck])
        )

        #expect(scores.map(\.topic) == ["Balancing", "Traversal"])
        #expect(scores[0].mastery == 0)
        #expect(scores[1].mastery == 1)
        #expect(CompanionMastery.weakTopics(scores).map(\.topic) == ["Balancing"])
    }

    @Test("Spoken answers earn full, half or no credit")
    func answerMarking() {
        let expected = "Rotations restore balance"
        #expect(CompanionAnswerMarker.credit(for: "rotations restore the balance", expected: expected) == .full)
        #expect(CompanionAnswerMarker.credit(for: "rotations restore", expected: expected) == .half)
        #expect(CompanionAnswerMarker.credit(for: "it sorts the keys", expected: expected) == .zero)
        #expect(CompanionAnswerMarker.credit(for: "   ", expected: expected) == .zero)
    }

    @Test("A half-credit answer shows a decimal score")
    func halfCreditScore() async {
        let quiz = Quiz(id: "quiz", title: "Trees", questionType: .multipleChoice, questions: [question("q1", topic: "Balancing")])
        let model = CompanionVoiceQuizModel(quizzes: InMemoryQuizStore(seededWith: [quiz]))
        await model.load()
        model.start()

        model.handle(.answer("rotations restore"))

        #expect(model.phase == .feedback(.half))
        #expect(model.scoreText == "\((0.5).formatted(.number.precision(.fractionLength(1))))/\(1.formatted())")
    }
}
