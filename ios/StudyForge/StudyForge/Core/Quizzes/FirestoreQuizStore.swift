//
//  FirestoreQuizStore.swift
//  StudyForge
//
//  A Firestore-backed `QuizStore` across three collections: the quiz, its questions, its attempts.
//
//  ATTEMPTS ARE APPEND-ONLY, AND THAT CHANGES THE WRITE
//  ---------------------------------------------------
//  `firestore.rules` makes `quizAttempts` immutable (`allow update, delete: if false`) because the
//  mastery an attempt implies is derived server-side. So the store must NOT treat an attempt like a
//  card: `add(_:)` may only CREATE the attempts it has not seen. Writing an existing one — even with
//  `merge: true`, even with identical data — is an update, and denied. A naive `setData` for every
//  attempt would fail the whole batch the second time a student opens a scorecard, which would look
//  like "saving your score is broken".
//
//  Attempts are also never deleted, here or anywhere: deleting a quiz removes its questions and its
//  document, and the immutable attempts stay as the audit trail the rules intend. The read side
//  filters by `quizId`, so an orphaned attempt is invisible to the app.
//

import Foundation
import FirebaseFirestore

/// A `QuizStore` backed by `quizzes/{id}`, `quizzes/{id}/questions/{id}` and `quizAttempts/{id}`.
actor FirestoreQuizStore: QuizStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// Quizzes per read; each also costs a questions query and an attempts query.
    private static let pageSize = 50

    /// Attempts read per quiz. A student retaking a quiz more than 20 times does not need the older
    /// ones on screen, and the list only shows the latest score.
    private static let attemptsPerQuiz = 20

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - QuizStore

    func all() async throws -> [Quiz] {
        let uid = try ownerUid()
        do {
            let snapshot = try await quizzes()
                .whereField(QuizDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: QuizDocumentLayout.createdAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            var quizzes: [Quiz] = []
            for document in snapshot.documents {
                let id = document.documentID
                let questions = try await loadedQuestions(inQuiz: id)
                let attempts = try await loadedAttempts(forQuiz: id, uid: uid)
                if let quiz = QuizFirestoreMapper.quiz(
                    id: id,
                    document: document.data(),
                    questions: questions,
                    attempts: attempts
                ) {
                    quizzes.append(quiz)
                }
            }
            return quizzes
        } catch {
            throw QuizError.storageFailed
        }
    }

    func quiz(id: String) async throws -> Quiz? {
        let uid = try ownerUid()
        do {
            let snapshot = try await quizzes().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let questions = try await loadedQuestions(inQuiz: id)
            let attempts = try await loadedAttempts(forQuiz: id, uid: uid)
            return QuizFirestoreMapper.quiz(
                id: snapshot.documentID,
                document: data,
                questions: questions,
                attempts: attempts
            )
        } catch {
            throw QuizError.storageFailed
        }
    }

    func add(_ quiz: Quiz) async throws {
        let uid = try ownerUid()
        do {
            // Which attempts already exist. Needed because attempts are immutable: an existing one
            // must not be written again, or the whole batch is denied (see the header).
            let storedAttemptIds = try await attemptIds(forQuiz: quiz.id, uid: uid)
            let storedQuestionIds = Set(try await loadedQuestions(inQuiz: quiz.id).map(\.id))

            // PARENT FIRST, COMMITTED, THEN QUESTIONS AND ATTEMPTS. `questions` are authorised through
            // their quiz (`quiz().ownerUid == uid()`), and inside a batch a rule's `get()` sees the state
            // before the batch, so creating the quiz and its questions together is denied entirely.
            try await quizzes().document(quiz.id).setData(
                QuizFirestoreMapper.quizDocument(for: quiz, ownerUid: uid),
                merge: true
            )

            let batch = db.batch()

            for question in quiz.questions {
                batch.setData(
                    QuizFirestoreMapper.questionDocument(for: question),
                    forDocument: questions(inQuiz: quiz.id).document(question.id),
                    merge: true
                )
            }
            // A question the student removed must actually go, or it returns on the next read and the
            // score is computed against a question the quiz no longer shows.
            for removedId in storedQuestionIds.subtracting(Set(quiz.questions.map(\.id))) {
                batch.deleteDocument(questions(inQuiz: quiz.id).document(removedId))
            }

            // Append-only: a create, never an update.
            for attempt in quiz.attempts where !storedAttemptIds.contains(attempt.id) {
                batch.setData(
                    QuizFirestoreMapper.attemptDocument(for: attempt, uid: uid, quizId: quiz.id),
                    forDocument: attempts().document(attempt.id)
                )
            }

            try await batch.commit()
        } catch {
            throw QuizError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            // Questions first, then the quiz. Attempts stay: immutable by rule, and never queried
            // without a `quizId`, so they cannot resurface in the app.
            let stored = try await loadedQuestions(inQuiz: id)
            let batch = db.batch()
            for question in stored {
                batch.deleteDocument(questions(inQuiz: id).document(question.id))
            }
            batch.deleteDocument(quizzes().document(id))
            try await batch.commit()
        } catch {
            throw QuizError.storageFailed
        }
    }

    // MARK: - Helpers

    private func quizzes() -> CollectionReference {
        db.collection(QuizDocumentLayout.collection)
    }

    private func questions(inQuiz quizId: String) -> CollectionReference {
        quizzes().document(quizId).collection(QuizDocumentLayout.questions)
    }

    private func attempts() -> CollectionReference {
        db.collection(QuizDocumentLayout.attemptsCollection)
    }

    /// A quiz's questions, dropping malformed rows so the rest still load.
    private func loadedQuestions(inQuiz quizId: String) async throws -> [QuizQuestion] {
        let snapshot = try await questions(inQuiz: quizId).getDocuments()
        return snapshot.documents.compactMap {
            QuizFirestoreMapper.question(id: $0.documentID, document: $0.data())
        }
    }

    /// The student's attempts at one quiz, newest first.
    ///
    /// Filtered by BOTH `quizId` and `uid`: the rule already stops a student reading another student's
    /// attempt, and the second filter means this query never depends on a rule exception to be right.
    private func loadedAttempts(forQuiz quizId: String, uid: String) async throws -> [QuizAttempt] {
        let snapshot = try await attempts()
            .whereField(QuizDocumentLayout.quizId, isEqualTo: quizId)
            .whereField(QuizDocumentLayout.uid, isEqualTo: uid)
            .order(by: QuizDocumentLayout.createdAt, descending: true)
            .limit(to: Self.attemptsPerQuiz)
            .getDocuments()
        return snapshot.documents.compactMap {
            QuizFirestoreMapper.attempt(id: $0.documentID, document: $0.data())
        }
    }

    /// Just the ids of the existing attempts, for the append-only check in `add(_:)`.
    private func attemptIds(forQuiz quizId: String, uid: String) async throws -> Set<String> {
        let snapshot = try await attempts()
            .whereField(QuizDocumentLayout.quizId, isEqualTo: quizId)
            .whereField(QuizDocumentLayout.uid, isEqualTo: uid)
            .getDocuments()
        return Set(snapshot.documents.map(\.documentID))
    }

    /// The signed-in student's uid, or a described failure.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw QuizError.storageFailed
        }
        return uid
    }
}
