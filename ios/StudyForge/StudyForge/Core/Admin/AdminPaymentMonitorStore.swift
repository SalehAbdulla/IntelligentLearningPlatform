//
//  AdminPaymentMonitorStore.swift
//  StudyForge
//
//  F12 (K01) — where the admin's view of EVERY payment comes from (docs/03 §K; docs/05 §2
//  `payments`).
//
//  WHY THIS IS A SEPARATE SEAM FROM `SubscriptionStore`
//  ---------------------------------------------------
//  `SubscriptionStore` (F13) is a RECEIPT store: it answers "what did THIS student pay",
//  keyed by uid, in the student-facing vocabulary (succeeded / failed / refunded).
//  `firestore.rules` already grants an admin a read of the whole `payments` collection, and
//  the admin monitor asks a DIFFERENT question over the SAME collection — "what is happening
//  across the platform, and is any charge still pending" — so it is a different query with a
//  different vocabulary. A second seam, not a second receipt store.
//
//  REUSED, NOT REIMPLEMENTED: the `payments` collection, the charge fields the webhook writes,
//  `SubscriptionPlan` / `BillingTerm` for the plan vocabulary, and `MoneyText` for amounts.
//
//  READ-ONLY, AND WHY THAT IS THE WHOLE CONTRACT. A monitor observes. The only money-moving
//  action in this project — a refund — is `refundCharge`, a Cloud Function behind the admin
//  custom claim (docs/04 §6). Nothing here duplicates it, and nothing here writes.
//

import Foundation

/// Reads every payment the platform has recorded.
protocol AdminPaymentMonitorStore: Sendable {

    /// Every recorded payment, most recent first.
    func payments() async throws -> [MonitoredPayment]
}

/// Failures from the payment-monitor layer, in the app's own vocabulary.
///
/// Shares `AdminError` with the other admin stores: all of them are "the admin layer could not
/// read its own records", and a second spelling would not tell anyone anything new.
typealias AdminPaymentMonitorError = AdminError
