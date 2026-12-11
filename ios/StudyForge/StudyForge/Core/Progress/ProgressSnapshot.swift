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

/// Whether a mastery figure is a MEASUREMENT, an absence of evidence, or an unread source.
///
/// WHY A THREE-WAY VALUE AND NOT `Int?` (10 December 2026)
/// ------------------------------------------------------
/// `nil` used to mean one thing: "a source failed, so the blend cannot be computed". That left the
/// other gaps saying the opposite of the truth — a student who has completed sessions but has never
/// answered a question was shown **0 % mastery**, and completing a session was the only thing that
/// happened. Mastery is demonstrated knowledge; a session that was merely *attended* demonstrates
/// nothing, so it must never produce, raise or imply a mastery figure (`masteryPercent` is built from
/// quiz responses and card SM-2 history, and this type is how the screen tells the two silences apart).
///
/// - `assessed`     — a real 0–100 figure, from quiz answers and/or card review history. A real `0`
///                    here means the student answered questions and got them wrong, which is a fact.
/// - `notAssessed`  — every source loaded, and there is no learning evidence to report. The screen says
///                    so ("Not assessed"); it must not print `0 %`, which is a claim.
/// - `unavailable`  — a source could not be read, so the figure is unknown rather than absent.
enum MasteryEvidence: Equatable, Sendable {

    /// A real 0–100 figure, backed by learning evidence.
    case assessed(Int)

    /// Read cleanly, nothing has been assessed yet.
    case notAssessed

    /// Could not be read.
    case unavailable

    /// The figure, or `nil` when there is none to state. A badge reads this, so an absent figure can
    /// never unlock one.
    var percent: Int? {
        if case .assessed(let percent) = self { return percent }
        return nil
    }

    /// Whether anything is known about mastery at all — measured or measured-as-absent.
    var isKnown: Bool { self != .unavailable }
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

    // MARK: Learning evidence vs. attendance (added 10 December 2026)

    /// Whether the headline mastery figure rests on LEARNING evidence.
    ///
    /// `false` means the blend had nothing to average — no answered question and no reviewed card —
    /// so the figure it produced (`0`) is arithmetic, not an assessment. The screen must not state it,
    /// which is what `masteryEvidence` is for. Sources that failed to load also set this `false`.
    ///
    /// A plain `Bool` rather than a change of `masteryPercent`'s type, because the raw blend is read by
    /// the export builder, the badge evaluator and the existing suites: the fix is to stop *claiming*
    /// the number, not to stop computing it.
    var masteryIsAssessed: Bool = true

    /// Demonstrated mastery per PLAN SUBJECT, 0…100, from quiz evidence only.
    ///
    /// Empty when nothing links a subject to answered questions. This exists because the approved
    /// mastery badges say "reach 75 % in one SUBJECT", and the only per-subject figure the plan itself
    /// owns is `SubjectProgress.percent` — which is *adherence* (sessions done / sessions planned).
    /// Reading that as mastery let a student unlock a mastery badge by attending sessions and never
    /// answering a question. Per-subject mastery is therefore taken from quiz answers, joined to the
    /// plan's subject names, and is simply absent when there is no such evidence.
    var subjectMastery: [String: Int] = [:]

    /// What the headline mastery figure may be called.
    ///
    /// The single place the two silences are told apart: a real figure, "nothing assessed yet", or
    /// "could not be read". Every surface reads this rather than `masteryPercent` directly.
    ///
    /// The order matters. A `nil` figure is ALWAYS unreadable — `ProgressCalculator` withholds the
    /// number when a source failed, and a real blend always produces an `Int` — so the evidence flag is
    /// only consulted when a number exists. That makes the three states mutually exclusive without a
    /// third stored bit.
    var masteryEvidence: MasteryEvidence {
        guard let masteryPercent else { return .unavailable }
        return masteryIsAssessed ? .assessed(masteryPercent) : .notAssessed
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
        (itemsCompleted ?? 0) > 0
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
    /// the whole distinction the optionals carry, so `empty` is the case where zero is the truth.
    ///
    /// MASTERY IS THE ONE EXCEPTION, and it is not a hole in that rule. Zero ACTIVITY is a fact about a
    /// student who did nothing; zero MASTERY would be a claim about their knowledge, and nothing has
    /// been assessed. Hence `masteryIsAssessed: false` — the figure stays `0` for arithmetic and the
    /// screen reads `masteryEvidence`, which is `.notAssessed`.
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
        masteryIsAssessed: false
    )

    /// A snapshot whose sources could not be read — every figure unknown, nothing claimed.
    ///
    /// Distinct from `empty` on purpose: a preview, a placeholder or an error state must not borrow
    /// the zeros meant for a student who really studied nothing.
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
        sessionsCompleted: nil
    )
}