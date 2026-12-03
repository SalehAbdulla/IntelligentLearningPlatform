
import Foundation

extension NotificationFirestoreMapper {

    // MARK: - Inbox document

    /// One notification. `uid` comes from the session because the rules compare it to the caller.
    ///
    /// `target` is stored as a plain string rather than a map: it is a single enum, and a one-field map
    /// would only add a nesting level to unwrap on both sides. The layout still names it, so a change is
    /// one edit.
    static func notificationDocument(
        for notification: StudyNotification,
        uid: String
    ) -> [String: Any] {
        var document: [String: Any] = [
            NotificationDocumentLayout.uid: uid,
            NotificationDocumentLayout.kind: notification.kind.rawValue,
            NotificationDocumentLayout.title: notification.title,
            NotificationDocumentLayout.body: notification.body,
            NotificationDocumentLayout.isRead: notification.isRead,
            NotificationDocumentLayout.createdAt: notification.createdAt.timeIntervalSince1970,
        ]
        // Omitted, not nulled: "no destination" must survive the round trip as `nil`.
        if let target = notification.target {
            document[NotificationDocumentLayout.target] = target.rawValue
        }
        return document
    }

    /// Rebuilds a notification, or `nil` when the document is not one.
    ///
    /// `title` and `createdAt` are required: an untitled row cannot be rendered, and one with no date
    /// cannot be ordered. An unknown `kind` falls back to `.system`, which is the honest label for
    /// "something this build does not recognise" rather than claiming it is a study reminder.
    static func notification(id: String, document: [String: Any]) -> StudyNotification? {
        guard
            let title = document[NotificationDocumentLayout.title] as? String,
            let createdSeconds = document[NotificationDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let target = (document[NotificationDocumentLayout.target] as? String)
            .flatMap { NotificationTarget(rawValue: $0) }

        return StudyNotification(
            id: id,
            kind: NotificationKind(
                rawValue: document[NotificationDocumentLayout.kind] as? String ?? ""
            ) ?? .system,
            title: title,
            body: document[NotificationDocumentLayout.body] as? String ?? "",
            target: target,
            isRead: document[NotificationDocumentLayout.isRead] as? Bool ?? false,
            createdAt: Date(timeIntervalSince1970: createdSeconds)
        )
    }

    // MARK: - Preferences document

    /// The private preferences document, at `users/{uid}/private/prefs`.
    static func preferencesDocument(_ preferences: NotificationPreferences) -> [String: Any] {
        [
            NotificationDocumentLayout.studyReminders: preferences.studyReminders,
            NotificationDocumentLayout.quizDue: preferences.quizDue,
            NotificationDocumentLayout.groupActivity: preferences.groupActivity,
            NotificationDocumentLayout.quietHoursEnabled: preferences.quietHoursEnabled,
            NotificationDocumentLayout.quietStartHour: preferences.quietStartHour,
            NotificationDocumentLayout.quietEndHour: preferences.quietEndHour,
        ]
    }

    /// Rebuilds the choices, falling back to the defaults for any missing key.
    ///
    /// Defaults rather than `nil` for the whole document: a partial preferences document (written by an
    /// older build) must not wipe the student's quiet hours just because one key is absent.
    static func preferences(_ document: [String: Any]?) -> NotificationPreferences {
        guard let document else { return .default }
        let fallback = NotificationPreferences.default
        return NotificationPreferences(
            studyReminders: document[NotificationDocumentLayout.studyReminders] as? Bool
                ?? fallback.studyReminders,
            quizDue: document[NotificationDocumentLayout.quizDue] as? Bool ?? fallback.quizDue,
            groupActivity: document[NotificationDocumentLayout.groupActivity] as? Bool
                ?? fallback.groupActivity,
            quietHoursEnabled: document[NotificationDocumentLayout.quietHoursEnabled] as? Bool
                ?? fallback.quietHoursEnabled,
            quietStartHour: document[NotificationDocumentLayout.quietStartHour] as? Int
                ?? fallback.quietStartHour,
            quietEndHour: document[NotificationDocumentLayout.quietEndHour] as? Int
                ?? fallback.quietEndHour
        )
    }
}
