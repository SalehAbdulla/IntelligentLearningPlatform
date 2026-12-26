//
//  StarRewardsTests.swift
//  StudyForgeTests
//
//  F13 — the star rule, arm by arm: the 4.0 average boundary (3.9 must not count), the quorum, the
//  owner's own rating, a rater who changes their mind, the same key seen twice, and where 49, 50, 99
//  and 100 stars sit on the tier ladder.
//
//  Every case is a value in and a number out, which is the point of keeping the rule in
//  `StarRewards` rather than behind a store: no screen, no disk and no clock are involved.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Star rewards (F13)")
struct StarRewardsTests {

    // MARK: Fixtures

    /// An item rated by `ratings.count` raters named `r0`, `r1`, …, with `required` as the quorum.
    private func rated(
        _ key: String,
        required: Int,
        ratings: [Int],
        owner: String = "u1"
    ) -> RewardItem {
        RewardItem(
            key: key,
            ownerUID: owner,
            requiredRaters: required,
            ratings: ratings.enumerated().map {
                RewardItem.Rating(raterUID: "r\($0.offset)", stars: $0.element)
            }
        )
    }

    /// An item worth EXACTLY `total` stars: five-star ratings, plus one lower rating for a
    /// remainder, with the quorum set to the number of raters so it counts.
    ///
    /// The remainder is what makes 49 and 99 reachable without dropping the average under 4.0 — the
    /// lowest such rating is 4, which on its own is exactly the qualifying average.
    private func worth(_ total: Int, key: String) -> RewardItem {
        var ratings = Array(repeating: 5, count: total / 5)
        let remainder = total % 5
        if remainder > 0 { ratings.append(remainder) }

        return rated(key, required: ratings.count, ratings: ratings)
    }

    // MARK: The ladder

    @Test("The tiers are 50 stars for 20% off Plus and 100 for 20% off Pro")
    func tiers() {
        #expect(RewardTier.plus.requiredStars == 50)
        #expect(RewardTier.plus.plan == .plus)
        #expect(RewardTier.plus.percentOff == 20)

        #expect(RewardTier.pro.requiredStars == 100)
        #expect(RewardTier.pro.plan == .pro)
        #expect(RewardTier.pro.percentOff == 20)

        #expect(RewardTier.allCases.map(\.requiredStars) == [50, 100])
    }

    @Test("49, 50, 99 and 100 stars are counted as the sum of the counted items")
    func starTotals() {
        #expect(StarRewards.stars(from: []) == 0)
        #expect(StarRewards.stars(from: [worth(45, key: "a"), worth(4, key: "b")]) == 49)
        #expect(StarRewards.stars(from: [worth(50, key: "a")]) == 50)
        #expect(StarRewards.stars(from: [worth(50, key: "a"), worth(45, key: "b"), worth(4, key: "c")]) == 99)
        #expect(StarRewards.stars(from: [worth(50, key: "a"), worth(50, key: "b")]) == 100)
    }

    @Test("49, 50, 99 and 100 stars each name the next tier and how far off it is")
    func progress() {
        let at49 = StarRewards.progress(for: 49)
        #expect(at49.nextTier == .plus)
        #expect(at49.starsRemaining == 1)
        #expect(abs(at49.fraction - 0.98) < 0.000_001)

        // The bar fills the band being climbed, so earning Plus starts the Pro bar at zero rather
        // than showing it half full.
        let at50 = StarRewards.progress(for: 50)
        #expect(at50.nextTier == .pro)
        #expect(at50.starsRemaining == 50)
        #expect(at50.fraction == 0)

        let at99 = StarRewards.progress(for: 99)
        #expect(at99.nextTier == .pro)
        #expect(at99.starsRemaining == 1)
        #expect(abs(at99.fraction - 0.98) < 0.000_001)

        let at100 = StarRewards.progress(for: 100)
        #expect(at100.nextTier == nil)
        #expect(at100.starsRemaining == 0)
        #expect(at100.fraction == 1)
    }

    @Test("Only the tiers the stars have reached may be issued")
    func reachedTiers() {
        #expect(RewardTier.reached(at: 0).isEmpty)
        #expect(RewardTier.reached(at: 49).isEmpty)
        #expect(RewardTier.reached(at: 50) == [.plus])
        #expect(RewardTier.reached(at: 99) == [.plus])
        #expect(RewardTier.reached(at: 100) == [.plus, .pro])
    }

    // MARK: The average

    @Test("An item averaging 3.9 does not count, and 4.0 does")
    func averageBoundary() {
        // Nine 4s and one 3: 39 / 10 = 3.9, which is the case the whole rule turns on.
        let under = rated("under", required: 10, ratings: Array(repeating: 4, count: 9) + [3])
        #expect(StarRewards.value(of: under) == nil)
        #expect(StarRewards.stars(from: [under]) == 0)

        // Ten 4s: exactly 40 / 10 = 4.0, the lowest average that counts.
        let exactly = rated("exactly", required: 10, ratings: Array(repeating: 4, count: 10))
        #expect(StarRewards.value(of: exactly) == 40)
        #expect(StarRewards.stars(from: [exactly]) == 40)
    }

    @Test("An item below its quorum does not count, however good the ratings are")
    func belowQuorum() {
        let twoOfThree = rated("two-of-three", required: 3, ratings: [5, 5])
        #expect(StarRewards.value(of: twoOfThree) == nil)

        let threeOfThree = rated("three-of-three", required: 3, ratings: [5, 5, 4])
        #expect(StarRewards.value(of: threeOfThree) == 14)

        // A quorum of zero never counts: an item nobody else has rated is not evidence of anything.
        let noQuorum = rated("no-quorum", required: 0, ratings: [5, 5, 5])
        #expect(StarRewards.value(of: noQuorum) == nil)
    }

    // MARK: Who is counted

    @Test("The owner's own rating is dropped, and cannot fill the quorum")
    func ownerRatingIgnored() {
        // The owner's 5 plus two 4s: two raters count and the value is 8. Counting the owner would
        // give 13 and an average of 4.33, which is the inflation this rule exists to prevent.
        let owned = RewardItem(
            key: "owned",
            ownerUID: "owner",
            requiredRaters: 2,
            ratings: [
                .init(raterUID: "owner", stars: 5),
                .init(raterUID: "r1", stars: 4),
                .init(raterUID: "r2", stars: 4),
            ]
        )
        #expect(StarRewards.countedRatings(of: owned).count == 2)
        #expect(StarRewards.value(of: owned) == 8)

        // With a quorum of three, the owner's rating does not complete the set.
        let short = RewardItem(
            key: "short",
            ownerUID: "owner",
            requiredRaters: 3,
            ratings: [
                .init(raterUID: "owner", stars: 5),
                .init(raterUID: "r1", stars: 5),
                .init(raterUID: "r2", stars: 5),
            ]
        )
        #expect(StarRewards.value(of: short) == nil)
    }

    @Test("A rater who changes their mind replaces their rating rather than adding one")
    func lastRatingPerRaterWins() {
        let changed = RewardItem(
            key: "changed",
            ownerUID: "owner",
            requiredRaters: 2,
            ratings: [
                .init(raterUID: "r1", stars: 1),
                .init(raterUID: "r2", stars: 5),
                .init(raterUID: "r1", stars: 5),   // the same rater, later: replaces the 1
            ]
        )

        #expect(StarRewards.countedRatings(of: changed).count == 2)
        // One vote each at 5: if the first rating had been kept instead, this would be 6 and the
        // item would not count at all.
        #expect(StarRewards.value(of: changed) == 10)
    }

    @Test("The same key twice counts once, at the higher value")
    func duplicateKeyCountsOnce() {
        let older = worth(45, key: "same")
        let newer = worth(50, key: "same")

        #expect(StarRewards.stars(from: [older, newer]) == 50)
        #expect(StarRewards.stars(from: [newer, older]) == 50, "the higher value wins in any order")
        #expect(StarRewards.stars(from: [older]) == 45)
    }

    // MARK: The shipped provider

    @Test("The shipped provider has no items, so no star figure is invented")
    func emptyProvider() async throws {
        let items = try await EmptyRewardItemProvider().rewardItems(for: "u1")

        #expect(items.isEmpty)
        #expect(StarRewards.stars(from: items) == 0)
    }
}
