//
//  AdminPaymentMonitorFirestoreMapper.swift
//  StudyForge
//
//  F12 (K01) — converts a `payments/{id}` document into a `MonitoredPayment`.
//
//  Pure Foundation: nothing here imports Firebase, so the field layout is proved by a unit test
//  that needs no project and no SDK — the split `ModerationFirestoreMapper` and
//  `BookmarkFirestoreMapper` already use (docs/23).
//
//  WHY DATES ARRIVE AS NUMBERS
//  ---------------------------
//  A Firestore `Timestamp` is a Firebase type the test target does not link (docs/04 §8). The
//  STORE, which already links `FirebaseFirestore`, normalises it to `timeIntervalSince1970`
//  before calling in, so this file stays pure.
//
//  WHAT `payments/{id}` ACTUALLY CARRIES
//  -------------------------------------
//  Written by `createCharge` and then `tapWebhook` (`backend/functions/src/index.ts`):
//
//      uid             string    required — who was charged
//      plan            string    plus | pro
//      term            string    monthly | annual
//      amountFils      number    VAT-inclusive, in fils
//      vatFils         number    written by the webhook
//      currency        string    BHD
//      status          string    INITIATED | CAPTURED | refunded
//      tapChargeId     string    the gateway reference
//      idempotencyKey  string
//      redirectURL     string    may be null
//      createdAt       timestamp
//      paidAt          timestamp present only once captured
//
//  `method` and `last4` are deliberately NOT read: the backend never writes them, so a monitor
//  that displayed them would be inventing data.
//

import Foundation

/// Converts `payments/{id}` documents into `MonitoredPayment` values.
struct AdminPaymentMonitorMapper {

    /// Cannot be instantiated: this is a namespace for static conversion functions, mirroring
    /// `ModerationFirestoreMapper` and `AuthInput`.
    private init() {}

    /// Decodes one document, or `nil` when it cannot be a charge an admin can act on.
    ///
    /// A charge with no owner is refused rather than shown with a blank name: there is nobody
    /// to contact and nothing to reconcile, so it is a malformed record, and the store turns
    /// that into a failed read rather than a row that means nothing.
    static func payment(from data: [String: Any], id: String) -> MonitoredPayment? {
        guard let uid = data["uid"] as? String, !uid.isEmpty else { return nil }

        return MonitoredPayment(
            id: id,
            uid: uid,
            planRaw: data["plan"] as? String ?? "",
            termRaw: data["term"] as? String ?? "",
            amountFils: int(data["amountFils"]) ?? 0,
            currency: data["currency"] as? String ?? MoneyCurrency.bhd,
            status: PaymentMonitorStatus.fromStored(data["status"] as? String),
            tapChargeId: data["tapChargeId"] as? String ?? id,
            // `paidAt` exists only once the webhook has captured the charge, so a still-pending
            // row falls back to creation time — and then to the EPOCH rather than to "now",
            // because a date the record never carried must not read as freshly filed.
            createdAt: date(data["paidAt"]) ?? date(data["createdAt"]) ?? Date(timeIntervalSince1970: 0)
        )
    }

    private static func date(_ value: Any?) -> Date? {
        double(value).map { Date(timeIntervalSince1970: $0) }
    }

    /// A Firestore number, whether it arrives as a Swift `Double`/`Int` or a bridged `NSNumber`.
    private static func double(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }

    private static func int(_ value: Any?) -> Int? {
        if let value = value as? Int { return value }
        if let value = value as? NSNumber { return value.intValue }
        return nil
    }
}
