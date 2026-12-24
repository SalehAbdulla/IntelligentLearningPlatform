//
//  AdminPaymentMonitor.swift
//  StudyForge
//
//  F12 (K01) — one payment as the admin monitor reads it, and the status vocabulary K01 asks
//  for (Successful / Failed / Pending).
//

import Foundation

/// The status an admin monitors.
///
/// K01 names three: Successful, Failed and Pending. This carries a FOURTH — `refunded` — and
/// that is deliberate rather than scope creep: `backend/functions/src/payments.ts` writes
/// `TAP_STATUS.refunded`, so the data really contains it, and a refunded charge is neither a
/// success (the money went back) nor a failure (it was taken first). Folding it into either
/// would be a false statement about money, which is the one thing a payment screen must not
/// make.
enum PaymentMonitorStatus: String, Sendable, CaseIterable, Codable, Identifiable {
    case pending
    case succeeded
    case failed
    case refunded

    var id: String { rawValue }

    /// Maps the value stored in `payments/{id}.status` onto the monitored vocabulary.
    ///
    /// The stored vocabulary is the SERVER's, so both spellings have to be understood: the Tap
    /// webhook writes `INITIATED` / `CAPTURED` / `refunded`, while the app's own encoder writes
    /// `succeeded` / `failed`. An unrecognised value is reported as `.failed` rather than
    /// hidden, which is the same choice `FirestoreSubscriptionStore.status(from:)` already
    /// makes — a charge whose state cannot be described is not silently called successful.
    static func fromStored(_ raw: String?) -> PaymentMonitorStatus {
        switch raw {
        case "CAPTURED", "captured", "succeeded", "SUCCEEDED":
            .succeeded
        case "refunded", "REFUNDED", "refund":
            .refunded
        case "INITIATED", "initiated", "pending", "PENDING":
            .pending
        default:
            .failed
        }
    }

    /// The glyph a row shows beside the status. Not localised, like `AuditAction.symbolName`.
    var symbolName: String {
        switch self {
        case .pending: "clock"
        case .succeeded: "checkmark.circle"
        case .failed: "xmark.octagon"
        case .refunded: "arrow.uturn.backward.circle"
        }
    }

    /// Whether the money is still in flight. Pending is the state that needs an admin's eye —
    /// it is the only one that will change on its own — so the screen can draw attention to it.
    var isOpen: Bool { self == .pending }
}

/// One recorded payment, projected for the monitor.
///
/// A PROJECTION, not a second receipt model: it carries the fields an admin triages with
/// (who, what plan, how much, what state, when) and none of the student-facing receipt
/// furniture. `planRaw`/`termRaw` keep the stored values verbatim so an unrecognised plan is
/// shown as it is stored rather than silently coerced into a real tier.
struct MonitoredPayment: Identifiable, Equatable, Sendable {

    /// The `payments/{id}` document id.
    let id: String

    /// The paying account. The rules key the admin read on the role, not on this field, but an
    /// admin has to know WHO a charge belongs to in order to act on it.
    let uid: String

    /// The stored plan id (`plus` / `pro`), kept raw so an unknown value is visible.
    let planRaw: String

    /// The stored term (`monthly` / `annual`).
    let termRaw: String

    /// Amount charged, VAT included, in fils — the unit the server stores money in.
    let amountFils: Int

    let currency: String

    let status: PaymentMonitorStatus

    /// The gateway's reference, the value support traces a charge by.
    let tapChargeId: String

    /// When the charge was created (or, for a captured charge, when it was paid).
    let createdAt: Date

    /// The plan as a known tier, or `nil` when the stored value is not one this build knows.
    var plan: SubscriptionPlan? { SubscriptionPlan(rawValue: planRaw) }

    /// The billing term, or `nil` for a stored value this build does not recognise.
    var term: BillingTerm? { BillingTerm(rawValue: termRaw) }
}
