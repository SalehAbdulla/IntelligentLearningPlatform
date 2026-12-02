//
//  QuizFirestoreMapper.swift
//  StudyForge
//
//  `quizzes/{id}` + `quizzes/{id}/questions/{id}` + `quizAttempts/{id}` ⇄ `Quiz`.
//
//  THE RULES FORCE THREE COLLECTIONS WHERE THE DOMAIN HAS ONE
//  ---------------------------------------------------------
//  In the app a `Quiz` owns its `questions` AND its `attempts`, because the list shows the latest
//  score and one read renders a scorecard. In Firestore the two are governed differently, and the
//  difference is deliberate rather than incidental:
//
//    * A **question** carries the answer key, so `firestore.rules` makes it readable only through its
//      parent quiz (`get(quizzes/$(quizId)).data.ownerUid == uid()`). Subcollection, protected parent.
//    * An **attempt** is learner-written and **immutable** — `allow update, delete: if false` — because
//      the mastery it implies is derived server-side in `topicMastery`, and a client that could edit an
//      attempt could inflate its own weakness radar. A top-level collection is the only shape that rule
//      can police, since it reads `resource.data.uid`.
//
//  So the store writes two shapes and assembles one `Quiz` on the way back. This mapper knows the three
//  shapes and nothing about fetching. Getting this wrong is silent: a quiz would load with no questions
//  and score 0/0, which looks like "the student got everything wrong".
//

import Foundation

/// Field names for a quiz, its questions, and its attempts.
enum QuizDocumentLayout {

    static let collection = "quizzes"
    static let questions = "questions"
    static let attemptsCollection = "quizAttempts"

    // Quiz
    static let ownerUid = "ownerUid"
    static let title = "title"
    static let materialId = "materialId"
    static let questionType = "questionType"
    static let timerMinutes = "timerMinutes"
    static let createdAt = "createdAt"

    // Question
    static let stem = "stem"
    static let options = "options"
    static let correctOptionIndex = "correctOptionIndex"
    static let explanation = "explanation"
    static let topic = "topic"
    static let pageNumbers = "pageNumbers"
    static let confidence = "confidence"

    // Attempt (top-level, immutable)
    static let uid = "uid"
    static let quizId = "quizId"
    static let responses = "responses"
    static let questionId = "questionId"
    static let selectedOptionIndex = "selectedOptionIndex"
    static let isCorrect = "isCorrect"
}

/// The mapping between a `Quiz` and its Firestore documents.
///
/// An empty enum: a namespace, never instantiated. Pure Foundation, so the test target can exercise it
/// without the SDK (docs/04 §8, D23).
enum QuizFirestoreMapper {

    // MARK: - Quiz document

    /// The quiz's own document: metadata only, no questions and no attempts.
    static func quizDocument(for quiz: Quiz, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [
            QuizDocumentLayout.ownerUid: ownerUid,
            QuizDocumentLayout.title: quiz.title,
            QuizDocumentLayout.questionType: quiz.questionType.rawValue,
            QuizDocumentLayout.createdAt: quiz.createdAt.timeIntervalSince1970,
        ]
        if let materialId = quiz.materialId, !materialId.isEmpty {
            document[QuizDocumentLayout.materialId] = materialId
        }
        // Omitted, not nulled: `isTimed` depends on `nil`, and Firestore has no "absent" NSNull.
        if let timerMinutes = quiz.timerMinutes {
            document[QuizDocumentLayout.timerMinutes] = timerMinutes
        }
        return document
    }

    /// Rebuilds a quiz from its document plus the questions and attempts read separately.
    ///
    /// `nil` when the document cannot be a quiz. `title` and `createdAt` are the fields a quiz cannot
    /// exist without; `questionType` falls back to `.mixed`, which describes "unknown" honestly rather
    /// than claiming every question is multiple choice.
    static func quiz(
        id: String,
        document: [String: Any],
        questions: [QuizQuestion],
        attempts: [QuizAttempt]
    ) -> Quiz? {
        guard
            let title = document[QuizDocumentLayout.title] as? String,
            let createdSeconds = document[QuizDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let materialId = document[QuizDocumentLayout.materialId] as? String

        return Quiz(
            id: id,
            title: title,
            materialId: materialId?.isEmpty == true ? nil : materialId,
            questionType: QuizQuestionType(
                rawValue: document[QuizDocumentLayout.questionType] as? String ?? ""
            ) ?? .mixed,
            questions: questions,
            timerMinutes: document[QuizDocumentLayout.timerMinutes] as? Int,
            attempts: attempts,
            createdAt: Date(timeIntervalSince1970: createdSeconds)
        )
    }
}

// MARK: - Question document

extension QuizFirestoreMapper {

    static func questionDocument(for question: QuizQuestion) -> [String: Any] {
        [
            QuizDocumentLayout.stem: question.stem,
            QuizDocumentLayout.options: question.options,
            QuizDocumentLayout.correctOptionIndex: question.correctOptionIndex,
            QuizDocumentLayout.explanation: question.explanation,
            QuizDocumentLayout.topic: question.topic,
            QuizDocumentLayout.materialId: question.provenance.materialId,
            QuizDocumentLayout.pageNumbers: question.provenance.pageNumbers,
            QuizDocumentLayout.confidence: question.provenance.confidence.rawValue,
        ]
    }

    /// Rebuilds a question, or `nil` when the document is not one.
    ///
    /// `stem`, `options` and the citation are required. `correctOptionIndex` is validated against
    /// `options`: an out-of-range index makes the question unmarkable, and a question that cannot be
    /// marked would score every student wrong — worse than dropping the row.
    static func question(id: String, document: [String: Any]) -> QuizQuestion? {
        guard
            let stem = document[QuizDocumentLayout.stem] as? String,
            let options = document[QuizDocumentLayout.options] as? [String],
            options.count >= 2,
            let correctIndex = document[QuizDocumentLayout.correctOptionIndex] as? Int,
            options.indices.contains(correctIndex),
            let materialId = document[QuizDocumentLayout.materialId] as? String
        else {
            return nil
        }

        return QuizQuestion(
            id: id,
            stem: stem,
            options: options,
            correctOptionIndex: correctIndex,
            explanation: document[QuizDocumentLayout.explanation] as? String ?? "",
            topic: document[QuizDocumentLayout.topic] as? String ?? "",
            provenance: AIProvenance(
                materialId: materialId,
                pageNumbers: document[QuizDocumentLayout.pageNumbers] as? [Int] ?? [],
                confidence: AIConfidence(
                    rawValue: document[QuizDocumentLayout.confidence] as? String ?? ""
                ) ?? .low
            )
        )
    }
}
