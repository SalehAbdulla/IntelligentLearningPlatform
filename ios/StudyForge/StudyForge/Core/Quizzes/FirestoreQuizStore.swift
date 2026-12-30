import Foundation
import FirebaseFirestore

actor FirestoreQuizStore: QuizStore {

    private static let batchLimit = 400

    private var db: Firestore { Firestore.firestore() }
    private let auth: any AuthService
    private let writeDeadline: Duration
    private var knownQuestions: [String: [String: QuizQuestion]] = [:]
    private var knownAttempts: Set<String> = []

    init(auth: any AuthService, writeDeadline: Duration = .seconds(6)) {
        self.auth = auth
        self.writeDeadline = writeDeadline
    }

    func all() async throws -> [Quiz] {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await db.collection(QuizFirestoreMapper.quizzesCollection)
                .whereField(QuizFirestoreMapper.ownerUidField, isEqualTo: ownerUid)
                .getDocuments()
            let attempts = try await loadAttempts(uid: ownerUid)
            var quizzes: [Quiz] = []
            for document in snapshot.documents {
                let questions = try await loadQuestions(quizId: document.documentID)
                if let quiz = QuizFirestoreMapper.quiz(
                    from: document.data(),
                    id: document.documentID,
                    questions: questions,
                    attempts: attempts[document.documentID] ?? []
                ) {
                    quizzes.append(quiz)
                }
            }
            return quizzes.sorted { $0.createdAt > $1.createdAt }
        } catch {
            throw QuizError.storageFailed
        }
    }

    func quiz(id: String) async throws -> Quiz? {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await quizReference(id).getDocument()
            guard snapshot.exists, let data = snapshot.data(),
                  QuizFirestoreMapper.ownerUid(in: data) == ownerUid else { return nil }
            let questions = try await loadQuestions(quizId: id)
            let attempts = try await loadAttempts(uid: ownerUid)
            return QuizFirestoreMapper.quiz(from: data, id: id, questions: questions, attempts: attempts[id] ?? [])
        } catch {
            throw QuizError.storageFailed
        }
    }

    func add(_ quiz: Quiz) async throws {
        let ownerUid = try ownerUidOrThrow()
        let document = QuizFirestoreMapper.quizDocument(quiz, ownerUid: ownerUid)
        let reference = quizReference(quiz.id)
        try await write { gate in
            reference.setData(document) { error in
                if let error {
                    gate.fail(error)
                } else {
                    gate.confirm()
                }
            }
        }

        let previous = knownQuestions[quiz.id] ?? [:]
        var current: [String: QuizQuestion] = [:]
        var writes: [(id: String, data: [String: Any])] = []
        for (position, question) in quiz.questions.enumerated() {
            current[question.id] = question
            if previous[question.id] != question {
                writes.append((id: question.id, data: QuizFirestoreMapper.questionDocument(question, position: position)))
            }
        }
        var removals: [String] = []
        for questionId in previous.keys where current[questionId] == nil {
            removals.append(questionId)
        }
        try await commitQuestions(quizId: quiz.id, writes: writes, removals: removals)
        knownQuestions[quiz.id] = current

        for attempt in quiz.attempts where !knownAttempts.contains(attempt.id) {
            let data = QuizFirestoreMapper.attemptDocument(attempt, quizId: quiz.id, uid: ownerUid)
            let attemptReference = db.collection(QuizFirestoreMapper.attemptsCollection).document(attempt.id)
            try await write { gate in
                attemptReference.setData(data) { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
            knownAttempts.insert(attempt.id)
        }
    }

    func delete(id: String) async throws {
        let ownerUid = try ownerUidOrThrow()
        var questionIds: [String] = []
        do {
            let snapshot = try await quizReference(id).getDocument()
            guard snapshot.exists, let data = snapshot.data(),
                  QuizFirestoreMapper.ownerUid(in: data) == ownerUid else { return }
            let questions = try await questionsReference(id).getDocuments()
            for document in questions.documents {
                questionIds.append(document.documentID)
            }
        } catch {
            throw QuizError.storageFailed
        }

        try await commitQuestions(quizId: id, writes: [], removals: questionIds)

        let reference = quizReference(id)
        try await write { gate in
            reference.delete { error in
                if let error {
                    gate.fail(error)
                } else {
                    gate.confirm()
                }
            }
        }
        knownQuestions[id] = nil
    }

    private func quizReference(_ id: String) -> DocumentReference {
        db.collection(QuizFirestoreMapper.quizzesCollection).document(id)
    }

    private func questionsReference(_ quizId: String) -> CollectionReference {
        quizReference(quizId).collection(QuizFirestoreMapper.questionsCollection)
    }

    private func loadQuestions(quizId: String) async throws -> [QuizQuestion] {
        let snapshot = try await questionsReference(quizId).getDocuments()
        var entries: [QuizQuestionEntry] = []
        for document in snapshot.documents {
            if let entry = QuizFirestoreMapper.question(from: document.data(), id: document.documentID) {
                entries.append(entry)
            }
        }
        let questions = QuizFirestoreMapper.ordered(entries)
        var known: [String: QuizQuestion] = [:]
        for question in questions {
            known[question.id] = question
        }
        knownQuestions[quizId] = known
        return questions
    }

    private func loadAttempts(uid: String) async throws -> [String: [QuizAttempt]] {
        let snapshot = try await db.collection(QuizFirestoreMapper.attemptsCollection)
            .whereField(QuizFirestoreMapper.attemptUidField, isEqualTo: uid)
            .getDocuments()
        var grouped: [String: [QuizAttempt]] = [:]
        for document in snapshot.documents {
            if let entry = QuizFirestoreMapper.attempt(from: document.data(), id: document.documentID) {
                grouped[entry.quizId, default: []].append(entry.attempt)
                knownAttempts.insert(entry.attempt.id)
            }
        }
        return grouped
    }

    private func commitQuestions(
        quizId: String,
        writes: [(id: String, data: [String: Any])],
        removals: [String]
    ) async throws {
        var start = 0
        let total = writes.count + removals.count
        while start < total {
            let end = min(start + Self.batchLimit, total)
            let batch = db.batch()
            let questions = questionsReference(quizId)
            for index in start..<end {
                if index < writes.count {
                    batch.setData(writes[index].data, forDocument: questions.document(writes[index].id))
                } else {
                    batch.deleteDocument(questions.document(removals[index - writes.count]))
                }
            }
            try await write { gate in
                batch.commit { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
            start = end
        }
    }

    private func write(_ start: (QuizWriteGate) -> Void) async throws {
        do {
            _ = try await QuizWriteGate.run(deadline: writeDeadline, start)
        } catch {
            throw QuizError.storageFailed
        }
    }

    private func ownerUidOrThrow() throws -> String {
        guard let uid = auth.currentSession()?.id else {
            throw QuizError.storageFailed
        }
        return uid
    }
}
