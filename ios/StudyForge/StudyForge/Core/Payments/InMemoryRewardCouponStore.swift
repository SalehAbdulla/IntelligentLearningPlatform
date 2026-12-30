//
//  InMemoryRewardCouponStore.swift
//  StudyForge
//
//  A `RewardCouponStore` that keeps everything in memory — previews, and every unit test.
//
//  A REAL conformance rather than a stub, mirroring `InMemorySavedCardStore`: it scopes by uid and
//  reports failures exactly as the file store does, so a screen driven by it behaves as it does in
//  the app.
//

import Foundation

actor InMemoryRewardCouponStore: RewardCouponStore {

    /// Coupons by uid, in issuance order.
    private var couponsByUser: [String: [RewardCoupon]]

    /// When set, every call fails with it until cleared.
    private var failure: RewardCouponStoreError?

    init(seededWith coupons: [String: [RewardCoupon]] = [:]) {
        self.couponsByUser = coupons
    }

    // MARK: RewardCouponStore

    func coupons(for uid: String) async throws -> [RewardCoupon] {
        try failIfForced()
        return couponsByUser[uid] ?? []
    }

    func replace(_ coupons: [RewardCoupon], for uid: String) async throws {
        try failIfForced()
        couponsByUser[uid] = coupons
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: RewardCouponStoreError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
