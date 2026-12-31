//
//  NotificationFirestoreMapper.swift
//  StudyForge
//
//  `notifications/{id}` ⇄ `StudyNotification`, and `users/{uid}/private/prefs` ⇄ `NotificationPreferences`.
//
//  WHY THE INBOX AND THE CHOICES GO TO DIFFERENT PLACES
//  ---------------------------------------------------
//  The local store keeps both in one file because every screen reads them together. On the server they
//  belong apart, and docs/05 §2.1 already says so: the inbox is a LIST (`notifications`, own collection,
//  indexed by uid and createdAt) and the choices are a PRIVATE document (`users/{uid}/private/prefs`).
//  Splitting them is not a preference, it is the schema the rules were written for:
//
//    notifications/{id}            read/create/update/delete: resource.data.uid == uid()
//    users/{uid}/private/{docId}   read, write: isSelf(uid)
//
//  `uid` ON THE INBOX DOCUMENT
//  ---------------------------
//  The domain `StudyNotification` has no owner field, because on device there is only one owner. On the
//  server the rules compare `resource.data.uid` with the caller, so the uid is passed in at write time from
//  the session rather than being invented here. That is also why the index is `notifications(uid,
//  createdAt)`: the query filters by uid first.
//

import Foundation

/// Field names for the inbox, its preferences document, and the notification's tap target.
enum NotificationDocumentLayout {

    static let collection = "notifications"

    static let uid = "uid"
    static let kind = "kind"
    static let title = "title"
    static let body = "body"
    static let target = "target"
    static let targetKind = "kind"
    static let targetId = "id"
    static let isRead = "isRead"
    static let createdAt = "createdAt"

    /// `users/{uid}/private/prefs`.
    static let users = "users"
    static let privateSubcollection = "private"
    static let preferencesDocument = "prefs"

    static let studyReminders = "studyReminders"
    static let quizDue = "quizDue"
    static let groupActivity = "groupActivity"
    static let quietHoursEnabled = "quietHoursEnabled"
    static let quietStartHour = "quietStartHour"
    static let quietEndHour = "quietEndHour"
}

/// The mapping between notifications, preferences and their documents.
enum NotificationFirestoreMapper {}
