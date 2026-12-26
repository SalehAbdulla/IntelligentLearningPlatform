//
//  RewardCouponsViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for "My stars & coupons": how many stars the account has, how far the
//  next reward is, and the simulated coupons the earned tiers issued.
//
//  WHY THE SCREEN IS WHERE A TIER IS ISSUED
//  ----------------------------------------
//  A coupon is issued when the account HAS the stars, and the only place that knows is a read of the
//  star rule. Doing it here — on load, before the coupons are listed — means the student sees the
//  reward the moment it is earned, and "once per account" is enforced by `RewardCouponRules` rather
//  than by a screen remembering what it did last time.
//
//  WHERE THE STARS COME FROM
//  -------------------------
//  `RewardItemProviding`, which the app implements as `EmptyRewardItemProvider` until ratings are
//  aggregated somewhere. So this screen shows zero stars in a real build and NOT invented ones: a
//  preview or a test passes items, and that is the only way stars appear.
//

import Foundation

@MainActor
@Observable
final class RewardCouponsViewModel {

    // MARK: Bound state

    /// The stars the account has earned, as the rule counts them.
    private(set) var stars = 0

    /// The account's coupons, in the order they were issued.
    private(set) var coupons: [RewardCoupon] = []

    private(set) var state: LoadState<[RewardCoupon]> = .idle

    /// A store failure, kept apart from the load state so a failed write does not blank a screen
    /// that was already showing coupons.
    private(set) var actionError: AppError?

    private let uid: String
    private let items: any RewardItemProviding
    private let store: any RewardCouponStore

    /// The clock the expiry rule reads. Injected so "last month is expired" is asserted against a
    /// pinned date rather than today's machine clock (house rule, CONTRIBUTING §7).
    private let now: () -> Date

    init(
        uid: String,
        items: any RewardItemProviding,
        store: any RewardCouponStore,
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.items = items
        self.store = store
        self.now = now
    }

    // MARK: Derived

    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error ?? actionError }

    /// Where the account sits on the tier ladder.
    var progress: StarProgress { StarRewards.progress(for: stars) }

    /// Whether there is anything to reward yet. Zero stars is the screen's empty state.
    var isEmpty: Bool { stars == 0 && coupons.isEmpty }

    /// The coupons, newest first — the one just issued at the top.
    var listedCoupons: [RewardCoupon] { coupons.sorted { $0.issuedAt > $1.issuedAt } }

    // MARK: Copy

    var title: String { L10n.rewardTitle.string }
    var starsLabel: String { L10n.rewardStarsLabel.string }
    var couponsTitle: String { L10n.rewardCouponsTitle.string }
    var simulatedNote: String { L10n.rewardSimulatedNote.string }
    var emptyTitle: String { L10n.rewardEmptyTitle.string }
    var emptyBody: String { L10n.rewardEmptyBody.string }
    var noCoupons: String { L10n.rewardNoCoupons.string }
    var allUnlocked: String { L10n.rewardAllUnlocked.string }

    /// "49 of 50 stars" — the count against the tier being climbed, or against itself once every
    /// tier is earned, so the sentence never has to say "of nil".
    var progressText: String {
        L10n.rewardProgressOf.string(stars, progress.nextTier?.requiredStars ?? stars)
    }

    /// "1 more to unlock 20% off Plus", or `nil` when everything is unlocked.
    var progressRemaining: String? {
        guard let tier = progress.nextTier else { return nil }
        return L10n.rewardProgressRemaining.string(progress.starsRemaining, tierLine(tier))
    }

    /// "20% off Plus" — one tier, as the student reads it.
    func tierLine(_ tier: RewardTier) -> String {
        L10n.rewardCouponLine.string(tier.percentOff, tier.plan.displayName)
    }

    /// "20% off Plus" — one coupon, read from the coupon rather than from the tier, because the
    /// coupon is what was actually issued.
    func couponLine(_ coupon: RewardCoupon) -> String {
        L10n.rewardCouponLine.string(coupon.percentOff, coupon.plan.displayName)
    }

    /// "Expires 18 Jan 2027" — the coupon's own end date, by the same clock the rules read.
    func expiryLine(_ coupon: RewardCoupon) -> String {
        L10n.rewardCouponExpiry.string(coupon.expiresAt.formatted(date: .abbreviated, time: .omitted))
    }

    /// The badge a spent or lapsed coupon carries, or `nil` while it is still usable.
    ///
    /// Spent beats expired: a coupon used inside its window is history, not a missed opportunity.
    func statusLabel(_ coupon: RewardCoupon) -> String? {
        if coupon.isUsed { return L10n.rewardCouponUsed.string }
        if coupon.isExpired(at: now()) { return L10n.rewardCouponExpired.string }
        return nil
    }

    /// The row as one spoken sentence, so a VoiceOver user hears the discount, the window and the
    /// state instead of three fragments.
    func rowAccessibilityLabel(_ coupon: RewardCoupon) -> String {
        let base = "\(couponLine(coupon)), \(expiryLine(coupon))"
        return statusLabel(coupon).map { "\(base), \($0)" } ?? base
    }

    // MARK: Actions

    /// Reads the stars, issues any tier they have earned, and lists the coupons.
    ///
    /// Idempotent by construction: issuing is a no-op for a tier this account already holds, so a
    /// second visit never adds a second coupon and never writes to disk.
    func load() async {
        state = .loading
        actionError = nil

        do {
            let earnedItems = try await items.rewardItems(for: uid)
            stars = StarRewards.stars(from: earnedItems)

            for tier in RewardTier.reached(at: stars) {
                try await store.issueIfNeeded(tier, for: uid, at: now())
            }

            coupons = try await store.coupons(for: uid)
            state = .loaded(coupons)
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}
