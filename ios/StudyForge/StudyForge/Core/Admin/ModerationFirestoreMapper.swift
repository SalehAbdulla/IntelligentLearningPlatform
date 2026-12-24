//
//  ModerationFirestoreMapper.swift
//  StudyForge
//
//  Converts `ContentReport` to and from its Firestore document representation for `reports/{id}`
//  (docs/05 §2.1). Pure Foundation: nothing here imports Firebase, so the field layout is proved by
//  a unit test that needs no project, no emulator and no SDK — the same split `BookmarkFirestoreMapper`
//  uses (docs/23 §"*FirestoreMapper").
//
//  WHY DATES ARE STORED AS TIMEINTERVAL, NOT TIMESTAMP
//  ---------------------------------------------------
//  Firestore natively stores a date as a `Timestamp`, which is a Firebase type: a test that asserted
//  on it would have to import `FirebaseFirestore`, and the test target deliberately links no Firebase
//  product (docs/04 §8). Writing `reportedAt` as `timeIntervalSince1970` keeps every value a plain
//  Foundation type, so the round-trip runs anywhere.
//
//  WHY `reporterUid` IS DELIBERATELY ABSENT
//  ----------------------------------------
//  `backend/firestore.rules` scopes a reporter's own read on `resource.data.reporterUid`, but the admin
//  decision path is gated on `isAdmin()` alone — so an admin's update never needs that field. The store
//  writes with `merge: true`, which PRESERVES whatever the producer wrote (including `reporterUid`)
//  rather than dropping it, so this mapper neither reads nor writes a field the app does not model.
//

import Foundation

/// Converts `ContentReport` to and from the document dictionary stored at `reports/{id}`.
///
/// All conversion is pure Foundation (`Date` ⇄ `Double`), so a test proves the layout without a
/// Firebase project or emulator.
struct ModerationFirestoreMapper {

    /// Cannot be instantiated: this is a namespace for static conversion functions, mirroring
    /// `BookmarkFirestoreMapper` and `AuthInput`.
    private init() {}

    // MARK: - reports/{id}

    /// Encodes a report as the data written to `reports/{id}`.
    ///
    /// This is the FULL record — the shape a producer's document has, and the one the round-trip test
    /// proves. The store's admin UPDATE deliberately uses `decisionDocument(_:)` instead, so a decision
    /// never rewrites the producer-owned fields this method names.
    ///
    /// The document id is `report.id` and is not written as a field: Firestore already carries it in
    /// `documentID`, and duplicating it invites the two copies to disagree.
    ///
    /// `decisionReason` is written ONLY when a decision has been recorded, so a pending report's
    /// document does not carry an empty field that reads back as a decision.
    static func document(_ report: ContentReport) -> [String: Any] {
        var data: [String: Any] = [
            "kind": report.kind.rawValue,
            "contentTitle": report.contentTitle,
            "contentPreview": report.contentPreview,
            "reporterName": report.reporterName,
            "reason": report.reason.rawValue,
            "note": report.note,
            "reportedAt": report.reportedAt.timeIntervalSince1970,
            "status": report.status.rawValue,
        ]
        if let decisionReason = report.decisionReason, !decisionReason.isEmpty {
            data["decisionReason"] = decisionReason
        }
        return data
    }

    /// The DECISION fields only, for an admin's update of `reports/{id}`.
    ///
    /// WHY THE UPDATE IS NOT `document(_:)`
    /// ------------------------------------
    /// The store MERGES this into an existing report, and the report's own fields belong to whoever
    /// FILED it: `reportedAt`, `contentTitle`, `contentPreview`, `reporterName` and `note` are the
    /// producer's, kept for display. Writing the whole model would rewrite them from the admin's copy —
    /// converting a producer's `Timestamp` to a `Double`, and reverting any edit made between the load
    /// and the decision. A decision owns exactly two fields:
    ///
    ///   · `status`          — the workflow state the decision sets;
    ///   · `decisionReason`  — the mandatory reason, when there is one.
    ///
    /// `reporterUid` is not written either: `merge` leaves it (and every other unmapped field) exactly
    /// as the producer left it, which is what keeps the reporter's own read rule satisfied.
    static func decisionDocument(_ report: ContentReport) -> [String: Any] {
        var data: [String: Any] = ["status": report.status.rawValue]
        if let decisionReason = report.decisionReason, !decisionReason.isEmpty {
            data["decisionReason"] = decisionReason
        }
        return data
    }

    /// Decodes a `reports/{id}` document back into a `ContentReport`.
    ///
    /// Returns `nil` when the document cannot be a report — it lacks a valid `kind`, `reason`,
    /// `contentTitle` or `reportedAt`. The store turns that into a failed read rather than showing a
    /// report it cannot describe, which is the same choice `FirestoreBookmarkStore` makes for a
    /// malformed document.
    ///
    /// Deliberately lenient elsewhere, because a producer is not required to write every display
    /// field: `contentPreview`, `reporterName` and `note` default to empty, and `status` defaults to
    /// `.pending` — the honest reading of a report with no recorded decision.
    static func report(from data: [String: Any], id: String) -> ContentReport? {
        guard
            let kindRaw = data["kind"] as? String,
            let kind = ReportedContentKind(rawValue: kindRaw),
            let contentTitle = data["contentTitle"] as? String,
            let reasonRaw = data["reason"] as? String,
            let reason = ReportReason(rawValue: reasonRaw),
            let reportedAtInterval = double(data["reportedAt"])
        else { return nil }

        let status = (data["status"] as? String).flatMap { ReportStatus(rawValue: $0) } ?? .pending
        let decisionReason = data["decisionReason"] as? String

        return ContentReport(
            id: id,
            kind: kind,
            contentTitle: contentTitle,
            contentPreview: data["contentPreview"] as? String ?? "",
            reporterName: data["reporterName"] as? String ?? "",
            reason: reason,
            note: data["note"] as? String ?? "",
            reportedAt: Date(timeIntervalSince1970: reportedAtInterval),
            status: status,
            decisionReason: decisionReason?.isEmpty == true ? nil : decisionReason
        )
    }

    /// A number read as a `Double`, whether Firestore hands it back as a Swift `Double` or an
    /// `NSNumber`. A date written by any producer is one of those two; anything else is not a date.
    private static func double(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }
}
