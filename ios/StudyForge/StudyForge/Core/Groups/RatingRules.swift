//
//  RatingRules.swift
//  StudyForge
//
//  F09 — the rules behind the stars members leave on a pinned resource. F13 reads the same numbers
//  (`sharedByUID`, and each rating's `raterUID` and `stars`) to turn them into a Plus/Pro coupon.
//
//  PURE LOGIC, NO UI
//  -----------------
//  Every number and every decision that turns a pin into "hidden" or "4.2 from 5 raters" lives here,
//  as functions over plain values. The view model and the board call them and render what they return,
//  so the rule is testable without a screen — and the ONE tunable, `ratingQuorumFraction`, is written
//  down in exactly one place rather than repeated at each call site.
//
//  WHO COUNTS TOWARDS THE QUORUM
//  -----------------------------
//  The person who SHARED the item is excluded: you do not rate what you pinned, and letting the sharer
//  count would let one member reach the quorum single-handed in a small group. Everyone else in the
//  group is an "other member". An item with no recorded sharer counts every member — see
//  `GroupResource.sharedByUID`, which is the field the board reads before it will draw a star at all.
//

import Foundation

/// The star-rating rules for a pinned group resource.
///
/// A namespace, not a type to instantiate: these are free functions over values the caller already has,
/// so nothing here holds state and nothing here touches a store or a screen.
enum RatingRules {

    /// The share of the other members who must rate before an item's average may be shown.
    ///
    /// **The only place this number appears.** Raising or lowering the bar is a one-line change here
    /// that every caller follows; a second copy elsewhere would silently disagree with this one.
    static let ratingQuorumFraction = 0.30

    /// The floor the fraction can never drop below, so a two-person group does not show an average from
    /// a single rater. The cap is the number of other members themselves: a quorum can never ask for
    /// more raters than there are people who could give one.
    static let minQuorum = 3

    /// The valid star range, `1...5`. The board iterates it to draw the buttons; `clamp` enforces it.
    static let starRange = 1...5

    // MARK: Quorum

    /// How many of `otherMembers` must rate before the average is shown:
    /// `min(max(3, ceil(fraction × otherMembers)), otherMembers)`.
    ///
    /// The `min` is what keeps the rule honest in a tiny group — with two other members the quorum is
    /// two, not three, because three raters is not possible and "hidden forever" is not a threshold.
    /// `otherMembers` of zero means nobody could rate, so nothing is required.
    static func quorum(otherMembers: Int) -> Int {
        guard otherMembers > 0 else { return 0 }
        let fraction = ratingQuorumFraction * Double(otherMembers)
        let needed = max(minQuorum, Int(fraction.rounded(.up)))
        return min(needed, otherMembers)
    }

    /// The members of `group` who could rate `resource`: everyone except the person who shared it.
    ///
    /// Resolved by uid, the same identity rule the rest of `StudyGroup` uses. A legacy member with no
    /// uid is never the sharer (the sharer is identified by a uid), so such a member is counted here
    /// exactly as a real other member.
    static func otherMembers(of resource: GroupResource, in group: StudyGroup) -> [GroupMember] {
        guard let sharedByUID = resource.sharedByUID else { return group.members }
        return group.members.filter { $0.uid != sharedByUID }
    }

    /// The quorum for `resource` in `group`, from how many other members the group actually has.
    static func quorum(of resource: GroupResource, in group: StudyGroup) -> Int {
        quorum(otherMembers: otherMembers(of: resource, in: group).count)
    }

    // MARK: Ratings

    /// How many people have rated the item.
    static func raterCount(of resource: GroupResource) -> Int {
        resource.ratings?.count ?? 0
    }

    /// The mean of the stars, or `nil` when nobody has rated the item.
    ///
    /// `nil` rather than `0`: "nobody has rated this" and "everybody gave zero stars" are different
    /// answers, and zero is not even a star anyone can give.
    static func averageRating(of resource: GroupResource) -> Double? {
        guard let ratings = resource.ratings, !ratings.isEmpty else { return nil }
        let total = ratings.reduce(0) { $0 + $1.stars }
        return Double(total) / Double(ratings.count)
    }

    /// The stars this person gave the item, or `nil` if they have not rated it.
    static func rating(of resource: GroupResource, by uid: String) -> Int? {
        resource.ratings?.first { $0.raterUID == uid }?.stars
    }

    // MARK: Validation

    /// Pulls a star count into the legal `1...5` range.
    ///
    /// The single gate a rating passes through, so a stray `0` or `9` from a caller cannot reach the
    /// store: a bad number becomes the nearest legal one rather than being stored as given.
    static func clamp(_ stars: Int) -> Int {
        min(starRange.upperBound, max(starRange.lowerBound, stars))
    }
}
