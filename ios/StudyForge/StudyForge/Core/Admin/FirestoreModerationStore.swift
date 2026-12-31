//
//  FirestoreModerationStore.swift
//  StudyForge
//
//  F12: a Firestore-backed `ModerationStore` behind the existing protocol, over `reports/{id}`
//  (docs/05 §2.1). This is the seam that lets the K04 queue receive reports from a REAL source
//  rather than only the locally-seeded file store.
//
//  WHAT THE RULES ALREADY PERMIT (no backend change needed)
//  --------------------------------------------------------
//  `backend/firestore.rules` defines `reports/{reportId}`: an admin may read and update, and only a
//  signed-in reporter may create. So an admin's queue read and decision write go through rules that
//  already exist — this file adds no rule and touches no backend-owned file.
//
//  WHY `db` IS A COMPUTED PROPERTY, NOT A STORED ONE
//  -------------------------------------------------
//  Exactly as `FirestoreBookmarkStore` documents: `Firestore.firestore()` requires a configured
//  `FirebaseApp`, and the app deliberately skips `FirebaseApp.configure()` in a test host
//  (`FirebaseBootstrap.isRunningTests`). Touching Firestore from `init` would crash the test host at
//  launch, before a test could run. Deferring keeps `AppContainer.live` free of Firestore so the app
//  launches, and the store only reaches for it when a report is actually read or written.
//
//  WHY THE READ SORTS IN MEMORY
//  ----------------------------
//  `backend/firestore.indexes.json` carries no `reports(reportedAt)` composite index, and this file
//  must not touch `backend/`, so `order(by:)` is avoided and the newest-first order is applied here
//  — the same concession `FirestoreBookmarkStore.all()` makes.
//
//  THE `reports` DOCUMENT CONTRACT (what a producer must write)
//  -----------------------------------------------------------
//  The app writes and reads these fields, and a producer outside the app must use the SAME names and
//  types or the queue cannot read the report:
//
//      kind           string   one of summary | deck | quiz | comment
//      contentTitle   string   required
//      contentPreview string   optional ("" when absent)
//      reporterName   string   optional
//      reason         string   one of spam | harassment | misinformation | copyright | other
//      note           string   optional
//      reportedAt     number   `timeIntervalSince1970`, or a Firestore `Timestamp` (see `mapperInput`)
//      status         string   pending | approved | removed | escalated (absent reads as pending)
//      decisionReason string   written by a decision; absent while pending
//      reporterUid    string   required by the rules for a reporter's own read and for create; the app
//                              does not model it and never rewrites it (`save` merges)
//
//  A document that does not satisfy this (an unknown `kind`/`reason`, a missing title or time) is NOT
//  silently dropped: it fails the read, so the admin is told the queue could not be loaded rather than
//  shown a queue that is quietly missing a report. The real fix for a foreign producer is to publish
//  this contract to it; until then a mismatch is loud.
//
//  NO DELETE, AND WHY
//  ------------------
//  The protocol has no delete, and neither does this store: a decided report is MARKED, never removed.
//  The record of what was reported and why it was decided is the history K05 shows and K08 audits, so
//  the only writes are decisions (`save`).
//

import Foundation
import FirebaseFirestore

/// A `ModerationStore` backed by `reports/{id}` in Firestore.
actor FirestoreModerationStore: ModerationStore {

    /// Reached lazily on first use — never in `init`. See the note in the file header.
    private var db: Firestore { Firestore.firestore() }

    /// The collection a report lives in. Named once so the store and the rules can be grepped against
    /// the same string.
    private static let collection = "reports"

    // MARK: ModerationStore

    /// Every report, newest first, decoded through `ModerationFirestoreMapper`.
    ///
    /// A document that cannot be decoded fails the whole read rather than being silently dropped: a
    /// queue that quietly hides a report is worse than one that says it could not be read, which is
    /// the same rule `FirestoreBookmarkStore` applies.
    ///
    /// - Throws: `AdminError.storageFailed` if the read fails or any document is malformed.
    func reports() async throws -> [ContentReport] {
        do {
            let snapshot = try await db.collection(Self.collection).getDocuments()
            var reports: [ContentReport] = []
            for document in snapshot.documents {
                guard let report = ModerationFirestoreMapper.report(
                    from: Self.mapperInput(document.data()), id: document.documentID
                ) else {
                    throw AdminError.storageFailed
                }
                reports.append(report)
            }
            return reports.sorted { $0.reportedAt > $1.reportedAt }
        } catch {
            throw AdminError.storageFailed
        }
    }

    /// One report, or `nil` when the document does not exist.
    ///
    /// - Throws: `AdminError.storageFailed` if the read fails or the document is malformed.
    func report(id: String) async throws -> ContentReport? {
        do {
            let document = try await db.collection(Self.collection).document(id).getDocument()
            guard document.exists else { return nil }
            guard let data = document.data(),
                  let report = ModerationFirestoreMapper.report(
                      from: Self.mapperInput(data), id: document.documentID
                  )
            else {
                throw AdminError.storageFailed
            }
            return report
        } catch {
            throw AdminError.storageFailed
        }
    }

    /// Stores a decision on a report, replacing any existing document with the same id.
    ///
    /// Only the DECISION fields are written (`ModerationFirestoreMapper.decisionDocument`), not the
    /// whole model: `merge: true` then leaves every producer-owned field — `reportedAt`,
    /// `contentTitle`, `contentPreview`, `reporterName`, `note`, and the `reporterUid` a reporter's own
    /// read is scoped on — exactly as the producer left it. An update to an existing document is what
    /// `backend/firestore.rules` permits for an admin.
    ///
    /// - Throws: `AdminError.storageFailed` if the write fails.
    func save(_ report: ContentReport) async throws {
        do {
            try await db.collection(Self.collection).document(report.id).setData(
                ModerationFirestoreMapper.decisionDocument(report),
                merge: true
            )
        } catch {
            throw AdminError.storageFailed
        }
    }

    // MARK: Producer compatibility

    /// The document as the pure mapper needs it.
    ///
    /// `ModerationFirestoreMapper` cannot import Firebase (docs/04 §8), so it reads `reportedAt` as the
    /// `timeIntervalSince1970` `Double` the app writes. A report created by ANOTHER client is not bound
    /// by that convention — writing `new Date()` in JS, or any native date, stores a Firestore
    /// `Timestamp`, and `document.data()` hands that back as a `Timestamp` rather than a `Double`, which
    /// the mapper cannot read. Normalising it here, in the one file that already links
    /// `FirebaseFirestore`, makes the two representations equivalent for the queue without an index, a
    /// schema migration, or a Firebase import in the mapper.
    ///
    /// Anything that is not a `Timestamp` is passed through untouched, so a document the app wrote is
    /// read exactly as before.
    private static func mapperInput(_ data: [String: Any]) -> [String: Any] {
        guard let timestamp = data["reportedAt"] as? Timestamp else { return data }
        var normalised = data
        normalised["reportedAt"] = timestamp.dateValue().timeIntervalSince1970
        return normalised
    }
}
