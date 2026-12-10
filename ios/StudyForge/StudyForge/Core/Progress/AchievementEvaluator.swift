//
//  AchievementEvaluator.swift
//  StudyForge
//
//  F07 G12 — evaluate supplied badge rules against one snapshot.
//
//  PURE, AND ORDER-PRESERVING
//  --------------------------
//  The result keeps the order the rules were given in, because a badge grid that reorders itself
//  between two loads looks broken even when every value is right. "Earned first" would be a product
//  decision; reordering invisibly would be a worse one, so neither happens here.
//
//  A metric with no rule is never evaluated, and a rule whose metric the snapshot cannot describe
//  (there is none today) would report 0 — the conservative reading, not a guess.
//

import Foundation

enum AchievementEvaluator {

    /// The snapshot's number for one metric.
    ///
    /// A metric the snapshot cannot describe reports **0** — the conservative reading, because a badge
    /// must never unlock on missing data.
    static func current(for metric: AchievementMetric, in snapshot: ProgressSnapshot) -> Int {
        switch metric {
        case .streakDays: return snapshot.streakDays ?? 0
        case .masteryPercent: return snapshot.masteryPercent ?? 0
        case .subjectMasteryPercent:
            // `SubjectProgress.percent` is the calculator's own per-subject figure (0…100 Int), so the
            // "any individual subject" rule reads it directly. No subjects ⇒ 0 ⇒ no badge.
            return snapshot.subjects.map(\.percent).max() ?? 0
        case .cardsMastered: return snapshot.cardsMastered ?? 0
        case .quizzesTaken: return snapshot.quizzesTaken ?? 0
        case .sessionsCompleted: return snapshot.sessionsCompleted ?? 0
        }
    }

    /// Evaluate every rule, in the order given.
    static func evaluate(_ rules: [Achievement], snapshot: ProgressSnapshot) -> [AchievementState] {
        rules.map { rule in
            AchievementState(
                achievement: rule,
                current: current(for: rule.metric, in: snapshot)
            )
        }
    }

    /// Earned badges only — the count a header might show. Same order as `evaluate`.
    static func earned(_ rules: [Achievement], snapshot: ProgressSnapshot) -> [AchievementState] {
        evaluate(rules, snapshot: snapshot).filter(\.isEarned)
    }
}
