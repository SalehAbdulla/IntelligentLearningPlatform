import Foundation

struct CompanionTopicSample: Equatable, Sendable {
    let topic: String
    let fraction: Double
}

enum CompanionMastery {

    static let weakThreshold = 0.6
    static let topicLimit = 6
    static let masteredIntervalDays = 21

    static func merge(quizTopics: [CompanionTopicSample], cardTopics: [CompanionTopicSample]) -> [TopicScore] {
        var totals: [String: (sum: Double, count: Int, label: String)] = [:]
        func add(_ topic: String, _ value: Double) {
            let key = topic.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { return }
            let current = totals[key] ?? (0, 0, topic)
            totals[key] = (current.sum + min(max(value, 0), 1), current.count + 1, current.label)
        }
        for topic in quizTopics { add(topic.topic, topic.fraction) }
        for topic in cardTopics { add(topic.topic, topic.fraction) }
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

    static func load(quizzes: any QuizStore, decks: any DeckStore) async -> [TopicScore] {
        var quizTopics: [CompanionTopicSample] = []
        for quiz in (try? await quizzes.all()) ?? [] {
            guard let attempt = quiz.latestAttempt else { continue }
            quizTopics += quizSamples(quiz: quiz, attempt: attempt)
        }
        var cardTopics: [CompanionTopicSample] = []
        for deck in (try? await decks.all()) ?? [] {
            cardTopics += cardSamples(deck)
        }
        return merge(quizTopics: quizTopics, cardTopics: cardTopics)
    }

    static func quizSamples(quiz: Quiz, attempt: QuizAttempt) -> [CompanionTopicSample] {
        var responses: [String: QuizResponse] = [:]
        for response in attempt.responses {
            responses[response.questionId] = response
        }
        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]
        for question in quiz.questions {
            guard let response = responses[question.id] else { continue }
            let topic = question.topic.isEmpty ? quiz.title : question.topic
            total[topic, default: 0] += 1
            if response.isCorrect { correct[topic, default: 0] += 1 }
        }
        var samples: [CompanionTopicSample] = []
        for (topic, count) in total where count > 0 {
            samples.append(CompanionTopicSample(topic: topic, fraction: Double(correct[topic] ?? 0) / Double(count)))
        }
        return samples
    }

    static func cardSamples(_ deck: Deck) -> [CompanionTopicSample] {
        var samples: [CompanionTopicSample] = []
        for card in deck.cards where card.sr.reps > 0 || card.sr.lapses > 0 {
            let topic = card.tags.first(where: { !$0.isEmpty }) ?? deck.title
            let fraction = min(Double(card.sr.interval) / Double(masteredIntervalDays), 1)
            samples.append(CompanionTopicSample(topic: topic, fraction: fraction))
        }
        return samples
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
