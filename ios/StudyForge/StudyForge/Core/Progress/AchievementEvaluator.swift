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
//  A metric with no rule is never evaluated, and a rule whose metric the snapshot cannot state reports
//  `nil` — "not assessed" — which no positive threshold can earn.
//

import Foundation

enum AchievementEvaluator {

    /// The snapshot's number for one metric, or `nil` when the snapshot cannot state one.
    ///
    /// `nil` IS NOT ZERO (10 December 2026). A metric used to report `0` whenever the figure was
    /// missing, which was safe for unlocking but wrong on screen — "0/75" is a claim that the student
    /// scored nothing, when the truth is that nobody asked. `AchievementState` treats `nil` as "not
    /// assessed" and refuses to earn a positive badge on it, so the conservative behaviour is kept and
    /// the misleading figure is gone.
    static func current(for metric: AchievementMetric, in snapshot: ProgressSnapshot) -> Int? {
        switch metric {
        case .streakDays: return snapshot.streakDays
        case .masteryPercent:
            // The blended header figure, and only when learning evidence produced it. A student who has
            // only completed sessions has no assessment, so this is `nil` and no badge can unlock.
            return snapshot.masteryEvidence.percent
        case .subjectMasteryPercent:
            // DEMONSTRATED mastery of the strongest subject — quiz answers joined to the plan's subject
            // names. It is deliberately NOT `SubjectProgress.percent`, which is adherence: sessions
            // attended are not knowledge demonstrated, and reading them here let a student earn a
            // "75 % mastery" badge without answering a single question. No evidence ⇒ no entry ⇒ `nil`.
            return snapshot.subjectMastery.values.max()
        case .cardsMastered: return snapshot.cardsMastered
        case .quizzesTaken: return snapshot.quizzesTaken
        case .sessionsCompleted: return snapshot.sessionsCompleted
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
