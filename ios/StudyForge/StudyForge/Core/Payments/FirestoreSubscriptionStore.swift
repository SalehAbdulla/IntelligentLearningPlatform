//
//  FirestoreSubscriptionStore.swift
//  StudyForge
//
//  F13: reads the entitlement and receipts the Tap webhook writes to Firestore.
//
//  WHY THIS STORE IS READ-ONLY
//  ---------------------------
//  `backend/firestore.rules` makes `subscriptions/{uid}` and `payments/{paymentId}`
//  Cloud-Function-write-only: entitlements come from the Tap webhook and nowhere else. The two
//  write methods below therefore throw rather than pretend. The real gateway never calls them;
//  it only reads what the webhook has already written, which is the property the access model
//  depends on.
//

import Foundation
import FirebaseFirestore

actor FirestoreSubscriptionStore: SubscriptionStore {

    private let db = Firestore.firestore()

    func subscription(for uid: String) async throws -> Subscription? {
        // `.server` deliberately. The default source is `.default`, which Firestore serves from its
        // local cache when the network is unavailable — and `AIEntitlementSource.confirmed` is a
        // claim that the record WAS read. Reporting a cached document as `confirmed` would let a
        // refunded or expired account keep a paid AI ceiling purely by being offline, which is the
        // exact staleness the entitlement contract exists to exclude.
        let snapshot = try await db.collection("subscriptions")
            .document(uid)
            .getDocument(source: .server)

        guard snapshot.exists else { return nil }
        guard let data = snapshot.data() else { throw SubscriptionError.storageFailed }
        return try Self.decodeSubscription(uid: uid, data: data)
    }

    /// Holds the Firestore listener so it can be removed from a `@Sendable` termination handler.
    ///
    /// `@unchecked Sendable` because a `ListenerRegistration` is a handle rather than mutable state:
    /// the only thing done with it is `remove()`, which Firebase documents as safe from any thread.
    private final class ListenerBox: @unchecked Sendable {
        private let registration: ListenerRegistration
        init(_ registration: ListenerRegistration) { self.registration = registration }
        func remove() { registration.remove() }
    }

    /// Observes `subscriptions/{uid}` until the stream is cancelled.
    ///
    /// This is what makes the entitlement LIVE rather than only as fresh as the last authentication
    /// event. The Tap webhook writes the record; without a listener a refund or a cancellation would
    /// not reach the AI ceiling until the next launch, and a student whose plan had just been
    /// refunded would keep spending a paid allowance.
    ///
    /// Yields an invalidation even on listener error, so the consumer can recheck authority.
    func subscriptionChanges(for uid: String) async -> AsyncStream<Subscription?> {
        let reference = db.collection("subscriptions").document(uid)

        return AsyncStream { continuation in
            let listener = reference.addSnapshotListener { snapshot, _ in
                if let snapshot, snapshot.exists, let data = snapshot.data() {
                    continuation.yield(try? Self.decodeSubscription(uid: uid, data: data))
                } else {
                    continuation.yield(nil)
                }
            }
            let box = ListenerBox(listener)
            continuation.onTermination = { _ in box.remove() }
        }
    }

    /// The one decoder, shared by the one-shot read and the listener so they cannot drift apart.
    private static func decodeSubscription(uid: String, data: [String: Any]) throws -> Subscription {
        guard let plan = SubscriptionPlan(rawValue: data["plan"] as? String ?? ""),
              let status = SubscriptionStatus(rawValue: data["status"] as? String ?? "") else {
            throw SubscriptionError.storageFailed
        }
        let subscription = Subscription(
            id: uid,
            plan: plan,
            status: status,
            periodStart: (data["periodStart"] as? Timestamp)?.dateValue(),
            periodEnd: (data["periodEnd"] as? Timestamp)?.dateValue(),
            tapChargeId: data["tapChargeId"] as? String,
            autoRenews: data["autoRenews"] as? Bool ?? false
        )
        if plan.isPaid, status == .active || status == .cancelled {
            guard subscription.hasValidPaidPeriod,
                  data["periodStart"] == nil || subscription.periodStart != nil else {
                throw SubscriptionError.storageFailed
            }
        }
        return subscription
    }

    func payments(for uid: String) async throws -> [PaymentRecord] {
        let snapshot = try await db.collection("payments")
            .whereField("uid", isEqualTo: uid)
            .order(by: "paidAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap(Self.decode)
    }

    func succeededPayment(idempotencyKey: String) async throws -> PaymentRecord? {
        let snapshot = try await db.collection("payments")
            .whereField("idempotencyKey", isEqualTo: idempotencyKey)
            .whereField("status", isEqualTo: "CAPTURED")
            .limit(to: 1)
            .getDocuments()
        return snapshot.documents.first.flatMap(Self.decode)
    }

    // MARK: Writes, refused by rule

    func upsert(_ subscription: Subscription) async throws {
        // The webhook is the only writer of `subscriptions/{uid}`; a client write is denied.
        throw SubscriptionError.storageFailed
    }

    func record(_ payment: PaymentRecord) async throws {
        throw SubscriptionError.storageFailed
    }

    // MARK: Decoding

    private static func decode(_ document: QueryDocumentSnapshot) -> PaymentRecord? {
        let data = document.data()
        guard
            let uid = data["uid"] as? String,
            let plan = SubscriptionPlan(rawValue: data["plan"] as? String ?? ""),
            let term = BillingTerm(rawValue: data["term"] as? String ?? "")
        else { return nil }

        return PaymentRecord(
            id: document.documentID,
            uid: uid,
            plan: plan,
            term: term,
            amountFils: data["amountFils"] as? Int ?? 0,
            vatFils: data["vatFils"] as? Int ?? 0,
            currency: data["currency"] as? String ?? MoneyCurrency.bhd,
            method: PaymentMethod(rawValue: data["method"] as? String ?? "") ?? .card,
            last4: data["last4"] as? String,
            tapChargeId: data["tapChargeId"] as? String ?? document.documentID,
            idempotencyKey: data["idempotencyKey"] as? String ?? "",
            status: Self.status(from: data["status"] as? String),
            paidAt: (data["paidAt"] as? Timestamp)?.dateValue() ?? .now
        )
    }

    /// The webhook writes Tap's status vocabulary ("CAPTURED"); the app's is succeeded/failed.
    private static func status(from raw: String?) -> PaymentStatus {
        switch raw {
        case "CAPTURED", "succeeded": .succeeded
        case "refunded": .refunded
        default: .failed
        }
    }
}
