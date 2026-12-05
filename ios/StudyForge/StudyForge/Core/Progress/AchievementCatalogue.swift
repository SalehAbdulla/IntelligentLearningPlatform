//
//  AchievementCatalogue.swift
//  StudyForge
//
//  F07 G12 — the six APPROVED production badges.
//
//  THE DECISION, AND WHO MADE IT
//  -----------------------------
//  Until 4 December 2026 every threshold was `[]` in production: `ProgressDashboardViewModel.achievementRules`
//  defaulted to empty, so the badge grid shipped deliberately blank and this file did not exist. The six
//  numbers below were **approved by the F07 implementation owner on 4 December 2026** (M3, Tasbeeh Saeed)
//  and recorded in `research/testing/F07-tasbeeh.md`:
//
//      Study streak      7 days      30 days
//      Subject mastery   75 %        90 %      ← any INDIVIDUAL subject, never the blended average
//      Flashcards        50 mastered 250 mastered
//
//  WHAT THIS FILE IS AND IS NOT
//  ---------------------------
//  It is *configuration*: metric + threshold + two catalogue key names, exactly the shape `Achievement`
//  already had. It adds no evaluator, no calculator and no store — `AchievementEvaluator` still evaluates
//  whatever it is handed, and `AchievementStore` still persists whatever it is told. Replacing the empty
//  configuration with this list is the whole activation.
//
//  ORDER IS PART OF THE DESIGN. Six badges read best in three escalating pairs, and `AchievementEvaluator`
//  preserves supplied order so the grid cannot reshuffle between two loads. "Earned first" would be a
//  product decision nobody made; keeping the pairs together is the honest, stable reading.
//
//  THE TWO STRINGS PER BADGE ARE KEY NAMES, NOT COPY. A missing key falls back to the key itself at
//  runtime — visible and harmless — which is why this file can ship before the twelve catalogue entries
//  exist. The exact entries are prepared for the owner in `F07-tasbeeh.md` §15.5.
//

import Foundation

enum AchievementCatalogue {

    /// The production badge set. Consensus order: streak, mastery, cards; short threshold before long.
    static let approved: [Achievement] = [

        // ── Study streak ────────────────────────────────────────────────────
        Achievement(
            id: "streak-7",
            titleKey: "progress.achievements.streak7.title",
            detailKey: "progress.achievements.streak7.detail",
            metric: .streakDays,
            threshold: 7
        ),
        Achievement(
            id: "streak-30",
            titleKey: "progress.achievements.streak30.title",
            detailKey: "progress.achievements.streak30.detail",
            metric: .streakDays,
            threshold: 30
        ),

        // ── Subject mastery (individual, not blended) ────────────────────────
        Achievement(
            id: "mastery-subject-75",
            titleKey: "progress.achievements.mastery75.title",
            detailKey: "progress.achievements.mastery75.detail",
            metric: .subjectMasteryPercent,
            threshold: 75
        ),
        Achievement(
            id: "mastery-subject-90",
            titleKey: "progress.achievements.mastery90.title",
            detailKey: "progress.achievements.mastery90.detail",
            metric: .subjectMasteryPercent,
            threshold: 90
        ),

        // ── Flashcards MASTERED (never "reviewed") ───────────────────────────
        Achievement(
            id: "cards-50",
            titleKey: "progress.achievements.cards50.title",
            detailKey: "progress.achievements.cards50.detail",
            metric: .cardsMastered,
            threshold: 50
        ),
        Achievement(
            id: "cards-250",
            titleKey: "progress.achievements.cards250.title",
            detailKey: "progress.achievements.cards250.detail",
            metric: .cardsMastered,
            threshold: 250
        )
    ]

    /// The ids, in the same order, for tests and for anything that must refer to one badge by name
    /// without repeating the string.
    static let approvedIDs: [String] = approved.map(\.id)
}
