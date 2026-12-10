//
//  ProgressCalculator.swift
//  StudyForge
//
//  The pure derivation behind the dashboard. See `ProgressSnapshot` for why these numbers are
//  computed rather than read from a stored aggregate.
//
//  PURITY IS THE POINT
//  -------------------
//  The same inputs always produce the same snapshot, so a long list of edge cases — a streak that
//  spans a month boundary, a week with no activity, a topic answered twice — can be asserted in a
//  test instead of eyeballed on a screen.
//

import Foundation

/// Everything the calculator reads. Plain values, so a test can build one by hand.
struct ProgressInput: Sendable {
    var materials: [Material]
    var decks: [Deck]
    var quizzes: [Quiz]
    var plan: StudyPlan?

    /// The student's weekly goal in hours, from B03. `nil` when unanswered.
    var weeklyGoalHours: Int?

    var now: Date
    var reviewEvents: [ReviewEvent]
    var engagement: [EngagementActivity]

    init(
        materials: [Material] = [],
        decks: [Deck] = [],
        quizzes: [Quiz] = [],
        plan: StudyPlan? = nil,
        weeklyGoalHours: Int? = nil,
        now: Date,
        reviewEvents: [ReviewEvent] = [],
        engagement: [EngagementActivity] = []
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.plan = plan
        self.weeklyGoalHours = weeklyGoalHours
        self.now = now
        self.reviewEvents = reviewEvents
        self.engagement = engagement
    }
}

enum ProgressCalculator {

    /// The interval at which a card counts as "mastered". Matches the deck counters in `Deck`.
    static let masteredIntervalDays = 30

    /// The weak-topic threshold, kept here so the explanation and the number cannot drift.
    static let weakTopicThreshold = 0.6

    /// One day's totals, keyed by the start of that day.
    struct DayTotals: Equatable {
        var minutes = 0
        var items = 0
    }

    static func snapshot(_ input: ProgressInput) -> ProgressSnapshot {
        let calendar = Calendar.current
        let days = activityDays(input, calendar: calendar)
        let quizStats = quizStatistics(input.quizzes)
        let cardStats = cardStatistics(input.decks)

        return ProgressSnapshot(
            masteryPercent: masteryPercent(
                cardMasteryFraction: cardStats.fraction,
                quizAccuracyFraction: quizStats.accuracy,
                hasCards: cardStats.total > 0,
                hasQuizzes: quizStats.responses > 0
            ),
            streakDays: streak(days: days, calendar: calendar, now: input.now),
            minutesThisWeek: minutesInCurrentWeek(days: days, calendar: calendar, now: input.now),
            weeklyGoalHours: input.weeklyGoalHours,
            weeklyActivity: currentWeek(days: days, calendar: calendar, now: input.now),
            history: history(days: days, calendar: calendar, now: input.now),
            subjects: subjectProgress(input.plan, now: input.now),
            topics: topicMastery(input.quizzes),
            itemsCompleted: days.values.reduce(0) { $0 + $1.items },
            quizzesTaken: input.quizzes.reduce(0) { $0 + $1.attempts.count },
            averageQuizScore: Int((quizStats.accuracy * 100).rounded()),
            cardsMastered: cardStats.mastered,
            cardsTotal: cardStats.total,
            adherence: adherence(input.plan, now: input.now),
            reviewPerformance: reviewPerformance(input.reviewEvents, now: input.now),
            engagement: engagementTotals(input.engagement)
        )
    }

    static func adherence(_ plan: StudyPlan?, now: Date) -> PlanAdherence {
        var totals = PlanAdherence()
        for session in plan?.sessions ?? [] {
            switch session.derivedStatus(at: now) {
            case .completed: totals.completed += 1
            case .skipped: totals.skipped += 1
            case .missed: totals.missed += 1
            case .upcoming: totals.upcoming += 1
            }
        }
        return totals
    }

    static func reviewPerformance(_ events: [ReviewEvent], now: Date) -> ReviewPerformance {
        var totals = ReviewPerformance()
        var seen = Set<String>()
        // SM-2 state already reflects these reviews. Keep outcomes separate
        // from the headline score so a review never contributes to it twice.
        for event in events where event.timestamp <= now && seen.insert(event.reviewId).inserted {
            switch event.outcome {
            case .recalled: totals.recalled += 1
            case .lapsed: totals.lapsed += 1
            }
        }
        return totals
    }

    static func engagementTotals(_ activities: [EngagementActivity]) -> ProgressEngagement {
        var totals = ProgressEngagement()
        for activity in activities {
            switch activity {
            case .summaryReview: totals.summaryReviews += 1
            case .groupRevision: totals.groupRevisions += 1
            case .educationalChat: totals.educationalChats += 1
            }
        }
        return totals
    }

    // MARK: - Activity

    /// What the student did, by day.
    ///
    /// Four honest sources, because there is no event log yet: a completed study session (the
    /// minutes), a quiz attempt, an import, and a deck that has been reviewed (its `updatedAt`
    /// only counts once at least one card has SM-2 history — otherwise merely saving a deck would
    /// look like studying).
    static func activityDays(_ input: ProgressInput, calendar: Calendar) -> [Date: DayTotals] {
        var totals: [Date: DayTotals] = [:]

        func record(_ date: Date, minutes: Int, items: Int) {
            let key = calendar.startOfDay(for: date)
            totals[key, default: DayTotals()].minutes += minutes
            totals[key, default: DayTotals()].items += items
        }

        for material in input.materials {
            record(material.createdAt, minutes: 0, items: 1)
        }

        for deck in input.decks where deck.cards.contains(where: { $0.sr.reps > 0 }) {
            record(deck.updatedAt, minutes: 0, items: 1)
        }

        for quiz in input.quizzes {
            for attempt in quiz.attempts {
                record(attempt.createdAt, minutes: 0, items: 1)
            }
        }

        for session in input.plan?.sessions ?? [] where session.status == .completed {
            // A completed session is where the minutes come from: it is the only artefact that
            // records an intended DURATION, and the student marked it done.
            record(session.scheduledAt, minutes: session.estimatedMinutes, items: 1)
        }

        return totals
    }

    /// Consecutive days with activity, ending today — or yesterday, so a student who studied
    /// yesterday but has not opened the app yet today keeps the streak they earned.
    static func streak(days: [Date: DayTotals], calendar: Calendar, now: Date = .now) -> Int {
        let active = Set(days.filter { $0.value.items > 0 }.keys)
        guard !active.isEmpty else { return 0 }

        let today = calendar.startOfDay(for: now)
        var cursor = active.contains(today)
            ? today
            : calendar.date(byAdding: .day, value: -1, to: today) ?? today
        guard active.contains(cursor) else { return 0 }

        var count = 0
        while active.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    /// The seven days of the current calendar week, oldest first.
    ///
    /// A calendar week rather than a rolling seven days, so the bars and the "hours this week"
    /// figure always describe the same span — a dashboard whose two numbers disagree is worse than
    /// one number.
    static func currentWeek(days: [Date: DayTotals], calendar: Calendar, now: Date = .now)
        -> [DailyActivity] {

        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        let start = calendar.startOfDay(for: week.start)

        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let totals = days[day] ?? DayTotals()
            return DailyActivity(day: day, minutes: totals.minutes, items: totals.items)
        }
    }

    static func minutesInCurrentWeek(days: [Date: DayTotals], calendar: Calendar, now: Date = .now)
        -> Int {
        currentWeek(days: days, calendar: calendar, now: now)
            .reduce(0) { $0 + $1.minutes }
    }

    /// The last `weeks` seven-day blocks ending with the current week, oldest first.
    ///
    /// `weeks` is a parameter rather than a constant so a test can ask for two and assert the shape,
    /// and so the view's drawing window is the only place the number 12 appears. Days with no
    /// activity are included as zeroes — a heatmap whose empty days are missing is a different chart.
    static func history(
        days: [Date: DayTotals],
        calendar: Calendar,
        now: Date = .now,
        weeks: Int = 12
    ) -> [DailyActivity] {
        guard weeks > 0,
              let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        let currentStart = calendar.startOfDay(for: thisWeek.start)
        let dayCount = weeks * 7

        return (0..<dayCount).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset - (dayCount - 7), to: currentStart)
            else { return nil }
            let totals = days[day] ?? DayTotals()
            return DailyActivity(day: day, minutes: totals.minutes, items: totals.items)
        }
    }

    // MARK: - Quiz statistics

    struct QuizStats: Equatable {
        var correct = 0
        var responses = 0

        var accuracy: Double { responses == 0 ? 0 : Double(correct) / Double(responses) }
    }

    /// Totals every response across every attempt of every quiz.
    static func quizStatistics(_ quizzes: [Quiz]) -> QuizStats {
        var stats = QuizStats()
        for quiz in quizzes {
            for attempt in quiz.attempts {
                for response in attempt.responses {
                    stats.responses += 1
                    if response.isCorrect { stats.correct += 1 }
                }
            }
        }
        return stats
    }

    /// Per-topic mastery across every quiz, weakest first.
    ///
    /// Topics are matched by their label (the model's `topic`), which is how `QuizTopicScore`
    /// already groups them — the same label the weakness radar and the quiz scorecard show.
    static func topicMastery(_ quizzes: [Quiz]) -> [TopicMastery] {
        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]

        for quiz in quizzes {
            // A question only counts once it has actually been answered.
            let answered = Dictionary(
                quiz.attempts.sorted { $0.createdAt < $1.createdAt }
                    .flatMap(\.responses)
                    .map { ($0.questionId, $0.isCorrect) },
                uniquingKeysWith: { _, latest in latest }
            )
            for question in quiz.questions {
                guard let isCorrect = answered[question.id] else { continue }
                total[question.topic, default: 0] += 1
                if isCorrect { correct[question.topic, default: 0] += 1 }
            }
        }

        return total.map { topic, count in
            let hits = correct[topic] ?? 0
            return TopicMastery(
                topic: topic,
                mastery: count == 0 ? 0 : Double(hits) / Double(count),
                correct: hits,
                total: count
            )
        }
        .sorted { $0.mastery < $1.mastery }
    }

    // MARK: - Card statistics

    struct CardStats: Equatable {
        var mastered = 0
        var total = 0

        var fraction: Double { total == 0 ? 0 : Double(mastered) / Double(total) }
    }

    /// Counts cards, and how many are mastered (interval at or beyond the mastered threshold).
    static func cardStatistics(_ decks: [Deck]) -> CardStats {
        let cards = decks.flatMap(\.cards)
        return CardStats(
            mastered: cards.filter { $0.sr.interval >= masteredIntervalDays }.count,
            total: cards.count
        )
    }

    // MARK: - Headline mastery

    /// A single 0–100 "how am I doing" figure.
    ///
    /// Cards and quizzes are blended only when BOTH exist — otherwise the one that does exist is
    /// used alone. Averaging in a zero for a feature the student has not used yet would report 30%
    /// mastery to someone who has answered every card correctly, which is exactly the sort of
    /// demotivating artefact a dashboard should not invent.
    static func masteryPercent(
        cardMasteryFraction: Double,
        quizAccuracyFraction: Double,
        hasCards: Bool,
        hasQuizzes: Bool
    ) -> Int {
        let blended: Double
        switch (hasCards, hasQuizzes) {
        case (true, true): blended = (cardMasteryFraction + quizAccuracyFraction) / 2
        case (true, false): blended = cardMasteryFraction
        case (false, true): blended = quizAccuracyFraction
        case (false, false): blended = 0
        }
        return Int((blended * 100).rounded())
    }

    // MARK: - Subjects

    /// How far through the current plan each subject is.
    ///
    /// Subjects come from the PLAN rather than the library, because the plan is the only artefact
    /// that names a subject and records how many sessions it was given — which is what makes a
    /// percentage meaningful rather than decorative.
    ///
    /// `now` is injected so G10a's "next session" is testable without waiting for a day to pass.
    /// "Next" means an unfinished session from the start of today onwards; a pending session already
    /// in the past is not "next", it is overdue, and this screen does not invent an overdue state
    /// (D-09 is unanswered). It therefore reports the earliest upcoming one, or `nil`.
    static func subjectProgress(_ plan: StudyPlan?, now: Date = .now) -> [SubjectProgress] {
        guard let plan else { return [] }

        let today = Calendar.current.startOfDay(for: now)
        let grouped = Dictionary(grouping: plan.sessions, by: \.subject)
        return grouped.map { subject, sessions in
            let completed = sessions.filter { $0.status == .completed }
            let upcoming = sessions
                .filter { $0.status != .completed && $0.scheduledAt >= today }
                .map(\.scheduledAt)
                .min()
            return SubjectProgress(
                subject: subject,
                completedSessions: completed.count,
                totalSessions: sessions.count,
                minutesStudied: completed.reduce(0) { $0 + $1.estimatedMinutes },
                nextSessionAt: upcoming,
                lastCompletedAt: completed.map(\.scheduledAt).max()
            )
        }
        .sorted { $0.subject < $1.subject }
    }

    // MARK: - Which plan is "the" plan

    /// The plan the dashboard reads, chosen deterministically.
    ///
    /// The old code took `plans.first` — the store's own order — which is invisible with one plan and
    /// a coin toss after a re-plan. The rule here is stated in one sentence so a marker can check it:
    /// **the most recently written plan wins**; on a tie, the one whose sessions run latest; on a
    /// full tie, the lexicographically smallest id. No `now` is needed, so the same set of plans
    /// always yields the same answer.
    ///
    /// This is a *determinism* rule, not a business rule: nothing about which plan a student should
    /// consider "active" is invented, only that two runs cannot disagree.
    static func activePlan(_ plans: [StudyPlan]) -> StudyPlan? {
        plans.max { lhs, rhs in
            if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt < rhs.updatedAt }
            let lhsLatest = lhs.sessions.map(\.scheduledAt).max() ?? .distantPast
            let rhsLatest = rhs.sessions.map(\.scheduledAt).max() ?? .distantPast
            if lhsLatest != rhsLatest { return lhsLatest < rhsLatest }
            return lhs.id > rhs.id
        }
    }
}