//
//  FirestoreSystemHealthStore.swift
//  StudyForge
//
//  F12 (K03) — reads `aiConfig/rollupStatus`, the document the nightly Cloud Function writes.
//
//  Read-only: the function owns that document, and an admin observing it must not be able to edit the
//  record of what the system did. `firestore.rules` allows an admin read on `aiConfig/{docId}` already.
//
//  `db` is computed rather than stored, for the reason the other Firestore stores document: a test host
//  has no `FirebaseApp`, and touching Firestore in `init` would crash it before a test could run.
//

import Foundation
import FirebaseFirestore

actor FirestoreSystemHealthStore: SystemHealthStore {

    private var db: Firestore { Firestore.firestore() }

    /// The document `rollupDailyMetrics` writes. Named once so it can be grepped against the function.
    private static let collection = "aiConfig"
    private static let document = "rollupStatus"

    func lastRollup() async throws -> RollupRun? {
        do {
            let snapshot = try await db.collection(Self.collection).document(Self.document).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            guard let run = RollupRun(from: Self.mapperInput(data)) else {
                throw AdminError.storageFailed
            }
            return run
        } catch {
            throw AdminError.storageFailed
        }
    }

    /// Converts the two `Timestamp` fields into the plain numbers the pure model reads. Anything that
    /// is not a `Timestamp` passes through untouched.
    private static func mapperInput(_ data: [String: Any]) -> [String: Any] {
        var normalised = data
        for key in ["lastRunStartedAt", "lastRunFinishedAt"] {
            if let timestamp = data[key] as? Timestamp {
                normalised[key] = timestamp.dateValue().timeIntervalSince1970
            }
        }
        return normalised
    }
}
