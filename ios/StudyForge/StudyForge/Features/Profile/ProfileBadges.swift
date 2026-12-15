//
//  ProfileBadges.swift
//  StudyForge
//
//  B06's badge strip, DERIVED from progress the student has actually made.
//
//  WHY DERIVED, AND WHY THAT MATTERS
//  --------------------------------
//  `16_Profile_View` draws five badge tiles. The obvious implementations are both dishonest:
//  drawing five empty placeholders claims a feature that does not work, and drawing five filled
//  ones invents achievements nobody earned. `docs/02 §6` plans an `achievements` collection with a
//  nightly roll-up, and that roll-up needs Cloud Functions (D22) this build does not have — so the
//  badges are computed from the SAME `ProgressSnapshot` the dashboard already derives from the
//  student's own decks, quizzes, sessions and imports.
//
//  A badge exists ONLY when its threshold is met, so the strip is empty on a new account and fills
//  as the work happens. That is the honest version of the frame: the shape is drawn, the content is
//  earned.
//
//  THE THRESHOLDS ARE READABLE ON PURPOSE
//  --------------------------------------
//  Each one is a sentence a student could be told ("seven consecutive days", "a hundred cards
//  mastered"), because a badge nobody can explain is a badge nobody trusts.
//

import Foundation

/// One earned badge.
struct ProfileBadge: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let systemImage: String
}

enum ProfileBadges {

    /// How many badges exist, for the "2 of 5" readout.
    static var allCount: Int { 5 }

    /// The badges this snapshot has earned, in the order the strip draws them.
    ///
    /// - Parameter snapshot: `nil` (or a snapshot with no activity) earns nothing, which is the
    ///   correct answer for a student who has not started rather than a reason to hide the strip.
    static func earned(from snapshot: ProgressSnapshot?) -> [ProfileBadge] {
        guard let snapshot, snapshot.hasData else { return [] }

        var badges: [ProfileBadge] = []

        if snapshot.itemsCompleted >= 1 {
            badges.append(ProfileBadge(
                id: "first-import",
                title: L10n.profileBadgeFirstImport.string,
                systemImage: "doc.badge.plus"
            ))
        }

        if snapshot.streakDays >= 7 {
            badges.append(ProfileBadge(
                id: "streak-7",
                title: L10n.profileBadgeStreak.string,
                systemImage: "flame.fill"
            ))
        }

        if snapshot.cardsMastered >= 100 {
            badges.append(ProfileBadge(
                id: "cards-100",
                title: L10n.profileBadgeCards.string,
                systemImage: "rectangle.stack.fill"
            ))
        }

        if snapshot.masteryPercent >= 80 {
            badges.append(ProfileBadge(
                id: "mastery-80",
                title: L10n.profileBadgeMastery.string,
                systemImage: "chart.line.uptrend.xyaxis"
            ))
        }

        if snapshot.itemsCompleted >= 5 {
            badges.append(ProfileBadge(
                id: "sessions-5",
                title: L10n.profileBadgeSessions.string,
                systemImage: "checkmark.seal.fill"
            ))
        }

        return badges
    }
}
