//
//  StarRedemptionTests.swift
//  StudyForgeTests
//
//  F13 — spending stars. The balance is earned minus spent, a coupon is only offered while the
//  balance covers its tier, and the stars leave on a SUCCESSFUL payment and at no other moment.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Star redemption (F13)")
struct StarRedemptionTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// A contribution worth 25 stars: five Plus raters at 5, no competition window to wait for.
    private func perfect(_ key: String) -> RewardItem {
        RewardItem(
            key: key,
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: (0..<5).map {
                .init(raterUID: "r\($0)-\(key)", stars: 5, raterPlan: .plus)
            },
            title: "Quiz \(key)"
        )
    }

    private func coupon(_ plan: SubscriptionPlan, usedAt: Date? = nil) -> RewardCoupon {
        RewardCoupon(
            id: "coupon-\(plan.rawValue)-\(usedAt == nil ? "live" : "used")",
            code: "STARS-\(plan.rawValue.uppercased())-X29999",
            plan: plan,
            amountFils: RewardTier.tier(for: plan)?.amountFils ?? RewardTier.plus.amountFils,
            issuedAt: now,
            expiresAt: now.addingTimeInterval(30 * 86_400),
            usedAt: usedAt
        )
    }

    @Test("50 stars and a Plus coupon: paying spends them, and the balance is 0")
    func payingWithThePlusCouponSpendsTheStars() async throws {
        let earned = StarRewards.stars(from: [perfect("a"), perfect("b")])
        #expect(earned == 50)

        let live = coupon(.plus)
        let couponStore = InMemoryRewardCouponStore(seededWith: ["u1": [live]])
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)

        let order = try Order.build(
            uid: "u1", plan: .plus, term: .monthly, promo: live.asPromoCode
        )
        let viewModel = PaymentViewModel(
            order: order,
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": []]),
            rewardCoupons: couponStore,
            rewardCoupon: live,
            now: { now }
        )
        viewModel.method = .benefitPay

        await viewModel.pay()
        #expect(viewModel.receipt != nil)

        let stored = try await couponStore.coupons(for: "u1")
        #expect(stored.first?.usedAt == now, "the coupon is marked by its own id")
        #expect(StarRedemption.availableStars(earned: earned, coupons: stored) == 0)
    }

    @Test("A declined payment leaves the stars where they were")
    func declinedPaymentKeepsTheBalance() async throws {
        let earned = StarRewards.stars(from: [perfect("a"), perfect("b")])
        let live = coupon(.plus)
        let couponStore = InMemoryRewardCouponStore(seededWith: ["u1": [live]])
        let gateway = SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        await gateway.forceFailure(.cardDeclined)

        let order = try Order.build(
            uid: "u1", plan: .plus, term: .monthly, promo: live.asPromoCode
        )
        let viewModel = PaymentViewModel(
            order: order,
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": []]),
            rewardCoupons: couponStore,
            rewardCoupon: live,
            now: { now }
        )
        viewModel.method = .benefitPay

        await viewModel.pay()
        #expect(viewModel.failureReason == .cardDeclined)

        let stored = try await couponStore.coupons(for: "u1")
        #expect(stored.first?.usedAt == nil, "nothing was spent")
        #expect(StarRedemption.availableStars(earned: earned, coupons: stored) == 50)
    }

    @Test("100 stars with the Plus coupon spent: the Pro coupon is no longer affordable")
    func spendingPlusLeavesTooFewForPro() {
        let earned = StarRewards.stars(from: [
            perfect("a"), perfect("b"), perfect("c"), perfect("d"),
        ])
        #expect(earned == 100)

        let coupons = [coupon(.plus, usedAt: now), coupon(.pro)]
        let balance = StarRedemption.availableStars(earned: earned, coupons: coupons)
        #expect(balance == 50, "the used Plus coupon consumed its 50")

        // The Pro coupon is unused and unexpired, but 50 stars cannot pay for a 100-star tier.
        #expect(RewardCouponRules.offering(
            for: .pro, in: coupons, at: now, withinBalance: balance
        ) == nil)

        // With the stars still in hand it would be offered — the gate is the balance, nothing else.
        #expect(RewardCouponRules.offering(
            for: .pro, in: coupons, at: now, withinBalance: earned
        ) != nil)
    }

    @Test("A spent or lapsed coupon frees its tier to be issued again")
    func tierCanBeReissued() {
        let spent = [coupon(.plus, usedAt: now)]
        #expect(RewardCouponRules.hasLiveIssuance(.plus, in: spent, at: now) == false)
        #expect(RewardCouponRules.issuing(.plus, into: spent, at: now) != nil)

        // A live one still blocks it, which is what stops two coupons for one reward.
        let live = [coupon(.plus)]
        #expect(RewardCouponRules.issuing(.plus, into: live, at: now) == nil)

        // And two issues of one tier are two different coupons.
        let lapsed = RewardCoupon(
            code: "STARS-PLUS-C44444", plan: .plus,
            amountFils: RewardTier.plus.amountFils,
            issuedAt: now.addingTimeInterval(-60 * 86_400),
            expiresAt: now.addingTimeInterval(-30 * 86_400)
        )
        #expect(lapsed.id != live[0].id, "the id is per issue, not per tier")
        #expect(lapsed.code != live[0].code, "so is the code")
        #expect(RewardCouponRules.issuing(.plus, into: [lapsed], at: now) != nil)
    }
}
