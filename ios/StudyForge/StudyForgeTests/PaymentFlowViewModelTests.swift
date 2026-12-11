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

    @Test("A successful charge leaves an entitlement AND a receipt in the store")
    func successWritesBoth() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)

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

        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)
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
        let declined = PaymentViewModel(order: try makeOrder(), gateway: gateway)
        await declined.pay()
        #expect(declined.canRetrySameMethod == false)

        await gateway.forceFailure(.network)
        let flaky = PaymentViewModel(order: try makeOrder(), gateway: gateway)
        await flaky.pay()
        #expect(flaky.canRetrySameMethod)
    }

    @Test("Replaying the same order reuses the original charge — no double charge")
    func replayIsIdempotent() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let order = try makeOrder()

        await PaymentViewModel(order: order, gateway: gateway).pay()
        await PaymentViewModel(order: order, gateway: gateway).pay()

        #expect(try await store.payments(for: "u1").count == 1)
    }

    @Test("Concurrent retries share one receipt, and a separate checkout can succeed")
    func concurrentAndSeparatePurchases() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let firstOrder = try makeOrder()
        async let first = gateway.startCheckout(order: firstOrder, method: .card)
        async let retry = gateway.startCheckout(order: firstOrder, method: .card)
        let outcomes = try await (first, retry)
        #expect(outcomes.0 == outcomes.1)
        #expect(try await store.payments(for: "u1").count == 1)

        let secondOrder = try makeOrder(plan: .pro)
        _ = try await gateway.startCheckout(order: secondOrder, method: .card)
        #expect(try await store.payments(for: "u1").count == 2)
        #expect(try await store.subscription(for: "u1")?.plan == .pro)
    }

    @Test("Cancelling simulated processing commits neither receipt nor entitlement")
    func cancelledSimulationDoesNotPersist() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .seconds(1))
        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)
        let task = Task { await viewModel.pay() }
        task.cancel()
        await task.value
        #expect(viewModel.phase == .cancelled)
        #expect(try await store.subscription(for: "u1") == nil)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("Trying another method returns to the picker with the failure cleared")
    func chooseAnotherMethod() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        await gateway.forceFailure(.insufficientFunds)

        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)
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
        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)

        await viewModel.pay()

        let receipt = try #require(viewModel.receipt)
        let rows = viewModel.receiptRows(receipt)
        let values = rows.map(\.value).joined(separator: " | ")

        #expect(values.contains("4242"), "the sandbox card's last four")
        #expect(values.contains(receipt.tapChargeId))
    }

    @Test("The receipt's breakdown adds up in fils, and comes from the persisted record")
    func receiptBreakdownAddsUp() async throws {
        let viewModel = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )

        await viewModel.pay()

        let receipt = try #require(viewModel.receipt)
        let money = viewModel.receiptBreakdown(receipt)

        // The requirement's assertion, in integer fils: nothing rounds, so a wrong
        // inclusive/exclusive direction cannot hide behind a formatted string.
        #expect(money.subtotalFils + money.vatFils == money.totalFils)
        #expect(money.totalFils == receipt.amountFils,
                "the total is what the record says was charged, not a re-derived price")
        #expect(money.vatFils == receipt.vatFils)
        #expect(money.subtotalFils == receipt.amountFils - receipt.vatFils)
        #expect(money.vatFils > 0 && money.vatFils < money.totalFils,
                "VAT is a portion of the inclusive total, so it can never equal or exceed it")

        let rows = viewModel.receiptRows(receipt)
        #expect(Array(rows.prefix(3).map(\.id)) == ["subtotal", "vat", "total"])
        #expect(Array(rows.suffix(3).map(\.id)) == ["method", "reference", "date"],
                "the method, reference and date rows survive the breakdown")
        #expect(rows[0].value == MoneyText.price(money.subtotalFils))
        #expect(rows[1].value == MoneyText.price(money.vatFils))
        #expect(rows[2].value == MoneyText.price(money.totalFils))
    }

    @Test("A malformed record cannot render a negative subtotal or VAT above the total")
    func receiptBreakdownClampsBadRecords() throws {
        let viewModel = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )
        let bad = PaymentRecord(
            id: "bad",
            uid: "u1",
            plan: .plus,
            term: .monthly,
            amountFils: 1_000,
            vatFils: 5_000,
            currency: MoneyCurrency.bhd,
            method: .card,
            last4: nil,
            tapChargeId: "tap_bad",
            idempotencyKey: "k",
            status: .succeeded,
            paidAt: .now
        )

        let money = viewModel.receiptBreakdown(bad)

        #expect(money.subtotalFils == 0)
        #expect(money.vatFils == 1_000)
        #expect(money.subtotalFils + money.vatFils == money.totalFils)
    }

    @Test("The unlocked list is the plan's entitlement, with unlimited spelled out")
    func unlockedRows() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaymentViewModel(order: try makeOrder(plan: .pro), gateway: gateway)

        await viewModel.pay()

        let rows = viewModel.unlockedRows(.pro)
        // R25: the materials and group-space rows were removed because no limit was enforced for
        // them. Only the genuinely metered allowance remains, and Pro is unlimited on it.
        #expect(rows.count == 1)
        #expect(rows.first?.id == "ai")
        #expect(rows.contains { $0.value == L10n.subscriptionUnlimited.string })
    }
    @Test("Every simulated method preserves the selection and grants only on confirmation",
          arguments: PaymentMethod.allCases)
    func simulatedMethodOutcomes(method: PaymentMethod) async throws {
        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let order = try makeOrder()
        let model = PaymentViewModel(order: order, gateway: gateway)
        model.method = method

        await model.pay(simulating: .cancelled)
        #expect(model.phase == .cancelled)
        #expect(model.method == method)
        #expect(model.order == order)

        await model.pay(simulating: .pending)
        #expect(model.phase == .pending)
        model.chooseAnotherMethod()
        #expect(model.method == method)

        await model.pay(simulating: .failed(.threeDSecureTimeout))
        #expect(model.failureReason == .threeDSecureTimeout)
        #expect(try await store.subscription(for: order.uid) == nil)
        #expect(try await store.payments(for: order.uid).isEmpty)

        await model.pay()
        #expect(model.receipt?.method == method)
        #expect(try await store.subscription(for: order.uid)?.isPremium == true)
        await model.pay()
        #expect(try await store.payments(for: order.uid).count == 1)
    }

    // MARK: VoiceOver announcements (F13)

    @Test("Nothing is announced while the student is still choosing a method")
    func announcementIsSilentBeforeACharge() throws {
        let viewModel = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )

        #expect(viewModel.phaseAnnouncement == nil,
                "announcing before a charge would interrupt the tap that has not happened yet")
    }

    @Test("A pending charge and a cancellation are both announced")
    func pendingAndCancelledAreAnnounced() async throws {
        let pending = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )
        await pending.pay(simulating: .pending)
        #expect(pending.phaseAnnouncement == L10n.subscriptionDemoPendingStatus.string)
        #expect(pending.receipt == nil, "pending must never read as a receipt")

        let cancelled = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )
        await cancelled.pay(simulating: .cancelled)
        #expect(cancelled.phaseAnnouncement == L10n.subscriptionDemoCancelled.string)
    }

    @Test("A receipt is announced with the plan the student now holds")
    func receiptIsAnnouncedWithThePlan() async throws {
        let viewModel = PaymentViewModel(
            order: try makeOrder(),
            gateway: SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        )

        await viewModel.pay()

        let announcement = try #require(viewModel.phaseAnnouncement)
        #expect(announcement.hasPrefix(L10n.subscriptionSuccessTitle.string))
        #expect(announcement.contains(SubscriptionPlan.plus.displayName),
                "the announcement names what was unlocked, so a VoiceOver user knows the outcome")
    }

    @Test("A decline is announced as a failure, never as a receipt")
    func declineIsAnnouncedAsFailure() async throws {
        let gateway = SimulatedTapGateway(store: InMemorySubscriptionStore(), latency: .zero)
        await gateway.forceFailure(.cardDeclined)
        let viewModel = PaymentViewModel(order: try makeOrder(), gateway: gateway)

        await viewModel.pay()

        #expect(viewModel.phaseAnnouncement == L10n.subscriptionFailedTitle.string)
        #expect(viewModel.receipt == nil)
    }

}
