//
//  StoreKitGatewayTests.swift
//  StudyForgeTests
//
//  Tests for F13's App Store gateway: a verified purchase writes an entitlement, a cancel
//  writes nothing, an unavailable product fails cleanly, and restore reads the entitlement.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("StoreKit payments gateway (F13)")
struct StoreKitGatewayTests {

    /// A StoreKit seam returning canned results, so the gateway is tested without StoreKit.
    private struct FakeStoreKit: StoreKitPurchasing {
        var purchaseResult: VerifiedPurchase? = nil
        var purchaseError: StorePurchaseError? = nil
        var entitlements: [VerifiedPurchase] = []

        func products(for ids: [String]) async throws -> [StoreProduct] {
            ids.map { StoreProduct(id: $0, displayPrice: "BHD 1.900") }
        }

        func purchase(productId: String, appAccountToken: UUID) async throws -> VerifiedPurchase {
            if let purchaseError { throw purchaseError }
            guard let purchaseResult else { throw StorePurchaseError.unavailable }
            return purchaseResult
        }

        func currentEntitlements() async -> [VerifiedPurchase] { entitlements }
    }

    private func order(plan: SubscriptionPlan = .plus, term: BillingTerm = .monthly) -> Order {
        Order(
            uid: "u1",
            plan: plan,
            term: term,
            subtotalFils: 1_727,
            discountFils: 0,
            vatFils: 173,
            totalFils: 1_900,
            currency: MoneyCurrency.bhd,
            promoCode: nil
        )
    }

    private func verifiedPurchase(
        expires: Date? = Date.now.addingTimeInterval(30 * 24 * 3600),
        revoked: Bool = false,
        token: UUID? = StoreKitGateway.accountToken(for: "u1")
    ) -> VerifiedPurchase {
        VerifiedPurchase(
            productId: "com.studyforge.app.plus.monthly",
            transactionId: "2000000123",
            purchaseDate: .now,
            expirationDate: expires,
            isRevoked: revoked,
            appAccountToken: token
        )
    }

    @Test("A verified purchase writes the entitlement and returns the receipt")
    func purchaseSucceeds() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseResult: verifiedPurchase()),
            entitlements: store
        )

        let outcome = try await gateway.startCheckout(order: order(), method: .card)

        guard case .succeeded(let subscription, let receipt) = outcome else {
            Issue.record("expected success, got \(outcome)")
            return
        }
        #expect(subscription.plan == .plus)
        #expect(receipt.tapChargeId == "2000000123")
        let persisted = try await store.subscription(for: "u1")
        #expect(persisted?.plan == .plus)
    }

    @Test("A cancelled purchase returns .cancelled and writes nothing")
    func cancelWritesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseError: .userCancelled),
            entitlements: store
        )

        let outcome = try await gateway.startCheckout(order: order(), method: .card)

        #expect(outcome == .cancelled)
        let persisted = try await store.subscription(for: "u1")
        #expect(persisted == nil)
    }

    @Test("An unavailable product fails cleanly")
    func unavailableFails() async throws {
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseError: .unavailable),
            entitlements: InMemorySubscriptionStore()
        )

        let outcome = try await gateway.startCheckout(order: order(), method: .card)
        #expect(outcome == .failed(.gatewayUnavailable))
    }

    @Test("A current paid record is not evidence of a new StoreKit restore")
    @MainActor
    func emptyRestorePreservesIndependentEntitlement() async throws {
        let existing = Subscription(
            id: "u1", plan: .plus, status: .active, periodEnd: .distantFuture
        )
        let store = InMemorySubscriptionStore(seededWith: [existing])
        let gateway = StoreKitGateway(store: FakeStoreKit(), entitlements: store)
        let model = PaywallViewModel(uid: "u1", store: store, gateway: gateway)

        await model.load()
        await model.restore()

        if case .none = model.restoreState {} else { Issue.record("Expected no StoreKit purchases") }
        #expect(model.currentPlan == .free)
        #expect(try await store.subscription(for: "u1") == existing)
    }

    @Test("Restore refuses another account's transaction and tokenless legacy transactions")
    func restoreRejectsUnownedPurchases() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(entitlements: [verifiedPurchase(), verifiedPurchase(token: nil)]),
            entitlements: store
        )

        #expect(try await gateway.restoreEntitlements(uid: "u2") == nil)
        #expect(try await store.subscription(for: "u2") == nil)
        try await store.upsert(Subscription(id: "u2", plan: .plus, status: .active, periodEnd: .distantFuture))
        #expect(try await gateway.currentEntitlement(uid: "u2") == nil)
    }

    @Test("A purchase verified for another account is never persisted")
    func purchaseRejectsForeignToken() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseResult: verifiedPurchase(token: StoreKitGateway.accountToken(for: "u2"))),
            entitlements: store
        )

        #expect(try await gateway.startCheckout(order: order(), method: .card) == .failed(.cardDeclined))
        #expect(try await store.subscription(for: "u1") == nil)
    }

    @Test("Restore persists the verified active entitlement without writing a receipt")
    func restoreReadsEntitlement() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(entitlements: [verifiedPurchase()]),
            entitlements: store
        )

        let restored = try await gateway.restoreEntitlements(uid: "u1")
        #expect(restored?.plan == .plus)
        #expect(restored?.isPremium == true)
        #expect(try await store.subscription(for: "u1") == restored)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("A revoked transaction is refused and leaves the store untouched")
    func revokedPurchaseIsRefused() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseResult: verifiedPurchase(revoked: true)),
            entitlements: store
        )

        let outcome = try await gateway.startCheckout(order: order(), method: .card)

        #expect(outcome == .failed(.cardDeclined),
                "a revoked transaction must never be reported as a purchase")
        #expect(try await store.subscription(for: "u1") == nil)
        #expect(try await store.payments(for: "u1").isEmpty)
    }

    @Test("An expired transaction is refused rather than resubscribed")
    func expiredPurchaseIsRefused() async throws {
        let store = InMemorySubscriptionStore()
        let gateway = StoreKitGateway(
            store: FakeStoreKit(purchaseResult: verifiedPurchase(expires: .now.addingTimeInterval(-60))),
            entitlements: store
        )

        let outcome = try await gateway.startCheckout(order: order(), method: .card)

        #expect(outcome == .failed(.cardDeclined),
                "an already-expired period buys nothing, so the paywall must not show a receipt")
        #expect(try await store.subscription(for: "u1") == nil)
    }
}
