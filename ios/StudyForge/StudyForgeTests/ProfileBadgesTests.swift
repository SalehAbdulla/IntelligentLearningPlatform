//
//  ProfileBadgesTests.swift
//  StudyForgeTests
//
//  B06 draws five badge tiles. The honest implementations are the two easy ones' opposite: five
//  grey placeholders claim a feature that does nothing, and five filled ones invent achievements.
//  A badge here exists only when its threshold is met, so these tests are about the boundary in
//  both directions — met, and one short.
//

import Testing
@testable import StudyForge

@Suite("B06 profile badges")
struct ProfileBadgesTests {

    @Test("A brand-new account has earned nothing")
    func nothingEarnedYet() {
        #expect(ProfileBadges.earned(from: nil).isEmpty)
        #expect(ProfileBadges.earned(from: .empty).isEmpty)
    }

    @Test("Every threshold met earns all five, in the order the strip draws them")
    func allFiveEarned() {
        let earned = ProfileBadges.earned(
            from: snapshot(items: 5, streak: 7, cards: 100, mastery: 80)
        )
        #expect(earned.map(\.id) == ["first-import", "streak-7", "cards-100", "mastery-80", "sessions-5"])
        #expect(earned.count == ProfileBadges.allCount)
    }

    @Test("One short of every threshold earns only the first import")
    func justUnderTheLine() {
        let earned = ProfileBadges.earned(
            from: snapshot(items: 4, streak: 6, cards: 99, mastery: 79)
        )
        // 4 completed items still clears "first import" (>= 1) and nothing else.
        #expect(earned.map(\.id) == ["first-import"])
    }

    @Test("Each badge carries its own copy and glyph")
    func badgesAreRenderable() {
        for badge in ProfileBadges.earned(from: snapshot(items: 5, streak: 7, cards: 100, mastery: 80)) {
            #expect(!badge.title.isEmpty)
            #expect(!badge.title.contains("."), "'\(badge.title)' looks like a raw localisation key")
            #expect(!badge.systemImage.isEmpty)
        }
    }

    // MARK: Helpers

    private func snapshot(items: Int, streak: Int, cards: Int, mastery: Int) -> ProgressSnapshot {
        ProgressSnapshot(
            masteryPercent: mastery,
            streakDays: streak,
            minutesThisWeek: 0,
            weeklyGoalHours: nil,
            weeklyActivity: [],
            subjects: [],
            topics: [],
            itemsCompleted: items,
            quizzesTaken: 0,
            averageQuizScore: 0,
            cardsMastered: cards,
            cardsTotal: cards
        )
    }
}
