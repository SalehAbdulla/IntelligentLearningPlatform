//
//  Achievement.swift
//  StudyForge
//
//  F07 G12 — a badge, and the RULE that earns it.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) into the current
//  progress base. The rule model is unchanged; what changed is the SHAPE of the two
//  catalogue references and the metric list — see the notes below.
//
//  WHY THE THRESHOLD IS A PARAMETER AND NOT A CONSTANT
//  ---------------------------------------------------
//  Which streak, which mastery or how many mastered cards should earn a badge is a product
//  decision, not an engineering one. So a badge is a *rule* — metric + threshold + two
//  catalogue keys — supplied by the caller, and `AchievementEvaluator` evaluates whatever
//  rules it is given.
//
//  THE TWO STRINGS ARE TYPED KEYS, NOT RAW STRINGS
//  -----------------------------------------------
//  The original version stored `titleKey: String` and resolved it with `NSLocalizedString`,
//  which meant a typo produced a raw key on screen and only `check-l10n-refs.py` would
//  notice. This build stores `L10n` cases instead: a badge's name is a compile-time
//  reference, and the grid has no fallback path to get wrong.
//

import Foundation

/// What a badge is measured against. Each case maps to one number the snapshot already owns, so the
/// badge layer cannot drift from the dashboard it describes.
///
/// `.sessionsCompleted` was DROPPED in the port: the current `ProgressSnapshot` has no such field
/// (plan completion carries the four status counts instead), and none of the six approved badges
/// reads it. Keeping a metric the snapshot cannot answer would be a branch that always returns
/// `nil` — an invented requirement rather than a ported one.
enum AchievementMetric: String, Equatable, Sendable, CaseIterable {
    case streakDays
    /// The BLENDED mastery shown in the dashboard header (cards + quiz accuracy). Deliberately **not**
    /// the metric the mastery badges use — see `topicMasteryPercent`.
    case masteryPercent
    /// The best demonstrated mastery of any ONE topic, 0…100.
    ///
    /// The approved rule is "any INDIVIDUAL topic reaching the threshold", so substituting the
    /// blended `masteryPercent` is not allowed: an average lets two strong topics hide one weak
    /// one, and would unlock a badge for a student with no single topic at that level.
    ///
    /// RENAMED FROM `subjectMasteryPercent` on 23 December 2026 at the F07 owner's direction: data
    /// demonstrated per subject does not exist, but `TopicMastery` is real quiz evidence.
    case topicMasteryPercent
    case cardsMastered
    case quizzesTaken
}

/// One badge rule.
struct Achievement: Identifiable, Equatable, Sendable {
    /// Stable identifier — also the middle segment of the catalogue key names.
    let id: String

    /// Catalogue entries, resolved by the view. Typed, never an English sentence.
    let titleKey: L10n
    let detailKey: L10n

    let metric: AchievementMetric

    /// The value at which the badge is earned. Supplied by the caller; see the note above.
    let threshold: Int
}

/// A rule evaluated against one snapshot.
struct AchievementState: Identifiable, Equatable, Sendable {
    let achievement: Achievement

    /// The snapshot's value for this rule's metric, or `nil` when the snapshot cannot state one.
    ///
    /// `nil` IS NOT ZERO. A missing figure reported as `0` claims the student scored nothing when
    /// nobody actually asked; `nil` keeps "not assessed" distinct from a measured zero, which is
    /// the same rule the rest of the progress screen follows.
    let current: Int?

    var id: String { achievement.id }

    /// Whether the snapshot measured this metric at all.
    var isAssessed: Bool { current != nil }

    /// Whether the badge is earned.
    ///
    /// A threshold of zero is earned by definition — it asks nothing of a metric that may be
    /// unreadable — so it is decided before the figure is consulted. Every other threshold needs a
    /// real value at or above it, and an unassessed metric never earns a positive badge.
    var isEarned: Bool {
        guard achievement.threshold > 0 else { return true }
        guard let current else { return false }
        return current >= achievement.threshold
    }

    /// How many units are still missing. Zero once earned — never negative. Unknown when unassessed.
    ///
    /// `nil` rather than `0`, because "0 away" would read as "you are there" — the one claim a
    /// locked row must not make about a figure nobody measured.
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
