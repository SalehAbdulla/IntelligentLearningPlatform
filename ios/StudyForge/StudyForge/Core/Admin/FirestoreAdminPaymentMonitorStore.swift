//
//  FirestoreAdminPaymentMonitorStore.swift
//  StudyForge
//
//  F12 (K01) — an `AdminPaymentMonitorStore` backed by the real `payments` collection.
//
//  WHAT THE RULES ALREADY PERMIT (no backend change needed)
//  --------------------------------------------------------
//  `backend/firestore.rules` gives an admin a read of `payments/{paymentId}`. So the monitor's
//  read goes through a rule that already exists: this file adds no rule and touches no
//  backend-owned file.
//
//  WHY `db` IS COMPUTED, NOT STORED
//  -------------------------------
//  Exactly as `FirestoreModerationStore` documents: `Firestore.firestore()` needs a configured
//  `FirebaseApp`, and the app skips `FirebaseApp.configure()` in a test host
//  (`FirebaseBootstrap.isRunningTests`). Touching Firestore from `init` would crash the test
//  host before a test could run, so the store only reaches for it when payments are read.
//
//  WHY THE SORT IS IN MEMORY
//  -------------------------
//  No `payments(createdAt)` composite index exists in `backend/firestore.indexes.json`, and
//  this file must not touch `backend/`, so `order(by:)` is avoided and newest-first is applied
//  here — the same concession the other F12 stores make.
//

import Foundation
import FirebaseFirestore

/// A `AdminPaymentMonitorStore` backed by `payments/{id}` in Firestore.
actor FirestoreAdminPaymentMonitorStore: AdminPaymentMonitorStore {

    /// Reached lazily on first use — never in `init`. See the note in the file header.
    private var db: Firestore { Firestore.firestore() }

    /// Named once so the store and the rules can be grepped against the same string.
    private static let collection = "payments"

    // MARK: AdminPaymentMonitorStore

    /// Every recorded payment, most recent first.
    ///
    /// A document that cannot be decoded fails the whole read rather than being silently
    /// dropped: a monitor that quietly omits a charge is worse than one that says it could not
    /// be read, which is the rule every other F12 store applies.
    ///
    /// - Throws: `AdminError.storageFailed` if the read fails or any document is malformed.
    func payments() async throws -> [MonitoredPayment] {
        do {
            let snapshot = try await db.collection(Self.collection).getDocuments()
            var payments: [MonitoredPayment] = []
            for document in snapshot.documents {
                guard let payment = AdminPaymentMonitorMapper.payment(
                    from: Self.mapperInput(document.data()), id: document.documentID
                ) else {
                    throw AdminError.storageFailed
                }
                payments.append(payment)
            }
            return payments.sorted { $0.createdAt > $1.createdAt }
        } catch {
            throw AdminError.storageFailed
        }
    }

    // MARK: Field normalisation

    /// The document as the pure mapper needs it: the two date fields the webhook writes as
    /// Firestore `Timestamp`s become the `timeIntervalSince1970` numbers it reads.
    ///
    /// Anything that is not a `Timestamp` passes through untouched, so a document the app wrote
    /// is read exactly as before.
    private static func mapperInput(_ data: [String: Any]) -> [String: Any] {
        var normalised = data
        for key in ["createdAt", "paidAt"] {
            if let timestamp = data[key] as? Timestamp {
                normalised[key] = timestamp.dateValue().timeIntervalSince1970
            }
        }
        return normalised
    }
}
