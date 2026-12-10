//
//  ProgressAchievementTests.swift
//  StudyForgeTests
//
//  F07 G12 — the badge RULES are supplied, so what is tested here is the evaluation, not a threshold.
//  No number in this file is a product decision: each test supplies its own, which is exactly how the
//  app will behave the day the team approves real ones.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress achievements (F07 G12)")
struct ProgressAchievementTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private let calendar = Calendar.current

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private func rule(_ metric: AchievementMetric, _ threshold: Int, id: String = "r") -> Achievement {
        Achievement(id: id, titleKey: "t", detailKey: "d", metric: metric, threshold: threshold)
    }

    private func snapshot(streak: Int) -> ProgressSnapshot {
        let materials = (0..<streak).reversed().map { Material(id: "m\($0)", createdAt: day(-$0)) }
        return ProgressCalculator.snapshot(
            ProgressInput(materials: materials, now: now)
        )
    }

    @Test("A badge is earned at its threshold and not one unit below")
    func earnedExactlyAtThreshold() {
        let states = AchievementEvaluator.evaluate([rule(.streakDays, 3)], snapshot: snapshot(streak: 3))
        #expect(states.first?.isEarned == true)

        let below = AchievementEvaluator.evaluate([rule(.streakDays, 3)], snapshot: snapshot(streak: 2))
        #expect(below.first?.isEarned == false)
    }

    @Test("Remaining is never negative and progress is bounded to 0…1")
    func bounds() {
        let under = AchievementEvaluator.evaluate([rule(.streakDays, 4)], snapshot: snapshot(streak: 1)).first
        #expect(under?.remaining == 3)
        #expect(abs((under?.progress ?? 0) - 0.25) < 0.0001)

        let over = AchievementEvaluator.evaluate([rule(.streakDays, 2)], snapshot: snapshot(streak: 5)).first
        #expect(over?.remaining == 0)
        #expect(over?.progress == 1)
    }

    @Test("A zero threshold is earned by definition")
    func zeroThreshold() {
        let state = AchievementEvaluator.evaluate([rule(.masteryPercent, 0)], snapshot: .empty).first
        #expect(state?.isEarned == true)
        #expect(state?.progress == 1)
    }

    @Test("Badges keep the order the rules were given")
    func orderPreserved() {
        let first = rule(.streakDays, 1, id: "b")
        let second = rule(.cardsMastered, 1, id: "a")
        #expect(AchievementEvaluator.evaluate([first, second], snapshot: .empty).map(\.id) == ["b", "a"])
    }

    @Test("Earned filters without reordering")
    func earnedFilter() {
        let earned = rule(.masteryPercent, 0, id: "earned")
        let locked = rule(.streakDays, 9, id: "locked")
        let result = AchievementEvaluator.earned([locked, earned], snapshot: .empty)
        #expect(result.map(\.id) == ["earned"])
    }
}
