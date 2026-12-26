//
//  StarRewards.swift
//  StudyForge
//
//  F13 — what a student's star ratings are worth, and the two reward tiers those stars unlock.
//
//  WHY THIS IS PURE LOGIC AND NOT A STORE
//  --------------------------------------
//  "How many stars has this account earned?" has to be answerable from a value in a test, not from
//  a database. So the rule lives here as functions over `[RewardItem]`, and the only thing behind a
//  protocol is WHERE the items come from (`RewardItemProviding`). That split is what makes every
//  arm of the rule — the 3.9 average, the under-quorum item, the owner's own rating, the same key
//  twice — an assertion rather than a screenshot.
//
//  THE RULE, IN ONE PARAGRAPH
//  --------------------------
//  An item counts when it has a positive quorum, at least that many raters once the owner's own
//  rating is dropped, and an average of 4.0 or better. Its value is the SUM of the starring
//  ratings, and an account's stars are the sum of its counted items' values with each key counted
//  once — two items sharing a key are the same item seen twice, and the higher value is kept.
//
//  WHY THE OWNER'S RATING IS DROPPED RATHER THAN COUNTED
//  ----------------------------------------------------
//  A student rating their own material is not a second opinion, and counting it would let one
//  person reach any quorum by rating the same thing from the owner account plus a sock puppet.
//  Dropping it is the difference between "enough other people thought this was good" and
//  "somebody was optimistic".
//

import Foundation

/// One rated thing — a summary, a quiz, a deck — and every rating it has received.
///
/// A value the star rule reads and nothing else: no score, no cached total, no timestamp, because
/// a total derived here can never disagree with the ratings that produced it.
struct RewardItem: Identifiable, Equatable, Sendable {

    /// One person's rating of the item.
    ///
    /// A struct rather than a tuple so a call site cannot swap the two values unnoticed.
    struct Rating: Equatable, Sendable {

        /// The account that gave the rating. Compared against `ownerUID` by the quorum rule.
        let raterUID: String

        /// Whole stars, as the rating control captured them.
        let stars: Int

        init(raterUID: String, stars: Int) {
            self.raterUID = raterUID
            self.stars = stars
        }
    }

    /// The item's stable identity — the same key in two places is the same item.
    let key: String

    /// The account that owns the item. Its own rating is not counted toward the quorum.
    let ownerUID: String

    /// Other people who must have rated the item before it counts. Zero means it never counts: an
    /// item nobody else has rated is not evidence of anything.
    let requiredRaters: Int

    /// Every rating the item carries, in the order they were given. The LAST rating from one rater
    /// is the one that counts — a student changing their mind replaces their answer rather than
    /// adding a second vote.
    let ratings: [Rating]

    var id: String { key }

    init(
        key: String,
        ownerUID: String,
        requiredRaters: Int,
        ratings: [Rating] = []
    ) {
        self.key = key
        self.ownerUID = ownerUID
        self.requiredRaters = requiredRaters
        self.ratings = ratings
    }
}

/// Where the star rule gets its items.
///
/// The seam exists so nothing in the app has to pretend it knows what students have rated: the
/// screen depends on this protocol, and the implementation it is given decides whether there is any
/// data at all.
protocol RewardItemProviding: Sendable {

    /// The items whose ratings count for this account.
    ///
    /// Scoped to `uid` for the same reason every other store is: one student's activity must never
    /// be visible to the next person who signs in on the device.
    func rewardItems(for uid: String) async throws -> [RewardItem]
}

/// The app's provider until rated content is aggregated.
///
/// It returns NOTHING, on purpose. There is no table of ratings behind it yet, so any number it
/// invented would be fake star data on a real screen — which is exactly what the brief forbids.
/// Every preview and every test that needs stars declares its own items; this is what ships.
struct EmptyRewardItemProvider: RewardItemProviding {

    func rewardItems(for uid: String) async throws -> [RewardItem] {
        []
    }
}

// MARK: - Tiers

/// The two reward tiers, as named constants.
///
/// The stars, the plan and the percentage live together so the screen, the checkout and the coupon
/// cannot disagree about what 50 stars buys.
enum RewardTier: String, Sendable, CaseIterable, Identifiable {

    /// 50 stars — 20 % off Plus.
    case plus

    /// 100 stars — 20 % off Pro.
    case pro

    var id: String { rawValue }

    /// The stars this tier needs.
    ///
    /// Declared per case rather than derived from a formula: the ladder is a product decision, and
    /// a formula would invite someone to "tidy" 50 and 100 into numbers the design never agreed.
    var requiredStars: Int {
        switch self {
        case .plus: 50
        case .pro: 100
        }
    }

    /// The plan the tier's coupon discounts.
    var plan: SubscriptionPlan {
        switch self {
        case .plus: .plus
        case .pro: .pro
        }
    }

    /// Whole percent off. Both tiers are 20 % today; kept per tier so one can move without the
    /// other, and so the copy reads the number from here instead of typing it again.
    var percentOff: Int {
        switch self {
        case .plus: 20
        case .pro: 20
        }
    }

    /// The lowest tier still out of reach at `stars`, or `nil` once every tier is earned.
    static func next(after stars: Int) -> RewardTier? {
        allCases.first { $0.requiredStars > stars }
    }

    /// Every tier this many stars has earned, cheapest first — what may be issued.
    static func reached(at stars: Int) -> [RewardTier] {
        allCases.filter { $0.requiredStars <= stars }
    }
}

/// How far an account is from its next tier, in the shape a progress bar needs.
struct StarProgress: Equatable, Sendable {

    /// The stars the account actually has.
    let stars: Int

    /// The next tier to reach, or `nil` when every tier is earned.
    let nextTier: RewardTier?

    /// How many stars are still needed for `nextTier`. Zero when there is no next tier.
    let starsRemaining: Int

    /// 0…1 through the CURRENT band — from the tier already earned to the next one — so 50 stars on
    /// a 50/100 ladder starts the second bar at zero rather than showing it half full.
    let fraction: Double
}

// MARK: - The rule

/// What one item is worth, what a set of items adds up to, and where that leaves the account on the
/// tier ladder.
enum StarRewards {

    /// The lowest average that counts, as whole stars.
    ///
    /// An integer rather than a `Double` on purpose: "average ≥ 4.0" is exactly "sum ≥ 4 × count",
    /// and the integer form cannot be defeated by a binary rounding of 3.9999999.
    static let qualifyingAverage = 4

    /// The ratings that count for `item`: the owner's own dropped, and only the last rating from
    /// each rater kept.
    ///
    /// Order follows the first appearance of a rater, so the result is stable — a `Set` would give
    /// the same total but a different array on every call, and an array is what a test reads.
    static func countedRatings(of item: RewardItem) -> [RewardItem.Rating] {
        var latest: [String: RewardItem.Rating] = [:]
        var order: [String] = []

        for rating in item.ratings where rating.raterUID != item.ownerUID {
            if latest[rating.raterUID] == nil { order.append(rating.raterUID) }
            // Assigning on every pass is what makes the LAST rating win.
            latest[rating.raterUID] = rating
        }

        return order.compactMap { latest[$0] }
    }

    /// What `item` is worth in stars, or `nil` when it does not count.
    ///
    /// The three refusals are separate guards rather than one compound condition, so the reason an
    /// item was rejected is visible in the order the rule states it: no quorum set, not enough
    /// raters, average too low.
    static func value(of item: RewardItem) -> Int? {
        guard item.requiredRaters > 0 else { return nil }

        let counted = countedRatings(of: item)
        guard counted.count >= item.requiredRaters else { return nil }

        let total = counted.reduce(0) { $0 + $1.stars }
        guard total >= counted.count * qualifyingAverage else { return nil }

        return total
    }

    /// The account's stars: each key counted once, at the higher of its values.
    ///
    /// Two `RewardItem`s with the same key are the same item seen twice, so adding both would pay
    /// twice for one piece of work. The maximum rather than the first or the last, because a later
    /// read holding MORE ratings is the more complete answer.
    static func stars(from items: [RewardItem]) -> Int {
        var best: [String: Int] = [:]

        for item in items {
            guard let value = value(of: item) else { continue }
            best[item.key] = max(best[item.key] ?? 0, value)
        }

        return best.values.reduce(0, +)
    }

    /// Where `stars` sits on the tier ladder.
    static func progress(for stars: Int) -> StarProgress {
        let earned = max(0, stars)

        guard let next = RewardTier.next(after: earned) else {
            return StarProgress(stars: earned, nextTier: nil, starsRemaining: 0, fraction: 1)
        }

        // The floor is the highest tier already earned, so the bar fills the band being climbed
        // rather than restarting from the bottom of the ladder.
        let floor = RewardTier.reached(at: earned).last?.requiredStars ?? 0
        let span = next.requiredStars - floor
        let climbed = earned - floor

        return StarProgress(
            stars: earned,
            nextTier: next,
            starsRemaining: next.requiredStars - earned,
            fraction: span > 0 ? Double(climbed) / Double(span) : 0
        )
    }
}
