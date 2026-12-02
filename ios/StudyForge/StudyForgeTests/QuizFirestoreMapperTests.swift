//
//  QuizFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `quizzes/{id}` + `questions` + `quizAttempts/{id}` layout, proved without Firebase.
//
//  WHY THE ATTEMPT CASES CARRY THE WEIGHT
//  --------------------------------------
//  An attempt is immutable by rule, so a mapper mistake here cannot be corrected by a later write: the
//  bad row stays. Two specific failures are covered because they are silent — a skipped question whose
//  option index is written as 0 (answered wrongly instead of unanswered) and a response with no
//  `questionId` (dropped, which would quietly raise the score if it counted as correct).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Quiz Firestore mapper")
struct QuizFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func question(
        id: String = "q1",
        stem: String = "What does 3NF remove?",
        options: [String] = ["Repeating groups", "Partial dependencies", "Transitive dependencies", "Nothing"],
        correctIndex: Int = 2,
        explanation: String = "3NF removes transitive dependencies.",
        topic: String = "Normalisation"
    ) -> QuizQuestion {
        QuizQuestion(
            id: id,
            stem: stem,
            options: options,
            correctOptionIndex: correctIndex,
            explanation: explanation,
            topic: topic,
            provenance: AIProvenance(materialId: "m1", pageNumbers: [14], confidence: .high)
        )
    }

    private func quiz(questions: [QuizQuestion], attempts: [QuizAttempt] = []) -> Quiz {
        Quiz(
            id: "z1",
            title: "Normalisation check",
            materialId: "m1",
            questionType: .multipleChoice,
            questions: questions,
            timerMinutes: 10,
            attempts: attempts,
            createdAt: Date(timeIntervalSince1970: 1_764_600_000)
        )
    }

    // MARK: - Quiz

    @Test("A quiz round-trips with its questions and attempts assembled from their own collections")
    func quizRoundTrip() throws {
        let attempt = QuizAttempt(
            id: "a1",
            responses: [QuizResponse(questionId: "q1", selectedOptionIndex: 2, isCorrect: true)],
            createdAt: Date(timeIntervalSince1970: 1_764_700_000)
        )
        let original = quiz(questions: [question()], attempts: [attempt])

        let document = QuizFirestoreMapper.quizDocument(for: original, ownerUid: ownerUid)
        let restored = try #require(
            QuizFirestoreMapper.quiz(
                id: "z1",
                document: document,
                questions: original.questions,
                attempts: original.attempts
            )
        )

        #expect(restored == original)
        #expect(restored.isTimed)
        #expect(restored.latestAttempt?.scorePercent == 100)
    }

    @Test("An untimed quiz omits timerMinutes, so isTimed is false on the other device too")
    func untimedQuizOmitsTimer() throws {
        let untimed = Quiz(
            id: "z2",
            title: "Untimed",
            materialId: nil,
            questionType: .trueFalse,
            questions: [],
            timerMinutes: nil
        )
        let document = QuizFirestoreMapper.quizDocument(for: untimed, ownerUid: ownerUid)

        #expect(document[QuizDocumentLayout.timerMinutes] == nil)
        let restored = try #require(
            QuizFirestoreMapper.quiz(id: "z2", document: document, questions: [], attempts: [])
        )
        #expect(restored.isTimed == false)
        #expect(restored.materialId == nil)
    }

    @Test("A quiz document carries the ownerUid the rules check on create")
    func ownerUidIsWritten() {
        let document = QuizFirestoreMapper.quizDocument(
            for: quiz(questions: []),
            ownerUid: ownerUid
        )
        #expect(document["ownerUid"] as? String == ownerUid)
    }

    @Test("A document with no title or no date is not a quiz")
    func malformedQuizIsRejected() {
        var noTitle = QuizFirestoreMapper.quizDocument(for: quiz(questions: []), ownerUid: ownerUid)
        noTitle.removeValue(forKey: QuizDocumentLayout.title)
        #expect(QuizFirestoreMapper.quiz(id: "x", document: noTitle, questions: [], attempts: []) == nil)

        var noDate = QuizFirestoreMapper.quizDocument(for: quiz(questions: []), ownerUid: ownerUid)
        noDate.removeValue(forKey: QuizDocumentLayout.createdAt)
        #expect(QuizFirestoreMapper.quiz(id: "x", document: noDate, questions: [], attempts: []) == nil)
    }

    // MARK: - Question

    @Test("A question round-trips, answer key included")
    func questionRoundTrip() throws {
        let original = question()
        let document = QuizFirestoreMapper.questionDocument(for: original)
        let restored = try #require(
            QuizFirestoreMapper.question(id: original.id, document: document)
        )

        #expect(restored == original)
        #expect(restored.correctOptionIndex == 2)
        #expect(restored.provenance.citationLabel == "p.14")
    }

    @Test("An answer key outside the options is rejected, not scored against every student")
    func outOfRangeAnswerKeyIsRejected() {
        var document = QuizFirestoreMapper.questionDocument(for: question())
        document[QuizDocumentLayout.correctOptionIndex] = 9
        #expect(QuizFirestoreMapper.question(id: "q1", document: document) == nil)

        // Negative as well: an index of -1 would crash an array subscript on a real device.
        document[QuizDocumentLayout.correctOptionIndex] = -1
        #expect(QuizFirestoreMapper.question(id: "q1", document: document) == nil)
    }

    @Test("A question with no options or no citation is not a question")
    func malformedQuestionIsRejected() {
        var noOptions = QuizFirestoreMapper.questionDocument(for: question())
        noOptions[QuizDocumentLayout.options] = [String]()
        #expect(QuizFirestoreMapper.question(id: "q1", document: noOptions) == nil)

        var noCitation = QuizFirestoreMapper.questionDocument(for: question())
        noCitation.removeValue(forKey: QuizDocumentLayout.materialId)
        #expect(QuizFirestoreMapper.question(id: "q1", document: noCitation) == nil)
    }

    // MARK: - Attempt

    @Test("An attempt round-trips with its uid, quizId and responses")
    func attemptRoundTrip() throws {
        let attempt = QuizAttempt(
            id: "a1",
            responses: [
                QuizResponse(questionId: "q1", selectedOptionIndex: 2, isCorrect: true),
                QuizResponse(questionId: "q2", selectedOptionIndex: 0, isCorrect: false),
            ],
            createdAt: Date(timeIntervalSince1970: 1_764_700_000)
        )
        let document = QuizFirestoreMapper.attemptDocument(
            for: attempt,
            uid: ownerUid,
            quizId: "z1"
        )

        #expect(document[QuizDocumentLayout.uid] as? String == ownerUid)
        #expect(document[QuizDocumentLayout.quizId] as? String == "z1")

        let restored = try #require(
            QuizFirestoreMapper.attempt(id: "a1", document: document)
        )
        #expect(restored == attempt)
        #expect(restored.scorePercent == 50)
    }

    @Test("A skipped question omits its option index instead of writing 0")
    func skippedQuestionOmitsIndex() throws {
        let attempt = QuizAttempt(
            id: "a2",
            responses: [QuizResponse(questionId: "q1", selectedOptionIndex: nil, isCorrect: false)]
        )
        let document = QuizFirestoreMapper.attemptDocument(
            for: attempt,
            uid: ownerUid,
            quizId: "z1"
        )

        let entries = try #require(document[QuizDocumentLayout.responses] as? [[String: Any]])
        // Writing 0 here would record "chose the first option" for a question never answered.
        #expect(entries.first?[QuizDocumentLayout.selectedOptionIndex] == nil)

        let restored = try #require(QuizFirestoreMapper.attempt(id: "a2", document: document))
        #expect(restored.responses.first?.selectedOptionIndex == nil)
    }

    @Test("A response with no questionId is dropped rather than counted")
    func responseWithoutQuestionIdIsDropped() throws {
        var document = QuizFirestoreMapper.attemptDocument(
            for: QuizAttempt(id: "a3", responses: []),
            uid: ownerUid,
            quizId: "z1"
        )
        document[QuizDocumentLayout.responses] = [
            [QuizDocumentLayout.isCorrect: true],
            [QuizDocumentLayout.questionId: "q2", QuizDocumentLayout.isCorrect: true],
        ]

        let restored = try #require(QuizFirestoreMapper.attempt(id: "a3", document: document))
        #expect(restored.responses.count == 1)
        #expect(restored.responses.first?.questionId == "q2")
    }

    @Test("An attempt with no date is not an attempt")
    func malformedAttemptIsRejected() {
        var document = QuizFirestoreMapper.attemptDocument(
            for: QuizAttempt(id: "a4", responses: []),
            uid: ownerUid,
            quizId: "z1"
        )
        document.removeValue(forKey: QuizDocumentLayout.createdAt)
        #expect(QuizFirestoreMapper.attempt(id: "a4", document: document) == nil)
    }
}
