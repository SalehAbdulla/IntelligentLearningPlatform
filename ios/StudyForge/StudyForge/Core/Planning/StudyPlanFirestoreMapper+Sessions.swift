
import Foundation

// MARK: - Session document

extension StudyPlanFirestoreMapper {

    /// One session, in the plan's `sessions` subcollection. No `ownerUid`: see the file header.
    static func sessionDocument(for session: StudySession) -> [String: Any] {
        var document: [String: Any] = [
            StudyPlanDocumentLayout.sessionSubject: session.subject,
            StudyPlanDocumentLayout.estimatedMinutes: session.estimatedMinutes,
            StudyPlanDocumentLayout.scheduledAt: session.scheduledAt.timeIntervalSince1970,
            StudyPlanDocumentLayout.status: session.status.rawValue,
        ]
        // Omitted when not started, so "never started" survives the round trip as `nil` rather than
        // as a date at the epoch, which `isInProgress` would read as started.
        if let startedAt = session.startedAt {
            document[StudyPlanDocumentLayout.startedAt] = startedAt.timeIntervalSince1970
        }
        return document
    }

    /// Rebuilds a session, or `nil` when the document is not one.
    ///
    /// `subject` and `scheduledAt` are required: a block with no day cannot be placed in the week.
    /// `status` falls back to `.pending`, which is what a session the app has never touched is.
    static func session(id: String, document: [String: Any]) -> StudySession? {
        guard
            let subject = document[StudyPlanDocumentLayout.sessionSubject] as? String,
            let scheduledSeconds = document[StudyPlanDocumentLayout.scheduledAt] as? Double
        else {
            return nil
        }

        let startedAt = (document[StudyPlanDocumentLayout.startedAt] as? Double)
            .map { Date(timeIntervalSince1970: $0) }

        return StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: document[StudyPlanDocumentLayout.estimatedMinutes] as? Int ?? 30,
            scheduledAt: Date(timeIntervalSince1970: scheduledSeconds),
            status: StudySessionStatus(
                rawValue: document[StudyPlanDocumentLayout.status] as? String ?? ""
            ) ?? .pending,
            startedAt: startedAt
        )
    }
}
