//
//  ProgressSnapshot.swift
//  StudyForge
//
//  The DERIVED progress metrics F07's dashboard and weakness radar read.
//
//  WHY THESE ARE DERIVED, NOT STORED
//  ---------------------------------
//  docs/02 §6 plans an "activity events → nightly aggregation" pipeline writing `activityEvents`,
//  `progress` and `achievements`. That pipeline needs a server to run the nightly roll-up, and this
//  build has none — so it would mean an empty dashboard until Cloud Functions exist.
//
//  Instead the numbers are DERIVED from the artefacts the student already has on the device: their
//  decks (and each card's SM-2 state), their quiz attempts, their completed study sessions and their
//  imports. That is honest (`docs/05` §4 keeps everything local anyway), it works offline, and it
//  makes the dashboard correct from the first session rather than the first server deploy. The
//  stored collections remain the target for the day a roll-up runs; until then this is the source.
//
//  Every metric here is produced by `ProgressCalculator` — a pure function — so the maths is
//  testable without a device, exactly like the SM-2 and planner engines.
//

import Foundation

/// One day's activity, for the weekly bar chart.
struct DailyActivity: Equatable, Sendable, Identifiable {
    let day: Date
    let minutes: Int
    let items: Int

    var id: Date { day }
}

/// One subject's progress through the study plan.
///
/// The four status counts mirror `PlanCompletion`'s four buckets, and they use the SAME bucketing
/// rule (see `ProgressCalculator.sessionBucket`) — a skipped session is counted as skipped here
/// exactly as it is on the plan card above, and a `.pending` session is missed or upcoming by the
/// clock rather than by a stored status. The row states all four, so "4 done, 1 skipped, 2 missed,
/// 3 upcoming" adds up to the subject's total the same way the plan's four add up to the plan's.
struct SubjectProgress: Equatable, Sendable, Identifiable {
    let subject: String
    let completedSessions: Int
    let totalSessions: Int
    let minutesStudied: Int

    /// Sessions the student explicitly skipped.
    let skippedSessions: Int

    /// `.pending` sessions of this subject whose scheduled moment has already passed.
    let missedSessions: Int

    /// `.pending` sessions of this subject still ahead of the student.
    let upcomingSessions: Int

    /// When this subject's next `.pending` session is due, or `nil` when it has none left.
    ///
    /// Added for F07's subject-details screen, which states the next session rather than making
    /// the student find it on the plan. Optional and defaulted: a subject the planner never
    /// scheduled has no next session, and "no sessions yet" is a different statement from a date.
    var nextSessionAt: Date? = nil

    /// When this subject's most recent `.completed` session took place, or `nil` when none has.
    ///
    /// `nil` rather than a zero date, for the same reason `nextSessionAt` is optional: a date
    /// nobody recorded must not be presented as one.
    var lastCompletedAt: Date? = nil

    var id: String { subject }

    /// The completed count under the name the row prints.
    ///
    /// `completedSessions` names the STATUS (`.completed`); "done" is the word the plan card and
    /// the subject row both use for that bucket. An alias rather than a second stored property, so
    /// the two spellings cannot drift apart.
    var doneSessions: Int { completedSessions }

    var fraction: Double {
        totalSessions == 0 ? 0 : Double(completedSessions) / Double(totalSessions)
    }

    var percent: Int { Int((fraction * 100).rounded()) }

    /// Whether the plan ever gave this subject a session to be a percentage of.
    ///
    /// `false` is the board's "Progress, empty" row: the student named the subject when they built
    /// the plan, and the planner scheduled nothing for it. Such a row must NOT print `percent` —
    /// `0%` means "planned but not done", which is a verdict on work that was never asked for — so
    /// the presentation layer asks this first and says "No sessions yet" instead. The number stays
    /// here (it is still 0) so callers that only care about counts keep working; the ban on
    /// printing it lives in `ProgressDashboardViewModel`, where a test can assert it.
    var hasSessions: Bool { totalSessions > 0 }
}

/// How well one quiz topic is known, 0…1. The weakness radar and the "focus on" cards read this —
/// it is the in-app stand-in for `topicMastery` (docs/05 §2.3).
struct TopicMastery: Equatable, Sendable, Identifiable {
    let topic: String
    /// 0…1, where 1 is fully answered correctly.
    let mastery: Double
    let correct: Int
    let total: Int

    var id: String { topic }

    var percent: Int { Int((mastery * 100).rounded()) }

    /// Below this, the topic is surfaced as something to work on.
    ///
    /// Deliberately a documented threshold rather than a tuned number: the student should be able to
    /// see WHY a topic is flagged, and "under 60% of questions right" is a sentence they can read.
    var isWeak: Bool { total > 0 && mastery < 0.6 }
}

/// How far through the current plan the student is, counted by SESSION STATUS.
///
/// The four counts are exhaustive and mutually exclusive, so `done + skipped + missed + upcoming`
/// always equals `total`. That is deliberate: the ring on the progress card states a percentage of
/// the plan, and a student who can add the four numbers up and get the total can trust it.
struct PlanCompletion: Equatable, Sendable {

    /// Sessions the student marked done.
    let done: Int

    /// Sessions the student explicitly skipped.
    let skipped: Int

    /// Pending sessions whose scheduled moment has passed.
    let missed: Int

    /// Pending sessions still ahead of the student.
    let upcoming: Int

    /// Every session in the plan, of any status.
    let total: Int

    /// `done / total`, rounded to a whole percent. 0…100.
    let percent: Int
}

/// Everything the dashboard shows, computed in one pass.
struct ProgressSnapshot: Equatable, Sendable {

    /// Cards mastered and quiz accuracy blended — see `ProgressCalculator.masteryPercent`.
    let masteryPercent: Int

    /// Consecutive days ending today (or yesterday) with at least one activity.
    let streakDays: Int

    /// Minutes studied in the current calendar week.
    let minutesThisWeek: Int

    /// The student's own weekly goal, from B03. `nil` when the profile has not answered it.
    let weeklyGoalHours: Int?

    /// The days of the current calendar week, oldest first.
    let weeklyActivity: [DailyActivity]

    /// Every day of the last 90 days, oldest first, with zero-activity days included.
    ///
    /// The export report needs a window wider than the dashboard's current week: it lets the
    /// student choose 7, 30 or 90 days, and a range can only be clamped to days the snapshot
    /// actually holds. Contiguous days (rather than only the days with activity) are what makes
    /// "active days in the period" and the clamped period end honest.
    ///
    /// Defaulted and empty, so this lands without changing every initialiser: a snapshot built by
    /// hand for a test has no history, and the builder then clamps to the requested range.
    var history: [DailyActivity] = []

    let subjects: [SubjectProgress]

    /// Topic mastery, weakest first.
    let topics: [TopicMastery]

    // Supporting facts, so the dashboard can explain the numbers rather than assert them.
    let itemsCompleted: Int
    let quizzesTaken: Int
    let averageQuizScore: Int
    let cardsMastered: Int
    let cardsTotal: Int

    /// Cards at or past their due date — overdue, due today, or never reviewed.
    ///
    /// The SAME predicate Home's due badge counts (`SpacedRepetitionState.isDue`), so the two
    /// screens cannot disagree about the number. Defaulted rather than added to `.empty` so that
    /// this property lands on its own without forcing every other initialiser to change.
    var cardsDue: Int = 0

    /// The best score across every quiz attempt, or `nil` when the student has taken none.
    ///
    /// Optional rather than `0`, for the same reason `planCompletion` is: "no attempts yet" and
    /// "scored zero" are different facts, and a zero would read as a poor result rather than an
    /// empty history. The row states "Not available" instead.
    var quizBestScore: Int? = nil

    /// The three most recent attempt scores, MOST RECENT FIRST.
    ///
    /// Capped at three HERE, in the calculator, rather than in the view — the row is labelled
    /// "Last 3", and a cap applied at the point of display could disagree with the data it names.
    var recentQuizScores: [Int] = []

    /// Cards whose due date has already passed, i.e. anything before the start of today.
    var cardsOverdue: Int = 0

    /// Cards falling due later today.
    ///
    /// `cardsOverdue + cardsDueToday` is always exactly `cardsDue`: `isDue` means "due at or before
    /// now", so every due card is either before today or somewhere inside it.
    var cardsDueToday: Int = 0

    /// Cards falling due after today and within the next seven days.
    ///
    /// Deliberately excludes today, so the three counts are disjoint and can be read as a schedule
    /// rather than as three overlapping views of one number.
    var cardsDueNext7Days: Int = 0

    /// Cards reviewed at least once (`sr.reps > 0`), across every deck.
    ///
    /// The Study tools card's Active recall row counts these. A card that has never been reviewed
    /// has no recall history, so counting it would report practice that never happened. Defaulted
    /// for the same reason `cardsDue` is: the property lands on its own without forcing every
    /// other initialiser, `.empty` included, to change.
    var cardsRecalled: Int = 0

    /// Total times cards have been forgotten — the sum of every card's SM-2 `lapses`.
    ///
    /// The only failure figure the stored data supports, because no per-card correct/wrong is
    /// recorded. It is pooled here from the same source `ContributionLog.forgottenCount(_:)`
    /// reports per deck, so the Active recall row and the deck rows cannot disagree.
    var cardLapses: Int = 0

    /// Plan completion by session status, or `nil` when there is no plan or no sessions in it.
    ///
    /// Optional ON PURPOSE. "No plan yet" and "0% done" are different facts, and only one of them
    /// is true for a student who has not built a plan — so the absence is represented as absence
    /// rather than as a zero the UI would have to remember to special-case.
    var planCompletion: PlanCompletion? = nil

    /// Whether there is anything to show at all — an empty dashboard is a designed state.
    ///
    /// Gated on ACTIVITY rather than on substantive artefacts, because docs/02 §6 documents the
    /// empty case as *"No activity yet"*: a student who has imported a material has done something,
    /// and the dashboard should say so rather than claim nothing happened. The gaps that remain —
    /// no cards, no quizzes, no plan — are each handled by that section's own empty copy.
    var hasData: Bool {
        itemsCompleted > 0
    }

    /// Whether `masteryPercent` was produced by real learning evidence.
    ///
    /// `masteryPercent` is `0` when the student has neither cards nor quizzes. That `0` is the
    /// ABSENCE of a measurement rather than a measurement of nothing, and the badge layer and the
    /// export report both have to tell those apart — so the rule lives beside the number it
    /// describes instead of being restated in each caller.
    var hasMasteryEvidence: Bool { cardsTotal > 0 || quizzesTaken > 0 }

    /// Progress toward the weekly goal, 0…1. `nil` when no goal is set.
    var goalFraction: Double? {
        guard let weeklyGoalHours, weeklyGoalHours > 0 else { return nil }
        let goalMinutes = Double(weeklyGoalHours * 60)
        return min(1, Double(minutesThisWeek) / goalMinutes)
    }

    /// Topics the student should work on next, weakest first.
    var weakTopics: [TopicMastery] { topics.filter(\.isWeak) }

    /// The busiest day's minutes, used to scale the bar chart. Never zero, so bars do not divide by it.
    var peakDayMinutes: Int { max(1, weeklyActivity.map(\.minutes).max() ?? 0) }

    /// A snapshot with nothing in it, for the empty state and previews.
    static let empty = ProgressSnapshot(
        masteryPercent: 0,
        streakDays: 0,
        minutesThisWeek: 0,
        weeklyGoalHours: nil,
        weeklyActivity: [],
        subjects: [],
        topics: [],
        itemsCompleted: 0,
        quizzesTaken: 0,
        averageQuizScore: 0,
        cardsMastered: 0,
        cardsTotal: 0,
        planCompletion: nil
    )
}