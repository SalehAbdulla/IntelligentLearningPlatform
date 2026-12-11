
import Foundation

// MARK: - Session document

extension StudyPlanFirestoreMapper {

    /// One session, in the plan's `sessions` subcollection. No `ownerUid`: see the file header.
    static func sessionDocument(for session: StudySession) -> [String: Any] {
        var document: [String: Any] = [
            StudyPlanDocumentLayout.sessionSubject: session.subject,
            StudyPlanDocumentLayout.estimatedMinutes: session.estimatedMinutes,
            StudyPlanDocumentLayout.scheduledAt: session.scheduledAt.timeIntervalSince1970,
            // The RAW stored value when this build does not understand it, so a save cannot
            // overwrite a future status with `.pending` — see `StudySession.storedStatus`.
            StudyPlanDocumentLayout.status: session.persistedStatusValue,
        ]
        // Omitted when not started, so "never started" survives the round trip as `nil` rather than
        // as a date at the epoch, which `isInProgress` would read as started.
        if let startedAt = session.startedAt {
            document[StudyPlanDocumentLayout.startedAt] = startedAt.timeIntervalSince1970
        }
        // Omitted when unknown, for the same reason as `startedAt`: a completion dated at the epoch
        // would be a fake activity date, and the history gate must see "undated" rather than a lie.
        if let completedAt = session.completedAt {
            document[StudyPlanDocumentLayout.completedAt] = completedAt.timeIntervalSince1970
        }
        return document
    }

    /// Rebuilds a session, or `nil` when the document is not one.
    ///
    /// `subject` and `scheduledAt` are required: a block with no day cannot be placed in the week.
    ///
    /// `status` falls back to `.pending` for a value this build does not know — but the RAW value is
    /// kept on `storedStatus`, so writing the plan back cannot silently turn a future status (say
    /// `"missed"`) into `"pending"`. A missing status writes nothing back, because there is nothing
    /// to preserve.
    static func session(id: String, document: [String: Any]) -> StudySession? {
        guard
            let subject = document[StudyPlanDocumentLayout.sessionSubject] as? String,
            let scheduledSeconds = document[StudyPlanDocumentLayout.scheduledAt] as? Double
        else {
            return nil
        }

        let startedAt = (document[StudyPlanDocumentLayout.startedAt] as? Double)
            .map { Date(timeIntervalSince1970: $0) }

        // Absent means "this completion predates the field", which the history gate treats as
        // undatable rather than substituting the scheduled slot.
        let completedAt = (document[StudyPlanDocumentLayout.completedAt] as? Double)
            .map { Date(timeIntervalSince1970: $0) }

        let rawStatus = document[StudyPlanDocumentLayout.status] as? String
        let known = rawStatus.flatMap(StudySessionStatus.init(rawValue:))
        let preserved: String? = (known == nil) ? rawStatus : nil

        return StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: document[StudyPlanDocumentLayout.estimatedMinutes] as? Int ?? 30,
            scheduledAt: Date(timeIntervalSince1970: scheduledSeconds),
            status: known ?? .pending,
            startedAt: startedAt,
            storedStatus: preserved,
            completedAt: completedAt
        )
    }
}

/// What a stored session document turned out to be (FIX-07).
///
/// A malformed session must not simply vanish: `compactMap` would drop it from the plan, the plan
/// would then look shorter than the student's week, and a later save would rewrite the week without
/// it. The store records the issue instead and leaves the document alone.
enum StudySessionDecodeResult: Equatable {
    case session(StudySession)
    case unreadable(reason: String)
}

extension StudyPlanFirestoreMapper {

    /// The optional entry point's stricter sibling, used by the store.
    static func sessionResult(id: String, document: [String: Any]) -> StudySessionDecodeResult {
        guard let subjectRaw = document[StudyPlanDocumentLayout.sessionSubject] else {
            return .unreadable(reason: "session has no subject")
        }
        guard let subject = subjectRaw as? String else {
            return .unreadable(reason: "session subject is not text")
        }
        guard let scheduledRaw = document[StudyPlanDocumentLayout.scheduledAt] else {
            return .unreadable(reason: "session has no scheduledAt")
        }
        guard let scheduledSeconds = scheduledRaw as? Double, scheduledSeconds.isFinite else {
            return .unreadable(reason: "session scheduledAt is not a timestamp")
        }

        // A missing or null duration falls back to the documented default; a malformed one is a
        // refusal, because inventing 30 minutes over a corrupt value is exactly the silent repair
        // this correction exists to stop.
        let estimatedMinutes: Int
        switch Self.storedInt(document[StudyPlanDocumentLayout.estimatedMinutes],
                              field: StudyPlanDocumentLayout.estimatedMinutes) {
        case .missing, .null: estimatedMinutes = 30
        case let .value(minutes): estimatedMinutes = minutes
        case let .malformed(reason): return .unreadable(reason: reason)
        }

        let startedAt: Date?
        switch document[StudyPlanDocumentLayout.startedAt] {
        case nil, is NSNull:
            startedAt = nil
        case let seconds as Double where seconds.isFinite:
            startedAt = Date(timeIntervalSince1970: seconds)
        default:
            return .unreadable(reason: "session startedAt is not a timestamp")
        }

        // Status: absent or null means "never set"; a known value is used; an UNKNOWN value falls
        // back to `.pending` for the UI and is preserved for the writer; a non-text value is a
        // refusal rather than a silent pending.
        let known: StudySessionStatus?
        var preserved: String?
        switch document[StudyPlanDocumentLayout.status] {
        case nil, is NSNull:
            known = nil
        case let raw as String:
            known = StudySessionStatus(rawValue: raw)
            preserved = (known == nil && !raw.isEmpty) ? raw : nil
        default:
            return .unreadable(reason: "session status is not text")
        }

        return .session(
            StudySession(
                id: id,
                subject: subject,
                estimatedMinutes: estimatedMinutes,
                scheduledAt: Date(timeIntervalSince1970: scheduledSeconds),
                status: known ?? .pending,
                startedAt: startedAt,
                storedStatus: preserved
            )
        )
    }
}
