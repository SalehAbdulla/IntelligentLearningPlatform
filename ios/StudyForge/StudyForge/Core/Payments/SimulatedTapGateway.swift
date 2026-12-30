//
//  SimulatedTapGateway.swift
//  StudyForge
//
//  F13 — a deterministic stand-in for the Tap sandbox and its webhook (docs/04 §6).
//
//  WHAT THIS IS, AND WHAT IT IS NOT
//  --------------------------------
//  It is NOT a mock. A mock returns canned values; this models the REAL sequence the
//  production gateway performs, and it writes the entitlement itself exactly as the
//  webhook does — because the property the feature is really about is that the ENTITLEMENT
//  IS WRITTEN SERVER-SIDE and the app merely observes it (docs/04 §6 point 3). A gateway
//  that returned a success without persisting would let the UI show a plan the account
//  does not have, and the whole "the client is never trusted" claim would be a comment
//  rather than behaviour.
//
//  WHY IT EXISTS AT ALL
//  --------------------
//  The Tap iOS SDK is not integrated, and no Blaze plan means `createCharge`/`tapWebhook`
//  cannot deploy (docs/09 D22). Without this, F13 has no demonstrable happy path — the
//  same reason `MockProvider` serves tier-1 AI in the Simulator. Swapping in the real
//  `TapPaymentsGateway` is a one-line change in `AppContainer`, which is the point of the
//  protocol.
//
//  THE THREE PROPERTIES IT PROVES
//  ------------------------------
//  1. **Idempotency.** Replaying the same order (same key) returns the ORIGINAL charge
//     instead of taking the money again.
//  2. **Server authority.** A success returns the entitlement the gateway persisted, not
//     one the caller handed in.
//  3. **Graceful failure.** An injected decline returns a typed reason and writes NO
//     entitlement — so a failed payment cannot leave a half-upgraded account.
//

import Foundation

actor SimulatedTapGateway: PaymentGateway {

    private let store: any SubscriptionStore

    /// The account's store credit, when the app has one wired in.
    ///
    /// Optional so a test that only cares about the entitlement does not have to build a wallet.
    /// When it IS present, a successful charge writes the two rows a wallet purchase produces —
    /// and a declined one writes none, which is what makes "a decline changes nothing" true of the
    /// wallet as well as of the plan.
    private let wallet: (any WalletStore)?

    /// How long the "processing" state lingers, so the flow is observable. Tests pass
    /// `.zero` and never wait.
    private let latency: Duration

    /// The next charge fails with this, until cleared. This is L09's failure path and the
    /// only way to reach it on demand.
    private var forcedFailure: PaymentFailureReason?

    /// Last-four shown on a simulated card receipt when the order carries none. Tap's documented
    /// sandbox card ends in 4242.
    private let sandboxCardLast4 = "4242"

    /// The card ending that the sandbox rejects, on purpose.
    ///
    /// A fixed, documented value rather than a random decline: a demo needs a way to reach the
    /// failure screen on demand, and a tester who has been told "end in 0002" can do it every time.
    static let declinedCardLast4 = "0002"

    init(
        store: any SubscriptionStore,
        wallet: (any WalletStore)? = nil,
        latency: Duration = .milliseconds(700)
    ) {
        self.store = store
        self.wallet = wallet
        self.latency = latency
    }

    // MARK: PaymentGateway

    func startCheckout(order: Order, method: PaymentMethod) async throws -> PaymentOutcome {
        if latency > .zero {
            try? await Task.sleep(for: latency)
        }

        // 1. Idempotency — but ONLY for the thing this order actually buys.
        //
        //    A retried tap on the same day must reuse the charge that already happened rather than
        //    take the money twice (docs/04 §6 point 4). What it must NOT do is answer a NEW purchase
        //    with an OLD receipt: after "Cancel now" the account is Free while the receipt for the
        //    cancelled period still carries this order's key, and reusing it would return a
        //    success that grants nothing — the student pays attention, sees a receipt, and stays on
        //    Free. So the reuse requires the CURRENT subscription to be paid, still entitled, and
        //    for the same plan and term this order is buying.
        if let existing = try await store.succeededPayment(idempotencyKey: order.idempotencyKey),
           let subscription = try await store.subscription(for: order.uid),
           subscription.plan.isPaid,
           subscription.isEntitled,
           subscription.plan == order.plan,
           subscription.term == order.term {
            return .succeeded(subscription: subscription, receipt: existing)
        }

        // 2. The injected decline, and the documented SANDBOX card. A failed attempt is recorded
        //    for an honest history, but NO entitlement and NO wallet row is written — a decline
        //    must leave the account exactly as it was, which is what the failure screen promises.
        //
        //    The sandbox card only counts when a CARD is actually being charged: a wallet-covered
        //    order takes no card, so nothing about a card can decline it.
        let sandboxReason: PaymentFailureReason? =
            method == .card && order.totalFils > 0 && order.cardLast4 == Self.declinedCardLast4
                ? .cardDeclined
                : nil

        if let reason = forcedFailure ?? sandboxReason {
            try await store.record(declineRecord(for: order, reason: reason, method: method))
            return .failed(reason)
        }

        // 3. Success: write the entitlement AND the receipt, in that order, exactly as the
        //    webhook does before it answers Tap 200.
        let now = Date.now
        let chargeId = "tap_test_\(UUID().uuidString.prefix(12))"

        let subscription = Subscription(
            id: order.uid,
            plan: order.plan,
            status: .active,
            periodStart: now,
            periodEnd: Self.periodEnd(for: order.term, from: now),
            tapChargeId: chargeId,
            autoRenews: true,
            term: order.term,
            paidFils: order.valuePaidFils
        )

        let receipt = PaymentRecord(
            id: UUID().uuidString,
            uid: order.uid,
            plan: order.plan,
            term: order.term,
            amountFils: order.totalFils,
            vatFils: order.vatFils,
            currency: order.currency,
            method: method,
            // A card's digits belong on the receipt only when a card was charged. A wallet-covered
            // order has no PAN behind it — not even the sandbox's stand-in.
            last4: method == .card && order.totalFils > 0
                ? (order.cardLast4 ?? sandboxCardLast4)
                : nil,
            tapChargeId: chargeId,
            idempotencyKey: order.idempotencyKey,
            status: .succeeded,
            paidAt: now,
            discountFils: order.discountFils,
            walletFils: order.walletFils
        )

        try await store.upsert(subscription)
        try await store.record(receipt)
        await writeWalletRows(for: order, at: now)

        return .succeeded(subscription: subscription, receipt: receipt)
    }

    func restoreEntitlements(uid: String) async throws -> Subscription? {
        try await store.subscription(for: uid)
    }

    // MARK: Controls

    /// Makes the next checkout fail with `reason`. Pass `nil` to restore success.
    func forceFailure(_ reason: PaymentFailureReason?) {
        forcedFailure = reason
    }

    // MARK: Helpers

    /// One month for a monthly term, one year for an annual one, by CALENDAR arithmetic —
    /// not "add 30/365 days", which drifts across months and leap years.
    static func periodEnd(for term: BillingTerm, from start: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar.date(
            byAdding: term == .annual ? .year : .month,
            value: 1,
            to: start
        ) ?? start
    }

    /// Writes the ledger rows a successful wallet purchase produces.
    ///
    /// Two rows, in this order, because that is what actually happened: the unused value of the plan
    /// being moved off becomes credit, and the credit spent on this order becomes a debit. Nothing
    /// is written when the order neither creates nor spends credit, so an ordinary card purchase
    /// leaves no noise in the history.
    ///
    /// A store failure is swallowed: the payment HAS succeeded, and turning a completed purchase
    /// into a failure because a ledger row could not be written would be the worse outcome. The
    /// entitlement is already correct; the wallet row is the record of it, not the cause.
    private func writeWalletRows(for order: Order, at now: Date) async {
        guard let wallet else { return }

        if order.pendingCreditFils > 0 {
            try? await wallet.append(WalletEntry(
                uid: order.uid,
                kind: .credit,
                amountFils: order.pendingCreditFils,
                reason: .unusedPeriod,
                createdAt: now
            ))
        }

        if order.walletFils > 0 {
            try? await wallet.append(WalletEntry(
                uid: order.uid,
                kind: .debit,
                amountFils: order.walletFils,
                reason: .payment,
                createdAt: now
            ))
        }
    }

    /// The record left behind by a decline. `status: .failed`, and a charge id that is
    /// clearly not a real reference, so a failed attempt can never be mistaken for a
    /// receipt.
    private func declineRecord(
        for order: Order,
        reason: PaymentFailureReason,
        method: PaymentMethod
    ) -> PaymentRecord {
        PaymentRecord(
            id: UUID().uuidString,
            uid: order.uid,
            plan: order.plan,
            term: order.term,
            amountFils: order.totalFils,
            vatFils: order.vatFils,
            currency: order.currency,
            method: method,
            last4: nil,
            tapChargeId: "declined_\(reason.rawValue)",
            idempotencyKey: order.idempotencyKey,
            status: .failed,
            paidAt: .now
        )
    }
}


