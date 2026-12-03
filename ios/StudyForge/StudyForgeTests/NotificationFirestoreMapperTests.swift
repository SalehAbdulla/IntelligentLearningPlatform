//
//  NotificationFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `notifications/{id}` and `users/{uid}/private/prefs` layouts, proved without Firebase.
//
//  WHY THE PREFERENCES CASES MATTER
//  --------------------------------
//  A preferences document is small and partial writes are normal (an older build may have written fewer
//  keys). Reading a missing key as `false` would silently turn a student's study reminders OFF, which is
//  the opposite of the default. Every absent key therefore falls back to `NotificationPreferences.default`,
//  and the tests pin that.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Notification Firestore mapper")
struct NotificationFirestoreMapperTests {

    private let uid = "uid_saleh"

    private func notification(
        id: String = "n1",
        kind: NotificationKind = .studyReminder,
        title: String = "Session at 18:00",
        body: String = "Databases, 45 minutes",
        target: NotificationTarget? = .plan,
        isRead: Bool = false,
        createdAt: Date = Date(timeIntervalSince1970: 1_765_200_000)
    ) -> StudyNotification {
        StudyNotification(
            id: id,
            kind: kind,
            title: title,
            body: body,
            target: target,
            isRead: isRead,
            createdAt: createdAt
        )
    }

    // MARK: - Inbox

    @Test("A notification round-trips, with its uid and tap target")
    func notificationRoundTrip() throws {
        let original = notification()
        let document = NotificationFirestoreMapper.notificationDocument(for: original, uid: uid)

        #expect(document[NotificationDocumentLayout.uid] as? String == uid)
        #expect(document[NotificationDocumentLayout.target] as? String == "plan")

        let restored = try #require(
            NotificationFirestoreMapper.notification(id: "n1", document: document)
        )
        #expect(restored == original)
    }

    @Test("A notice with no destination omits the field and reads back as nil")
    func noTargetIsOmitted() throws {
        let original = notification(target: nil)
        let document = NotificationFirestoreMapper.notificationDocument(for: original, uid: uid)

        #expect(document[NotificationDocumentLayout.target] == nil)
        let restored = try #require(
            NotificationFirestoreMapper.notification(id: "n1", document: document)
        )
        #expect(restored.target == nil)
    }

    @Test("An unknown kind reads as system rather than as a study reminder")
    func unknownKindIsSystem() throws {
        var document = NotificationFirestoreMapper.notificationDocument(
            for: notification(), uid: uid
        )
        document[NotificationDocumentLayout.kind] = "brand-new-feature"

        let restored = try #require(
            NotificationFirestoreMapper.notification(id: "n1", document: document)
        )
        // Claiming it is a study reminder would make it appear to be about a session that does not exist.
        #expect(restored.kind == .system)
    }

    @Test("A notification with no title or no date is not shown")
    func malformedNotificationIsRejected() {
        var noTitle = NotificationFirestoreMapper.notificationDocument(for: notification(), uid: uid)
        noTitle.removeValue(forKey: NotificationDocumentLayout.title)
        #expect(NotificationFirestoreMapper.notification(id: "x", document: noTitle) == nil)

        var noDate = NotificationFirestoreMapper.notificationDocument(for: notification(), uid: uid)
        noDate.removeValue(forKey: NotificationDocumentLayout.createdAt)
        #expect(NotificationFirestoreMapper.notification(id: "x", document: noDate) == nil)
    }

    // MARK: - Preferences

    @Test("Preferences round-trip")
    func preferencesRoundTrip() {
        let original = NotificationPreferences(
            studyReminders: true,
            quizDue: false,
            groupActivity: true,
            quietHoursEnabled: true,
            quietStartHour: 21,
            quietEndHour: 6
        )
        let document = NotificationFirestoreMapper.preferencesDocument(original)
        let restored = NotificationFirestoreMapper.preferences(document)

        #expect(restored.studyReminders == original.studyReminders)
        #expect(restored.quizDue == original.quizDue)
        #expect(restored.groupActivity == original.groupActivity)
        #expect(restored.quietHoursEnabled == original.quietHoursEnabled)
        #expect(restored.quietStartHour == 21)
        #expect(restored.quietEndHour == 6)
    }

    @Test("No preferences document yields the defaults, not everything off")
    func missingDocumentIsDefault() {
        let restored = NotificationFirestoreMapper.preferences(nil)
        #expect(restored.studyReminders == NotificationPreferences.default.studyReminders)
        #expect(restored.quietStartHour == NotificationPreferences.default.quietStartHour)
    }

    @Test("A partial preferences document keeps the defaults for the keys it is missing")
    func partialDocumentKeepsDefaults() {
        // An older build wrote only this key. Reading the rest as `false` would silently mute the student.
        let restored = NotificationFirestoreMapper.preferences([
            NotificationDocumentLayout.quizDue: false,
        ])

        #expect(restored.quizDue == false)
        #expect(restored.studyReminders == NotificationPreferences.default.studyReminders)
        #expect(restored.groupActivity == NotificationPreferences.default.groupActivity)
        #expect(restored.quietEndHour == NotificationPreferences.default.quietEndHour)
    }
}
