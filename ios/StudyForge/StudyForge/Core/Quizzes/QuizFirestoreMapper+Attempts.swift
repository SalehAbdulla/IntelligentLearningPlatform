
import Foundation

// MARK: - Attempt document

extension QuizFirestoreMapper {

    /// The document for one attempt, in the top-level `quizAttempts` collection.
    ///
    /// `uid` is a parameter rather than a field of `QuizAttempt` because it is the *owner* of the row,
    /// and `firestore.rules` reads exactly `resource.data.uid` on create and on read. Taking it from
    /// the session is what guarantees the rule cannot be satisfied by a mistake in the domain type.
    static func attemptDocument(
        for attempt: QuizAttempt,
        uid: String,
        quizId: String
    ) -> [String: Any] {
        [
            QuizDocumentLayout.uid: uid,
            QuizDocumentLayout.quizId: quizId,
            QuizDocumentLayout.createdAt: attempt.createdAt.timeIntervalSince1970,
            QuizDocumentLayout.responses: attempt.responses.map { response -> [String: Any] in
                var entry: [String: Any] = [
                    QuizDocumentLayout.questionId: response.questionId,
                    QuizDocumentLayout.isCorrect: response.isCorrect,
                ]
                // A skipped question has no selected index; omitting the key keeps `nil` meaning
                // "unanswered" instead of "answered with option 0".
                if let selected = response.selectedOptionIndex {
                    entry[QuizDocumentLayout.selectedOptionIndex] = selected
                }
                return entry
            },
        ]
    }

    /// Rebuilds an attempt, or `nil` when the document is not one.
    ///
    /// A response without a `questionId` is dropped: it cannot be matched to a question, so it would
    /// silently count as wrong and depress the score.
    static func attempt(id: String, document: [String: Any]) -> QuizAttempt? {
        guard let createdSeconds = document[QuizDocumentLayout.createdAt] as? Double else {
            return nil
        }

        let responses = (document[QuizDocumentLayout.responses] as? [[String: Any]] ?? [])
            .compactMap { entry -> QuizResponse? in
                guard let questionId = entry[QuizDocumentLayout.questionId] as? String else {
                    return nil
                }
                return QuizResponse(
                    questionId: questionId,
                    selectedOptionIndex: entry[QuizDocumentLayout.selectedOptionIndex] as? Int,
                    isCorrect: entry[QuizDocumentLayout.isCorrect] as? Bool ?? false
                )
            }

        return QuizAttempt(
            id: id,
            responses: responses,
            createdAt: Date(timeIntervalSince1970: createdSeconds)
        )
    }
}
