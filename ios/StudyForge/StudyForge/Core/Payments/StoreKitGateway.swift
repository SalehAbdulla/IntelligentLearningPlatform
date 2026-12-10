//
//  StoreKitGateway.swift
//  StudyForge
//
//  F13: the App Store route, required by Apple's Guideline 3.1.1 for a real release.
//
//  WHY BOTH A TAP AND A STOREKIT GATEWAY EXIST
//  -------------------------------------------
//  The client brief specifies Tap (a Bahrain gateway). Apple's Guideline 3.1.1 requires digital
//  subscriptions sold in an App Store app to go through StoreKit. Rather than pretend the
//  conflict does not exist, both sit behind `PaymentGateway`, and `AppContainer` picks one by
//  build environment. That is the "professional judgement under LO3" the design document claims,
//  and it has to be TRUE in the code or it is only a paragraph.
//
//  WHERE THE ENTITLEMENT COMES FROM
//  --------------------------------
//  StoreKit is the source of truth: the entitlement is the VERIFIED transaction, not a value
//  this type invents. It is mirrored into the app's own store so the paywall and settings read
//  it the same way they read a Tap entitlement.
//

import Foundation
import CryptoKit

actor StoreKitGateway: PaymentGateway {

    private let store: any StoreKitPurchasing
    private let entitlements: any SubscriptionStore

    init(store: any StoreKitPurchasing, entitlements: any SubscriptionStore) {
        self.store = store
        self.entitlements = entitlements
    }

    /// Stable across devices without exposing the application account ID to StoreKit.
    static func accountToken(for uid: String) -> UUID {
        var bytes = Array(SHA256.hash(data: Data("com.studyforge.app.storekit.account.v1:".appending(uid).utf8)))
        bytes[6] = (bytes[6] & 0x0F) | 0x80
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    func startCheckout(order: Order, method: PaymentMethod) async throws -> PaymentOutcome {
        guard !order.uid.isEmpty, order.promoCode == nil, method == .card,
              let productId = StoreKitCatalogue.productId(order.plan, order.term) else {
            return .failed(.gatewayUnavailable)
        }

        let token = Self.accountToken(for: order.uid)
        let purchase: VerifiedPurchase
        do {
            purchase = try await store.purchase(productId: productId, appAccountToken: token)
        } catch StorePurchaseError.userCancelled {
            // The student backed out. Not an error; the picker simply stays open.
            return .cancelled
        } catch StorePurchaseError.pending {
            return .pending
        } catch {
            return .failed(.gatewayUnavailable)
        }

        let now = Date.now
        guard purchase.appAccountToken == token, !purchase.isRevoked, purchase.productId == productId,
              let end = purchase.expirationDate,
              purchase.purchaseDate <= now, end > now, purchase.purchaseDate < end else {
            return .failed(.cardDeclined)
        }

        let subscription = Subscription(
            id: order.uid,
            plan: order.plan,
            status: .active,
            periodStart: purchase.purchaseDate,
            periodEnd: purchase.expirationDate,
            tapChargeId: purchase.transactionId,
            autoRenews: true
        )

        let receipt = PaymentRecord(
            id: purchase.transactionId,
            uid: order.uid,
            plan: order.plan,
            term: order.term,
            amountFils: order.totalFils,
            vatFils: order.vatFils,
            currency: order.currency,
            method: method,
            last4: nil,
            tapChargeId: purchase.transactionId,
            idempotencyKey: order.idempotencyKey,
            status: .succeeded,
            paidAt: purchase.purchaseDate
        )

        // Mirror the verified transaction into the app's store, so the rest of the app reads an
        // App Store entitlement exactly as it reads a Tap one.
        //
        // NOT `try?`. It used to be, and that was a false-success defect: if the write failed the
        // app returned `.succeeded`, the receipt screen appeared, and the AI ceiling never rose —
        // because `refreshAIEntitlement` re-reads this store and would have found nothing. A
        // purchase that cannot be persisted must be reported as a failure the student can act on
        // ("restore purchases") rather than a success that silently is not one.
        do {
            try await entitlements.upsert(subscription)
            try await entitlements.record(receipt)
        } catch {
            throw PaymentError.entitlementNotPersisted
        }

        return .succeeded(subscription: subscription, receipt: receipt)
    }

    func currentEntitlement(uid: String) async throws -> Subscription? {
        await verifiedEntitlement(uid: uid)
    }

    func restoreEntitlements(uid: String) async throws -> Subscription? {
        guard !uid.isEmpty else { throw PaymentError.notSignedIn }
        guard let subscription = await verifiedEntitlement(uid: uid) else { return nil }
        try await entitlements.upsert(subscription)
        return subscription
    }

    private func verifiedEntitlement(uid: String) async -> Subscription? {
        guard !uid.isEmpty else { return nil }
        let now = Date.now
        let purchases = await store.currentEntitlements()
        let token = Self.accountToken(for: uid)
        let active = purchases.filter { purchase in
            guard purchase.appAccountToken == token, !purchase.isRevoked else { return false }
            guard StoreKitCatalogue.plan(forProductId: purchase.productId) != nil,
                  let expiration = purchase.expirationDate else { return false }
            return expiration > now && purchase.purchaseDate < expiration && purchase.purchaseDate <= now
        }.max { $0.purchaseDate < $1.purchaseDate }

        guard let active, let (plan, _) = StoreKitCatalogue.plan(forProductId: active.productId) else {
            return nil
        }

        return Subscription(
            id: uid,
            plan: plan,
            status: .active,
            periodStart: active.purchaseDate,
            periodEnd: active.expirationDate,
            tapChargeId: active.transactionId,
            autoRenews: true
        )
    }
}
