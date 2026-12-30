//
//  RewardCouponStore.swift
//  StudyForge
//
//  F13 — where a student's reward coupons live, and the seam that hides WHERE.
//
//  WHY WHOLE-LIST WRITES
//  ---------------------
//  The same shape as `SavedCardStore`, and for the same reason: "has this tier been issued yet?" is
//  a property of the SET, so a per-coupon upsert would make every caller perform a read-modify-write
//  that has to know about the other coupons. The store takes the whole list, and the caller hands it
//  a list that already came out of `RewardCouponRules`.
//
//  UID-SCOPED PER CALL, NOT PER INSTANCE
//  -------------------------------------
//  The container is built before anybody has signed in, so a uid cannot be a property of the store.
//  Every method takes the uid it acts for, which is also what keeps one student's coupons invisible
//  to the next person who signs in on the same device.
//
//  WHERE THE ISSUING AND THE SPENDING LIVE
//  ---------------------------------------
//  `issueIfNeeded` and `markUsed` are protocol EXTENSIONS: read, apply a rule, write. Putting them
//  in each store would be the same three lines twice and two chances to disagree about "once per
//  account". The stores stay dumb; the rules stay pure; the two calls that combine them are here.
//

import Foundation

/// Reads and writes a student's reward coupons.
protocol RewardCouponStore: Sendable {

    /// The student's coupons, in the order they were issued.
    func coupons(for uid: String) async throws -> [RewardCoupon]

    /// Replaces the student's coupons with `coupons`.
    ///
    /// Caller-supplied and caller-normalised: `RewardCouponRules` is the one place the "once per
    /// tier" invariant is enforced, and both stores write exactly what they are given.
    func replace(_ coupons: [RewardCoupon], for uid: String) async throws
}

extension RewardCouponStore {

    /// Issues the coupon for `tier` unless this account has already had one.
    ///
    /// - Returns: the coupon just issued, or `nil` when the tier was already issued (or already
    ///   earned and spent, which is the same thing to this rule).
    ///
    /// Nothing is written when there is nothing to issue, so re-reading the stars screen is not a
    /// write to disk on every visit.
    @discardableResult
    func issueIfNeeded(
        _ tier: RewardTier,
        for uid: String,
        at date: Date = .now
    ) async throws -> RewardCoupon? {
        let existing = try await coupons(for: uid)
        guard let updated = RewardCouponRules.issuing(tier, into: existing, at: date) else {
            return nil
        }

        try await replace(updated, for: uid)
        return updated.last
    }

    /// Marks the coupon with `code` spent at `date`.
    ///
    /// Called ONLY after a successful payment: applying a coupon to the order summary spends
    /// nothing, and a decline must leave the coupon usable.
    ///
    /// - Returns: the coupon as stored, or `nil` when no unspent coupon carried that code.
    @discardableResult
    func markUsed(
        _ code: String,
        for uid: String,
        at date: Date = .now
    ) async throws -> RewardCoupon? {
        let existing = try await coupons(for: uid)
        let updated = RewardCouponRules.markingUsed(code, at: date, in: existing)
        guard updated != existing else { return nil }

        try await replace(updated, for: uid)
        return updated.first { $0.code == code }
    }
}

/// Failures from the reward-coupon store, in the app's own vocabulary.
enum RewardCouponStoreError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "reward-coupon-store-failed")
        }
    }
}
