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

    /// An item worth exactly `stars` (20…25) from five raters, each a 4 or a 5.
    ///
    /// One contribution is capped at 25, so a fixture cannot ask for more than that: a bigger total
    /// is several items, which is what the tier tests below assemble. The range starts at 20 because
    /// an average below 4 earns nothing, so no fixture can be worth less and still count.
    private func worth(_ stars: Int, key: String) -> RewardItem {
        precondition((20...25).contains(stars), "one contribution cannot be worth \(stars)")

        var ratings = Array(repeating: 4, count: 5)
        var surplus = stars - 20
        var index = 0
        while surplus > 0 {
            ratings[index] += 1
            surplus -= 1
            index += 1
        }

        return RewardItem(
            key: key,
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: ratings.enumerated().map {
                RewardItem.Rating(
                    raterUID: "\(key)-r\($0.offset)",
                    stars: $0.element,
                    raterPlan: .plus
                )
            }
        )
    }

    // MARK: The value

    @Test("A coupon is worth a FIXED amount off its plan, and applies as a promo code")
    func couponAsPromoCode() throws {
        let coupon = RewardCoupon(tier: .plus, issuedAt: now, calendar: .current)

        #expect(coupon.code.hasPrefix("STARS-PLUS-"))
        #expect(coupon.plan == .plus)
        #expect(coupon.amountFils == 580)
        #expect(coupon.asPromoCode == PromoCode(code: coupon.code, fixedFils: 580))

        // BHD 0.580 off 2.900 is 2.320, and the total stays VAT-inclusive — the same arithmetic a
        // typed code gets, which is the point of applying it as one.
        let order = try Order.build(uid: "u1", plan: .plus, term: .monthly, promo: coupon.asPromoCode)
        #expect(order.discountFils == 580)
        #expect(order.totalFils == 2_320)
        #expect(order.promoCode == coupon.code)
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
    }

    @Test("The same coupon takes the same amount off the annual price")
    func fixedAmountSurvivesTheAnnualPrice() throws {
        let coupon = RewardCoupon(tier: .pro, issuedAt: now)

        #expect(coupon.amountFils == 1_500)
        let order = try Order.build(uid: "u1", plan: .pro, term: .annual, promo: coupon.asPromoCode)
        #expect(order.discountFils == 1_500, "not a percentage of 49.000")
        #expect(order.totalFils == 47_500)
    }

    @Test("A coupon larger than the order takes it to zero, never below it")
    func amountIsCappedAtThePrice() {
        let huge = PromoCode(code: "STARS-TEST", fixedFils: 100_000)
        #expect(huge.discountFils(on: 2_900) == 2_900)
        #expect(huge.discountFils(on: 0) == 0)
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

        // A second visit, an hour later: the coupon is still live, so nothing is issued and the
        // code does not change under the student's fingers.
        let second = try await store.issueIfNeeded(.plus, for: "u1", at: now.addingTimeInterval(3_600))
        #expect(second == nil)

        let stored = try await store.coupons(for: "u1")
        #expect(stored.count == 1)
        #expect(stored.first?.code.hasPrefix("STARS-PLUS-") == true)
        #expect(stored.first?.usedAt == nil)

        let forOtherAccount = try await store.issueIfNeeded(.plus, for: "u2", at: now)
        #expect(forOtherAccount != nil)
        #expect(
            forOtherAccount?.code != stored.first?.code,
            "two accounts never share a code"
        )
        #expect(try await store.coupons(for: "u1").count == 1, "one account's reward is not another's")
    }

    @Test("A coupon's code is random, unique to its issue, and never uses 0, O, 1 or I")
    func codesAreRandomAndReadable() {
        // A seeded generator keeps this deterministic: the same seed must give the same code, which
        // is what makes a format assertion a fact rather than a lucky draw.
        var generator = SeededGenerator(seed: 42)
        let first = RewardCoupon.generateCode(for: .pro, using: &generator)
        var sameSeed = SeededGenerator(seed: 42)
        let repeated = RewardCoupon.generateCode(for: .pro, using: &sameSeed)

        #expect(first == repeated)
        #expect(first.hasPrefix("STARS-PRO-"))
        #expect(first.count == "STARS-PRO-".count + RewardCoupon.codeSuffixLength)

        let alphabet = Set(RewardCoupon.codeAlphabet)
        #expect(!alphabet.contains("0"))
        #expect(!alphabet.contains("O"))
        #expect(!alphabet.contains("1"))
        #expect(!alphabet.contains("I"))

        var fresh = SeededGenerator(seed: 7)
        for _ in 0..<64 {
            let suffix = RewardCoupon.generateCode(for: .plus, using: &fresh)
                .dropFirst("STARS-PLUS-".count)
            #expect(suffix.allSatisfy { alphabet.contains($0) })
        }
    }

    @Test("A code already in the account's list is not handed out twice")
    func codesAvoidTheOnesAlreadyIssued() {
        var generator = SeededGenerator(seed: 1)
        let taken = RewardCoupon.generateCode(for: .plus, using: &generator)

        var second = SeededGenerator(seed: 1)
        let next = RewardCoupon.generateCode(for: .plus, avoiding: [taken], using: &second)

        #expect(next != taken)
        #expect(next.hasPrefix("STARS-PLUS-"))
    }

    @Test("A spent coupon frees its tier, and the re-issue carries a NEW code")
    func spentCouponIsReissuedWithANewCode() {
        var coupon = RewardCoupon(tier: .plus, issuedAt: now)
        coupon.usedAt = now.addingTimeInterval(60)

        // Issued once already — that 50-star reward has been handed out.
        #expect(RewardCouponRules.hasIssued(.plus, in: [coupon]))

        // …and spent, so the tier is issuable again for the balance that earned it.
        let reissued = RewardCouponRules.issuing(.plus, into: [coupon], at: now)
        #expect(reissued?.count == 2)
        #expect(reissued?.last?.code != coupon.code, "a fresh issue means a fresh code")
        #expect(reissued?.last?.amountFils == RewardTier.plus.amountFils)

        let both = RewardCouponRules.issuing(.pro, into: [coupon], at: now)
        #expect(both?.map(\.plan) == [.plus, .pro])
    }

    @Test("A LIVE coupon blocks a second issue for its tier")
    func liveCouponBlocksReissue() {
        let live = RewardCoupon(tier: .plus, issuedAt: now)

        #expect(RewardCouponRules.hasLiveIssuance(.plus, in: [live], at: now))
        #expect(RewardCouponRules.issuing(.plus, into: [live], at: now) == nil)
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

    @Test("A code is matched case-insensitively, and only against the account's own list")
    func codesAreMatchedPerAccount() {
        let mine = RewardCoupon(tier: .pro, issuedAt: now)
        let somebodyElses = RewardCoupon(tier: .pro, issuedAt: now)

        #expect(RewardCouponRules.matching(mine.code.lowercased(), in: [mine]) == mine)
        #expect(RewardCouponRules.matching(" \(mine.code) ", in: [mine]) == mine)

        // The other account's code is simply not in this list, which is the whole rule.
        #expect(RewardCouponRules.matching(somebodyElses.code, in: [mine]) == nil)
        #expect(RewardCouponRules.matching("", in: [mine]) == nil)
        #expect(RewardCouponRules.matching("NOT-A-CODE", in: [mine]) == nil)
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
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 100 }, now: { self.now }
        )
        await plus.loadCoupons()
        // The coupon belongs to the code choice, which is the only one that offers it.
        plus.select(.coupon)
        // 100 stars has earned both tiers, so the Plus checkout offers the Plus coupon only.
        #expect(plus.availableCoupon?.plan == .plus)
        #expect(plus.canApplyRewardCoupon)
        #expect(plus.rewardCouponOffer == "Your reward coupon: BHD\u{00A0}0.580 off Plus")

        let pro = CheckoutViewModel(
            uid: "u1", plan: .pro, term: .monthly, rewardCoupons: coupons,
            starBalance: { 100 }, now: { self.now }
        )
        await pro.loadCoupons()
        pro.select(.coupon)
        #expect(pro.availableCoupon?.plan == .pro)
        #expect(pro.canApplyRewardCoupon)
        #expect(pro.rewardCouponOffer == "Your reward coupon: BHD\u{00A0}1.500 off Pro")
    }

    @Test("Applying the coupon discounts the total, and it cannot be combined with a code")
    func couponIsExclusiveWithACode() async throws {
        let coupons = InMemoryRewardCouponStore()
        let issued = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)
        let coupon = try #require(issued)

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 50 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        // A coupon is a discount, and a discount belongs to the code choice.
        viewModel.select(.coupon)

        viewModel.applyRewardCoupon()

        let order = try #require(viewModel.order)
        #expect(order.totalFils == 2_320, "2.900 less BHD 0.580")
        #expect(order.discountFils == 580)
        #expect(order.promoCode == coupon.code)
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
        #expect(viewModel.appliedRewardCoupon?.plan == .plus)
        #expect(viewModel.rewardCouponOffer == nil, "the discount row replaces the offer")

        // A typed code is refused while the coupon holds the one discount slot.
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()
        #expect(viewModel.promoIsError)
        #expect(viewModel.order?.promoCode == coupon.code)
        #expect(viewModel.order?.totalFils == 2_320, "the total does not move")
    }

    @Test("A typed code holds the slot too, so the coupon is refused until it is removed")
    func codeBlocksTheCoupon() async throws {
        let coupons = InMemoryRewardCouponStore()
        _ = try await coupons.issueIfNeeded(.plus, for: "u1", at: now)

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 50 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        viewModel.select(.coupon)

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

    @Test("The checkout issues the coupon when the balance covers the tier")
    func checkoutIssuesWhatTheBalanceEarned() async throws {
        let coupons = InMemoryRewardCouponStore()

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 50 }, now: { self.now }
        )
        await viewModel.loadCoupons()

        let issued = try await coupons.coupons(for: "u1")
        #expect(issued.map(\.plan) == [.plus], "the tier the balance covers")
        #expect(issued.first?.code.hasPrefix("STARS-PLUS-") == true)
        #expect(viewModel.availableCoupon == issued.first)
    }

    @Test("A balance below the first tier issues nothing")
    func belowTheTierIssuesNothing() async throws {
        let coupons = InMemoryRewardCouponStore()

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 49 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        // ON the code choice, where the offer is actually drawn — otherwise the absence below would
        // prove nothing about the coupon rule.
        viewModel.select(.coupon)

        #expect(try await coupons.coupons(for: "u1").isEmpty)
        #expect(viewModel.canApplyRewardCoupon == false)
    }

    @Test("A typed star code applies its own coupon; another account's is refused")
    func typedStarCodeIsResolvedPerAccount() async throws {
        let mine = InMemoryRewardCouponStore()
        let coupon = try #require(try await mine.issueIfNeeded(.plus, for: "u1", at: now))

        // Somebody else's coupon, living in another account's ledger.
        let theirs = InMemoryRewardCouponStore()
        let other = try #require(try await theirs.issueIfNeeded(.plus, for: "u2", at: now))

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: mine,
            starBalance: { 50 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        viewModel.select(.coupon)

        // Lower case, as a student would type it.
        viewModel.promoInput = coupon.code.lowercased()
        viewModel.applyPromo()
        #expect(viewModel.promoIsError == false)
        #expect(viewModel.appliedRewardCoupon?.id == coupon.id)
        #expect(viewModel.order?.discountFils == 580)

        // Clear, then try the other account's code: it is not in this list, so it is unknown.
        viewModel.clearPromo()
        viewModel.promoInput = other.code
        viewModel.applyPromo()
        #expect(viewModel.promoIsError)
        #expect(viewModel.appliedRewardCoupon == nil)
        #expect(viewModel.promoMessage == L10n.subscriptionPromoInvalid.string)
        #expect(viewModel.order?.discountFils == 0)
    }

    @Test("A typed star code for another plan is refused, and names that plan")
    func typedStarCodeChecksThePlan() async throws {
        let coupons = InMemoryRewardCouponStore()
        let pro = try #require(try await coupons.issueIfNeeded(.pro, for: "u1", at: now))

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 100 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        viewModel.select(.coupon)

        viewModel.promoInput = pro.code
        viewModel.applyPromo()

        #expect(viewModel.promoIsError)
        #expect(viewModel.promoMessage == L10n.subscriptionRewardCouponOtherPlan.string(
            SubscriptionPlan.pro.displayName
        ))
        #expect(viewModel.order?.discountFils == 0)
    }

    @Test("A used star code is refused rather than discounting a second time")
    func usedStarCodeIsRefused() async throws {
        var coupon = RewardCoupon(tier: .plus, issuedAt: now)
        coupon.usedAt = now
        let coupons = InMemoryRewardCouponStore(seededWith: ["u1": [coupon]])

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            // The stars went with it, so nothing is re-issued and nothing is offered.
            starBalance: { 0 }, now: { self.now }
        )
        await viewModel.loadCoupons()
        viewModel.select(.coupon)

        viewModel.promoInput = coupon.code
        viewModel.applyPromo()

        #expect(viewModel.promoIsError)
        #expect(viewModel.promoMessage == L10n.subscriptionRewardCouponUnavailable.string)
        #expect(viewModel.order?.discountFils == 0)
    }

    @Test("An expired coupon is replaced by a fresh one with a different code")
    func expiredIsReplacedNotOffered() async throws {
        let expiredCode = "STARS-PLUS-AA2222"
        let coupons = InMemoryRewardCouponStore(seededWith: [
            "u1": [
                RewardCoupon(
                    code: expiredCode,
                    plan: .plus,
                    amountFils: RewardTier.plus.amountFils,
                    issuedAt: now.addingTimeInterval(-40 * 24 * 60 * 60),
                    expiresAt: now.addingTimeInterval(-1)
                ),
            ],
        ])

        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, rewardCoupons: coupons,
            starBalance: { 50 }, now: { self.now }
        )
        await viewModel.loadCoupons()

        // The lapsed coupon is not the one offered…
        #expect(viewModel.availableCoupon?.code != expiredCode)
        // …because the tier was issued again: that issue is over.
        let stored = try await coupons.coupons(for: "u1")
        #expect(stored.count == 2)
        #expect(stored.first?.code == expiredCode, "the history is kept, not rewritten")
        #expect(stored.last?.isAvailable(at: now) == true)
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
        // A card charge, because that is how this screen has always been paid for in these tests —
        // and because nothing is pre-selected any more, the choice has to be made here too.
        viewModel.method = .card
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
        #expect(model.progressRemaining == "50 more to unlock BHD\u{00A0}0.580 off Plus")
    }

    @Test("49 stars is not the empty state, and issues nothing yet")
    func belowTheFirstTier() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [worth(24, key: "a"), worth(25, key: "b")]),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )
        await model.load()

        #expect(model.stars == 49)
        #expect(model.isEmpty == false)
        #expect(model.coupons.isEmpty)
        #expect(model.progressText == "49 of 50 stars")
        #expect(model.progressRemaining == "1 more to unlock BHD\u{00A0}0.580 off Plus")
    }

    @Test("50 stars issues the Plus coupon and leaves Pro to come")
    func firstTierOnly() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [worth(25, key: "a"), worth(25, key: "b")]),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )
        await model.load()

        #expect(model.coupons.map(\.plan) == [.plus])
        #expect(model.coupons.first?.amountFils == 580)
        #expect(model.progressText == "50 of 100 stars")
        #expect(model.progressRemaining == "50 more to unlock BHD\u{00A0}1.500 off Pro")
    }

    @Test("100 stars issues both tiers once, and a second visit issues nothing")
    func issuesWhatTheStarsEarned() async {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: [
                worth(25, key: "a"), worth(25, key: "b"),
                worth(25, key: "c"), worth(25, key: "d"),
            ]),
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

    @Test("A spent coupon is badged Used, a lapsed one Expired, and an unspent one Ready")
    func couponBadges() async {
        var used = RewardCoupon(tier: .plus, issuedAt: now)
        used.usedAt = now
        let lapsed = RewardCoupon(
            code: "STARS-PRO-BBB333",
            plan: .pro,
            amountFils: RewardTier.pro.amountFils,
            issuedAt: now.addingTimeInterval(-40 * 24 * 60 * 60),
            expiresAt: now.addingTimeInterval(-24 * 60 * 60)
        )
        let live = RewardCoupon(tier: .plus, issuedAt: now)

        let model = RewardCouponsViewModel(
            uid: "u1",
            items: FixedItems(items: []),
            store: InMemoryRewardCouponStore(seededWith: ["u1": [used, lapsed]]),
            now: { self.now }
        )
        await model.load()

        #expect(model.statusLabel(used) == "Used")
        #expect(model.statusLabel(lapsed) == "Expired")
        // Ready is a STATE, not the absence of one: a usable coupon says so too.
        #expect(model.statusLabel(live) == "Ready")

        // The enum is the same fact the ticket card picks its symbol and tint from, so the badge's
        // words and its glyph cannot disagree.
        #expect(model.status(of: used) == .used)
        #expect(model.status(of: lapsed) == .expired)
        #expect(model.status(of: live) == .ready)

        // The code is on the row, which is how a student checks what they already spent.
        #expect(model.couponCodeLine(used) == "Code: \(used.code)")
        #expect(model.couponCodeLine(lapsed) == "Code: STARS-PRO-BBB333")
        #expect(model.couponLine(lapsed) == "BHD\u{00A0}1.500 off Pro")

        // The spoken row ends with the state, because the row itself never shows a bare badge alone.
        #expect(model.rowAccessibilityLabel(lapsed).hasSuffix(", Expired"))
        #expect(model.rowAccessibilityLabel(live).hasSuffix(", Ready"))
    }

    @Test("The screen names its sections the way the design does")
    func sectionHeadings() {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: EmptyRewardItemProvider(),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )

        #expect(model.couponsTitle == "My coupons")
        #expect(model.contributionsTitle == "Your rated quizzes")
        #expect(model.howToEarnTitle == "How to earn")
        #expect(model.rulesTitle == "Rules")
    }

    @Test("'How to earn' is computed from the rules, not typed into the view")
    func howToEarnSection() {
        let model = RewardCouponsViewModel(
            uid: "u1",
            items: EmptyRewardItemProvider(),
            store: InMemoryRewardCouponStore(),
            now: { self.now }
        )

        // Three steps, in the order the rule applies them.
        #expect(model.earnSteps == [.share, .ratings, .value])
        #expect(model.stepTitle(.share) == "Start a quiz competition in a group")
        #expect(model.stepTitle(.ratings) == "Get enough Plus and Pro ratings")
        #expect(model.stepTitle(.value) == "Get stars for the average")

        // Every number in the step bodies is asked of the rule rather than typed here.
        #expect(model.stepDetail(.ratings) == "A quiz counts once "
            + "\(StarRewards.requiredRaters(otherMembers: 0)) to "
            + "\(StarRewards.requiredRaters(otherMembers: .max)) "
            + "Plus or Pro members have rated it and its average is "
            + "\(model.averageText(Double(StarRewards.qualifyingAverage))) or higher.")
        #expect(model.stepDetail(.value) == "Stars = rating × "
            + "\(StarRewards.starsPerAveragePoint), and one quiz is worth at most "
            + "\(StarRewards.maxStarsPerContribution).")

        // Average → stars, straight from the scale: below the bar earns nothing.
        #expect(model.howRatingRows.map(\.label) == ["Below 4.0", "4.0", "4.5", "5.0"])
        #expect(model.howRatingRows.map(\.value) == ["0", "20", "23", "25"])

        // Stars → coupon, with each tier's own amount and plan.
        #expect(model.howTierRows.map(\.label) == ["50 stars", "100 stars"])
        #expect(model.howTierRows.map(\.value) == ["BHD\u{00A0}0.580 off Plus", "BHD\u{00A0}1.500 off Pro"])

        // Five rules, and every number in them is asked of the rule rather than typed here.
        #expect(model.howNotes.count == 5)
        #expect(model.howNotes[1] == "A quiz needs "
            + "\(StarRewards.requiredRaters(otherMembers: 0)) to "
            + "\(StarRewards.requiredRaters(otherMembers: .max)) "
            + "Plus and Pro ratings before its stars count, depending on the group size.")
        #expect(model.howNotes[2] == "A coupon lasts \(RewardCoupon.validityDays) days.")
        // The last rule is WHEN the stars arrive, and the window is the rule's own constant.
        #expect(model.howNotes[4] == L10n.rewardStarsAddedNote.string(StarRewards.ratingWindowDays))
    }
}

/// A deterministic `RandomNumberGenerator` (SplitMix64), so a code-format test asserts a fact rather
/// than hoping the system generator draws a representative sample.
private struct SeededGenerator: RandomNumberGenerator {

    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
