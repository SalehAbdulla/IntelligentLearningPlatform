//
//  RewardCoupon.swift
//  StudyForge
//
//  F13 — the simulated reward coupon: what a reward tier hands the student, and the rules that keep
//  a list of them honest.
//
//  WHY IT IS MODELLED AS A MONEY-BEARING VALUE AND STILL SIMULATED
//  --------------------------------------------------------------
//  A coupon is a fixed amount off, a plan and a window — applied as a `PromoCode` at checkout so
//  the order and the VAT arithmetic do not have a second path. What it is NOT is a real voucher:
//  there is no issuing authority, no code a shop would honour and no server that knows it exists,
//  which is why every screen that shows one says so.
//
//  WHY EACH ISSUE CARRIES ITS OWN RANDOM CODE
//  ------------------------------------------
//  The code is what the student reads and types at checkout, so it has to identify ONE coupon
//  rather than a tier: a tier can be earned again after its coupon is spent or lapses, and
//  "STARS-PLUS-7K3M9Q" therefore says which of the two Plus coupons is meant. The code is unique
//  per issue and does not change while that coupon is usable — a code that moved under the
//  student's fingers would be a discount they could never enter.
//
//  WHY "ONCE PER ACCOUNT" IS READ OFF THE LIST RATHER THAN A SECOND FLAG
//  -------------------------------------------------------------------
//  A tier is issued once while its coupon is LIVE. That fact is already implied by the list itself,
//  so a separate "issued" marker would be a second copy of it that could disagree.
//  `RewardCouponRules.hasLiveIssuance` reads the coupons: a spent or lapsed coupon does not block a
//  new issue, because the reward was consumed and the student has earned the tier again.
//

import Foundation

/// One reward coupon, as it is shown and stored.
///
/// `Codeable` because the file store writes it; nothing here is secret, and nothing here is money
/// the app can spend without a gateway.
struct RewardCoupon: Identifiable, Equatable, Sendable, Codable {

    /// How long a coupon stays usable after it is issued.
    ///
    /// Thirty days, counted in CALENDAR days so a coupon issued before a daylight-saving change
    /// does not expire an hour early on the last day.
    static let validityDays = 30

    /// The characters a generated suffix is drawn from.
    ///
    /// The digits and capitals that cannot be misread for one another: `0` and `O`, and `1` and
    /// `I`, are absent by construction rather than by a filter somebody has to remember. What is
    /// left is 32 symbols — 2…9 and A…Z without I and O.
    static let codeAlphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

    /// Characters after the plan in a generated code.
    static let codeSuffixLength = 6

    /// The readable part of a code, which names the tier it discounts — `STARS-PRO`.
    static func codePrefix(for tier: RewardTier) -> String {
        "STARS-\(tier.plan.rawValue.uppercased())"
    }

    /// A code for `tier` that no coupon in `codes` already carries — `STARS-PRO-7K3M9Q`.
    ///
    /// The caller supplies the generator, so the app draws from
    /// `SystemRandomNumberGenerator` and a test can pin the alphabet and the shape instead of
    /// hoping. Uniqueness is enforced against `codes` rather than assumed: 32⁶ ≈ 1.07 billion
    /// draws make a clash vanishingly unlikely, and the loop makes it impossible. The suffix
    /// grows if eight consecutive draws collide, so the search always terminates.
    static func generateCode<R: RandomNumberGenerator>(
        for tier: RewardTier,
        avoiding codes: Set<String> = [],
        using generator: inout R
    ) -> String {
        let prefix = codePrefix(for: tier)

        var length = codeSuffixLength
        while length <= codeSuffixLength * 4 {
            for _ in 0..<8 {
                let code = "\(prefix)-\(randomSuffix(length, using: &generator))"
                if !codes.contains(code) { return code }
            }
            length += codeSuffixLength
        }

        // Unreachable in practice (32⁶ codes against 32 draws). Returning one more draw rather
        // than trapping keeps a simulated coupon from taking the app down.
        return "\(prefix)-\(randomSuffix(codeSuffixLength * 4, using: &generator))"
    }

    /// `length` characters from `codeAlphabet`.
    private static func randomSuffix<R: RandomNumberGenerator>(
        _ length: Int,
        using generator: inout R
    ) -> String {
        let characters = Array(codeAlphabet)
        var suffix = ""
        suffix.reserveCapacity(length)
        for _ in 0..<length {
            suffix.append(characters[Int.random(in: 0..<characters.count, using: &generator)])
        }
        return suffix
    }

    /// The coupon's UNIQUE identity.
    ///
    /// One per ISSUE, not one per tier: a tier can be issued again after its coupon is used or
    /// lapses, so "STARS-PLUS" can appear twice in an account's list and the two are different
    /// rewards. Marking one spent therefore has to name the coupon, not the tier — otherwise the
    /// first unspent row wins and a lapsed coupon gets marked instead of the live one.
    let id: String

    /// The code the coupon applies as — what the student reads on the stars screen and types at
    /// checkout. Already upper-cased, which is the form `PromoCode` stores.
    let code: String

    let plan: SubscriptionPlan

    /// The FIXED amount the coupon takes off, in fils.
    ///
    /// Not a percentage: the tier publishes its value in money, so the same coupon is worth the
    /// same amount on the monthly price and on the annual one.
    let amountFils: Int

    let issuedAt: Date
    let expiresAt: Date

    /// When the coupon was spent, or `nil` while it is still usable. The ONLY marker of use: a
    /// coupon is spent by a successful payment, never by being applied to a summary.
    var usedAt: Date?

    init(
        id: String = UUID().uuidString,
        code: String,
        plan: SubscriptionPlan,
        amountFils: Int,
        issuedAt: Date,
        expiresAt: Date,
        usedAt: Date? = nil
    ) {
        self.id = id
        self.code = code
        self.plan = plan
        self.amountFils = max(0, amountFils)
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.usedAt = usedAt
    }

    /// A coupon for `tier`, issued now, good for `validityDays` and carrying a fresh random code.
    ///
    /// The amount and the plan come from the tier, so a coupon cannot be built that discounts
    /// something other than what its tier states.
    init(tier: RewardTier, issuedAt: Date, calendar: Calendar = .current) {
        var generator = SystemRandomNumberGenerator()
        self.init(tier: tier, issuedAt: issuedAt, calendar: calendar, using: &generator)
    }

    /// The same, with the generator supplied — the seam that lets a test pin the code's shape.
    init<R: RandomNumberGenerator>(
        tier: RewardTier,
        issuedAt: Date,
        calendar: Calendar = .current,
        using generator: inout R
    ) {
        self.init(
            code: Self.generateCode(for: tier, using: &generator),
            plan: tier.plan,
            amountFils: tier.amountFils,
            issuedAt: issuedAt,
            expiresAt: Self.expiry(from: issuedAt, calendar: calendar)
        )
    }

    /// `issuedAt` plus `validityDays`, falling back to a flat 30 × 24 h if the calendar cannot do
    /// the arithmetic rather than leaving a coupon with no end date.
    static func expiry(from issuedAt: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: validityDays, to: issuedAt)
            ?? issuedAt.addingTimeInterval(TimeInterval(validityDays) * 24 * 60 * 60)
    }
}

// MARK: - State

extension RewardCoupon {

    /// Whether the coupon has been spent.
    var isUsed: Bool { usedAt != nil }

    /// Whether the window has closed at `date`.
    ///
    /// Expired AT the boundary rather than a second later: a coupon whose expiry instant has
    /// arrived is out of time, and the alternative is a coupon that is valid for one extra instant
    /// nobody can explain.
    func isExpired(at date: Date) -> Bool {
        date >= expiresAt
    }

    /// Whether the coupon can still discount a checkout: unused and inside its window.
    func isAvailable(at date: Date) -> Bool {
        !isUsed && !isExpired(at: date)
    }

    /// The coupon as the discount checkout already understands.
    ///
    /// This is the whole integration: a reward coupon IS a promo code by the time the order is
    /// priced, so `Order.build`, the discount row and the VAT portion keep one path and one set of
    /// numbers. It is a FIXED-amount code, so its value is the same on the monthly price and on the
    /// annual one.
    var asPromoCode: PromoCode {
        PromoCode(code: code, fixedFils: amountFils)
    }
}

// MARK: - Persistence

extension RewardCoupon {

    /// Named explicitly so the tolerant decode below cannot depend on a synthesized set.
    ///
    /// `amountFils` is the field a coupon is stored with now. `percentOff` is NOT listed: a coupon
    /// written by an earlier build carries it, an unknown key is simply ignored by the decoder, and
    /// its percentage is superseded by the tier's fixed amount — which is what keeps a saved coupon
    /// readable instead of making the whole list fail to decode.
    private enum CodingKeys: String, CodingKey {
        case id, code, plan, amountFils, issuedAt, expiresAt, usedAt
    }

    /// Decoded tolerantly. Two shapes have to keep reading:
    ///
    ///  · a coupon written before ids existed, which gets one derived from its code and issue date
    ///    — unique for one issue, and stable across reads, which is all marking-used needs;
    ///  · a coupon written when the value was a percentage, which is re-read at its tier's current
    ///    fixed amount. A star coupon is a reward for a tier, and the tier is what says what it is
    ///    worth now.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        code = try container.decode(String.self, forKey: .code)
        plan = try container.decode(SubscriptionPlan.self, forKey: .plan)
        issuedAt = try container.decode(Date.self, forKey: .issuedAt)
        expiresAt = try container.decode(Date.self, forKey: .expiresAt)
        usedAt = try container.decodeIfPresent(Date.self, forKey: .usedAt)
        id = try container.decodeIfPresent(String.self, forKey: .id)
            ?? "\(code)#\(Int(issuedAt.timeIntervalSince1970))"
        amountFils = try container.decodeIfPresent(Int.self, forKey: .amountFils)
            ?? RewardTier.tier(for: plan)?.amountFils
            ?? 0
    }
}

// MARK: - Rules

/// The rules that keep a LIST of reward coupons coherent. Pure functions, so the invariants are
/// asserted in a test instead of trusted to every caller.
enum RewardCouponRules {

    /// The coupon checkout may offer for `plan`: unused, unexpired, for that plan, and affordable.
    ///
    /// One coupon rather than a list because a checkout applies at most one discount, so offering
    /// two would be a choice the screen cannot express. The earliest usable coupon wins, which is
    /// the one most at risk of expiring unused.
    ///
    /// - Parameter balance: the stars the account may still spend. A coupon is offered only when the
    ///   balance still covers its tier — an outstanding coupon whose stars were spent on another
    ///   reward is not a discount the student has any more. Defaults to unbounded for a caller that
    ///   has no balance to compare (a pure rule test, or a preview).
    static func offering(
        for plan: SubscriptionPlan,
        in coupons: [RewardCoupon],
        at date: Date,
        withinBalance balance: Int = .max
    ) -> RewardCoupon? {
        coupons.first { coupon in
            guard coupon.plan == plan, coupon.isAvailable(at: date) else { return false }
            let cost = RewardTier.tier(for: coupon.plan)?.requiredStars ?? 0
            return balance >= cost
        }
    }

    /// Whether this account has EITHER been given the tier's coupon — used, expired or not.
    static func hasIssued(_ tier: RewardTier, in coupons: [RewardCoupon]) -> Bool {
        coupons.contains { $0.plan == tier.plan }
    }

    /// Whether the tier's coupon is still LIVE — issued, unspent and inside its window.
    ///
    /// This is the one that blocks a new issue: a coupon that was spent or has lapsed is history, and
    /// the tier becomes issuable again as soon as the balance covers it.
    static func hasLiveIssuance(
        _ tier: RewardTier,
        in coupons: [RewardCoupon],
        at date: Date
    ) -> Bool {
        coupons.contains { $0.plan == tier.plan && $0.isAvailable(at: date) }
    }

    /// The list with the tier's coupon appended, or `nil` when the tier is already live.
    ///
    /// `nil` rather than the unchanged list so a caller can tell "nothing to write" from "written",
    /// and so a repeated read of the stars screen does not re-save the same coupons on every visit.
    ///
    /// The code is fresh and unused, drawn as the coupon is made: the same coupon keeps its code for
    /// as long as it is usable, and only a NEW issue — after the previous one was spent or lapsed —
    /// mints another.
    static func issuing(
        _ tier: RewardTier,
        into coupons: [RewardCoupon],
        at date: Date,
        calendar: Calendar = .current
    ) -> [RewardCoupon]? {
        var generator = SystemRandomNumberGenerator()
        return issuing(tier, into: coupons, at: date, calendar: calendar, using: &generator)
    }

    /// The same rule with the generator supplied, so a test can pin the code's shape.
    static func issuing<R: RandomNumberGenerator>(
        _ tier: RewardTier,
        into coupons: [RewardCoupon],
        at date: Date,
        calendar: Calendar = .current,
        using generator: inout R
    ) -> [RewardCoupon]? {
        // A LIVE coupon blocks re-issuing; a spent or lapsed one does not, which is what lets the
        // tier come back once the balance has been earned again.
        guard !hasLiveIssuance(tier, in: coupons, at: date) else { return nil }

        var result = coupons
        result.append(RewardCoupon(
            code: RewardCoupon.generateCode(
                for: tier,
                avoiding: Set(coupons.map(\.code)),
                using: &generator
            ),
            plan: tier.plan,
            amountFils: tier.amountFils,
            issuedAt: date,
            expiresAt: RewardCoupon.expiry(from: date, calendar: calendar)
        ))
        return result
    }

    /// The account's coupon carrying `code`, usable or not, or `nil`.
    ///
    /// The ONE place a typed code is matched against a coupon list, and it is matched against THIS
    /// account's list — so a code belonging to somebody else simply is not here and is refused as
    /// an unknown code. The comparison is on the normalised text, because the student may type it
    /// in any case.
    static func matching(_ code: String, in coupons: [RewardCoupon]) -> RewardCoupon? {
        let normalised = PromoCode.normalise(code)
        guard !normalised.isEmpty else { return nil }
        return coupons.first { $0.code == normalised }
    }

    /// The most valuable coupon the account may still spend, or `nil` when none is affordable.
    ///
    /// "Most valuable" rather than "first issued": a student with both tiers in hand is being told
    /// what they hold, and the Pro coupon is the bigger one. Ties keep the earlier issue, so the
    /// answer is stable.
    static func best(
        in coupons: [RewardCoupon],
        at date: Date,
        withinBalance balance: Int = .max
    ) -> RewardCoupon? {
        coupons
            .filter { coupon in
                guard coupon.isAvailable(at: date) else { return false }
                let cost = RewardTier.tier(for: coupon.plan)?.requiredStars ?? 0
                return balance >= cost
            }
            .max { $0.amountFils < $1.amountFils }
    }

    /// The list with one coupon marked spent at `date`.
    ///
    /// `key` matches the coupon's unique `id` first, falling back to its `code` so a caller that only
    /// knows the tier still works. Either way only an UNSENT coupon is touched: spending one twice
    /// must not move the original timestamp, which is the record of when the reward was used.
    static func markingUsed(
        _ key: String,
        at date: Date,
        in coupons: [RewardCoupon]
    ) -> [RewardCoupon] {
        var result = coupons
        guard let index = result.firstIndex(where: {
            ($0.id == key || $0.code == key) && $0.usedAt == nil
        }) else {
            return result
        }
        result[index].usedAt = date
        return result
    }
}
