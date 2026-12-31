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
//  ADAPTED FOR THE CURRENT SNAPSHOT
//  --------------------------------
//  The original branch read optional fields (`mastery.percent`, `snapshot.cardsMastered: Int?`).
//  The current `ProgressSnapshot` states these as non-optional numbers plus the flags that say
//  whether they were measured, so this file turns each one into `Int?` here — at the single place
//  that decides "assessed or not" — instead of widening the snapshot back out.
//

import Foundation

enum AchievementEvaluator {

    /// How many questions a topic must have been answered on before its mastery can earn a badge.
    ///
    /// FIVE, and it is a named constant because it is a judgement the owner needs to see: `TopicMastery`
    /// is correct / answered, so a topic answered once at 100 % would otherwise unlock "90 % in a
    /// topic" off a single guess. One answer is not evidence; five is the smallest count at which a
    /// percentage means something, and the badge copy states it ("with at least 5 questions
    /// answered") so the rule is visible to the student rather than implied.
    static let minimumAnsweredQuestions = 5

    /// The snapshot's number for one metric, or `nil` when the snapshot cannot state one.
    ///
    /// `nil` IS NOT ZERO. Reporting a missing figure as `0` is safe for unlocking but wrong on
    /// screen — "0/75" is a claim that the student scored nothing, when the truth is that nobody
    /// asked. `AchievementState` treats `nil` as "not assessed" and refuses to earn a positive
    /// badge on it, so the conservative behaviour is kept and the misleading figure is gone.
    static func current(for metric: AchievementMetric, in snapshot: ProgressSnapshot) -> Int? {
        switch metric {
        case .streakDays:
            // A streak is always measured: `0` means "no active days in a row", which is a real
            // answer about the student's own activity rather than a missing one.
            return snapshot.streakDays

        case .masteryPercent:
            // The blended header figure, and only when learning evidence produced it. A student
            // with no cards and no quizzes has `masteryPercent == 0`, which is the ABSENCE of an
            // assessment; `hasMasteryEvidence` is the snapshot's own statement of that.
            return snapshot.hasMasteryEvidence ? snapshot.masteryPercent : nil

        case .topicMasteryPercent:
            // THE BEST TOPIC WITH ENOUGH EVIDENCE — and `nil` when no topic has any.
            //
            // `TopicMastery` is built by `ProgressCalculator.topicMastery(_:)` from answered quiz
            // questions, so unlike `SubjectProgress.percent` (adherence: sessions done / sessions
            // planned) it is a measurement of what the student knows. A topic answered fewer than
            // `minimumAnsweredQuestions` times is ignored rather than trusted, so one lucky guess
            // cannot earn the 75 % badge.
            //
            // Never `0` for "no quizzes": with no topic over the floor there is no measurement at
            // all, and the grid prints "Not available". `nil` is the truthful answer.
            //
            // APPROVED BY THE F07 OWNER ON 23 DECEMBER 2026 (see `AchievementCatalogue`): the two
            // mastery badges moved from per-SUBJECT to per-TOPIC for exactly this reason — `Quiz`
            // has no subject field, but this figure is real evidence.
            return snapshot.topics
                .filter { $0.total >= minimumAnsweredQuestions }
                .map(\.percent)
                .max()

        case .cardsMastered:
            // No cards at all is not "0 mastered" — it is a deck store with nothing in it, and the
            // dashboard states that absence the same way (`flashcardsValue`).
            return snapshot.cardsTotal > 0 ? snapshot.cardsMastered : nil

        case .quizzesTaken:
            // Likewise: "no attempts yet" is not a score of zero. No approved badge reads this
            // metric today; it is kept because the rule model is general and tested.
            return snapshot.quizzesTaken > 0 ? snapshot.quizzesTaken : nil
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
