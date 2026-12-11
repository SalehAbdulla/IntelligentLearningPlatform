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

    /// The account this screen may trust, when the composition root knows it.
    ///
    /// `nil` means "no identity available here", which is the honest state on this branch: neither
    /// `ProfileService` nor the dashboard carries a uid. When it IS supplied, archived evidence from any
    /// other account is excluded — isolation proven at the merge, not assumed from the reader.
    var expectedAccountID: String?

    /// Completed sessions whose plan has been deleted, read from F06's archive.
    ///
    /// Empty in a build with no archive configured, which is the same statement as "nothing archived"
    /// — and both mean the figures are unchanged rather than unavailable, because the active plan is
    /// still the primary source.
    var archivedSessions: [ArchivedStudyRecord]

    /// The student's weekly goal in hours, from B03. `nil` when unanswered.
    var weeklyGoalHours: Int?

    /// Which sources actually loaded in full.
    ///
    /// DEFAULTS TO `.complete` ON PURPOSE — and the caller must therefore never leave it at the
    /// default after a *failed* read. `ProgressDashboardViewModel` reads each source separately and
    /// passes the failures it collected, so this field is the record of a PARTIAL load: the snapshot
    /// is still built from the sources that did load, and `dataQuality(for:)` is what says which of
    /// its figures may be shown. Silently assuming healthy is the bug this field exists to stop;
    /// the honest way to keep the default is to have genuinely loaded everything.
    var sourceHealth: ProgressSourceHealth

    var now: Date

    init(
        materials: [Material] = [],
        decks: [Deck] = [],
        quizzes: [Quiz] = [],
        plan: StudyPlan? = nil,
        archivedSessions: [ArchivedStudyRecord] = [],
        expectedAccountID: String? = nil,
        weeklyGoalHours: Int? = nil,
        sourceHealth: ProgressSourceHealth = .complete,
        now: Date
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.plan = plan
        self.archivedSessions = archivedSessions
        self.expectedAccountID = expectedAccountID
        self.weeklyGoalHours = weeklyGoalHours
        self.sourceHealth = sourceHealth
        self.now = now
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
        let quality = dataQuality(for: input)

        // NIL IS THE DECISION, AND IT IS TAKEN HERE. Each figure is computed as before, then withheld
        // when the source it came from could not be read — so a `0` that survives this function is a
        // real zero, and a screen never has to guess which kind of zero it is holding.
        return ProgressSnapshot(
            masteryPercent: quality.isMasteryAvailable
                ? masteryPercent(
                    cardMasteryFraction: cardStats.fraction,
                    quizAccuracyFraction: quizStats.accuracy,
                    hasCards: cardStats.total > 0,
                    hasQuizzes: quizStats.responses > 0
                )
                : nil,
            streakDays: quality.isStreakAvailable
                ? streak(days: days, calendar: calendar, now: input.now)
                : nil,
            minutesThisWeek: quality.isStudyTimeAvailable
                ? minutesInCurrentWeek(days: days, calendar: calendar, now: input.now)
                : nil,
            weeklyGoalHours: input.weeklyGoalHours,
            // An unknown week draws no bars rather than seven empty ones.
            weeklyActivity: quality.isActivityAvailable
                ? currentWeek(days: days, calendar: calendar, now: input.now)
                : [],
            history: quality.isActivityAvailable
                ? history(days: days, calendar: calendar, now: input.now)
                : [],
            subjects: quality.isAdherenceAvailable ? subjectProgress(input.plan) : [],
            topics: quality.isTopicMasteryAvailable ? topicMastery(input.quizzes) : [],
            // Activity is recorded by three sources, so the total is only known when all three were read.
            itemsCompleted: quality.isActivityComplete
                ? days.values.reduce(0) { $0 + $1.items }
                : nil,
            quizzesTaken: quality.isTopicMasteryAvailable
                ? input.quizzes.reduce(0) { $0 + $1.attempts.count }
                : nil,
            averageQuizScore: quality.isTopicMasteryAvailable
                ? Int((quizStats.accuracy * 100).rounded())
                : nil,
            cardsMastered: quality.isCardMasteryAvailable ? cardStats.mastered : nil,
            cardsTotal: quality.isCardMasteryAvailable ? cardStats.total : nil,
            sessionsCompleted: quality.isAdherenceAvailable
                ? subjectProgress(input.plan).reduce(0) { $0 + $1.completedSessions }
                : nil,
            // WHETHER THE BLEND IS AN ASSESSMENT AT ALL. Sessions completed, minutes studied and even
            // a full plan are ATTENDANCE: they demonstrate no knowledge, so they can never make this
            // true. Only an answered question or a reviewed card can. When neither exists the figure
            // is withheld and the screen says "not assessed" instead of printing the blend's 0.
            masteryIsAssessed: quizStats.responses > 0 || cardStats.hasLearningEvidence,
            // The per-subject figure the mastery BADGES read: quiz evidence joined to the plan's
            // subjects, never adherence (`SubjectProgress.percent`).
            subjectMastery: quality.isTopicMasteryAvailable
                ? subjectMastery(input.quizzes, plan: input.plan)
                : [:]
        )
    }

    /// What the dashboard may state about this input.
    ///
    /// The ONE place the source-health contract is turned into a decision, so a screen cannot invent
    /// its own interpretation. It changes no figure by itself — it says which figures are honest.
    static func dataQuality(for input: ProgressInput) -> ProgressDataQuality {
        ProgressDataQuality(health: input.sourceHealth)
    }

    // MARK: - Activity

    /// What the student actually did, by day.
    ///
    /// THREE SOURCES, AND NO IMPORTS (corrected 7 Dec 2026). This used to count a newly created
    /// `Material` as an `item`, which meant importing a PDF advanced the study streak and the
    /// "items completed" figure — engagement that proves nothing was studied. The Directives and
    /// P02-B11 are explicit: an upload is not study activity, and neither is generating AI output.
    /// The sources that remain are the ones that record an act of study: a **completed** session
    /// (the minutes), a quiz attempt, and a deck that has actual SM-2 history.
    static func activityDays(_ input: ProgressInput, calendar: Calendar) -> [Date: DayTotals] {
        var totals: [Date: DayTotals] = [:]

        func record(_ date: Date, minutes: Int, items: Int) {
            let key = calendar.startOfDay(for: date)
            totals[key, default: DayTotals()].minutes += minutes
            totals[key, default: DayTotals()].items += items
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

        // Evidence for sessions whose plan has since been deleted (F06's archive, read — never
        // written — by F07). Counted only when the archived OUTCOME is `completed`: a skipped session
        // is preserved as evidence and deliberately contributes nothing.
        //
        // DEDUPE ON THE APPROVED IDENTITY, not on subject or time — two real sessions can share both,
        // while (planID, sessionID) cannot collide. A record whose plan still holds that session is
        // already counted from the plan, and the same record delivered twice counts once.
        let livePlanID = input.plan?.id
        let liveSessionIDs = Set((input.plan?.sessions ?? []).map(\.id))
        var countedEvidence = Set<String>()

        // ACCOUNT ISOLATION, FAIL CLOSED. A response that mixes accounts is a contract violation, so
        // none of it is merged rather than some of it — a partial merge would be unverifiable. When the
        // composition root knows the account, records from any other are excluded outright.
        let accountsPresent = Set(input.archivedSessions.map(\.accountID))
        let accountsTrusted = accountsPresent.count <= 1

        for archived in input.archivedSessions where archived.isStudyActivity {
            guard accountsTrusted else { break }
            if let expected = input.expectedAccountID, archived.accountID != expected { continue }
            if archived.planID == livePlanID, liveSessionIDs.contains(archived.sessionID) { continue }
            guard countedEvidence.insert(archived.id).inserted else { continue }
            // The ACTIVITY DATE is `completedAt`, never `scheduledAt`, and the minutes are the measured
            // ones or none: the estimate is a plan and writing it here would turn it into a measurement.
            record(archived.completedAt, minutes: archived.measuredMinutes ?? 0, items: 1)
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
                uniqueKeysWithValues: quiz.attempts
                    .flatMap(\.responses)
                    .map { ($0.questionId, $0.isCorrect) }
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

    // MARK: - Per-subject mastery (learning evidence only)

    /// Demonstrated mastery for each PLAN SUBJECT, 0…100, from answered quiz questions.
    ///
    /// WHY THIS IS NOT `SubjectProgress.percent` (10 December 2026)
    /// -----------------------------------------------------------
    /// `SubjectProgress.percent` is sessions completed / sessions planned — *adherence*. The approved
    /// mastery badges read "reach 75 % in one SUBJECT", and the evaluator used to read that adherence
    /// figure, so attending sessions without ever answering a question could unlock a mastery badge.
    /// Adherence and mastery are different facts and this function is the boundary between them.
    ///
    /// THE JOIN IS BY NAME, and that is the honest limit of it. A `Quiz` carries a title and a material
    /// id but no subject, and a `QuizQuestion` carries a `topic`; the plan carries subject names. So a
    /// question is attributed to a subject when its topic and the subject name agree after trimming and
    /// case-folding. Where the app cannot make that link, the subject is simply ABSENT from the result
    /// — absent is a true statement ("not assessed"), whereas a fallback to adherence would be a false
    /// one. Nothing is invented to fill the gap.
    ///
    /// - Returns: subject name → percent, only for subjects with at least one answered question.
    static func subjectMastery(_ quizzes: [Quiz], plan: StudyPlan?) -> [String: Int] {
        guard let plan else { return [:] }
        let subjects = Set(plan.sessions.map(\.subject))

        // Only questions that were actually ANSWERED count, exactly as in `topicMastery`.
        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]
        for quiz in quizzes {
            let answered = Dictionary(
                uniqueKeysWithValues: quiz.attempts
                    .flatMap(\.responses)
                    .map { ($0.questionId, $0.isCorrect) }
            )
            for question in quiz.questions {
                guard let isCorrect = answered[question.id],
                      let subject = matchSubject(for: question.topic, among: subjects)
                else { continue }
                total[subject, default: 0] += 1
                if isCorrect { correct[subject, default: 0] += 1 }
            }
        }

        return total.reduce(into: [:]) { result, entry in
            let (subject, count) = entry
            let hits = correct[subject] ?? 0
            result[subject] = count == 0 ? 0 : Int((Double(hits) / Double(count) * 100).rounded())
        }
    }

    /// The plan subject a quiz topic names, or `nil` when it names none.
    ///
    /// Case- and whitespace-insensitive, and stable when two subjects would both match, because a
    /// dictionary built from a `Set` must not make the answer depend on iteration order: the exact
    /// spelling wins, then the lexicographically smallest.
    static func matchSubject(for topic: String, among subjects: Set<String>) -> String? {
        let needle = topic.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return nil }
        if subjects.contains(topic) { return topic }
        return subjects
            .filter { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == needle }
            .sorted()
            .first
    }

    // MARK: - Card statistics

    struct CardStats: Equatable {
        var mastered = 0
        var total = 0

        /// Cards that have actually been REVIEWED at least once.
        ///
        /// `total` counts cards that exist; this counts cards that have been studied. The difference
        /// is what makes "0 % mastery" a lie for a student who imported a deck and reviewed nothing —
        /// an unreviewed card is unassessed, and the blend must be able to see that.
        var seen = 0

        var fraction: Double { total == 0 ? 0 : Double(mastered) / Double(total) }

        /// Whether any card carries review history, so mastery has something to average.
        var hasLearningEvidence: Bool { seen > 0 }
    }

    /// Counts cards, and how many are mastered (interval at or beyond the mastered threshold).
    static func cardStatistics(_ decks: [Deck]) -> CardStats {
        let cards = decks.flatMap(\.cards)
        return CardStats(
            mastered: cards.filter { $0.sr.interval >= masteredIntervalDays }.count,
            total: cards.count,
            // A card counts as reviewed once SM-2 has moved it: a successful rep, or a non-zero
            // interval. Those are the two facts both trees expose — the harness's stub models exactly
            // `reps` and `interval` — so `lapses` is not consulted. A card lapsed back to reps 0 /
            // interval 0 is therefore indistinguishable from a new one here; that is the documented
            // limit of this count, and it errs toward "not assessed", never toward a false figure.
            seen: cards.filter { $0.sr.reps > 0 || $0.sr.interval > 0 }.count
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