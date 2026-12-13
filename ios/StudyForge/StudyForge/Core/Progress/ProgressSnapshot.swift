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
struct SubjectProgress: Equatable, Sendable, Identifiable {
    let subject: String
    let completedSessions: Int
    let totalSessions: Int
    let minutesStudied: Int

    /// The next session still to come for this subject, and the most recent one already marked
    /// done. Both are `nil` when the plan has none — G10a's detail screen shows "nothing scheduled"
    /// rather than a date that does not exist.
    let nextSessionAt: Date?
    let lastCompletedAt: Date?

    var id: String { subject }

    var fraction: Double {
        totalSessions == 0 ? 0 : Double(completedSessions) / Double(totalSessions)
    }

    var percent: Int { Int((fraction * 100).rounded()) }

    /// Sessions still pending, which is what "remaining" means for a student.
    var remainingSessions: Int { max(0, totalSessions - completedSessions) }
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

struct PlanAdherence: Equatable, Sendable {
    var completed = 0
    var skipped = 0
    var missed = 0
    var upcoming = 0

    /// Whether the plan holds at least one session, in ANY state.
    ///
    /// This is what lets a plan be "something to show" on its own: an upcoming-only plan (nothing
    /// started yet) and a missed-only or skipped-only plan each have a Study-sessions section and plan
    /// context to draw, even with zero recorded activity. A readable plan with no sessions reports
    /// `false`, and an UNREADABLE plan never reaches here at all — its `adherence` is `nil` — so an
    /// unknown plan is never counted as data.
    var hasAnySessions: Bool { completed + skipped + missed + upcoming > 0 }
}

struct ReviewPerformance: Equatable, Sendable {
    var recalled = 0
    var lapsed = 0

    var total: Int { recalled + lapsed }
}

/// The evidence behind the headline mastery figure, so a screen can explain the number.
///
/// EVERY MEMBER IS OPTIONAL BECAUSE IT MIRRORS A FIGURE THAT MAY BE UNKNOWN. Before the combine,
/// `percent` and the counts were `Int` and therefore could only ever be a confident number — the same
/// "zero means zero or means unread" defect the snapshot's optionals exist to remove. `nil` here means
/// exactly what it means there: the source behind that member could not be read.
struct MasteryEvidence: Equatable, Sendable {
    let percent: Int?
    let quizzesTaken: Int?
    let quizAccuracyPercent: Int?
    let cardsMastered: Int?
    let cardsTotal: Int?
    let reviewPerformance: ReviewPerformance?
}

enum EngagementActivity: Sendable {
    case summaryReview
    case groupRevision
    case educationalChat
}

struct ProgressEngagement: Equatable, Sendable {
    var summaryReviews = 0
    var groupRevisions = 0
    var educationalChats = 0

    var total: Int { summaryReviews + groupRevisions + educationalChats }
}

/// Where engagement activity is read from (v3, restored as a read seam).
///
/// THE POINT OF THIS PROTOCOL IS THAT ITS ABSENCE IS EXPRESSIBLE. Engagement is recorded by other
/// features — a summary review in F03, a group revision in F09, an educational chat in F15 — and none
/// of them publishes a producer today. Without a seam there are only two possible behaviours, and both
/// are wrong: default an unconfigured producer to `[]`, which reports a confident zero for activity
/// nobody looked for, or pretend the feature exists.
///
/// So the dependency is OPTIONAL, and `nil` means "not configured in this build". The figure then stays
/// `nil` (unavailable) rather than becoming a healthy zero, while an explicitly configured source that
/// throws is recorded as a genuine failure in `ProgressSourceHealth`. Wiring a real producer is a
/// one-line composition change at `AppContainer`, and it is deliberately NOT done here: this merge must
/// not invent engagement data.
protocol EngagementActivitySource: Sendable {
    func engagementActivities() async throws -> [EngagementActivity]
}

/// Everything the dashboard shows, computed in one pass.
struct ProgressSnapshot: Equatable, Sendable {

    // WHY EVERY FIGURE IS OPTIONAL
    // ----------------------------
    // "Zero" and "could not be read" are different statements, and a dashboard that renders both as
    // 0 tells the student they studied nothing in a week it never saw. Each figure below is therefore
    // `nil` exactly when its source failed to load — decided once, in `ProgressCalculator`, from
    // `ProgressInput.sourceHealth` — and a real `0` now means a real zero.

    /// Cards mastered and quiz accuracy blended — see `ProgressCalculator.masteryPercent`.
    /// `nil` when either source is unreadable, because the blend needs both.
    let masteryPercent: Int?

    /// Consecutive days ending today (or yesterday) with at least one activity. `nil` without a plan.
    let streakDays: Int?

    /// Minutes studied in the current calendar week. `nil` without a plan.
    let minutesThisWeek: Int?

    /// The student's own weekly goal, from B03. `nil` when the profile has not answered it.
    let weeklyGoalHours: Int?

    /// The days of the current calendar week, oldest first. Empty when the plan is unknown — a bar
    /// chart of seven zeroes would be the same lie the optional figures exist to prevent.
    let weeklyActivity: [DailyActivity]

    /// The last twelve weeks of daily totals, oldest first — the streak heatmap's data.
    ///
    /// Separate from `weeklyActivity` because the two answer different questions: the bars describe
    /// *this* week, the heatmap describes the habit. Twelve weeks is the window the screen draws, so
    /// the calculator produces exactly that many days and the view never slices.
    let history: [DailyActivity]

    let subjects: [SubjectProgress]

    /// Topic mastery, weakest first. Empty when the quiz store could not be read.
    let topics: [TopicMastery]

    // Supporting facts, so the dashboard can explain the numbers rather than assert them.
    let itemsCompleted: Int?
    let quizzesTaken: Int?
    let averageQuizScore: Int?
    let cardsMastered: Int?
    let cardsTotal: Int?

    /// Sessions from the plan that the student has marked done, across every subject.
    ///
    /// Stored rather than derived from `subjects`, because an empty plan and an unreadable plan both
    /// produce no subject rows and only one of them means zero.
    let sessionsCompleted: Int?

    /// Plan completion, skips and misses (v3, restored as an OPTIONAL).
    ///
    /// `nil` means the plan could not be read. A value — including all-zeroes — means it was read, so a
    /// healthy student with an empty plan reports `completed: 0, skipped: 0, missed: 0, upcoming: 0`
    /// rather than "unknown". Storing it as an optional is what makes those two cases distinguishable;
    /// `sessionsCompleted` above already makes the same distinction for its own count.
    var adherence: PlanAdherence?

    /// Recalled vs lapsed card reviews (v3, restored as an OPTIONAL).
    ///
    /// `nil` means the review history could not be read — the source failed, or no source is configured
    /// in this build. A value with `recalled == 0, lapsed == 0` means the history WAS read and contained
    /// nothing, which is a different statement and must not be collapsed into the unknown case.
    var reviewPerformance: ReviewPerformance?

    /// Summary reviews, group revisions and educational chats (v3, restored as an OPTIONAL).
    ///
    /// `nil` means no engagement source could be read. A zero-valued result means a configured source
    /// answered with an empty list. No producer exists in this build, so this is `nil` in the app today —
    /// which is the honest state, not a claim that the student did no group revision.
    var engagement: ProgressEngagement?

    var mastery: MasteryEvidence {
        MasteryEvidence(
            percent: masteryPercent,
            quizzesTaken: quizzesTaken,
            quizAccuracyPercent: averageQuizScore,
            cardsMastered: cardsMastered,
            cardsTotal: cardsTotal,
            reviewPerformance: reviewPerformance
        )
    }

    /// Whether there is anything to show at all — an empty dashboard is a designed state.
    ///
    /// Gated on ACTIVITY, because docs/02 §6 documents the empty case as *"No activity yet"*. Since
    /// the 7 December 2026 correction (P02-B11) an IMPORT is no longer activity — uploading a PDF is
    /// not studying, and neither is generating AI output — so what leaves this state is a completed
    /// study session, an answered quiz, or a deck with real SM-2 history. A student who has only
    /// imported material therefore sees the empty state, which is the truth. The gaps that remain —
    /// no cards, no quizzes, no plan — are each handled by that section's own empty copy.
    var hasData: Bool {
        // THE COMBINED RULE. A positive count from ANY readable activity source is proof that there is
        // something to show — including the two v3 surfaces, which are activity in their own right — so
        // a failure elsewhere must not hide it. An UNKNOWN figure contributes nothing and is never read
        // as "none": `nil ?? 0` is only used to answer "is there a positive number here?", and the
        // separate question "may the app claim the student did nothing?" is answered by
        // `ProgressDataQuality.isActivityComplete`, not here.
        //
        // A PLAN IS DATA TOO (the dashboard's empty-state correction). A session the student has not
        // started, missed, or skipped is not study ACTIVITY, but it is still something the dashboard
        // must draw: an upcoming-only plan shows its plan context, and a missed-only or skipped-only
        // plan shows the Study-sessions section. `adherence` is F06's own outcome
        // (`StudySession.derivedStatus(at:)`, counted once in `ProgressCalculator.adherence`), so this
        // reuses that rule rather than defining a second one. `nil` adherence — an UNREADABLE plan —
        // contributes nothing, which keeps "unknown" from being rendered as data.
        (itemsCompleted ?? 0) > 0
            || (engagement?.total ?? 0) > 0
            || (reviewPerformance?.total ?? 0) > 0
            || (adherence?.hasAnySessions ?? false)
    }

    /// Progress toward the weekly goal, 0…1. `nil` when no goal is set or the week is unknown.
    var goalFraction: Double? {
        guard let weeklyGoalHours, weeklyGoalHours > 0, let minutesThisWeek else { return nil }
        let goalMinutes = Double(weeklyGoalHours * 60)
        return min(1, Double(minutesThisWeek) / goalMinutes)
    }

    /// Topics the student should work on next, weakest first.
    var weakTopics: [TopicMastery] { topics.filter(\.isWeak) }

    /// The busiest day's minutes, used to scale the bar chart. Never zero, so bars do not divide by it.
    var peakDayMinutes: Int { max(1, weeklyActivity.map(\.minutes).max() ?? 0) }

    /// Whether the weakness radar can be drawn at all.
    ///
    /// The guard used to live in the view, where it could not be tested on Windows and where a second
    /// caller would have had to repeat it. Three axes is geometry — a polygon needs at least three
    /// vertices — so it is not a business rule and needs no decision.
    var canDrawRadar: Bool { Self.canDrawRadar(topicCount: topics.count) }

    static func canDrawRadar(topicCount: Int) -> Bool { topicCount >= 3 }

    /// A snapshot for a student who has genuinely done nothing — every source read, nothing found.
    ///
    /// The figures are **zero, not nil**: this is a designed empty state, not an unread one. That is
    /// the whole distinction the optionals carry, so `empty` is the case where zero is the truth — and
    /// it therefore carries zero-valued `adherence`, `reviewPerformance` and `engagement` too. A
    /// zero-valued review or engagement result is only ever legitimate when a source was read.
    static let empty = ProgressSnapshot(
        masteryPercent: 0,
        streakDays: 0,
        minutesThisWeek: 0,
        weeklyGoalHours: nil,
        weeklyActivity: [],
        history: [],
        subjects: [],
        topics: [],
        itemsCompleted: 0,
        quizzesTaken: 0,
        averageQuizScore: 0,
        cardsMastered: 0,
        cardsTotal: 0,
        sessionsCompleted: 0,
        adherence: PlanAdherence(),
        reviewPerformance: ReviewPerformance(),
        engagement: ProgressEngagement()
    )

    /// A snapshot whose sources could not be read — every figure unknown, nothing claimed.
    ///
    /// Distinct from `empty` on purpose: a preview, a placeholder or an error state must not borrow
    /// the zeros meant for a student who really studied nothing. The three v3 surfaces are `nil` here
    /// for the same reason, so a preview cannot render "0 reviews" for a history nobody read.
    static let unavailable = ProgressSnapshot(
        masteryPercent: nil,
        streakDays: nil,
        minutesThisWeek: nil,
        weeklyGoalHours: nil,
        weeklyActivity: [],
        history: [],
        subjects: [],
        topics: [],
        itemsCompleted: nil,
        quizzesTaken: nil,
        averageQuizScore: nil,
        cardsMastered: nil,
        cardsTotal: nil,
        sessionsCompleted: nil,
        adherence: nil,
        reviewPerformance: nil,
        engagement: nil
    )
}