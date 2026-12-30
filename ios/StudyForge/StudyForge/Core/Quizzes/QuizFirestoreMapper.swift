import Foundation

struct QuizQuestionEntry: Equatable {
    let position: Int
    let question: QuizQuestion
}

struct QuizAttemptEntry: Equatable {
    let quizId: String
    let attempt: QuizAttempt
}

enum QuizFirestoreMapper {

    static let quizzesCollection = "quizzes"
    static let questionsCollection = "questions"
    static let attemptsCollection = "quizAttempts"
    static let ownerUidField = "ownerUid"
    static let attemptUidField = "uid"

    static func quizDocument(_ quiz: Quiz, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [:]
        document[ownerUidField] = ownerUid
        document["title"] = quiz.title
        if let materialId = quiz.materialId {
            document["materialId"] = materialId
        }
        document["questionType"] = quiz.questionType.rawValue
        if let timerMinutes = quiz.timerMinutes {
            document["timerMinutes"] = timerMinutes
        }
        document["questionCount"] = quiz.questions.count
        document["createdAt"] = quiz.createdAt.timeIntervalSince1970
        document["joinCode"] = quiz.joinCode
        document["ratings"] = quiz.ratings.map { rating -> [String: Any] in
            [
                "reviewerUid": rating.reviewerUid,
                "rating": rating.rating,
                "createdAt": rating.createdAt.timeIntervalSince1970
            ]
        }
        return document
    }

    static func questionDocument(_ question: QuizQuestion, position: Int) -> [String: Any] {
        var document: [String: Any] = [:]
        document["position"] = position
        document["stem"] = question.stem
        document["options"] = question.options
        document["correctOptionIndex"] = question.correctOptionIndex
        document["explanation"] = question.explanation
        document["topic"] = question.topic
        document["provenance"] = provenanceDocument(question.provenance)
        return document
    }

    static func attemptDocument(_ attempt: QuizAttempt, quizId: String, uid: String) -> [String: Any] {
        var document: [String: Any] = [:]
        document[attemptUidField] = uid
        document["quizId"] = quizId
        var responses: [[String: Any]] = []
        for response in attempt.responses {
            var item: [String: Any] = [:]
            item["questionId"] = response.questionId
            if let selected = response.selectedOptionIndex {
                item["selectedOptionIndex"] = selected
            }
            item["isCorrect"] = response.isCorrect
            responses.append(item)
        }
        document["responses"] = responses
        document["correctCount"] = attempt.correctCount
        document["totalCount"] = attempt.totalCount
        if let duration = attempt.durationSeconds {
            document["durationSeconds"] = duration
        }
        document["createdAt"] = attempt.createdAt.timeIntervalSince1970
        return document
    }

    static func quiz(from data: [String: Any], id: String, questions: [QuizQuestion], attempts: [QuizAttempt]) -> Quiz? {
        guard
            let title = data["title"] as? String,
            let typeRaw = data["questionType"] as? String,
            let questionType = QuizQuestionType(rawValue: typeRaw),
            let createdAt = seconds(data["createdAt"])
        else { return nil }
        return Quiz(
            id: id,
            title: title,
            materialId: data["materialId"] as? String,
            questionType: questionType,
            questions: questions,
            timerMinutes: integer(data["timerMinutes"]),
            attempts: attempts.sorted { $0.createdAt > $1.createdAt },
            createdAt: Date(timeIntervalSince1970: createdAt),
            ownerUid: ownerUid(in: data),
            ratings: ratings(from: data["ratings"]),
            joinCode: data["joinCode"] as? String
        )
    }

    private static func ratings(from value: Any?) -> [QuizRating] {
        (value as? [[String: Any]] ?? []).compactMap { item in
            guard let reviewerUid = item["reviewerUid"] as? String,
                  let rating = integer(item["rating"]),
                  let createdAt = seconds(item["createdAt"])
            else { return nil }
            return QuizRating(
                reviewerUid: reviewerUid,
                rating: rating,
                createdAt: Date(timeIntervalSince1970: createdAt)
            )
        }
    }

    static func question(from data: [String: Any], id: String) -> QuizQuestionEntry? {
        guard
            let stem = data["stem"] as? String,
            let options = data["options"] as? [String],
            let correct = integer(data["correctOptionIndex"]),
            options.indices.contains(correct),
            let explanation = data["explanation"] as? String,
            let topic = data["topic"] as? String,
            let provenance = provenance(from: data["provenance"])
        else { return nil }
        let question = QuizQuestion(
            id: id,
            stem: stem,
            options: options,
            correctOptionIndex: correct,
            explanation: explanation,
            topic: topic,
            provenance: provenance
        )
        return QuizQuestionEntry(position: integer(data["position"]) ?? 0, question: question)
    }

    static func attempt(from data: [String: Any], id: String) -> QuizAttemptEntry? {
        guard
            let quizId = data["quizId"] as? String,
            let createdAt = seconds(data["createdAt"]),
            let items = data["responses"] as? [[String: Any]]
        else { return nil }
        var responses: [QuizResponse] = []
        for item in items {
            guard let questionId = item["questionId"] as? String,
                  let isCorrect = item["isCorrect"] as? Bool else { return nil }
            responses.append(QuizResponse(
                questionId: questionId,
                selectedOptionIndex: integer(item["selectedOptionIndex"]),
                isCorrect: isCorrect
            ))
        }
        let attempt = QuizAttempt(
            id: id,
            responses: responses,
            createdAt: Date(timeIntervalSince1970: createdAt),
            durationSeconds: integer(data["durationSeconds"])
        )
        return QuizAttemptEntry(quizId: quizId, attempt: attempt)
    }

    static func ownerUid(in data: [String: Any]) -> String? {
        data[ownerUidField] as? String
    }

    static func ordered(_ entries: [QuizQuestionEntry]) -> [QuizQuestion] {
        entries.sorted { $0.position < $1.position }.map(\.question)
    }

    private static func provenanceDocument(_ provenance: AIProvenance) -> [String: Any] {
        var document: [String: Any] = [:]
        document["materialId"] = provenance.materialId
        document["pageNumbers"] = provenance.pageNumbers
        document["confidence"] = provenance.confidence.rawValue
        return document
    }

    private static func provenance(from value: Any?) -> AIProvenance? {
        guard
            let document = value as? [String: Any],
            let materialId = document["materialId"] as? String,
            let confidenceRaw = document["confidence"] as? String,
            let confidence = AIConfidence(rawValue: confidenceRaw)
        else { return nil }
        var pages: [Int] = []
        for value in document["pageNumbers"] as? [Any] ?? [] {
            if let page = integer(value) {
                pages.append(page)
            }
        }
        return AIProvenance(materialId: materialId, pageNumbers: pages, confidence: confidence)
    }

    private static func seconds(_ value: Any?) -> Double? {
        if let number = value as? Double {
            return number
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }

    private static func integer(_ value: Any?) -> Int? {
        if let number = value as? Int {
            return number
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }
}
