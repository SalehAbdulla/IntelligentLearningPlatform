import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz Firestore mapping (F05)")
struct QuizFirestoreMapperTests {

    private let provenance = AIProvenance(materialId: "m1", pageNumbers: [3, 4], confidence: .medium)

    private func question(_ id: String) -> QuizQuestion {
        QuizQuestion(
            id: id,
            stem: "What is 3NF?",
            options: ["A", "B", "C"],
            correctOptionIndex: 2,
            explanation: "Because.",
            topic: "Normalisation",
            provenance: provenance
        )
    }

    @Test("A question survives a round trip")
    func questionRoundTrip() throws {
        let original = question("q1")
        let document = QuizFirestoreMapper.questionDocument(original, position: 4)
        let entry = try #require(QuizFirestoreMapper.question(from: document, id: "q1"))

        #expect(entry.position == 4)
        #expect(entry.question == original)
    }

    @Test("A question whose answer is out of range is refused")
    func questionOutOfRangeIsRefused() {
        var document = QuizFirestoreMapper.questionDocument(question("q1"), position: 0)
        document["correctOptionIndex"] = 7

        #expect(QuizFirestoreMapper.question(from: document, id: "q1") == nil)
    }

    @Test("Questions are put back in their saved order")
    func questionsAreOrdered() {
        let entries = [
            QuizQuestionEntry(position: 2, question: question("c")),
            QuizQuestionEntry(position: 0, question: question("a")),
            QuizQuestionEntry(position: 1, question: question("b"))
        ]

        #expect(QuizFirestoreMapper.ordered(entries).map(\.id) == ["a", "b", "c"])
    }

    @Test("An attempt keeps skipped answers and the time taken")
    func attemptRoundTrip() throws {
        let original = QuizAttempt(
            id: "t1",
            responses: [
                QuizResponse(questionId: "q1", selectedOptionIndex: 2, isCorrect: true),
                QuizResponse(questionId: "q2", selectedOptionIndex: nil, isCorrect: false)
            ],
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            durationSeconds: 61
        )
        let document = QuizFirestoreMapper.attemptDocument(original, quizId: "z1", uid: "u1")
        let entry = try #require(QuizFirestoreMapper.attempt(from: document, id: "t1"))

        #expect(document[QuizFirestoreMapper.attemptUidField] as? String == "u1")
        #expect(entry.quizId == "z1")
        #expect(entry.attempt == original)
    }

    @Test("A quiz survives a round trip with its owner")
    func quizRoundTrip() throws {
        let original = Quiz(
            id: "z1",
            title: "Lecture 4",
            materialId: "m1",
            questionType: .mixed,
            questions: [question("q1")],
            timerMinutes: 15,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            ownerUid: "u1"
        )
        let document = QuizFirestoreMapper.quizDocument(original, ownerUid: "u1")
        let restored = try #require(QuizFirestoreMapper.quiz(from: document, id: "z1", questions: original.questions, attempts: []))

        #expect(QuizFirestoreMapper.ownerUid(in: document) == "u1")
        #expect(restored == original)
    }

    @Test("A quiz document missing its title is refused")
    func quizMissingTitleIsRefused() {
        var document = QuizFirestoreMapper.quizDocument(
            Quiz(title: "T", questionType: .trueFalse, questions: []),
            ownerUid: "u1"
        )
        document.removeValue(forKey: "title")

        #expect(QuizFirestoreMapper.quiz(from: document, id: "x", questions: [], attempts: []) == nil)
    }
}
