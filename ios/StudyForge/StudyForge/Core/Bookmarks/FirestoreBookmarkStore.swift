//
//  FirestoreBookmarkStore.swift
//  StudyForge
//
//  F10: a Firestore-backed BookmarkStore behind the existing protocol
//  (`collections/{id}`, `bookmarks/{id}`, owner-only rules).
//
//  This file is built one commit at a time. This commit adds the final method
//  (`delete(id:)`) and declares conformance to `BookmarkStore`, completing the
//  store. It already holds the actor shell, its properties, its initializer,
//  the owner-uid helper, the read methods (`bookmarks(for:)`, `all()`,
//  `collection(id:)`), and the write methods (`add(_:)` and its
//  `syncBookmarks` helper).
//
//  WHY AN ACTOR
//  ------------
//  Mirrors `InMemoryBookmarkStore` and `FileBookmarkStore`: both are actors,
//  so every serialised call sees a consistent view of Firestore without the
//  caller managing locks.
//
//  OWNER-ONLY SCOPING
//  ------------------
//  Every read and write is scoped to the signed-in student's `ownerUid`,
//  taken from `AuthService.currentSession()?.id`. The Firestore rules
//  (`backend/firestore.rules:482–492`) enforce the same on the server, so a
//  student can never read or write another student's collection or bookmark.
//  If nobody is signed in, every call throws `BookmarkError.storageFailed`.
//
//  PROTOCOL CONFORMANCE
//  --------------------
//  `BookmarkStore` requires four methods (`all`, `collection(id:)`, `add(_:)`,
//  `delete(id:)`). All four now exist, so the actor declares conformance. The
//  protocol itself was never modified: files outside this lane depend on it.
//

import Foundation
import FirebaseFirestore

/// A `BookmarkStore` backed by Firestore.
///
/// Conforms to `BookmarkStore` (built one method at a time across commits), so
/// `AppContainer` can select it wherever a `BookmarkStore` is expected.
actor FirestoreBookmarkStore: BookmarkStore {

    // Created on first use, not in `init`. `Firestore.firestore()` requires a configured
    // `FirebaseApp`, and the app deliberately skips `FirebaseApp.configure()` under tests
    // (`FirebaseBootstrap.isRunningTests`). Touching Firestore from the initializer therefore
    // threw `FIRIllegalStateException` and crashed the test host at launch, before any test
    // could run. Deferring keeps `AppContainer.live` free of Firestore so the app launches,
    // and the store only reaches for Firestore when a bookmark is actually read or written.
    private var db: Firestore { Firestore.firestore() }
    private let auth: any AuthService

    /// Firestore's hard cap on the operations in a single `WriteBatch`. The
    /// bookmark reconciliation splits into batches of at most this many.
    private static let batchLimit = 500

    /// How long a server read may take before the cache answers instead.
    ///
    /// Firestore's default read waits for the server whenever it believes the device is online.
    /// On a Simulator whose network route stalls while still reporting `satisfied`, that wait has
    /// no bound, and the screen sits blank - which reads as a broken feature, not a slow one
    /// (observed 6 Dec 2026, while preparing this feature for a demo). Four seconds is longer than
    /// a healthy read and shorter than a person's patience.
    private static let serverReadTimeout: Duration = .seconds(4)

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: Bounded reads

    /// A query's documents, from the server when it answers promptly and from the cache when it
    /// does not.
    ///
    /// WHY SERVER FIRST, CACHE SECOND
    /// ------------------------------
    /// Cache-first would be faster still, but it would also let one device show another device's
    /// changes never. Server-first keeps the list current whenever the network is healthy; the
    /// cache is the fallback for the case that actually broke the screen, a network that stalls
    /// without ever failing. The student sees their own collections either way, and the offline
    /// banner above them says why the copy may be a moment old.
    private func documents(_ query: Query) async throws -> QuerySnapshot {
        do {
            return try await withThrowingTaskGroup(of: QuerySnapshot.self) { group in
                group.addTask { try await query.getDocuments(source: .server) }
                group.addTask {
                    try await Task.sleep(for: Self.serverReadTimeout)
                    throw BookmarkError.storageFailed
                }
                defer { group.cancelAll() }
                guard let first = try await group.next() else { throw BookmarkError.storageFailed }
                return first
            }
        } catch {
            return try await query.getDocuments(source: .cache)
        }
    }

    /// One document, with the same server-then-cache policy as `documents(_:)`.
    private func document(_ reference: DocumentReference) async throws -> DocumentSnapshot {
        do {
            return try await withThrowingTaskGroup(of: DocumentSnapshot.self) { group in
                group.addTask { try await reference.getDocument(source: .server) }
                group.addTask {
                    try await Task.sleep(for: Self.serverReadTimeout)
                    throw BookmarkError.storageFailed
                }
                defer { group.cancelAll() }
                guard let first = try await group.next() else { throw BookmarkError.storageFailed }
                return first
            }
        } catch {
            return try await reference.getDocument(source: .cache)
        }
    }

    // MARK: Owner-uid scoping

    /// The signed-in student's uid, taken from `AuthService.currentSession()?.id`.
    ///
    /// - Throws: `BookmarkError.storageFailed` when nobody is signed in, so that
    ///   no read or write can ever target another student's data.
    private func ownerUidOrThrow() throws -> String {
        guard let uid = auth.currentSession()?.id else {
            throw BookmarkError.storageFailed
        }
        return uid
    }

    /// Every bookmark filed under `collectionId` and owned by the signed-in
    /// student, decoded through `BookmarkFirestoreMapper`.
    ///
    /// - Throws: `BookmarkError.storageFailed` if the Firestore read fails.
    private func bookmarks(for collectionId: String, ownerUid: String) async throws -> [Bookmark] {
        do {
            let snapshot = try await documents(db.collection("bookmarks")
                .whereField("collectionId", isEqualTo: collectionId)
                .whereField("ownerUid", isEqualTo: ownerUid))
            var bookmarks: [Bookmark] = []
            for document in snapshot.documents {
                let data = document.data()
                guard let bookmark = BookmarkFirestoreMapper.bookmark(from: data, id: document.documentID) else {
                    throw BookmarkError.storageFailed
                }
                bookmarks.append(bookmark)
            }
            return bookmarks
        } catch {
            throw BookmarkError.storageFailed
        }
    }

    /// Every collection owned by the signed-in student, most recently updated first.
    ///
    /// Queries `collections` by `ownerUid` only and sorts in memory —
    /// `backend/firestore.indexes.json` has no
    /// `collections(ownerUid, updatedAt)` composite index, and this file must not
    /// touch `backend/`, so `order(by:)` is avoided.
    ///
    /// - Throws: `BookmarkError.storageFailed` if the Firestore read fails.
    func all() async throws -> [BookmarkCollection] {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await documents(db.collection("collections")
                .whereField("ownerUid", isEqualTo: ownerUid))
            var collections: [BookmarkCollection] = []
            for document in snapshot.documents {
                let data = document.data()
                guard let collection = BookmarkFirestoreMapper.collection(from: data, id: document.documentID)
                else { throw BookmarkError.storageFailed }
                collections.append(collection)
            }
            // Attach each collection's bookmarks, then sort most recently updated first.
            for index in collections.indices {
                collections[index].bookmarks = try await bookmarks(
                    for: collections[index].id, ownerUid: ownerUid)
            }
            return collections.sorted { $0.updatedAt > $1.updatedAt }
        } catch {
            throw BookmarkError.storageFailed
        }
    }

    /// One collection owned by the signed-in student, or `nil` when nothing is
    /// stored under that id.
    ///
    /// - Throws: `BookmarkError.storageFailed` if the Firestore read fails.
    func collection(id: String) async throws -> BookmarkCollection? {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await document(db.collection("collections").document(id))
            guard snapshot.exists else { return nil }
            guard let data = snapshot.data() else { throw BookmarkError.storageFailed }
            guard let collection = BookmarkFirestoreMapper.collection(from: data, id: snapshot.documentID)
            else { throw BookmarkError.storageFailed }
            var result = collection
            result.bookmarks = try await bookmarks(for: id, ownerUid: ownerUid)
            return result
        } catch {
            throw BookmarkError.storageFailed
        }
    }

    // MARK: Writes

    /// Stores a collection, replacing any existing one with the same id, and
    /// makes the bookmarks under it match `collection.bookmarks` exactly.
    ///
    /// The collection document is written first, then `syncBookmarks` reconciles
    /// the bookmarks under it. Each Firestore write goes through a `WriteBatch`,
    /// so a group of writes lands atomically rather than one document at a time.
    ///
    /// - Throws: `BookmarkError.storageFailed` if any Firestore write fails.
    func add(_ collection: BookmarkCollection) async throws {
        let ownerUid = try ownerUidOrThrow()
        do {
            // Rewrite the collection document in its own atomic batch.
            let batch = db.batch()
            batch.setData(
                BookmarkFirestoreMapper.collectionDocument(collection, ownerUid: ownerUid),
                forDocument: db.collection("collections").document(collection.id))
            try await batch.commit()

            // Reconcile the bookmarks under this collection.
            try await syncBookmarks(
                for: collection.id,
                bookmarks: collection.bookmarks,
                ownerUid: ownerUid)
        } catch {
            throw BookmarkError.storageFailed
        }
    }

    /// Rewrites the bookmarks under `collectionId` to match `bookmarks` exactly:
    /// writes or updates every bookmark in the array, and deletes any existing
    /// bookmark document that is no longer present.
    ///
    /// A Firestore `WriteBatch` is capped at 500 operations, so the operations
    /// are committed in chunks of at most `batchLimit`. Each chunk is atomic on
    /// its own; a collection large enough to need more than one chunk is
    /// unlikely, but the chunking keeps the code correct if it ever happens.
    ///
    /// - Throws: `BookmarkError.storageFailed` if any Firestore read or write fails.
    private func syncBookmarks(
        for collectionId: String,
        bookmarks: [Bookmark],
        ownerUid: String
    ) async throws {
        do {
            // Which bookmarks already exist under this collection, so the ones
            // no longer in the array can be deleted rather than left behind.
            // Scoped by ownerUid as well as collectionId, so the reconciliation
            // read can never see another student's bookmarks.
            let existingSnapshot = try await db.collection("bookmarks")
                .whereField("collectionId", isEqualTo: collectionId)
                .whereField("ownerUid", isEqualTo: ownerUid)
                .getDocuments()
            let newIds = Set(bookmarks.map { $0.id })
            let removed = existingSnapshot.documents.filter { !newIds.contains($0.documentID) }

            var batch = db.batch()
            var operations = 0

            // Deletes first: a bookmark removed from the collection must not linger.
            for document in removed {
                if operations == Self.batchLimit {
                    try await batch.commit()
                    batch = db.batch()
                    operations = 0
                }
                batch.deleteDocument(document.reference)
                operations += 1
            }

            // Then writes: every bookmark currently in the collection.
            for bookmark in bookmarks {
                if operations == Self.batchLimit {
                    try await batch.commit()
                    batch = db.batch()
                    operations = 0
                }
                batch.setData(
                    BookmarkFirestoreMapper.bookmarkDocument(
                        bookmark, collectionId: collectionId, ownerUid: ownerUid),
                    forDocument: db.collection("bookmarks").document(bookmark.id))
                operations += 1
            }

            // Commit whatever is left (an empty final batch is skipped).
            if operations > 0 {
                try await batch.commit()
            }
        } catch {
            throw BookmarkError.storageFailed
        }
    }

    // MARK: Delete

    /// Removes a collection and every bookmark filed under it.
    ///
    /// Removing a collection that is already gone is not an error, so the
    /// collection document is read first and the method returns quietly when it
    /// does not exist. Reading first also keeps the owner-only delete rule
    /// (`isOwner()` reads `resource.data.ownerUid`) satisfied, because the
    /// delete is only issued for a document that is really there.
    ///
    /// The bookmarks and the collection document are removed in a `WriteBatch`
    /// chunked to Firestore's 500-operation cap, so the collection is not left
    /// half-deleted by a partial failure within a chunk.
    ///
    /// - Throws: `BookmarkError.storageFailed` if any Firestore read or write fails.
    func delete(id: String) async throws {
        let ownerUid = try ownerUidOrThrow()
        do {
            // A collection that is already gone is not an error.
            let snapshot = try await db.collection("collections").document(id).getDocument()
            guard snapshot.exists else { return }

            // Every bookmark filed under this collection, scoped to the owner.
            let bookmarks = try await db.collection("bookmarks")
                .whereField("collectionId", isEqualTo: id)
                .whereField("ownerUid", isEqualTo: ownerUid)
                .getDocuments()

            var batch = db.batch()
            var operations = 0

            // Delete the bookmarks first, so none outlives its collection.
            for document in bookmarks.documents {
                if operations == Self.batchLimit {
                    try await batch.commit()
                    batch = db.batch()
                    operations = 0
                }
                batch.deleteDocument(document.reference)
                operations += 1
            }

            // Then the collection document itself. Guard the batch limit again
            // in case the bookmark deletes exactly filled the batch.
            if operations == Self.batchLimit {
                try await batch.commit()
                batch = db.batch()
                operations = 0
            }
            batch.deleteDocument(db.collection("collections").document(id))

            try await batch.commit()
        } catch {
            throw BookmarkError.storageFailed
        }
    }
}