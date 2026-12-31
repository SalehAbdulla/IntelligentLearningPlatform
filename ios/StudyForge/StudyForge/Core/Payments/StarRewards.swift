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
//  An item counts when at least its quorum of OTHER Plus or Pro members has rated it and their
//  average is 4.0 or better. The quorum is five, or every other paid member when the group has
//  fewer than six of them, never below three. Its value is the AVERAGE rating × 5, and an account's
//  stars are the sum of its counted items' values with each key counted once — two items sharing a
//  key are the same item seen twice, and the higher value is kept.
//
//  WHY ONLY PAID MEMBERS' RATINGS COUNT
//  ------------------------------------
//  A star is the reward for publishing to the paid community. Counting a free account's rating
//  would let anyone create a second account, rate their own quiz with it, and mint stars that
//  discount a paid plan — the reward would fund its own redemption. The quorum is therefore sized
//  by the number of Plus or Pro members the group actually has besides the author.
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
    ///
    /// `Codable` because `RewardRating` is persisted: a rating is three plain values, so it stores as
    /// itself rather than as a shape invented for the file.
    struct Rating: Equatable, Sendable, Codable {

        /// The account that gave the rating. Compared against `ownerUID` by the quorum rule.
        let raterUID: String

        /// Whole stars, as the rating control captured them.
        let stars: Int

        /// The rater's plan at the time of rating.
        ///
        /// Carried because only a Plus or Pro member's opinion counts: a free account's rating is
        /// dropped the same way the author's own is, and for the same reason — it cannot be
        /// evidence that the paid community valued the work.
        let raterPlan: SubscriptionPlan

        init(raterUID: String, stars: Int, raterPlan: SubscriptionPlan) {
            self.raterUID = raterUID
            self.stars = stars
            self.raterPlan = raterPlan
        }
    }

    /// The item's stable identity — the same key in two places is the same item.
    let key: String

    /// The account that owns the item. Its own rating is not counted toward the quorum.
    let ownerUID: String

    /// Plus and Pro members in the item's group, other than its author.
    ///
    /// The quorum is sized from THIS number, not from how many people happened to rate: "five
    /// ratings" is only a fair bar when five people exist to give them, and in a group of four the
    /// contribution would otherwise be unratable no matter how good it was.
    let otherPaidMembers: Int

    /// Other people who must have rated the item before it counts.
    ///
    /// Derived, so the quorum cannot be a number a caller typed that disagrees with the group it
    /// says it has. Five normally, everybody else in a smaller group, and never below three — a
    /// two-person group can never qualify, which is the point.
    var requiredRaters: Int { StarRewards.requiredRaters(otherMembers: otherPaidMembers) }

    /// Every rating the item carries, in the order they were given. The LAST rating from one rater
    /// is the one that counts — a student changing their mind replaces their answer rather than
    /// adding a second vote.
    let ratings: [Rating]

    /// What the contribution is called on screen — the quiz's title, as its author published it.
    ///
    /// Empty when the caller has nothing to name it with, which is what a sample item and a bare
    /// test fixture look like.
    let title: String

    /// When the competition the item ran in ended, or `nil` when it never ran one.
    ///
    /// The rating window closes seven days after this, and never before the quorum is in — see
    /// `StarRewards.state(of:at:)`.
    let competitionEndedAt: Date?

    /// When the item was published, when the caller knows it.
    ///
    /// Carried because a contribution with no competition has no other date to be placed by, and the
    /// progress card reports what the account earned THIS MONTH — a figure that needs a month. The
    /// star rule itself never reads it.
    let publishedAt: Date?

    /// Whether this is a DEBUG sample rather than a real contribution.
    ///
    /// Every sample is labelled and every screen that shows one says so: a fake star balance that
    /// looked real would be the one thing this feature must never ship.
    let isSample: Bool

    var id: String { key }

    init(
        key: String,
        ownerUID: String,
        otherPaidMembers: Int,
        ratings: [Rating] = [],
        title: String = "",
        competitionEndedAt: Date? = nil,
        publishedAt: Date? = nil,
        isSample: Bool = false
    ) {
        self.key = key
        self.ownerUID = ownerUID
        self.otherPaidMembers = otherPaidMembers
        self.ratings = ratings
        self.title = title
        self.competitionEndedAt = competitionEndedAt
        self.publishedAt = publishedAt
        self.isSample = isSample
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
/// The stars, the plan and the amount live together so the screen, the checkout and the coupon
/// cannot disagree about what 50 stars buys.
enum RewardTier: String, Sendable, CaseIterable, Identifiable {

    /// 50 stars — BHD 0.580 off Plus.
    case plus

    /// 100 stars — BHD 1.500 off Pro.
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

    /// The FIXED amount the coupon takes off, in fils — BHD 0.580 and BHD 1.500.
    ///
    /// An amount rather than a percentage, and the same one for both billing terms: the tier
    /// publishes its reward in money, so a monthly and an annual purchase of the same plan are
    /// discounted by the same figure. Kept per tier so one can move without the other, and so the
    /// copy reads the number from here instead of typing it again.
    var amountFils: Int {
        switch self {
        case .plus: 580
        case .pro: 1_500
        }
    }

    /// The lowest tier still out of reach at `stars`, or `nil` once every tier is earned.
    static func next(after stars: Int) -> RewardTier? {
        allCases.first { $0.requiredStars > stars }
    }

    /// The tier that rewards `plan`, when one exists — the reverse of `plan`.
    static func tier(for plan: SubscriptionPlan) -> RewardTier? {
        allCases.first { $0.plan == plan }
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

    /// The ratings that count for `item`: the owner's own dropped, only Plus or Pro members
    /// counted, and only the last rating from each rater kept.
    ///
    /// Order follows the first appearance of a rater, so the result is stable — a `Set` would give
    /// the same total but a different array on every call, and an array is what a test reads.
    static func countedRatings(of item: RewardItem) -> [RewardItem.Rating] {
        var latest: [String: RewardItem.Rating] = [:]
        var order: [String] = []

        for rating in item.ratings
        where rating.raterUID != item.ownerUID && rating.raterPlan.isPaid {
            if latest[rating.raterUID] == nil { order.append(rating.raterUID) }
            // Assigning on every pass is what makes the LAST rating win.
            latest[rating.raterUID] = rating
        }

        return order.compactMap { latest[$0] }
    }

    /// What `item` is worth in stars, or `nil` when it does not count.
    ///
    /// The value is the AVERAGE rating × 5, rounded to the nearest whole, capped at 25 — never the
    /// sum. A sum would pay more for a quiz twenty people rated badly than for one five rated
    /// perfectly, and one contribution would be able to clear the whole 50-star tier on its own.
    ///
    /// The two refusals are separate guards rather than one compound condition, so the reason an
    /// item was rejected is visible in the order the rule states it: not enough raters, average too
    /// low. A group with fewer than three other paid members cannot reach the floor of three, which
    /// is how "one friend cannot buy you stars" is enforced without a third guard.
    static func value(of item: RewardItem) -> Int? {
        let counted = countedRatings(of: item)
        guard counted.count >= item.requiredRaters else { return nil }

        let total = counted.reduce(0) { $0 + $1.stars }
        guard total >= counted.count * qualifyingAverage else { return nil }

        return value(average: Double(total) / Double(counted.count))
    }

    /// What a contribution averaging `average` is worth, or `nil` when it is below the bar.
    ///
    /// The same arithmetic `value(of:)` applies once the quorum and the sum check are out of the way,
    /// exposed on its own so a screen can answer "what does 4.5 earn?" from the RULE rather than from
    /// a table of four hand-typed numbers that would silently go stale the day the scale moves.
    static func value(average: Double) -> Int? {
        guard average >= Double(qualifyingAverage) else { return nil }
        return min(
            maxStarsPerContribution,
            Int((average * Double(starsPerAveragePoint)).rounded())
        )
    }

    /// The most one contribution may be worth: five stars × five.
    static let maxStarsPerContribution = 25

    /// Stars per point of average rating — `5`, because the rating scale is five stars wide.
    ///
    /// Derived from `maxStarsPerContribution` rather than typed as `5`, so the two cannot drift:
    /// a perfect average is worth exactly the cap and nothing more.
    static let starsPerAveragePoint = maxStarsPerContribution / 5

    /// The other members who must rate a contribution, given how many Plus or Pro members the
    /// group has besides its author.
    ///
    /// Five normally. In a group of fewer than six paid members, everybody else must rate — but
    /// never fewer than three, so a two-person group cannot reward itself with one friend's
    /// opinion.
    static func requiredRaters(otherMembers: Int) -> Int {
        otherMembers < 5 ? max(3, otherMembers) : 5
    }

    /// The instant the rating window closes: SEVEN days after the competition ended.
    ///
    /// `nil` when the item has no competition behind it, which is also when no window is running.
    static func closesAt(_ item: RewardItem, calendar: Calendar = .current) -> Date? {
        guard let ended = item.competitionEndedAt else { return nil }
        return calendar.date(byAdding: .day, value: ratingWindowDays, to: ended)
    }

    /// How long the window stays open after the competition ends.
    static let ratingWindowDays = 7

    /// Where one contribution stands.
    enum ContributionState: Equatable, Sendable {

        /// Not finished: the seven days have not passed, or the quorum is not in yet. The screen
        /// shows "Pending" and nothing is awarded — including stars that would arrive later.
        case pending

        /// Closed and counted, worth `stars`.
        case awarded(stars: Int)

        /// Closed, and it did not earn anything: too few raters, or an average under 4.
        case rejected
    }

    /// Where `item` stands at `now`.
    ///
    /// The window closes at the LATER of the seven days and the quorum: a competition that ended
    /// five days ago with ratings still coming in is not finished, and closing it early would deny
    /// the contribution its last raters.
    static func state(
        of item: RewardItem,
        at now: Date,
        calendar: Calendar = .current
    ) -> ContributionState {
        let counted = countedRatings(of: item)
        let quorumIn = item.requiredRaters > 0 && counted.count >= item.requiredRaters

        // No competition behind it means no window to wait for: the ratings are what they are, so
        // the contribution is closed from the moment it exists. Only a dated competition pends.
        let closed = item.competitionEndedAt == nil
            || (closesAt(item, calendar: calendar).map { now >= $0 } ?? false)

        guard closed && quorumIn else { return .pending }

        guard let stars = value(of: item) else { return .rejected }
        return .awarded(stars: stars)
    }

    /// The account's stars: each key counted once, at the higher of its values, and only for
    /// contributions that have CLOSED.
    ///
    /// Two `RewardItem`s with the same key are the same item seen twice, so adding both would pay
    /// twice for one piece of work. The maximum rather than the first or the last, because a later
    /// read holding MORE ratings is the more complete answer.
    ///
    /// A pending contribution is excluded rather than counted early: a student whose quiz is still
    /// collecting ratings has not earned them yet, and a balance that dropped back when the window
    /// closed would be worse than one that arrives a week late.
    static func stars(
        from items: [RewardItem],
        at now: Date = .now,
        calendar: Calendar = .current
    ) -> Int {
        var best: [String: Int] = [:]

        for item in items {
            guard case .awarded(let value) = state(of: item, at: now, calendar: calendar) else {
                continue
            }
            best[item.key] = max(best[item.key] ?? 0, value)
        }

        return best.values.reduce(0, +)
    }

    /// The stars ATTRIBUTED to the calendar month `now` falls in.
    ///
    /// A contribution is placed in a month by the instant it finished: the close of its seven-day
    /// window when it ran in a competition, and its publication date otherwise. That is the month the
    /// student saw the stars appear, which is what a card headed "Earned this month" has to mean.
    ///
    /// A contribution with neither date cannot be placed in a month at all, so it is left out rather
    /// than guessed at — and two items sharing a key are still one item, at the higher value.
    static func stars(
        from items: [RewardItem],
        earnedInMonthOf now: Date,
        calendar: Calendar = .current
    ) -> Int {
        var best: [String: Int] = [:]

        for item in items {
            guard case .awarded(let value) = state(of: item, at: now, calendar: calendar) else {
                continue
            }
            guard let placed = closesAt(item, calendar: calendar) ?? item.publishedAt,
                  calendar.isDate(placed, equalTo: now, toGranularity: .month) else { continue }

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

// MARK: - Redemption

/// Spending stars: the balance carries over, one redemption a calendar month, and the stars leave
/// only when the money actually moves.
///
/// Three rules in one place because each is one a screen could get wrong on its own: a balance that
/// reset would punish a student for not spending, a second redemption in a month would empty the
/// ladder, and deducting at the Apply tap would take stars for a payment that then declined.
enum StarRedemption {

    /// The stars still available, after everything already spent. Carries over — nothing expires.
    static func balance(earned: Int, spent: Int) -> Int {
        max(0, earned - spent)
    }

    /// Whether a redemption is allowed now: none has been made in this calendar month yet.
    static func canRedeem(
        lastRedeemedAt: Date?,
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        guard let lastRedeemedAt else { return true }
        return !calendar.isDate(lastRedeemedAt, equalTo: now, toGranularity: .month)
    }

    /// The stars already consumed: the tier cost of every USED coupon.
    ///
    /// Spending is recorded by the coupon itself, so this cannot drift from the list the screen
    /// shows — a coupon marked used on a successful payment is the same fact read two ways.
    static func spentStars(_ coupons: [RewardCoupon]) -> Int {
        coupons
            .filter(\.isUsed)
            .reduce(0) { $0 + (RewardTier.tier(for: $1.plan)?.requiredStars ?? 0) }
    }

    /// The stars the account may still spend: everything earned, minus what used coupons consumed.
    static func availableStars(earned: Int, coupons: [RewardCoupon]) -> Int {
        balance(earned: earned, spent: spentStars(coupons))
    }

    /// The most valuable tier the balance can pay for, or `nil` when none is affordable.
    static func affordableTier(at balance: Int) -> RewardTier? {
        RewardTier.reached(at: balance).last
    }
}

// MARK: - Samples (DEBUG only)

#if DEBUG
/// Clearly-labelled sample contributions, so the star rule and the reward screens are demonstrable
/// while the rating store does not exist.
///
/// COLLECTING RATINGS IS NOT BUILT HERE. It belongs with the group and quiz authoring work (F16 /
/// F05), and until it lands the app ships `EmptyRewardItemProvider` — a sample that read as real
/// would be exactly the invented star balance this feature must never show a student.
///
/// The set exercises every arm at once: two perfect quizzes (25 + 25 = 50 stars, enough to claim
/// the BHD 0.580 Plus coupon), one still PENDING inside its seven-day window, and one averaging
/// 3.4 so it earns nothing — with a FREE member's five-star rating sitting in its list to show that
/// only Plus and Pro ratings are counted.
struct SampleRewardItemProvider: RewardItemProviding {

    func rewardItems(for uid: String) async throws -> [RewardItem] {
        let closedLongAgo = Date.now.addingTimeInterval(-8 * 86_400)   // window has closed
        let stillOpen = Date.now.addingTimeInterval(-2 * 86_400)       // window is still running

        func sample(
            _ key: String,
            _ title: String,
            ratings: [(stars: Int, plan: SubscriptionPlan)],
            ended: Date
        ) -> RewardItem {
            RewardItem(
                key: "sample:\(key)",
                ownerUID: uid,
                // A full-size group, so the quorum is the ordinary five.
                otherPaidMembers: 6,
                ratings: ratings.enumerated().map {
                    .init(
                        raterUID: "sample-rater-\($0.offset)",
                        stars: $0.element.stars,
                        raterPlan: $0.element.plan
                    )
                },
                title: "[Sample] \(title)",
                competitionEndedAt: ended,
                isSample: true
            )
        }

        let perfect = Array(repeating: (stars: 5, plan: SubscriptionPlan.plus), count: 5)

        return [
            sample("quiz-cell-biology", "Cell biology quiz", ratings: perfect,
                   ended: closedLongAgo),
            sample("quiz-cell-biology-r2", "Cell biology quiz, round 2", ratings: perfect,
                   ended: closedLongAgo),
            sample("quiz-genetics", "Genetics quiz (ratings still open)", ratings: perfect,
                   ended: stillOpen),
            // 3.4 across the five PAID raters, so it earns nothing. The sixth row is a free
            // member's five: it is in the list and it is not counted, which is the difference
            // between 3.4 and 3.67.
            sample(
                "quiz-ecosystems",
                "Ecosystems quiz",
                ratings: [
                    (3, .plus), (3, .pro), (4, .plus), (3, .plus), (4, .pro), (5, .free),
                ],
                ended: closedLongAgo
            ),
        ]
    }
}
#endif

