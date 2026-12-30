//
//  StarRewardsTests.swift
//  StudyForgeTests
//
//  F13 — the star rule, arm by arm: the 4.0 average boundary (3.9 must not count), the quorum and
//  how the group's size sets it, the owner's own rating, a FREE member's rating, a rater who changes
//  their mind, the same key seen twice, and where 49, 50, 99 and 100 stars sit on the tier ladder.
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

    /// An item rated by `ratings.count` Plus members named `r0`, `r1`, …, in a group with `others`
    /// other Plus or Pro members — which is what sets the quorum.
    private func rated(
        _ key: String,
        others: Int,
        ratings: [Int],
        owner: String = "u1"
    ) -> RewardItem {
        RewardItem(
            key: key,
            ownerUID: owner,
            otherPaidMembers: others,
            ratings: ratings.enumerated().map {
                RewardItem.Rating(raterUID: "r\($0.offset)", stars: $0.element, raterPlan: .plus)
            }
        )
    }

    /// An item worth exactly `stars` (20…25) from FIVE raters, each a 4 or a 5.
    ///
    /// With five raters the value is the SUM of the ratings, because average × 5 = sum ÷ 5 × 5. The
    /// range starts at 20 by design: an average below 4 earns nothing, so no fixture can be worth
    /// less and still count.
    private func worth(_ stars: Int, key: String) -> RewardItem {
        precondition((20...25).contains(stars), "the rule cannot produce \(stars)")

        var ratings = Array(repeating: 4, count: 5)
        var surplus = stars - 20
        var index = 0
        while surplus > 0 {
            ratings[index] += 1
            surplus -= 1
            index += 1
        }

        return rated(key, others: 5, ratings: ratings)
    }

    // MARK: The ladder

    @Test("The tiers are 50 stars for BHD 0.580 off Plus and 100 for BHD 1.500 off Pro")
    func tiers() {
        #expect(RewardTier.plus.requiredStars == 50)
        #expect(RewardTier.plus.plan == .plus)
        #expect(RewardTier.plus.amountFils == 580)

        #expect(RewardTier.pro.requiredStars == 100)
        #expect(RewardTier.pro.plan == .pro)
        #expect(RewardTier.pro.amountFils == 1_500)

        #expect(RewardTier.allCases.map(\.requiredStars) == [50, 100])
    }

    @Test("A tier's amount is money off BOTH terms, not a percentage of the price")
    func tierAmountIsFixed() throws {
        for tier in RewardTier.allCases {
            let monthly = try Order.build(
                uid: "u1", plan: tier.plan, term: .monthly, promo: PromoCode(
                    code: "STARS", fixedFils: tier.amountFils
                )
            )
            let annual = try Order.build(
                uid: "u1", plan: tier.plan, term: .annual, promo: PromoCode(
                    code: "STARS", fixedFils: tier.amountFils
                )
            )

            #expect(monthly.discountFils == tier.amountFils)
            #expect(annual.discountFils == tier.amountFils, "the same amount on the annual price")
        }
    }

    @Test("49, 50, 99 and 100 stars are counted as the sum of the counted items")
    func starTotals() {
        #expect(StarRewards.stars(from: []) == 0)
        #expect(StarRewards.stars(from: [worth(25, key: "a"), worth(24, key: "b")]) == 49)
        #expect(StarRewards.stars(from: [worth(25, key: "a")]) == 25, "one contribution caps at 25")
        #expect(StarRewards.stars(from: [worth(25, key: "a"), worth(25, key: "b")]) == 50)
        #expect(StarRewards.stars(from: [
            worth(25, key: "a"), worth(25, key: "b"), worth(25, key: "c"), worth(24, key: "d"),
        ]) == 99)
        #expect(StarRewards.stars(from: [
            worth(25, key: "a"), worth(25, key: "b"), worth(25, key: "c"), worth(25, key: "d"),
        ]) == 100)
    }

    @Test("An average earns its scale: nothing below 4.0, then 20 / 23 / 25")
    func valueForAnAverage() {
        // The table the stars screen shows, answered by the rule rather than typed into the view.
        #expect(StarRewards.value(average: 3.9) == nil, "below the bar earns nothing")
        #expect(StarRewards.value(average: 4.0) == 20)
        #expect(StarRewards.value(average: 4.5) == 23, "22.5, rounded up")
        #expect(StarRewards.value(average: 5.0) == 25)

        // …and it is the SAME arithmetic an item is paid by, not a second copy of it.
        #expect(StarRewards.value(of: worth(23, key: "a")) == StarRewards.value(average: 4.6))
        #expect(StarRewards.value(of: worth(25, key: "b")) == StarRewards.value(average: 5.0))
    }

    // MARK: The average, not the sum

    @Test("Five 5s, one 4s and one 4 average 23 — the average times five, never the sum")
    func averageNotSum() {
        // 5, 5, 4, 5, 4, 5 — the product's worked example: sum 28 over six raters is 4.667, × 5 = 23.3
        // → 23. The old sum rule would have said 28.
        let mixed = rated("mixed", others: 6, ratings: [5, 5, 4, 5, 4, 5])
        #expect(StarRewards.value(of: mixed) == 23)

        // Twenty-five perfect ratings are still worth 25, not 125: one contribution cannot clear a
        // tier by being popular.
        let popular = rated("popular", others: 25, ratings: Array(repeating: 5, count: 25))
        #expect(StarRewards.value(of: popular) == 25)
    }

    @Test("An average of 3.4 earns nothing at all")
    func belowAverageEarnsNothing() {
        let weak = rated("weak", others: 5, ratings: [3, 3, 4, 3, 4])
        #expect(StarRewards.value(of: weak) == nil)
        #expect(StarRewards.stars(from: [weak]) == 0)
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
        let under = rated("under", others: 10, ratings: Array(repeating: 4, count: 9) + [3])
        #expect(StarRewards.value(of: under) == nil)
        #expect(StarRewards.stars(from: [under]) == 0)

        // Ten 4s: exactly 40 / 10 = 4.0, the lowest average that counts — worth 4 × 5 = 20.
        let exactly = rated("exactly", others: 10, ratings: Array(repeating: 4, count: 10))
        #expect(StarRewards.value(of: exactly) == 20)
        #expect(StarRewards.stars(from: [exactly]) == 20)
    }

    @Test("An item below its quorum does not count, however good the ratings are")
    func belowQuorum() {
        // A group of four has a quorum of four: two ratings are not enough.
        let twoOfFour = rated("two-of-four", others: 4, ratings: [5, 5])
        #expect(StarRewards.value(of: twoOfFour) == nil)

        let allFour = rated("all-four", others: 4, ratings: [5, 4, 4, 4])
        #expect(StarRewards.value(of: allFour) == 21, "4.25 × 5")

        // A group of only three: everybody must rate, and the floor of three is exactly met.
        let allThree = rated("all-three", others: 3, ratings: [5, 5, 4])
        #expect(StarRewards.value(of: allThree) == 23, "4.667 × 5, rounded")
    }

    @Test("A group of two can never qualify, however many of them rate")
    func tinyGroupNeverQualifies() {
        // Two-plus-two: the quorum floor is three, and only two other paid members exist to rate.
        let pair = rated("pair", others: 2, ratings: [5, 5])
        #expect(pair.requiredRaters == 3)
        #expect(StarRewards.value(of: pair) == nil)
        #expect(StarRewards.stars(from: [pair]) == 0)
    }

    // MARK: Who is counted

    @Test("The owner's own rating is dropped, and cannot fill the quorum")
    func ownerRatingIgnored() {
        // The owner's 5 plus three 4s: three raters count, their average is 4.0, so the item is
        // worth 20. Counting the owner would give an average of 4.25 and 21, which is the inflation
        // this rule exists to prevent.
        let owned = RewardItem(
            key: "owned",
            ownerUID: "owner",
            otherPaidMembers: 3,
            ratings: [
                .init(raterUID: "owner", stars: 5, raterPlan: .plus),
                .init(raterUID: "r1", stars: 4, raterPlan: .plus),
                .init(raterUID: "r2", stars: 4, raterPlan: .pro),
                .init(raterUID: "r3", stars: 4, raterPlan: .plus),
            ]
        )
        #expect(StarRewards.countedRatings(of: owned).count == 3)
        #expect(StarRewards.value(of: owned) == 20)

        // With the quorum at three, the owner's rating does not complete the set.
        let short = RewardItem(
            key: "short",
            ownerUID: "owner",
            otherPaidMembers: 3,
            ratings: [
                .init(raterUID: "owner", stars: 5, raterPlan: .plus),
                .init(raterUID: "r1", stars: 5, raterPlan: .plus),
                .init(raterUID: "r2", stars: 5, raterPlan: .pro),
            ]
        )
        #expect(StarRewards.value(of: short) == nil)
    }

    @Test("A FREE member's rating is dropped, and cannot fill the quorum")
    func freeRatersDoNotCount() {
        // Five Plus ratings at 5 and one free rating at 1: the free one is not an opinion this
        // reward counts, so the item is worth 25 rather than 4.33 × 5.
        let withFree = RewardItem(
            key: "with-free",
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: [
                .init(raterUID: "r1", stars: 5, raterPlan: .plus),
                .init(raterUID: "r2", stars: 5, raterPlan: .pro),
                .init(raterUID: "r3", stars: 5, raterPlan: .plus),
                .init(raterUID: "r4", stars: 5, raterPlan: .plus),
                .init(raterUID: "r5", stars: 5, raterPlan: .plus),
                .init(raterUID: "freebie", stars: 1, raterPlan: .free),
            ]
        )
        #expect(StarRewards.countedRatings(of: withFree).count == 5)
        #expect(StarRewards.value(of: withFree) == 25, "the free 1 would have made it 4.33 → 22")

        // …and free ratings cannot make up the quorum either: four paid opinions is still four.
        let fourPaidPlusAFree = RewardItem(
            key: "four-paid-plus-a-free",
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: [
                .init(raterUID: "r1", stars: 5, raterPlan: .plus),
                .init(raterUID: "r2", stars: 5, raterPlan: .pro),
                .init(raterUID: "r3", stars: 5, raterPlan: .plus),
                .init(raterUID: "r4", stars: 5, raterPlan: .plus),
                .init(raterUID: "freebie", stars: 5, raterPlan: .free),
            ]
        )
        #expect(StarRewards.countedRatings(of: fourPaidPlusAFree).count == 4)
        #expect(StarRewards.value(of: fourPaidPlusAFree) == nil, "one paid opinion short")
    }

    @Test("A rater who changes their mind replaces their rating rather than adding one")
    func lastRatingPerRaterWins() {
        let changed = RewardItem(
            key: "changed",
            ownerUID: "owner",
            otherPaidMembers: 3,
            ratings: [
                .init(raterUID: "r1", stars: 1, raterPlan: .plus),
                .init(raterUID: "r2", stars: 5, raterPlan: .plus),
                .init(raterUID: "r3", stars: 5, raterPlan: .pro),
                .init(raterUID: "r1", stars: 5, raterPlan: .plus),   // the same rater, later
            ]
        )

        #expect(StarRewards.countedRatings(of: changed).count == 3)
        // One vote each at 5: average 5 × 5 = 25. If the first rating had been kept instead the
        // average would be 3.67 and the item would not count at all.
        #expect(StarRewards.value(of: changed) == 25)
    }

    @Test("The same key twice counts once, at the higher value")
    func duplicateKeyCountsOnce() {
        let older = worth(24, key: "same")
        let newer = worth(25, key: "same")

        #expect(StarRewards.stars(from: [older, newer]) == 25)
        #expect(StarRewards.stars(from: [newer, older]) == 25, "the higher value wins in any order")
        #expect(StarRewards.stars(from: [older]) == 24)
    }

    @Test("'Earned this month' counts what finished this month, and leaves pending items out")
    func earnedThisMonth() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let now = try #require(
            calendar.date(from: DateComponents(year: 2027, month: 1, day: 20))
        )

        let closed = item(ended: now.addingTimeInterval(-16 * 86_400))    // window closed this month
        let pending = item(ended: now.addingTimeInterval(-2 * 86_400))    // window still open
        let lastYear = item(ended: now.addingTimeInterval(-70 * 86_400))  // closed in November

        #expect(StarRewards.stars(from: [closed, pending, lastYear], at: now, calendar: calendar) == 50)
        #expect(StarRewards.stars(
            from: [closed, pending, lastYear], earnedInMonthOf: now, calendar: calendar
        ) == 25, "the pending one earned nothing yet, the older one earned it in another month")
    }

    @Test("A published quiz is placed by its publication date, because it has no competition")
    func publishedItemsUseTheirPublicationDate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let now = try #require(
            calendar.date(from: DateComponents(year: 2027, month: 1, day: 20))
        )

        let thisMonth = item(ended: nil, published: now.addingTimeInterval(-86_400))
        let longAgo = item(ended: nil, published: now.addingTimeInterval(-70 * 86_400))

        #expect(StarRewards.stars(from: [thisMonth, longAgo], at: now, calendar: calendar) == 50)
        #expect(StarRewards.stars(
            from: [thisMonth, longAgo], earnedInMonthOf: now, calendar: calendar
        ) == 25)
    }

    /// One contribution worth 25 stars from five paid raters, closed by `ended`.
    private func item(ended: Date?, published: Date? = nil) -> RewardItem {
        RewardItem(
            key: "k-\(ended?.timeIntervalSince1970 ?? 0)-\(published?.timeIntervalSince1970 ?? 0)",
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: (0..<5).map { .init(raterUID: "r\($0)-\(ended?.timeIntervalSince1970 ?? 0)",
                                          stars: 5, raterPlan: .plus) },
            competitionEndedAt: ended,
            publishedAt: published
        )
    }

    // MARK: The quorum, sized by the group

    @Test("Five raters normally, everybody else in a small group, and never fewer than three")
    func quorumByGroupSize() {
        // Six or more other members: the ordinary five.
        #expect(StarRewards.requiredRaters(otherMembers: 5) == 5)
        #expect(StarRewards.requiredRaters(otherMembers: 12) == 5)

        // A group under six: every other member.
        #expect(StarRewards.requiredRaters(otherMembers: 4) == 4)

        // …but a tiny group still needs three, so one friend cannot reward a two-person group.
        #expect(StarRewards.requiredRaters(otherMembers: 2) == 3)
        #expect(StarRewards.requiredRaters(otherMembers: 1) == 3)
    }

    // MARK: Pending, and the seven-day window

    @Test("A contribution is Pending until the LATER of seven days and its quorum")
    func pendingUntilSevenDaysAndQuorum() throws {
        let ended = Date(timeIntervalSince1970: 1_800_000_000)
        let item = RewardItem(
            key: "pending",
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: (0..<5).map { .init(raterUID: "r\($0)", stars: 5, raterPlan: .plus) },
            competitionEndedAt: ended
        )

        // Day six: the ratings are all in, but the window has not closed.
        let daySix = ended.addingTimeInterval(6 * 86_400)
        #expect(StarRewards.state(of: item, at: daySix) == .pending)
        #expect(StarRewards.stars(from: [item], at: daySix) == 0, "nothing is awarded early")

        // Day seven: closed, and worth 25.
        let daySeven = ended.addingTimeInterval(7 * 86_400)
        #expect(StarRewards.state(of: item, at: daySeven) == .awarded(stars: 25))
        #expect(StarRewards.stars(from: [item], at: daySeven) == 25)

        // A quorum still short after the week keeps it pending rather than rejecting it.
        let short = RewardItem(
            key: "short",
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: [.init(raterUID: "r1", stars: 5, raterPlan: .plus)],
            competitionEndedAt: ended
        )
        #expect(StarRewards.state(of: short, at: ended.addingTimeInterval(30 * 86_400)) == .pending)

        // An undated item has no window to wait for.
        let undated = rated("undated", others: 5, ratings: [5, 5, 5, 5, 5])
        #expect(StarRewards.state(of: undated, at: .now) == .awarded(stars: 25))

        // And once closed, an average that failed is refused for good.
        let weak = RewardItem(
            key: "weak", ownerUID: "u1", otherPaidMembers: 5,
            ratings: (0..<5).map { index in
                .init(raterUID: "w\(index)", stars: [3, 3, 4, 3, 4][index], raterPlan: .plus)
            },
            competitionEndedAt: ended
        )
        #expect(StarRewards.state(of: weak, at: daySeven) == .rejected)
    }

    // MARK: Redemption

    @Test("One redemption a calendar month, the balance carries, and 50 buys Plus")
    func redemptionRules() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        // Nothing spent yet: the first redemption of the month is allowed.
        #expect(StarRedemption.canRedeem(lastRedeemedAt: nil, now: now))
        // Already redeemed this month: refused.
        #expect(StarRedemption.canRedeem(lastRedeemedAt: now, now: now) == false)
        // Last month's redemption does not block this one.
        let lastMonth = Calendar.current.date(byAdding: .month, value: -1, to: now) ?? now
        #expect(StarRedemption.canRedeem(lastRedeemedAt: lastMonth, now: now))

        // The balance is what is left, never negative.
        #expect(StarRedemption.balance(earned: 75, spent: 50) == 25)
        #expect(StarRedemption.balance(earned: 50, spent: 100) == 0)

        // The ladder: 50 buys Plus, 100 buys Pro, 49 buys nothing.
        #expect(StarRedemption.affordableTier(at: 49) == nil)
        #expect(StarRedemption.affordableTier(at: 50) == .plus)
        #expect(StarRedemption.affordableTier(at: 100) == .pro)
    }

    // MARK: The shipped provider

    @Test("The shipped provider has no items, so no star figure is invented")
    func emptyProvider() async throws {
        let items = try await EmptyRewardItemProvider().rewardItems(for: "u1")

        #expect(items.isEmpty)
        #expect(StarRewards.stars(from: items) == 0)
    }

    #if DEBUG
    @Test("The DEBUG samples are labelled, clear 50 stars, and include a Pending and a rejected one")
    func sampleProvider() async throws {
        let items = try await SampleRewardItemProvider().rewardItems(for: "u1")

        // Every sample says so in three places, so a fake balance cannot be mistaken for a real one.
        #expect(items.allSatisfy { $0.isSample })
        #expect(items.allSatisfy { $0.key.hasPrefix("sample:") })
        #expect(items.allSatisfy { $0.title.hasPrefix("[Sample]") })

        // Two perfect quizzes, 25 each — enough to reach the BHD 0.580 Plus coupon.
        #expect(StarRewards.stars(from: items) == 50)
        #expect(items.contains { StarRewards.state(of: $0, at: .now) == .awarded(stars: 25) })
        // One still inside its seven-day window…
        #expect(items.contains { StarRewards.state(of: $0, at: .now) == .pending })
        // …and one averaging 3.4, which earns nothing — its FREE member's 5 is not counted.
        #expect(items.contains { StarRewards.state(of: $0, at: .now) == .rejected })
        #expect(items.contains { item in
            item.ratings.contains { $0.raterPlan == .free }
        }, "a sample shows the free rating that does not count")
    }
    #endif
}
