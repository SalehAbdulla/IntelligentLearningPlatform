//
//  ProblemReportSubmitting.swift
//  StudyForge
//
//  F12: the STUDENT side of the report queue. A student writes a short problem description; it is filed
//  as a report in `reports/{id}` so it appears in the admin's moderation queue (K04).
//
//  WHY A NEW, SMALL PROTOCOL INSTEAD OF A NEW METHOD ON `ModerationStore`
//  ----------------------------------------------------------------------
//  `ModerationStore` is the ADMIN's view of the queue (read and decide). Adding a "create" method to it
//  would force every conformer (file store, in-memory store, test doubles) to change. Filing a report is
//  a different job done by a different person, so it gets its own one-method protocol.
//
//  WHAT THE RULES REQUIRE
//  ----------------------
//  `backend/firestore.rules`: a signed-in user may CREATE a report only when
//  `request.resource.data.reporterUid == request.auth.uid`. So this writer adds `reporterUid` to the
//  document. The mapper deliberately does not model that field (it is producer-owned), which is why it is
//  added here and not in `ModerationFirestoreMapper`.
//

import Foundation
import FirebaseFirestore

/// Files a report on behalf of the signed-in user.
protocol ProblemReportSubmitting: Sendable {

    /// - Parameters:
    ///   - report: the report to file.
    ///   - reporterUid: the signed-in user's uid. Must be the uid of the caller, or the rules refuse it.
    /// - Throws: `AdminError.storageFailed` when the write fails (including a permission refusal).
    func submit(_ report: ContentReport, reporterUid: String) async throws
}

/// Writes the report to `reports/{id}` in Firestore.
actor FirestoreProblemReportSubmitter: ProblemReportSubmitting {

    /// Reached lazily on first use, never in `init`, for the same reason as `FirestoreModerationStore`:
    /// `Firestore.firestore()` needs a configured app, and the test host skips configuration.
    private var db: Firestore { Firestore.firestore() }

    private static let collection = "reports"

    func submit(_ report: ContentReport, reporterUid: String) async throws {
        var data = ModerationFirestoreMapper.document(report)
        data["reporterUid"] = reporterUid
        do {
            try await db.collection(Self.collection).document(report.id).setData(data)
        } catch {
            throw AdminError.storageFailed
        }
    }
}

/// Keeps filed reports in memory. For previews and tests; it never touches the network.
actor InMemoryProblemReportSubmitter: ProblemReportSubmitting {

    struct Filed: Equatable, Sendable {
        let report: ContentReport
        let reporterUid: String
    }

    private var filed: [Filed] = []
    private let failing: Bool

    /// - Parameter failing: when true every submit throws, so the failure path can be tested.
    init(failing: Bool = false) {
        self.failing = failing
    }

    func submit(_ report: ContentReport, reporterUid: String) async throws {
        if failing { throw AdminError.storageFailed }
        filed.append(Filed(report: report, reporterUid: reporterUid))
    }

    /// Everything filed so far, oldest first.
    func all() -> [Filed] {
        filed
    }
}
