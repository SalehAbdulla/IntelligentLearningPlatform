//
//  InMemoryRewardRatingStore.swift
//  StudyForge
//
//  A `RewardRatingStore` that keeps everything in memory — previews, and every unit test.
//
//  A REAL conformance rather than a stub, mirroring `InMemoryRewardCouponStore`: it reports failures
//  exactly as the file store does, so a screen driven by it behaves as it does in the app.
//

import Foundation

actor InMemoryRewardRatingStore: RewardRatingStore {

    /// Every publication this store knows about, in registration order.
    private var stored: [RewardRating]

    /// When set, every call fails with it until cleared.
    private var failure: RewardRatingStoreError?

    init(seededWith records: [RewardRating] = []) {
        self.stored = records
    }

    // MARK: RewardRatingStore

    func records() async throws -> [RewardRating] {
        try failIfForced()
        return stored
    }

    func replace(_ records: [RewardRating]) async throws {
        try failIfForced()
        stored = records
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: RewardRatingStoreError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
