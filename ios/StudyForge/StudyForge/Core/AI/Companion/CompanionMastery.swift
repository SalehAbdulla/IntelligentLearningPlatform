import Foundation

enum CompanionMastery {

    static let weakThreshold = 0.6
    static let topicLimit = 6

    static func merge(quizTopics: [QuizTopicResult], cardTopics: [FlashcardTopicMastery]) -> [TopicScore] {
        var totals: [String: (sum: Double, count: Int, label: String)] = [:]
        func add(_ topic: String, _ value: Double) {
            let key = topic.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { return }
            let current = totals[key] ?? (0, 0, topic)
            totals[key] = (current.sum + min(max(value, 0), 1), current.count + 1, current.label)
        }
        for topic in quizTopics { add(topic.topic, topic.fraction) }
        for topic in cardTopics { add(topic.topic, topic.score) }
        var scores: [TopicScore] = []
        for entry in totals.values {
            let mastery: Double = entry.sum / Double(max(entry.count, 1))
            scores.append(TopicScore(topic: entry.label, mastery: mastery))
        }
        scores.sort(by: weakerFirst)
        return scores
    }

    private static func weakerFirst(_ lhs: TopicScore, _ rhs: TopicScore) -> Bool {
        if lhs.mastery != rhs.mastery { return lhs.mastery < rhs.mastery }
        return lhs.topic < rhs.topic
    }

    static func weakTopics(_ scores: [TopicScore]) -> [TopicScore] {
        Array(scores.filter { $0.mastery < weakThreshold }.prefix(topicLimit))
    }

    static func load(
        quizzes: any QuizStore,
        quizLog: any QuizAttemptLog,
        reviewLog: any FlashcardReviewLog
    ) async -> [TopicScore] {
        var quizTopics: [QuizTopicResult] = []
        for quiz in (try? await quizzes.all()) ?? [] {
            guard let attempt = quiz.latestAttempt else { continue }
            let record = try? await quizLog.record(id: attempt.id)
            quizTopics += QuizResult(quiz: quiz, attempt: attempt, record: record).topics
        }
        let entries = (try? await reviewLog.entries()) ?? []
        return merge(quizTopics: quizTopics, cardTopics: FlashcardReviewStats.topicMastery(entries))
    }
}

struct CompanionPathStep: Identifiable, Equatable, Sendable {
    let step: StudyStep
    let number: Int

    var id: String { step.id }
}

enum CompanionPathPlanner {

    static let fallbackTopicCount = 1

    static func path(
        weakTopics: [TopicScore],
        allTopics: [TopicScore],
        minutesAvailable: Int = 45
    ) async -> [CompanionPathStep] {
        let topics = weakTopics.isEmpty ? Array(allTopics.prefix(fallbackTopicCount)) : weakTopics
        guard !topics.isEmpty else { return [] }
        let steps = (try? await LocalCoachPlanner(minutesAvailable: minutesAvailable).studyPath(for: "", weakTopics: topics)) ?? []
        return steps.enumerated().map { CompanionPathStep(step: $0.element, number: $0.offset + 1) }
    }

    static func sessions(for steps: [CompanionPathStep], startingAt start: Date) -> [StudySession] {
        var cursor = start
        return steps.map { item in
            let session = StudySession(
                subject: CompanionCopy.stepTitle(item.step),
                estimatedMinutes: item.step.minutes,
                scheduledAt: cursor
            )
            cursor = cursor.addingTimeInterval(TimeInterval(item.step.minutes * 60))
            return session
        }
    }
}
