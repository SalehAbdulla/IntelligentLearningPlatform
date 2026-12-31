//
//  FirestoreNotificationStore.swift
//  StudyForge
//
//  A Firestore-backed `NotificationStore`: the inbox in `notifications/{id}`, the choices in
//  `users/{uid}/private/prefs`.
//
//  THIS STORE WAS BLOCKED UNTIL 2 DEC, AND THE REASON IS WORTH KEEPING
//  ------------------------------------------------------------------
//  `notifications` had an index and no rule, so every client read and write was denied and an inbox would
//  have looked empty rather than broken. The rule landed and was deployed on 2 Dec (docs/23 §3.8), which is
//  what makes this file writable at all. The order mattered: rules, tests, deployment, then store.
//
//  WHAT STAYS ON THE DEVICE
//  ------------------------
//  Only the inbox and the choices move. The SCHEDULING of a local notification is an OS concern bound to
//  one device (`NotificationScheduler`, `SystemNotificationScheduler`), and it is untouched: a reminder
//  fires from the device that holds it, whether or not the inbox it mirrors is in the cloud.
//
//  WHY `markAllRead` IS A QUERY
//  ---------------------------
//  Reading every notification and writing each one back would be N round trips and N chances to fail
//  half-way. The unread ones are queried for this uid and updated in one batch, so "mark all read" either
//  happens or does not.
//

import Foundation
import FirebaseFirestore

/// A `NotificationStore` backed by Firestore.
actor FirestoreNotificationStore: NotificationStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// Inbox page size. A notification list older than this is history, not an inbox.
    private static let pageSize = 100

    /// Firestore's cap on the operations in one batch.
    private static let batchLimit = 500

    /// Opaque continuation tokens → the last `DocumentSnapshot` a page ended on.
    ///
    /// WHY A MAP RATHER THAN THE SNAPSHOT IN THE RETURN VALUE
    /// -----------------------------------------------------
    /// `DocumentSnapshot` is an SDK object that does not cross the actor boundary cleanly (it is
    /// not `Sendable`), so the page hands back a string the caller echoes and this actor looks
    /// the snapshot up. Bounded, because every page prunes the token it supersedes — only the
    /// latest token is ever continued, so the map holds one entry per page in a chain.
    private var snapshots: [String: DocumentSnapshot] = [:]

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - Inbox

    func all() async throws -> [StudyNotification] {
        try await page(after: nil, limit: Self.pageSize).items
    }

    /// One page of the inbox, newest first, continuing after the token the previous page minted.
    ///
    /// `start(afterDocument:)` rather than `start(after: [date])`: two notifications can share a
    /// second, and a date-only cursor would repeat or skip the boundary rows. Firestore's own
    /// document cursor gets the tiebreak right without a new composite index, which is why the
    /// existing `(uid, createdAt DESC)` index is enough.
    func page(after cursor: String?, limit: Int) async throws -> NotificationPage {
        let uid = try ownerUid()
        do {
            var query = db.collection(NotificationDocumentLayout.collection)
                .whereField(NotificationDocumentLayout.uid, isEqualTo: uid)
                .order(by: NotificationDocumentLayout.createdAt, descending: true)

            if let cursor, let last = snapshots[cursor] {
                query = query.start(afterDocument: last)
            }

            let snapshot = try await query.limit(to: limit).getDocuments()

            // One malformed row is dropped, not fatal: a single bad notification must not empty the inbox.
            let items = snapshot.documents.compactMap {
                NotificationFirestoreMapper.notification(id: $0.documentID, document: $0.data())
            }

            // A full page with at least one document may have more behind it. A short page is the
            // end — no extra round trip to discover that, which is what a separate count would be.
            let hasMore = snapshot.documents.count == limit && limit > 0
            let nextToken: String? = hasMore ? token(for: snapshot.documents.last, previous: cursor) : nil
            // The page just fetched retires the cursor it continued, whether or not another
            // page follows — so the map never keeps a token nobody will ask for again.
            if !hasMore, let cursor { snapshots.removeValue(forKey: cursor) }
            return NotificationPage(items: items, nextCursor: nextToken)
        } catch {
            throw NotificationError.storageFailed
        }
    }

    /// Records the snapshot a page ended on and returns the token that names it.
    ///
    /// Prunes the token the PREVIOUS page minted: the caller only ever continues the latest page,
    /// so keeping older entries would grow the map without ever being read.
    private func token(for snapshot: DocumentSnapshot?, previous: String?) -> String? {
        if let previous { snapshots.removeValue(forKey: previous) }
        guard let snapshot else { return nil }
        let token = UUID().uuidString
        snapshots[token] = snapshot
        return token
    }

    /// Counts the unread inbox at the SERVER with a count aggregate, rather than filtering the
    /// capped `all()` page — so a bell is correct past the 100-row page. The same two
    /// equalities as `all()` (`uid == me`, `isRead == false`), so both read the same set.
    func unreadCount() async throws -> Int {
        let uid = try ownerUid()
        do {
            let snapshot = try await db.collection(NotificationDocumentLayout.collection)
                .whereField(NotificationDocumentLayout.uid, isEqualTo: uid)
                .whereField(NotificationDocumentLayout.isRead, isEqualTo: false)
                .count
                .getAggregation(source: .server)
            return Int(truncating: snapshot.count)
        } catch {
            throw NotificationError.storageFailed
        }
    }

    func add(_ notification: StudyNotification) async throws {
        let uid = try ownerUid()
        do {
            // The id is stable (`reminder-<sessionId>` from the planner), so `merge` makes a re-add
            // idempotent instead of showing the same reminder twice.
            try await db.collection(NotificationDocumentLayout.collection)
                .document(notification.id)
                .setData(
                    NotificationFirestoreMapper.notificationDocument(for: notification, uid: uid),
                    merge: true
                )
        } catch {
            throw NotificationError.storageFailed
        }
    }

    func markRead(id: String) async throws {
        _ = try ownerUid()
        do {
            // `updateData`, not `setData`: marking read must fail for a document that does not exist
            // rather than create an empty one with `isRead: true`.
            try await db.collection(NotificationDocumentLayout.collection)
                .document(id)
                .updateData([NotificationDocumentLayout.isRead: true])
        } catch {
            // Marking an unknown or already-read notification is explicitly not an error.
            return
        }
    }

    func markAllRead() async throws {
        let uid = try ownerUid()
        do {
            // Only the unread ones, queried, then updated in batches. Reading the whole inbox and
            // rewriting it would be N round trips and N chances to stop half-way.
            let snapshot = try await db.collection(NotificationDocumentLayout.collection)
                .whereField(NotificationDocumentLayout.uid, isEqualTo: uid)
                .whereField(NotificationDocumentLayout.isRead, isEqualTo: false)
                .getDocuments()

            let ids = snapshot.documents.map(\.documentID)
            for start in stride(from: 0, to: ids.count, by: Self.batchLimit) {
                let batch = db.batch()
                for id in ids[start..<min(start + Self.batchLimit, ids.count)] {
                    batch.updateData(
                        [NotificationDocumentLayout.isRead: true],
                        forDocument: db.collection(NotificationDocumentLayout.collection).document(id)
                    )
                }
                try await batch.commit()
            }
        } catch {
            throw NotificationError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            // Deleting one that is already gone is a success in Firestore, which is what the protocol asks.
            try await db.collection(NotificationDocumentLayout.collection).document(id).delete()
        } catch {
            throw NotificationError.storageFailed
        }
    }

    // MARK: - Choices

    func preferences() async throws -> NotificationPreferences {
        let uid = try ownerUid()
        do {
            let snapshot = try await preferencesDocument(uid: uid).getDocument()
            // No document is not a failure: it is a student who never changed a default.
            return NotificationFirestoreMapper.preferences(snapshot.data())
        } catch {
            throw NotificationError.storageFailed
        }
    }

    func savePreferences(_ preferences: NotificationPreferences) async throws {
        let uid = try ownerUid()
        do {
            try await preferencesDocument(uid: uid).setData(
                NotificationFirestoreMapper.preferencesDocument(preferences),
                merge: true
            )
        } catch {
            throw NotificationError.storageFailed
        }
    }

    // MARK: - Helpers

    /// The private choices document: `users/{uid}/private/prefs` (docs/05 §2.1).
    private func preferencesDocument(uid: String) -> DocumentReference {
        db.collection(NotificationDocumentLayout.users)
            .document(uid)
            .collection(NotificationDocumentLayout.privateSubcollection)
            .document(NotificationDocumentLayout.preferencesDocument)
    }

    /// The signed-in student's uid, or a described failure.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw NotificationError.storageFailed
        }
        return uid
    }
}
