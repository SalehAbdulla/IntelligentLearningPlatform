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
        #expect(model.phase == (method == .applePay ? .cancelled : .choosing))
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

}
