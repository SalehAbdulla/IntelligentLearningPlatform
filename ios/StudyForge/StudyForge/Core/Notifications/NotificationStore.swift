//
//  NotificationStore.swift
//  StudyForge
//
//  Where the student's inbox and their notification choices are kept, and the seam that hides WHERE.
//
//  WHY THE CHOICES LIVE IN THE SAME STORE AS THE INBOX
//  --------------------------------------------------
//  docs/05 §2.1 keeps `notificationPrefs` in `users/{uid}/private/prefs` while `notifications` is its
//  own collection — different places for different reasons (one is private, one is a list). Locally
//  the two are read together on every screen that needs either, so one store with two concerns is
//  the honest shape here, and the seam can be split the day the server needs it to be.
//
//  LOCAL-FIRST, LIKE EVERY OTHER STORE
//  -----------------------------------
//  The inbox is the app's own record (see `StudyNotification`), so it works with no project
//  configured. `add` replaces by id, which is what makes the reminder planner's stable ids idempotent.
//

import Foundation

/// One page of the inbox, plus the token that continues it.
///
/// WHY A TOKEN AND NOT A DATE
/// --------------------------
/// The Firestore store pages by `createdAt`, and two notifications can share the same second —
/// a `startAfter(date)` that only carried the date would either repeat or skip rows at that
/// boundary. The token is opaque: the store decides what it holds (Firestore keeps the last
/// `DocumentSnapshot`), the caller only echoes it back. `nil` on a page means "there is no more".
struct NotificationPage: Equatable, Sendable {
    let items: [StudyNotification]
    let nextCursor: String?
}

/// Reads and writes the student's inbox and their notification choices.
protocol NotificationStore: Sendable {

    /// Every notification, newest first.
    ///
    /// On Firestore this reads ONE page (`FirestoreNotificationStore.pageSize`); use `page(after:limit:)`
    /// to walk past it.
    func all() async throws -> [StudyNotification]

    /// One page of the inbox, newest first, continuing after `cursor` (the previous page's
    /// `nextCursor`). Pass `nil` for the first page.
    ///
    /// The default implementation slices `all()`, so the local stores — whose list is the whole
    /// inbox — page with no extra code and no second source of truth.
    func page(after cursor: String?, limit: Int) async throws -> NotificationPage

    /// How many notifications are unread — what the bell badge reads.
    ///
    /// The badge used to count `all().filter { !$0.isRead }`, and `all()` reads at most a PAGE
    /// in Firestore, so with more than 100 unread the bell topped out at 100. This is the count
    /// the badge reads instead; the default counts from `all()` for the local stores, whose
    /// list is not capped.
    func unreadCount() async throws -> Int

    /// Stores a notification, replacing any existing one with the same id.
    func add(_ notification: StudyNotification) async throws

    /// Marks one notification read. Marking an already-read or unknown notification is not an error.
    func markRead(id: String) async throws

    /// Marks every notification read — M01's "mark all as read".
    func markAllRead() async throws

    /// Removes a notification. Removing one that is already gone is not an error.
    func delete(id: String) async throws

    /// The student's choices, or the defaults when they have never saved any.
    func preferences() async throws -> NotificationPreferences

    /// Stores the student's choices.
    func savePreferences(_ preferences: NotificationPreferences) async throws
}

/// Failures from the notification layer, in the app's own vocabulary.
enum NotificationError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "notification-store-failed")
        }
    }
}

extension NotificationStore {

    /// The default count: filter the list. Correct for the local stores, whose `all()` is the
    /// whole inbox; Firestore's store overrides it with a server aggregate because its `all()`
    /// reads only one page.
    func unreadCount() async throws -> Int {
        try await all().filter { !$0.isRead }.count
    }

    /// The default paging: slice `all()`, which for the local stores IS the whole inbox.
    ///
    /// The cursor is the index of the next row, so it is stable only for the list it came from —
    /// which is the right contract for a local store whose list does not change under the reader.
    /// `FirestoreNotificationStore` replaces this with a real cursor, because its `all()` is a
    /// page and a local index would be wrong after a write.
    func page(after cursor: String?, limit: Int) async throws -> NotificationPage {
        let all = try await all()
        let start = cursor.flatMap { Int($0) } ?? 0
        guard start < all.count else { return NotificationPage(items: [], nextCursor: nil) }

        let end = min(start + max(0, limit), all.count)
        let items = Array(all[start..<end])
        return NotificationPage(
            items: items,
            nextCursor: end < all.count ? String(end) : nil
        )
    }
}