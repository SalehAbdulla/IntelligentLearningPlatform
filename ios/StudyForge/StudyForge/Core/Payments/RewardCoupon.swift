//
//  RewardCoupon.swift
//  StudyForge
//
//  F13 — the simulated reward coupon: what a reward tier hands the student, and the rules that keep
//  a list of them honest.
//
//  WHY IT IS MODELLED AS A MONEY-BEARING VALUE AND STILL SIMULATED
//  --------------------------------------------------------------
//  A coupon is `percentOff`, a plan and a window — the same shape as `PromoCode`, and applied
//  through one at checkout so the order and the VAT arithmetic do not have a second path. What it
//  is NOT is a real voucher: there is no issuing authority, no code a shop would honour and no
//  server that knows it exists, which is why every screen that shows one says so.
//
//  WHY "ONCE PER ACCOUNT" IS READ OFF THE LIST RATHER THAN A SECOND FLAG
//  -------------------------------------------------------------------
//  A tier is issued once for an account. That fact is already implied by the list itself — one
//  coupon per tier — so a separate "issued" marker would be a second copy of it that could
//  disagree. `RewardCouponRules.hasIssued` reads the coupons, and a used or expired coupon still
//  counts as issued: the reward was handed out, and re-issuing after expiry would be a reward that
//  renews itself.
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

    /// The code the coupon applies as — the label the order summary and the receipt carry.
    ///
    /// Derived from the tier so it is stable and readable ("STARS-PLUS"), and so two coupons for
    /// one account can never share a code. Already upper-cased, which is the form `PromoCode`
    /// stores.
    static func code(for tier: RewardTier) -> String {
        "STARS-\(tier.plan.rawValue.uppercased())"
    }

    let code: String
    let plan: SubscriptionPlan

    /// Whole percent off, clamped at construction like `PromoCode`'s.
    let percentOff: Int

    let issuedAt: Date
    let expiresAt: Date

    /// When the coupon was spent, or `nil` while it is still usable. The ONLY marker of use: a
    /// coupon is spent by a successful payment, never by being applied to a summary.
    var usedAt: Date?

    var id: String { code }

    init(
        code: String,
        plan: SubscriptionPlan,
        percentOff: Int,
        issuedAt: Date,
        expiresAt: Date,
        usedAt: Date? = nil
    ) {
        self.code = code
        self.plan = plan
        self.percentOff = max(0, min(100, percentOff))
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.usedAt = usedAt
    }

    /// A coupon for `tier`, issued now and good for `validityDays`.
    ///
    /// The code comes from the tier and the percentage from the tier, so a coupon cannot be built
    /// that discounts something other than what its tier states.
    init(tier: RewardTier, issuedAt: Date, calendar: Calendar = .current) {
        self.init(
            code: Self.code(for: tier),
            plan: tier.plan,
            percentOff: tier.percentOff,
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
    /// numbers. A second discount type would be a second arithmetic to keep right.
    var asPromoCode: PromoCode {
        PromoCode(code: code, percentOff: percentOff)
    }
}

// MARK: - Rules

/// The rules that keep a LIST of reward coupons coherent. Pure functions, so the invariants are
/// asserted in a test instead of trusted to every caller.
enum RewardCouponRules {

    /// The coupon checkout may offer for `plan`: unused, unexpired and for that plan.
    ///
    /// One coupon rather than a list because a checkout applies at most one discount, so offering
    /// two would be a choice the screen cannot express. The earliest usable coupon wins, which is
    /// the one most at risk of expiring unused.
    static func offering(
        for plan: SubscriptionPlan,
        in coupons: [RewardCoupon],
        at date: Date
    ) -> RewardCoupon? {
        coupons.first { $0.plan == plan && $0.isAvailable(at: date) }
    }

    /// Whether this account has already been given the tier's coupon — used, expired or not.
    static func hasIssued(_ tier: RewardTier, in coupons: [RewardCoupon]) -> Bool {
        coupons.contains { $0.plan == tier.plan }
    }

    /// The list with the tier's coupon appended, or `nil` when this account has already had one.
    ///
    /// `nil` rather than the unchanged list so a caller can tell "nothing to write" from "written",
    /// and so a repeated read of the stars screen does not re-save the same coupons on every visit.
    static func issuing(
        _ tier: RewardTier,
        into coupons: [RewardCoupon],
        at date: Date,
        calendar: Calendar = .current
    ) -> [RewardCoupon]? {
        guard !hasIssued(tier, in: coupons) else { return nil }

        var result = coupons
        result.append(RewardCoupon(tier: tier, issuedAt: date, calendar: calendar))
        return result
    }

    /// The list with `code` marked spent at `date`.
    ///
    /// Only the first coupon with that code is touched, and only if it is still unspent: spending a
    /// coupon twice must not move the original timestamp, which is the record of when the reward
    /// was actually used.
    static func markingUsed(_ code: String, at date: Date, in coupons: [RewardCoupon]) -> [RewardCoupon] {
        var result = coupons
        guard let index = result.firstIndex(where: { $0.code == code && $0.usedAt == nil }) else {
            return result
        }
        result[index].usedAt = date
        return result
    }
}
