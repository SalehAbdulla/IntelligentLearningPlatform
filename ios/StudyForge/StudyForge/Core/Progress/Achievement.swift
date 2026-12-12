//
//  Achievement.swift
//  StudyForge
//
//  F07 G12 — a badge, and the RULE that earns it.
//
//  WHY THE THRESHOLD IS A PARAMETER AND NOT A CONSTANT
//  ---------------------------------------------------
//  Which streak, which mastery or how many mastered cards should earn a badge is a product decision,
//  not an engineering one: nothing in docs/02 or docs/03 fixes the numbers, and inventing them would
//  put a number in front of a student that no one approved. So a badge is a *rule* — metric +
//  threshold + two catalogue keys — supplied by the caller. This file contains no threshold, no
//  English sentence and no default set. `AchievementEvaluator` evaluates whatever rules it is given,
//  which means the app can ship the screen with zero rules (an honest empty state) and gain them the
//  day the decision lands, without a code change here.
//
//  The two strings are KEY NAMES, not copy: `progress.achievements.<id>.title` style. A missing key
//  falls back to the key itself at runtime, which is a visible-but-harmless failure rather than a
//  compile error — the same trade the rest of the catalogue makes.
//

import Foundation

/// What a badge is measured against. Each case maps to one number the snapshot already owns, so the
/// badge layer cannot drift from the dashboard it describes.
enum AchievementMetric: String, Equatable, Sendable, CaseIterable {
    case streakDays
    /// The BLENDED mastery shown in the dashboard header (cards + quiz accuracy). Deliberately **not**
    /// the metric the mastery badges use — see `subjectMasteryPercent`.
    case masteryPercent
    /// The highest `SubjectProgress.percent` across the plan's subjects, 0…100.
    ///
    /// Added 4 Dec 2026 for the approved mastery badges. The approved rule is "any INDIVIDUAL subject
    /// reaching the threshold", and `masteryPercent` is an average over everything — substituting it
    /// would let two strong subjects hide one weak one, and would unlock a badge for a student who has
    /// no single subject at that level. The value is read from `SubjectProgress.percent`, which is
    /// `ProgressCalculator`'s own figure, so no second mastery calculation is introduced.
    case subjectMasteryPercent
    case cardsMastered
    case quizzesTaken
    case sessionsCompleted
}

/// One badge rule.
struct Achievement: Identifiable, Equatable, Sendable {
    /// Stable identifier — also the middle segment of the two catalogue keys.
    let id: String

    /// Catalogue key names, resolved by the view. Never an English sentence.
    let titleKey: String
    let detailKey: String

    let metric: AchievementMetric

    /// The value at which the badge is earned. Supplied by the caller; see the note above.
    let threshold: Int
}

/// A rule evaluated against one snapshot.
struct AchievementState: Identifiable, Equatable, Sendable {
    let achievement: Achievement

    /// The snapshot's value for this rule's metric, or `nil` when the snapshot cannot state one.
    ///
    /// OPTIONAL BY THE 12 DECEMBER 2026 COMBINE. It used to be an `Int` with a missing figure reported
    /// as `0`, which claimed the student had scored nothing when nobody had actually asked. `nil` keeps
    /// "not assessed" distinct from a measured zero, exactly as the rest of Option C does.
    let current: Int?

    var id: String { achievement.id }

    /// Whether the snapshot measured this metric at all.
    var isAssessed: Bool { current != nil }

    /// Whether the badge is earned.
    ///
    /// A threshold of zero is earned by definition — it asks nothing of a metric that may be unreadable
    /// — so it is decided before the figure is consulted. Every other threshold needs a real value at
    /// or above it, and an unassessed metric never earns a positive badge. That is what keeps "never
    /// unlock on missing data" true now that the value is optional.
    var isEarned: Bool {
        guard achievement.threshold > 0 else { return true }
        guard let current else { return false }
        return current >= achievement.threshold
    }

    /// How many units are still missing. Zero once earned — never negative. Unknown when unassessed.
    ///
    /// `nil` rather than `0`, because "0 away" would read as "you are there" — the one claim a locked
    /// row must not make about a figure nobody measured.
    var remaining: Int? {
        guard let current else { return achievement.threshold > 0 ? nil : 0 }
        return max(0, achievement.threshold - current)
    }

    /// Progress toward the badge, 0…1. A threshold of zero is earned by definition, so it is 1.
    ///
    /// An unassessed metric reports 0 here, meaning "nothing yet", which is what the ring draws.
    var progress: Double {
        guard achievement.threshold > 0 else { return 1 }
        guard let current else { return 0 }
        return min(1, Double(current) / Double(achievement.threshold))
    }
}
