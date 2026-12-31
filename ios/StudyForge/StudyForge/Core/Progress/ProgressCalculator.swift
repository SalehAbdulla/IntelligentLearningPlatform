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

    /// The plans `plan` replaced, NEWEST FIRST — the history a re-plan must not erase.
    ///
    /// Reading only the newest plan hid real work: a session finished under an older plan is a fact
    /// about the student, and re-planning does not undo it. Defaulted to empty, so every caller and
    /// every test written before this keeps the single-plan reading it had.
    var pastPlans: [StudyPlan]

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
        pastPlans: [StudyPlan] = [],
        weeklyGoalHours: Int? = nil,
        sourceHealth: ProgressSourceHealth = .complete,
        now: Date
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.plan = plan
        self.pastPlans = pastPlans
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
        let cardStats = cardStatistics(input.decks, now: input.now)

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
            subjects: subjectProgress(input),
            topics: topicMastery(input.quizzes),
            itemsCompleted: days.values.reduce(0) { $0 + $1.items },
            quizzesTaken: input.quizzes.reduce(0) { $0 + $1.attempts.count },
            averageQuizScore: Int((quizStats.accuracy * 100).rounded()),
            cardsMastered: cardStats.mastered,
            cardsTotal: cardStats.total,
            cardsDue: cardStats.due,
            quizBestScore: quizStats.best,
            recentQuizScores: quizStats.recent,
            cardsOverdue: cardStats.overdue,
            cardsDueToday: cardStats.dueToday,
            cardsDueNext7Days: cardStats.dueNext7Days,
            cardsRecalled: cardStats.recalled,
            cardLapses: cardStats.lapses,
            planCompletion: planCompletion(input.plan, now: input.now)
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

        let recorded = recordedSessions(input)
        for session in recorded where session.status == .completed {
            // Counted on the day it was finished, at the minutes actually studied.
            record(session.completedAt ?? session.scheduledAt, minutes: session.creditedMinutes, items: 1)
        }

        return totals
    }

    /// Every session the student has actually LIVED WITH, across the plans they have had.
    ///
    /// WHY THIS EXISTS
    /// ---------------
    /// `ProgressInput.plan` is only the newest plan. Reading it alone hid the history behind every
    /// re-plan: a session finished last month vanished the moment a new plan was generated, so the
    /// minutes, the streak and the subject's done count all fell. The older plans are still stored,
    /// so the reading is what had to change.
    ///
    /// WHAT A PAST PLAN STILL CONTRIBUTES
    /// ----------------------------------
    /// - a COMPLETED or SKIPPED session is a fact the student recorded, so it always counts;
    /// - a PENDING session counts NOWHERE: it is not carried over at all, and it is not reported as
    ///   missed either.
    ///
    /// WHY AN UNFINISHED SESSION FROM A PAST PLAN IS LEFT OUT
    /// -----------------------------------------------------
    /// The subject rows are the student's ACTIVITY RECORD across the plans they have had, and a
    /// record holds work that HAPPENED: sessions they marked done, or explicitly skipped. A session
    /// still `.pending` under a plan they have since replaced never happened — the newer plan took
    /// its slot over — so calling it "missed" charged the student for a decision the app made on
    /// their behalf, and put a number on the board that no recorded artefact supports.
    ///
    /// The rule is about the PAST plans only. A pending session on the CURRENT plan is still bucketed
    /// by the clock (`sessionBucket`): missed once its window has gone and nobody started it,
    /// upcoming before that. That is the plan the student is following, and the ring and the subject
    /// rows beside it have to keep agreeing about it.
    ///
    /// The past plans are still ordered by `createdAt` here rather than trusting the caller's order:
    /// with no cut-off left to measure, the order is what decides which copy of a reused id survives
    /// (below), and `StudyPlanStore.all()` sorts by `updatedAt`.
    ///
    /// THE CURRENT PLAN IS TAKEN AS IT STANDS — every session, in order. Its list is the plan the
    /// student is following, and a plan can legitimately repeat an id (a seeded or hand-built plan
    /// does exactly that, and dropping the repeats would change the very counts its owner sees).
    /// De-duplication applies only to the PAST plans, where the point is that a session carried into
    /// a newer plan is not counted a second time — including one whose id the current plan already
    /// holds. The past plans are read NEWEST FIRST, so a reused id resolves to the newest plan's
    /// copy of it: the latest thing the student recorded is the one that counts.
    static func recordedSessions(_ input: ProgressInput) -> [StudySession] {
        var recorded = input.plan?.sessions ?? []
        var seen = Set(recorded.map(\.id))

        func add(_ session: StudySession) {
            guard seen.insert(session.id).inserted else { return }
            recorded.append(session)
        }

        for past in input.pastPlans.sorted(by: { $0.createdAt > $1.createdAt }) {
            for session in past.sessions {
                switch session.status {
                case .completed, .skipped:
                    add(session)
                case .pending:
                    // Left out on purpose: a superseded session is neither work nor a miss. See
                    // "WHY AN UNFINISHED SESSION FROM A PAST PLAN IS LEFT OUT" above.
                    continue
                }
            }
        }

        return recorded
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

    /// How far back `history` reaches: 90 days, the longest range the export report offers.
    ///
    /// NINETY, not a shorter "twelve weeks": the report's third option is labelled "90 days", and a
    /// window of 84 would silently clamp that option to 84 days while the screen kept saying 90.
    /// The whole point of holding this window is that a range can be honest about what it covers.
    static let historyDays = 90

    /// Every day of the last `historyDays`, oldest first, zero-activity days included.
    ///
    /// CONTIGUOUS, not only the days something happened. The export report counts "active days in
    /// the period" and clamps its period to the days held here, so a gap would make both figures
    /// describe a window that never existed.
    static func history(days: [Date: DayTotals], calendar: Calendar, now: Date = .now)
        -> [DailyActivity] {

        let today = calendar.startOfDay(for: now)
        guard let first = calendar.date(byAdding: .day, value: -(historyDays - 1), to: today)
        else { return [] }

        return (0..<historyDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: first) else { return nil }
            let totals = days[day] ?? DayTotals()
            return DailyActivity(day: day, minutes: totals.minutes, items: totals.items)
        }
    }

    // MARK: - Quiz statistics

    struct QuizStats: Equatable {
        var correct = 0
        var responses = 0

        var accuracy: Double { responses == 0 ? 0 : Double(correct) / Double(responses) }

        /// The best single-attempt score across every quiz, or `nil` with no attempts.
        var best: Int? = nil

        /// The three most recent attempt scores, MOST RECENT FIRST.
        var recent: [Int] = []
    }

    /// Totals every response across every attempt of every quiz, and picks out the headline
    /// scores the Study tools card shows beside the pooled accuracy.
    ///
    /// Best and "last 3" are per ATTEMPT (`QuizAttempt.scorePercent`), not pooled per response like
    /// `accuracy` — a best score is a statement about one sitting, and averaging responses across
    /// sittings could produce a "best" the student never actually scored on any single run.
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

        // Newest first, then the first three. Sorted by `createdAt` because that is the only
        // ordering `QuizAttempt` stores; the cap lives here so the "Last 3" label cannot drift
        // from the list it names.
        let attempts = quizzes.flatMap(\.attempts)
        stats.best = attempts.map(\.scorePercent).max()
        stats.recent = attempts
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(3)
            .map(\.scorePercent)

        return stats
    }

    /// Per-topic mastery across every quiz, weakest first.
    ///
    /// Topics are matched by their label (the model's `topic`), which is how `QuizTopicScore`
    /// already groups them — the same label the weakness radar and the quiz scorecard show.
    ///
    /// A RETAKEN QUESTION COUNTS ONCE, BY ITS LATEST ANSWER. A quiz can be sat more than once, so
    /// the same `questionId` appears in more than one attempt; the most recent attempt's answer is
    /// the one that counts. That is both the honest reading (the student's current understanding,
    /// not an average of their first guess) and the safe one: building the map with
    /// `uniqueKeysWithValues:` trapped on the second answer for a question
    /// ("Fatal error: Duplicate values for key: …"), so a retake crashed the Progress tab instead
    /// of updating it.
    static func topicMastery(_ quizzes: [Quiz]) -> [TopicMastery] {
        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]

        for quiz in quizzes {
            // A question only counts once it has actually been answered. Attempts are taken
            // oldest-first so that `latest` — the value kept for a repeated key — is the newest
            // answer; the closure ignores the earlier one rather than trapping on it.
            let answered = Dictionary(
                quiz.attempts
                    .sorted { $0.createdAt < $1.createdAt }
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
        /// Cards at or past their due date. Same rule as `Deck.dueCount` and Home's badge.
        var due = 0
        /// Cards whose due date has already passed — anything before the start of today.
        var overdue = 0
        /// Cards falling due later today.
        var dueToday = 0
        /// Cards falling due after today and within the next seven days.
        var dueNext7Days = 0
        /// Cards reviewed at least once — the recall history the Active recall row reports.
        var recalled = 0
        /// Total lapses, pooled across every card in every deck.
        var lapses = 0

        var fraction: Double { total == 0 ? 0 : Double(mastered) / Double(total) }
    }

    /// Counts cards, how many are mastered (interval at or beyond the mastered threshold), and how
    /// many are due — split into overdue, later today, and the next seven days.
    ///
    /// `now` is injected rather than read from the clock so a due count can be asserted exactly:
    /// a card due at 23:59 today is due, and one due at 00:01 tomorrow is not.
    ///
    /// The three day-boundary counts are DISJOINT and `overdue + dueToday == due`, which is what
    /// lets the row read as a schedule ("2 overdue, 1 today, 5 in the next 7 days") instead of as
    /// three overlapping descriptions of the same total. "The next 7 days" starts TOMORROW: a card
    /// due in an hour is today's, not next week's.
    static func cardStatistics(_ decks: [Deck], now: Date, calendar: Calendar = .current) -> CardStats {
        let cards = decks.flatMap(\.cards)

        let startOfToday = calendar.startOfDay(for: now)
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? startOfToday
        let startOfDayAfterTheSeventh =
            calendar.date(byAdding: .day, value: 8, to: startOfToday) ?? startOfTomorrow

        return CardStats(
            mastered: cards.filter { $0.sr.interval >= masteredIntervalDays }.count,
            total: cards.count,
            due: cards.filter { $0.sr.isDue(now: now) }.count,
            overdue: cards.filter { $0.sr.isDue(now: now) && $0.sr.dueAt < startOfToday }.count,
            dueToday: cards.filter {
                $0.sr.isDue(now: now) && $0.sr.dueAt >= startOfToday && $0.sr.dueAt < startOfTomorrow
            }.count,
            dueNext7Days: cards.filter {
                $0.sr.dueAt >= startOfTomorrow && $0.sr.dueAt < startOfDayAfterTheSeventh
            }.count,
            recalled: cards.filter { $0.sr.reps > 0 }.count,
            lapses: cards.reduce(0) { $0 + $1.sr.lapses }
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

    // MARK: - Session status buckets

    /// Which of the plan card's four buckets one session belongs to.
    ///
    /// ONE function, because the plan ring and every per-subject row have to agree. If the ring
    /// called a session missed and the subject row beside it called the same session skipped, the
    /// card would contradict itself two lines apart.
    ///
    /// `.pending` is split by the CLOCK, not by a stored status: missed and upcoming are facts
    /// about time, and a stored value would go stale the moment the app sat closed over a
    /// session's start time. A session scheduled for exactly `now` is UPCOMING — the boundary
    /// favours the student, who still has the whole moment to start it.
    enum SessionBucket: Equatable {
        case done
        case skipped
        case missed
        case upcoming
    }

    static func sessionBucket(_ session: StudySession, now: Date) -> SessionBucket {
        switch session.status {
        case .completed: return .done
        case .skipped: return .skipped
        case .pending:
            // MISSED means nobody started it AND its planned window has GONE.
            //
            // Both halves matter, and this branch has no stored end to read, so the planned end is
            // computed here: `scheduledAt` plus the estimate. Without the `startedAt` check a session
            // the student had already begun — the sheet's "Start now", the ring counting down — was
            // reported as missed one minute after its slot began, which is the one reading of a
            // running session that is simply false. Without the end check a session was missed the
            // moment its start passed, and the student lost the whole window the plan gave them.
            //
            // A session scheduled for exactly `now` is UPCOMING, and so is one whose end is exactly
            // `now`: the boundary favours the student.
            let end = session.scheduledAt.addingTimeInterval(TimeInterval(session.estimatedMinutes) * 60)
            return session.startedAt == nil && end < now ? .missed : .upcoming
        }
    }

    // MARK: - Subjects

    /// How far through the plan's history each subject is.
    ///
    /// Subjects come from the PLANS rather than the library, because a plan is the only artefact
    /// that names a subject and records how many sessions it was given — which is what makes a
    /// percentage meaningful rather than decorative.
    ///
    /// THE SESSIONS ARE THE RECORDED ONES, not the current plan's alone: a subject the student has
    /// since dropped keeps its done and skipped sessions, so re-planning cannot make a finished
    /// module look like it never happened. An UNFINISHED session of a replaced plan is not part of
    /// the record at all, so it is not reported as missed either — that charge belongs to the plan
    /// the student is following, whose own pending sessions are still bucketed by the clock.
    /// `recordedSessions` decides what counts (see its own comment) — this function only groups the
    /// result.
    ///
    /// THE ROWS ARE THE CURRENT PLAN'S SUBJECTS plus whatever the recorded sessions name. A past
    /// plan contributes a subject ONLY through a session the student actually recorded: listing the
    /// old inputs wholesale would leave a row for a subject the student never touched, insisting on
    /// it for as long as the plan file exists.
    ///
    /// EVERY subject the current plan names gets a row, including one no planner scheduled. The
    /// sessions alone would silently drop such a subject, and the board's "Progress, empty" state is
    /// exactly the student who has subjects and no sessions yet. Such a row comes back with
    /// `totalSessions == 0` — `hasSessions` is the flag the row reads before printing a percentage.
    /// A session can also name a subject the plan no longer lists (a plan edited after its sessions
    /// were written), so the row list is the UNION, never the input alone.
    ///
    /// The four status counts are bucketed by `sessionBucket`, the same function the plan ring
    /// uses, so a subject's four numbers add up to that subject's total and mean the same things as
    /// the plan's four do.
    static func subjectProgress(_ input: ProgressInput) -> [SubjectProgress] {
        let sessions = recordedSessions(input)
        let grouped = Dictionary(grouping: sessions, by: \.subject)
        let named = Set(input.plan?.input.subjects ?? []).union(grouped.keys)

        return named.map { subject in
            let subjectSessions = grouped[subject] ?? []
            var done = 0
            var skipped = 0
            var missed = 0
            var upcoming = 0
            var minutes = 0
            // The two dates the subject-details screen prints. Both stay `nil` until a session
            // supplies them, so "no sessions yet" and "a date" cannot be confused.
            var nextSessionAt: Date?
            var lastCompletedAt: Date?

            for session in subjectSessions {
                switch sessionBucket(session, now: input.now) {
                case .done:
                    done += 1
                    minutes += session.creditedMinutes
                    if let latest = lastCompletedAt {
                        lastCompletedAt = max(latest, session.scheduledAt)
                    } else {
                        lastCompletedAt = session.scheduledAt
                    }
                case .skipped:
                    skipped += 1
                case .missed:
                    missed += 1
                case .upcoming:
                    upcoming += 1
                    if let soonest = nextSessionAt {
                        nextSessionAt = min(soonest, session.scheduledAt)
                    } else {
                        nextSessionAt = session.scheduledAt
                    }
                }
            }

            return SubjectProgress(
                subject: subject,
                completedSessions: done,
                totalSessions: subjectSessions.count,
                minutesStudied: minutes,
                skippedSessions: skipped,
                missedSessions: missed,
                upcomingSessions: upcoming,
                nextSessionAt: nextSessionAt,
                lastCompletedAt: lastCompletedAt
            )
        }
        .sorted { $0.subject < $1.subject }
    }

    /// The single-plan reading, kept for the callers and tests that hold one plan and nothing else.
    ///
    /// It is exactly the new function with no history behind it, so the two cannot drift: a caller
    /// that knows about older plans passes a `ProgressInput` instead.
    static func subjectProgress(_ plan: StudyPlan?, now: Date) -> [SubjectProgress] {
        subjectProgress(ProgressInput(plan: plan, now: now))
    }

    // MARK: - Plan completion

    /// The plan-level ring: how many sessions are done, skipped, missed and upcoming.
    ///
    /// `nil`, NOT a zeroed value, when there is no plan or the plan holds no sessions. "No plan
    /// data yet" and "0% of plan done" are different statements, and a student without a plan has
    /// not completed 0% of anything — so the absence stays an absence and the card can show
    /// "Not available" instead of inventing a discouraging zero.
    ///
    /// The split of `.pending` is made HERE rather than by adding cases to `StudySessionStatus`:
    /// missed and upcoming are facts about the CLOCK, and a stored status would go stale the
    /// moment the app sat closed over a session's start time.
    ///
    /// A session scheduled for exactly `now` counts as UPCOMING. The boundary favours the student,
    /// who still has the whole moment to start the session they were given.
    static func planCompletion(_ plan: StudyPlan?, now: Date) -> PlanCompletion? {
        guard let plan, !plan.sessions.isEmpty else { return nil }

        var done = 0
        var skipped = 0
        var missed = 0
        var upcoming = 0

        for session in plan.sessions {
            switch sessionBucket(session, now: now) {
            case .done:
                done += 1
            case .skipped:
                skipped += 1
            case .missed:
                missed += 1
            case .upcoming:
                upcoming += 1
            }
        }

        let total = plan.sessions.count
        return PlanCompletion(
            done: done,
            skipped: skipped,
            missed: missed,
            upcoming: upcoming,
            total: total,
            percent: Int((Double(done) / Double(total) * 100).rounded())
        )
    }
}