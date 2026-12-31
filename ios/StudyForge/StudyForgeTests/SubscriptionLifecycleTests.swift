//
//  SubscriptionLifecycleTests.swift
//  StudyForgeTests
//
//  F13 — the rules that decide what a student can buy, what a repeat charge means, and how a
//  wallet-only order is described. Each test exists because the app got it wrong once: the
//  idempotency check that answered a new purchase with a cancelled period's receipt, the card's
//  last four attached to a charge no card paid, and an ended plan that still read as current.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Subscription lifecycle (F13)")
struct SubscriptionLifecycleTests {

    private func makeOrder(
        plan: SubscriptionPlan = .plus,
        walletCreditFils: Int = 0
    ) throws -> Order {
        try Order.build(uid: "u1", plan: plan, term: .monthly, walletCreditFils: walletCreditFils)
    }

    private func card(last4: String) -> SavedCard {
        SavedCard(
            brand: "Visa", last4: last4, expiryMonth: 12, expiryYear: 2028,
            holderName: "Test Student", isDefault: true
        )
    }

    // MARK: A1 — a receipt from a cancelled period must not answer a new purchase

    @Test("After Cancel now, the same order charges again instead of reusing the old receipt")
    func cancelNowDoesNotPoisonTheRetry() async throws {
        let store = InMemorySubscriptionStore()
        let wallet = InMemoryWalletStore()
        let gateway = SimulatedTapGateway(store: store, wallet: wallet, latency: .zero)

        // Buy Plus for the month.
        let first = try await gateway.startCheckout(order: try makeOrder(), method: .benefitPay)
        guard case .succeeded = first else {
            Issue.record("the first charge must succeed, got \(first)")
            return
        }

        // Cancel it now: the account is Free again, and the OLD receipt still carries today's key.
        let manage = ManageSubscriptionViewModel(uid: "u1", store: store, wallet: wallet)
        await manage.load()
        await manage.cancelNow()
        #expect(try await store.subscription(for: "u1")?.plan == .free)

        // The same order, same day, same idempotency key — and it must BUY the plan, not replay.
        let second = try await gateway.startCheckout(order: try makeOrder(), method: .benefitPay)
        guard case .succeeded(let subscription, _) = second else {
            Issue.record("re-buying after a cancel must succeed, got \(second)")
            return
        }

        #expect(subscription.plan == .plus, "the account is on Plus again")
        #expect(subscription.isEntitled)
        #expect(try await store.subscription(for: "u1")?.isPremium == true)
    }

    @Test("A live subscription still reuses its charge, so a retried tap cannot charge twice")
    func liveSubscriptionStillReusesTheCharge() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let order = try makeOrder()

        _ = try await gateway.startCheckout(order: order, method: .benefitPay)
        _ = try await gateway.startCheckout(order: order, method: .benefitPay)

        #expect(try await store.payments(for: "u1").count == 1, "one charge for one order")
    }


    // MARK: A2 — a wallet-only order takes no card

    @Test("A wallet-covered order charges no card, records no last four and reads as Wallet")
    func walletOnlyOrderShowsWallet() async throws {
        let order = try makeOrder(walletCreditFils: 5_000)
        #expect(order.totalFils == 0)

        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaymentViewModel(
            order: order,
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": [card(last4: "0002")]])
        )
        await viewModel.loadSavedCards()

        await viewModel.pay()

        let receipt = try #require(viewModel.receipt)
        #expect(receipt.last4 == nil, "no card paid, so no digits belong on the receipt")
        #expect(receipt.amountFils == 0)
        #expect(viewModel.receiptMethodLabel(receipt) == L10n.subscriptionWallet.string)
        #expect(try await store.subscription(for: "u1")?.plan == .plus)
    }

    @Test("The 0002 sandbox card still declines an order that actually charges a card")
    func sandboxCardDeclinesARealCardCharge() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaymentViewModel(
            order: try makeOrder(),
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": [card(last4: "0002")]])
        )
        // The sandbox rule is about a CARD, so Card is the choice — nothing is pre-selected.
        viewModel.method = .card
        await viewModel.loadSavedCards()

        await viewModel.pay()

        #expect(viewModel.failureReason == .cardDeclined)
        #expect(try await store.subscription(for: "u1") == nil)
    }

    // MARK: A3 — an ended plan is Free

    @Test("An expired paid plan counts as Free, so it can be bought again")
    func expiredPlanIsFree() async throws {
        let expired = Subscription(
            id: "u1", plan: .pro, status: .expired,
            periodStart: Date().addingTimeInterval(-60 * 86_400),
            periodEnd: Date().addingTimeInterval(-86_400),
            tapChargeId: "chg_old", autoRenews: false, term: .monthly, paidFils: 7_500
        )
        let store = InMemorySubscriptionStore(seededWith: [expired])
        let viewModel = PaywallViewModel(
            uid: "u1", store: store, gateway: SimulatedTapGateway(store: store, latency: .zero)
        )
        await viewModel.load()

        #expect(viewModel.currentPlan == .free, "an ended period is not a plan")
        #expect(viewModel.proBlocksPlus == false, "Pro no longer blocks anything once it has ended")
        #expect(viewModel.canBuy(.pro), "the plan can be bought again")
        #expect(viewModel.canBuy(.plus))
    }

    @Test("A cancelled plan inside its period is still the current plan")
    func cancelledInsideThePeriodStaysCurrent() async throws {
        let cancelled = Subscription(
            id: "u1", plan: .pro, status: .cancelled,
            periodStart: Date().addingTimeInterval(-86_400),
            periodEnd: Date().addingTimeInterval(20 * 86_400),
            tapChargeId: "chg_1", autoRenews: false, term: .monthly, paidFils: 7_500
        )
        let store = InMemorySubscriptionStore(seededWith: [cancelled])
        let viewModel = PaywallViewModel(
            uid: "u1", store: store, gateway: SimulatedTapGateway(store: store, latency: .zero)
        )
        await viewModel.load()

        #expect(viewModel.currentPlan == .pro)
        #expect(viewModel.proBlocksPlus, "Plus waits until Pro's period ends")

        // The plan and the term they already hold are not sold again…
        viewModel.term = .monthly
        #expect(viewModel.canBuy(.pro) == false, "and Pro cannot be bought again")

        // …but the ANNUAL term of the same plan is a purchase, not a re-buy.
        viewModel.term = .annual
        #expect(viewModel.canBuy(.pro), "monthly → annual on the same plan is allowed")
    }

    // MARK: A4 — the allowance line

    @Test("The subscription screen names the plan's AI allowance and the month's usage")
    func allowanceLine() async throws {
        let store = InMemorySubscriptionStore()
        let free = ManageSubscriptionViewModel(uid: "u1", store: store, aiUsage: { (12, 15) })
        await free.load()
        #expect(free.aiUsageLine == L10n.subscriptionAIUsageLine.string(12, 15))

        let pro = Subscription(
            id: "u1", plan: .pro, status: .active,
            periodStart: Date().addingTimeInterval(-86_400),
            periodEnd: Date().addingTimeInterval(20 * 86_400),
            tapChargeId: "chg_1", autoRenews: true, term: .monthly, paidFils: 7_500
        )
        let proStore = InMemorySubscriptionStore(seededWith: [pro])
        let proViewModel = ManageSubscriptionViewModel(
            uid: "u1", store: proStore, aiUsage: { (40, Int.max) }
        )
        await proViewModel.load()
        #expect(proViewModel.aiUsageLine == L10n.subscriptionAIUsageUnlimited.string(40))
    }
}
