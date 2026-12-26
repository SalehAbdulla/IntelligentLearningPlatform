//
//  RewardCouponTests.swift
//  StudyForgeTests
//
//  F13 — the simulated reward coupons: the 30-day window, "once per account", the offer the checkout
//  makes, the exclusivity with a typed code, and the one property the whole feature rests on — a
//  coupon is spent by a SUCCESSFUL payment and by nothing earlier.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Reward coupons (F13)")
@MainActor
struct RewardCouponTests {

    /// Mid-month so no time zone can move the window across a month boundary.
    private var now: Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 19))!
    }

    private func card() -> SavedCard {
        SavedCard(
            brand: "Visa",
            last4: "4242",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Student",
            isDefault: true
        )
    }

    /// An item worth exactly `total` stars, so a stars figure in this suite is a number and not a
    /// coincidence. See `StarRewardsTests` for the rule itself.
    private func worth(_ total: Int, key: String) -> RewardItem {
        var ratings = Array(repeating: 5, count: total / 5)
        let remainder = total % 5
        if remainder > 0 { ratings.append(remainder) }

        return RewardItem(
            key: key,
            ownerUID: "u1",
            requiredRaters: ratings.count,
            ratings: ratings.enumerated().map {
                RewardItem.Rating(raterUID: "\(key)-r\($0.offset)", stars: $0.element)
            }
        )
    }

    // MARK: The value

    @Test("A coupon is worth 20% off its plan, and applies as a promo code")
    func couponAsPromoCode() throws {
        let coupon = RewardCoupon(tier: .plus, issuedAt: now, calendar: .current)

        #expect(coupon.code == "STARS-PLUS")
        #expect(coupon.plan == .plus)
        #expect(coupon.percentOff == 20)
        #expect(coupon.asPromoCode == PromoCode(code: "STARS-PLUS", percentOff: 20))

        // 20 % of 2.900 is 580, and the total stays VAT-inclusive — the same arithmetic a typed code
        // gets, which is the point of applying it as one.
        let order = try Order.build(uid: "u1", plan: .plus, term: .monthly, promo: coupon.asPromoCode)
        #expect(order.discountFils == 580)
        #expect(order.totalFils == 2_320)
        #expect(order.promoCode == "STARS-PLUS")
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
    }

    @Test("A coupon expires 30 days after it was issued, and is unusable at that instant")
    func validity() {
        let coupon = RewardCoupon(tier: .pro, issuedAt: now)

        #expect(RewardCoupon.validityDays == 30)
        #expect(coupon.expiresAt == Calendar.current.date(byAdding: .day, value: 30, to: now))

        #expect(coupon.isAvailable(at: now))
        #expect(coupon.isAvailable(at: coupon.expiresAt.addingTimeInterval(-1)))
        #expect(coupon.isExpired(at: coupon.expiresAt))
        #expect(coupon.isAvailable(at: coupon.expiresAt) == false)
    }

    @Test("A spent coupon is unavailable even inside its window")
    func spentCoupon() {
        var coupon = RewardCoupon(tier: .plus, issuedAt: now)
        coupon.usedAt = now.addingTimeInterval(60)

        #expect(coupon.isUsed)
        #expect(coupon.isExpired(at: now) == false)
        #expect(coupon.isAvailable(at: now.addingTimeInterval(120)) == false)
    }

    // MARK: Issuing

    @Test("A tier is issued once per account, and another account has its own ledger")
    func issuedOnce() async throws {
        let store = InMemoryRewardCouponStore()

        let first = try await store.issueIfNeeded(.plus, for: "u1", at: now)
        #expect(first != nil)

        // A second visit, an hour later: the tier was already handed out, so nothing is issued.
        let second = try await store.issueIfNeeded(.plus, for: "u1", at: now.addingTimeInterval(3_600))
        #expect(second == nil)

        let stored = try await store.coupons(for: "u1")
        #expect(stored.count == 1)
        #expect(stored.first?.code == "STARS-PLUS")
        #expect(stored.first?.usedAt == nil)

        let forOtherAccount = try await store.issueIfNeeded(.plus, for: "u2", at: now)
        #expect(forOtherAccount != nil)
        #expect(try await store.coupons(for: "u1").count == 1, "one account's reward is not another's")
    }

    @Test("A used or expired coupon still counts as issued, so a tier is never re-issued")
    func issuedIsNotRenewed() {
        var coupon = RewardCoupon(tier: .plus, issuedAt: now)
        coupon.usedAt = now.addingTimeInterval(60)

        #expect(RewardCouponRules.hasIssued(.plus, in: [coupon]))
        #expect(RewardCouponRules.issuing(.plus, into: [coupon], at: now) == nil)

        let both = RewardCouponRules.issuing(.pro, into: [coupon], at: now)
        #expect(both?.map(\.plan) == [.plus, .pro])
    }

    @Test("Only the first unspent coupon with a code is marked, and its timestamp is not moved")
    func markingUsedIsIdempotent() {
        let coupon = RewardCoupon(tier: .plus, issuedAt: now)
        let spent = RewardCouponRules.markingUsed(coupon.code, at: now.addingTimeInterval(60), in: [coupon])

        #expect(spent.first?.usedAt == now.addingTimeInterval(60))

        // Spending it a second time must not rewrite WHEN it was spent.
        let again = RewardCouponRules.markingUsed(coupon.code, at: now.addingTimeInterval(600), in: spent)
        #expect(again == spent)
    }

    // MARK: The offer

    @Test("The offer matches the plan, the window and the spend state")
    func offering() {
        let available = RewardCoupon(tier: .pro, issuedAt: now)
        var used = RewardCoupon(tier: .pro, issuedAt: now)
        used.usedAt = now

        // A Pro coupon cannot discount Plus.
        #expect(RewardCouponRules.offering(for: .plus, in: [available], at: now) == nil)
        #expect(RewardCouponRules.offering(for: .pro, in: [available], at: now) == available)
        #expect(RewardCouponRules.offering(for: .pro, in: [used], at: now) == nil)
        #expect(RewardCouponRules.offering(for: .pro, in: [], at: now) == nil)
    }

    @Test("The checkout offers the account's coupon for the selected plan and no other")
    func checkoutOffersOnlyTheMatchingCoupon() async throws {
        let coupons = InMemoryRewardCouponStore()
        _ = try await coupons.issueIfNeeded(.pro, for: "u1", at: now)

        let plus = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons, now: { self.now }
        )
        await plus.loadCoupons()
        #expect(plus.availableCoupon == nil)
        #expect(plus.canApplyRewardCoupon == false)
        #expect(plus.rewardCouponOffer == nil)

        let pro = CheckoutViewModel(
            uid: "u1", plan: .pro, term: .monthly, rewardCoupons: coupons, now: { self.now }
        )
        await pro.loadCoupons()
        #expect(pro.availableCoupon?.plan == .pro)
        #expect(pro.canApplyRewardCoupon)
        #expect(pro.rewardCouponOffer == "Your reward coupon: 20% off Pro")
    }

    @Test("Applying the coupon discounts the total, and it cannot be combined with a code")
    func couponIsExclusiveWithACode() async throws {
        let coupons = InMemoryRewardCouponStore()
        _ = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons, now: { self.now }
        )
        await viewModel.loadCoupons()

        viewModel.applyRewardCoupon()

        let order = try #require(viewModel.order)
        #expect(order.totalFils == 2_320, "2.900 less 20 %")
        #expect(order.discountFils == 580)
        #expect(order.promoCode == "STARS-PLUS")
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
        #expect(viewModel.appliedRewardCoupon?.plan == .plus)
        #expect(viewModel.rewardCouponOffer == nil, "the discount row replaces the offer")

        // A typed code is refused while the coupon holds the one discount slot.
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()
        #expect(viewModel.promoIsError)
        #expect(viewModel.order?.promoCode == "STARS-PLUS")
        #expect(viewModel.order?.totalFils == 2_320, "the total does not move")
    }

    @Test("A typed code holds the slot too, so the coupon is refused until it is removed")
    func codeBlocksTheCoupon() async throws {
        let coupons = InMemoryRewardCouponStore()
        _ = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons, now: { self.now }
        )
        await viewModel.loadCoupons()

        viewModel.promoInput = "WELCOME10"
        viewModel.applyPromo()
        #expect(viewModel.promoIsError == false)

        viewModel.applyRewardCoupon()
        #expect(viewModel.appliedRewardCoupon == nil)
        #expect(viewModel.promoIsError, "combining two discounts is refused, not silent")
        #expect(viewModel.order?.promoCode == "WELCOME10")

        // Removing the code frees the slot, and the coupon is offered again.
        viewModel.clearPromo()
        #expect(viewModel.order?.totalFils == 2_900)
        #expect(viewModel.canApplyRewardCoupon)
    }

    @Test("An expired coupon is not offered")
    func expiredIsNotOffered() async {
        let coupons = InMemoryRewardCouponStore(seededWith: [
            "u1": [
                RewardCoupon(
                    code: RewardCoupon.code(for: .plus),
                    plan: .plus,
                    percentOff: 20,
                    issuedAt: now.addingTimeInterval(-40 * 24 * 60 * 60),
                    expiresAt: now.addingTimeInterval(-1)
                ),
            ],
        ])

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons, now: { self.now }
        )
        await viewModel.loadCoupons()

        #expect(viewModel.availableCoupon == nil)
        #expect(viewModel.canApplyRewardCoupon == false)
        #expect(viewModel.order?.totalFils == 2_900, "the list price, unchanged")
    }

    // MARK: Spending — the property the whole feature rests on

    private func payment(
        gateway: SimulatedTapGateway,
        coupons: InMemoryRewardCouponStore,
        coupon: RewardCoupon
    ) async throws -> PaymentViewModel {
        let order = try Order.build(uid: "u1", plan: coupon.plan, term: .monthly, promo: coupon.asPromoCode)
        let viewModel = PaymentViewModel(
            order: order,
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": [card()]]),
            rewardCoupons: coupons,
            rewardCoupon: coupon,
            now: { self.now }
        )
        await viewModel.loadSavedCards()
        return viewModel
    }

    @Test("A declined payment leaves the reward coupon unspent")
    func declinedPaymentKeepsTheCoupon() async throws {
        let gateway = SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        await gateway.forceFailure(.cardDeclined)

        let coupons = InMemoryRewardCouponStore()
        let issued = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)
        let coupon = try #require(issued)

        let viewModel = try await payment(gateway: gateway, coupons: coupons, coupon: coupon)
        await viewModel.pay()

        #expect(viewModel.failureReason == .cardDeclined)
        #expect(viewModel.receipt == nil)

        // The reward survives the decline: nothing was bought, so nothing was spent.
        #expect(try await coupons.coupons(for: "u1").first?.usedAt == nil)
        let kept = try await coupons.coupons(for: "u1")
        #expect(RewardCouponRules.offering(for: .plus, in: kept, at: now) != nil)
    }

    @Test("A successful payment is what spends the coupon")
    func successSpendsTheCoupon() async throws {
        let gateway = SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)

        let coupons = InMemoryRewardCouponStore()
        let issued = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)
        let coupon = try #require(issued)

        // Before the payment the coupon is untouched, however it was applied to the summary.
        let viewModel = try await payment(gateway: gateway, coupons: coupons, coupon: coupon)
        #expect(try await coupons.coupons(for: "u1").first?.usedAt == nil)

        await viewModel.pay()

        #expect(viewModel.receipt != nil)
        #expect(try await coupons.coupons(for: "u1").first?.usedAt == now, "spent at the payment")
        let spent = try await coupons.coupons(for: "u1")
        #expect(RewardCouponRules.offering(for: .plus, in: spent, at: now) == nil)
    }

    // MARK: The store

    @Test("The file store keeps each account's coupons apart and survives a new instance")
    func fileStoreIsPerUser() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("reward-coupon-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let coupon = RewardCoupon(tier: .plus, issuedAt: now)
        try await FileRewardCouponStore(directory: directory).replace([coupon], for: "u1")

        #expect(try await FileRewardCouponStore(directory: directory).coupons(for: "u1") == [coupon])
        #expect(try await FileRewardCouponStore(directory: directory).coupons(for: "u2").isEmpty)
    }

    // MARK: The screen

    /// A provider that hands back fixed items — the only way stars exist in this suite.
    private struct FixedItems: RewardItemProviding {
        let items: [RewardItem]
        func rewardItems(for uid: String) async throws -> [RewardItem] { items }
    }

    @Test("Zero stars is the empty state, and says how far the first reward is")
    func emptyAtZeroStars() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: EmptyRewardItemProvider(),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )
        await model.load()

        #expect(model.stars == 0)
        #expect(model.isEmpty)
        #expect(model.coupons.isEmpty)
        #expect(model.progressText == "0 of 50 stars")
        #expect(model.progressRemaining == "50 more to unlock 20% off Plus")
    }

    @Test("49 stars is not the empty state, and issues nothing yet")
    func belowTheFirstTier() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [worth(45, key: "a"), worth(4, key: "b")]),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )
        await model.load()

        #expect(model.stars == 49)
        #expect(model.isEmpty == false)
        #expect(model.coupons.isEmpty)
        #expect(model.progressText == "49 of 50 stars")
        #expect(model.progressRemaining == "1 more to unlock 20% off Plus")
    }

    @Test("50 stars issues the Plus coupon and leaves Pro to come")
    func firstTierOnly() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [worth(50, key: "a")]),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )
        await model.load()

        #expect(model.coupons.map(\.plan) == [.plus])
        #expect(model.progressText == "50 of 100 stars")
        #expect(model.progressRemaining == "50 more to unlock 20% off Pro")
    }

    @Test("100 stars issues both tiers once, and a second visit issues nothing")
    func issuesWhatTheStarsEarned() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [worth(50, key: "a"), worth(50, key: "b")]),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )

        await model.load()
        #expect(model.stars == 100)
        #expect(Set(model.coupons.map(\.plan)) == [.plus, .pro])
        #expect(model.progress.nextTier == nil)
        #expect(model.progressRemaining == nil)

        await model.load()
        #expect(model.coupons.count == 2, "a second visit does not re-issue a tier")
    }

    @Test("A spent coupon is badged Used and a lapsed one Expired")
    func couponBadges() async {
        var used = RewardCoupon(tier: .plus, issuedAt: now)
        used.usedAt = now
        let lapsed = RewardCoupon(
            code: RewardCoupon.code(for: .pro),
            plan: .pro,
            percentOff: 20,
            issuedAt: now.addingTimeInterval(-40 * 24 * 60 * 60),
            expiresAt: now.addingTimeInterval(-24 * 60 * 60)
        )

        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: []),
            store: InMemoryRewardCouponStore(seededWith: ["u1": [used, lapsed]]),
            now: { self.now }
        )
        await model.load()

        #expect(model.statusLabel(used) == "Used")
        #expect(model.statusLabel(lapsed) == "Expired")
        #expect(model.statusLabel(RewardCoupon(tier: .plus, issuedAt: now)) == nil)
    }
}
