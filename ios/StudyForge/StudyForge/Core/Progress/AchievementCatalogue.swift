//
//  AchievementCatalogue.swift
//  StudyForge
//
//  F07 G12 — the six APPROVED production badges.
//
//  THE DECISION, AND WHO MADE IT
//  -----------------------------
//  The six numbers below were **approved by the F07 implementation owner on 4 December 2026**
//  (M3, Tasbeeh Saeed) and recorded in `research/testing/F07-tasbeeh.md`:
//
//      Study streak      7 days      30 days
//      Mastery           75 %        90 %      ← any INDIVIDUAL topic
//      Flashcards        50 mastered 250 mastered
//
//  AMENDED 23 DECEMBER 2026, APPROVED BY THE F07 OWNER (M3, Tasbeeh Saeed)
//  ---------------------------------------------------------------------
//  The two mastery badges were "any one SUBJECT at 75 % / 90 %". They are now **TOPIC** badges,
//  with the same thresholds. Reason, in the owner's words: "Quiz has no subject field but
//  TopicMastery is real quiz evidence." `TopicMastery` is computed by
//  `ProgressCalculator.topicMastery(_:)` from answered quiz questions, so the figure is
//  demonstrated knowledge rather than attendance; `SubjectProgress.percent` is adherence and is
//  still never used for a badge. A topic must have at least
//  `AchievementEvaluator.minimumAnsweredQuestions` answers before it can earn one, so a single
//  lucky guess cannot.
//
//  WHAT THIS FILE IS AND IS NOT
//  ---------------------------
//  It is *configuration*: metric + threshold + two catalogue references, exactly the shape
//  `Achievement` already had. It adds no evaluator, no calculator and no store — the badges are
//  COMPUTED from the snapshot the dashboard already builds.
//
//  NO STORE, NO AWARDER. The original branch also shipped `AchievementStore` +
//  `AchievementAwarder` and wired them through `AppContainer`. Neither is ported: a badge is a
//  statement about the data the student has right now, and persisting an award would need a
//  decision about what happens when the data changes. Which leads to the caveat below.
//
//  THE STREAK BADGES CAN LOCK AGAIN. A streak is a live measurement, not a trophy: if the student
//  misses a day, `streakDays` drops and the 7- or 30-day badge goes back to locked. That is
//  deliberate — nothing here records "you once earned this", because no persisted award is ported.
//  The 50/250-card badges behave the same way if cards leave the mastered interval.
//
//  ORDER IS PART OF THE DESIGN. Six badges read best in three escalating pairs, and
//  `AchievementEvaluator` preserves supplied order so the grid cannot reshuffle between two loads.
//

import Foundation

enum AchievementCatalogue {

    /// The production badge set. Consensus order: streak, mastery, cards; short threshold before long.
    static let approved: [Achievement] = [

        // ── Study streak ────────────────────────────────────────────────────
        Achievement(
            id: "streak-7",
            titleKey: .achievementsStreak7Title,
            detailKey: .achievementsStreak7Detail,
            metric: .streakDays,
            threshold: 7
        ),
        Achievement(
            id: "streak-30",
            titleKey: .achievementsStreak30Title,
            detailKey: .achievementsStreak30Detail,
            metric: .streakDays,
            threshold: 30
        ),

        // ── Topic mastery (individual topic, never the blended average) ──────
        //
        // The ids are `mastery-topic-*` from 23 December 2026; they were `mastery-subject-*` while
        // the badges measured adherence to a subject's planned sessions. See the header.
        Achievement(
            id: "mastery-topic-75",
            titleKey: .achievementsMastery75Title,
            detailKey: .achievementsMastery75Detail,
            metric: .topicMasteryPercent,
            threshold: 75
        ),
        Achievement(
            id: "mastery-topic-90",
            titleKey: .achievementsMastery90Title,
            detailKey: .achievementsMastery90Detail,
            metric: .topicMasteryPercent,
            threshold: 90
        ),

        // ── Flashcards MASTERED (never "reviewed") ───────────────────────────
        Achievement(
            id: "cards-50",
            titleKey: .achievementsCards50Title,
            detailKey: .achievementsCards50Detail,
            metric: .cardsMastered,
            threshold: 50
        ),
        Achievement(
            id: "cards-250",
            titleKey: .achievementsCards250Title,
            detailKey: .achievementsCards250Detail,
            metric: .cardsMastered,
            threshold: 250
        )
    ]

    /// The ids, in the same order, for tests and for anything that must refer to one badge by name
    /// without repeating the string.
    static let approvedIDs: [String] = approved.map(\.id)
}
