//
//  PaymentFlowViewModelTests.swift
//  StudyForgeTests
//
//  L04 / L07 / L08 / L09 — and, more importantly, the three security properties the feature
//  claims: the entitlement is written by the gateway (never by the UI), a decline writes no
//  entitlement, and a replayed order does not charge twice.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Payment flow (F13)")
@MainActor
struct PaymentFlowViewModelTests {

    private func makeOrder(plan: SubscriptionPlan = .plus, term: BillingTerm = .monthly) throws -> Order {
        try Order.build(uid: "u1", plan: plan, term: term)
    }

    /// A saved card exactly as the add-card sheet would have produced it: the one test number the
    /// build accepts. The holder is a fixture, not a person.
    private func savedCard(isDefault: Bool = true) -> SavedCard {
        SavedCard(
            brand: "Visa",
            last4: "4242",
            expiryMonth: 12,
            expiryYear: 2028,
            holderName: "Test Student",
            isDefault: isDefault
        )
    }

    /// A card store holding `cards` for the order's account (`u1`). Passing `[]` is "this student
    /// has saved no card"; leaving it out is "one default card", the state checkout needs.
    private func cardStore(_ cards: [SavedCard]? = nil) -> InMemorySavedCardStore {
        InMemorySavedCardStore(seededWith: ["u1": cards ?? [savedCard()]])
    }

    /// A view model with its saved cards already read — the state the screen is in when Pay first
    /// becomes usable, so a test asserts the charge rather than the load.
    private func makeViewModel(
        plan: SubscriptionPlan = .plus,
        term: BillingTerm = .monthly,
        cards: [SavedCard]? = nil,
        gateway: SimulatedTapGateway
    ) async throws -> PaymentViewModel {
        let viewModel = PaymentViewModel(
            order: try makeOrder(plan: plan, term: term),
            gateway: gateway,
            savedCards: cardStore(cards)
        )
        await viewModel.loadSavedCards()
        return viewModel
    }

    @Test("A successful charge leaves an entitlement AND a receipt in the store")
    func successWritesBoth() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        await viewModel.pay()

        #expect(viewModel.receipt != nil)
        #expect(try await store.subscription(for: "u1")?.plan == .plus)
        #expect(try await store.subscription(for: "u1")?.isPremium == true)
        #expect(try await store.payments(for: "u1").count == 1)
    }

    @Test("A decline writes NO entitlement and surfaces the typed reason")
    func declineWritesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        await gateway.forceFailure(.cardDeclined)

        let viewModel = try await makeViewModel(gateway: gateway)
        await viewModel.pay()

        #expect(viewModel.failureReason == .cardDeclined)
        #expect(try await store.subscription(for: "u1") == nil, "a decline must not half-upgrade the account")
        #expect(viewModel.receipt == nil)
    }

    @Test("A declined card is not retryable; a network drop is")
    func retryabilityFollowsTheReason() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)

        await gateway.forceFailure(.cardDeclined)
        let declined = try await makeViewModel(gateway: gateway)
        await declined.pay()
        #expect(declined.canRetrySameMethod == false)

        await gateway.forceFailure(.network)
        let flaky = try await makeViewModel(gateway: gateway)
        await flaky.pay()
        #expect(flaky.canRetrySameMethod)
    }

    @Test("Replaying the same order reuses the original charge — no double charge")
    func replayIsIdempotent() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let order = try makeOrder()
        let cards = cardStore()

        for _ in 0..<2 {
            let viewModel = PaymentViewModel(order: order, gateway: gateway, savedCards: cards)
            await viewModel.loadSavedCards()
            await viewModel.pay()
        }

        #expect(try await store.payments(for: "u1").count == 1)
    }

    @Test("Trying another method returns to the picker with the failure cleared")
    func chooseAnotherMethod() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        await gateway.forceFailure(.insufficientFunds)

        let viewModel = try await makeViewModel(gateway: gateway)
        await viewModel.pay()
        #expect(viewModel.failureReason != nil)

        viewModel.chooseAnotherMethod()
        #expect(viewModel.failureReason == nil)
        #expect(viewModel.phase == .choosing)
    }

    @Test("The receipt names the card's last four and the charge reference")
    func receiptRows() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        await viewModel.pay()

        let receipt = try #require(viewModel.receipt)
        let rows = viewModel.receiptRows(receipt)
        let values = rows.map(\.value).joined(separator: " | ")

        #expect(values.contains("4242"), "the sandbox card's last four")
        #expect(values.contains(receipt.tapChargeId))
    }

    @Test("The unlocked list is the plan's entitlement, with unlimited spelled out")
    func unlockedRows() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(plan: .pro, gateway: gateway)

        await viewModel.pay()

        let rows = viewModel.unlockedRows(.pro)
        #expect(rows.count == 3)
        // Pro is unlimited on materials and groups.
        #expect(rows.contains { $0.value == L10n.subscriptionUnlimited.string })
    }

    @Test("KNET is not offered in the method list")
    func knetIsNotOffered() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        // The order summary on L03 names these three, so L04 must not offer a fourth.
        #expect(viewModel.methods == [.card, .benefitPay, .applePay])
        #expect(viewModel.methods.contains(.knet) == false)

        // …but the CASE survives, and still has its name: a stored KNET receipt from the gateway
        // (or from a student's history) has to render, and deleting the case would break reading
        // records the server still understands.
        #expect(PaymentMethod.allCases.contains(.knet), "the case stays; only the menu omits it")
        #expect(viewModel.methodName(.knet) == L10n.subscriptionMethodKnet.string)
    }

    // MARK: - The Card row and the saved card behind Pay (L04)

    @Test("With a saved card the Card row names it as the default")
    func cardRowNamesTheDefaultCard() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(gateway: gateway)

        let card = try #require(viewModel.defaultCard)
        #expect(card.last4 == "4242")
        #expect(card.isDefault)

        // "Visa •••• 4242 · default" — the card line, then the default marker.
        #expect(viewModel.cardRowSummary == L10n.savedCardsDefaultLine.string(
            L10n.savedCardsCardLine.string(card.brand, card.last4)
        ))
        #expect(viewModel.cardRowSummary.contains("4242"))
        #expect(viewModel.cardRowSummary.contains("default"))

        // A card exists, so there is nothing to fix and Pay is live.
        #expect(viewModel.canPay)
        #expect(viewModel.cardRequiredHint == nil)
    }

    @Test("With no saved card the Card row offers to add one and Pay is disabled")
    func withoutACardPayIsDisabled() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], gateway: gateway)

        #expect(viewModel.defaultCard == nil)
        #expect(viewModel.method == .card, "Card is the default method")
        #expect(viewModel.cardRowSummary == L10n.savedCardsAdd.string)
        #expect(viewModel.canPay == false)
        #expect(viewModel.cardRequiredHint == L10n.subscriptionCardRequiredHint.string)
    }

    @Test("A Card payment with no card is refused before the gateway is asked")
    func payingWithoutACardChargesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], gateway: gateway)

        await viewModel.pay()

        // Nothing started, nothing written: the screen must not begin a payment with no card.
        #expect(viewModel.phase == .choosing)
        #expect(viewModel.receipt == nil)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("The other methods do not need a saved card")
    func benefitPayNeedsNoCard() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = try await makeViewModel(cards: [], gateway: gateway)

        #expect(viewModel.canPay == false, "Card is selected, and there is no card")

        viewModel.method = .benefitPay
        #expect(viewModel.requiresSavedCard == false)
        #expect(viewModel.canPay)
        #expect(viewModel.cardRequiredHint == nil)

        await viewModel.pay()
        #expect(viewModel.receipt != nil, "BenefitPay needs no saved card to succeed")
    }
}
