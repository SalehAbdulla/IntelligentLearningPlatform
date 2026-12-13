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

    /// The snapshot's number for one metric, or `nil` when the snapshot cannot state one.
    ///
    /// `nil` IS NOT ZERO. A metric used to report `0` whenever the figure was missing, which was safe
    /// for unlocking but wrong on screen — "0/75" is a claim that the student scored nothing, when the
    /// truth is that nobody asked. `AchievementState` treats `nil` as "not assessed" and refuses to
    /// earn a positive badge on it, so the conservative behaviour is kept and the misleading figure is
    /// gone.
    static func current(for metric: AchievementMetric, in snapshot: ProgressSnapshot) -> Int? {
        switch metric {
        case .streakDays: return snapshot.streakDays
        case .masteryPercent:
            // The blended header figure, and only when learning evidence produced it. A student who has
            // only completed sessions has no assessment, so this is `nil` and no badge can unlock.
            return snapshot.mastery.percent
        case .subjectMasteryPercent:
            // UNAVAILABLE, BECAUSE NOTHING IN THIS SNAPSHOT DEMONSTRATES SUBJECT MASTERY.
            //
            // The only per-subject number the snapshot carries is `SubjectProgress.percent`, and that is
            // ADHERENCE: `completedSessions / totalSessions` (`ProgressSnapshot.swift`, `SubjectProgress`)
            // produced by `ProgressCalculator.subjectProgress(_:now:)` from the plan's sessions. A student
            // who attends every session has demonstrated nothing about what they know, so it must not
            // unlock a "75 % mastery" badge — the two badges at `AchievementCatalogue.swift:62,69`.
            //
            // The demonstrated signal that DOES exist is `TopicMastery`, built by
            // `ProgressCalculator.topicMastery(_:)` from answered quiz questions, and it is keyed by
            // TOPIC, not by the plan's subject names. `Quiz` carries no subject field, so no honest join
            // exists and none is invented here. `nil` is the truthful answer: unavailable, not zero.
            //
            // PRODUCT DECISION OUTSTANDING (Saleh): either add a subject on the quiz model and join
            // topic mastery to it, or re-scope these two badges. Until then they cannot be earned.
            return nil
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
