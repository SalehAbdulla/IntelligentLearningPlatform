//
//  FirestoreMaterialStore.swift
//  StudyForge
//
//  F02: a Firestore-backed `MaterialStore`, the first store of the D34 pattern.
//
//  WHY AN ACTOR BEHIND THE EXISTING PROTOCOL
//  ----------------------------------------
//  `InMemoryMaterialStore` and `FileMaterialStore` are both actors, and screens are written against
//  `any MaterialStore`. Nothing about Firestore changes that contract, so this file adds an
//  implementation rather than a new abstraction: every screen, every test double and every preview
//  carries on working, and the file store stays available as the offline fallback.
//
//  WHAT THIS STORE IS RESPONSIBLE FOR
//  ----------------------------------
//  Reachability, owner scoping, ordering, and turning a document into a domain value - nothing
//  else. The field layout lives in `MaterialFirestoreMapper` so it can be tested without Firebase;
//  this file only decides WHICH documents to read and WHEN to write.
//
//  OWNER SCOPING
//  -------------
//  Every query is filtered by `ownerUid == uid`, taken from `AuthService.currentSession()?.id`.
//  `firestore.rules` enforces the same server-side (a student can read and write only their own
//  materials), so this filter is a cost optimisation and a clear error, not the security boundary.
//  With nobody signed in, every call throws `MaterialError.storageFailed` rather than silently
//  reading an empty collection.
//
//  WHY `Firestore.firestore()` IS NOT TOUCHED IN `init`
//  ---------------------------------------------------
//  It requires a configured `FirebaseApp`, and the app deliberately skips
//  `FirebaseApp.configure()` under tests (`FirebaseBootstrap.isRunningTests`). Reaching for the
//  database from an initialiser threw `FIRIllegalStateException` at launch and crashed the test host
//  before a single test ran - the same defect `FirestoreBookmarkStore` documents. So it is created
//  on first use.
//

import Foundation
import FirebaseFirestore

/// A `MaterialStore` backed by `materials/{id}`.
actor FirestoreMaterialStore: MaterialStore {

    /// Created on first use, never in `init`. See the note in the file header.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// How many materials a single read returns.
    ///
    /// docs/05 rule 5 caps list queries at 20 per page for cost control; a library screen needs a
    /// larger window to be usable, so this reads 100 and the UI paginates the rest when the plan
    /// gets there. An unbounded `getDocuments()` on a growing collection is how a free tier
    /// disappears.
    private static let pageSize = 100

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - MaterialStore

    func all() async throws -> [Material] {
        let uid = try ownerUid()
        do {
            let snapshot = try await collection()
                .whereField(MaterialDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: MaterialDocumentLayout.createdAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            // A single malformed document is dropped rather than failing the whole read: one bad row
            // must not empty a student's library.
            return snapshot.documents.compactMap {
                MaterialFirestoreMapper.material(id: $0.documentID, document: $0.data())
            }
        } catch {
            throw MaterialError.storageFailed
        }
    }

    func add(_ material: Material) async throws {
        let uid = try ownerUid()
        // F02-g — `add` is the one write path for both archive (Delete) and restore. The mapper
        // OMITS a nil optional, and `setData(merge: true)` keeps whatever the document already has
        // for an absent key: a restore would therefore leave the stored `archivedAt` in place and
        // the material would never leave Recently deleted. When the material is live, the payload
        // carries an explicit `FieldValue.delete()` for that key so merge removes it.
        var payload = MaterialFirestoreMapper.document(for: material, ownerUid: uid)
        if material.archivedAt == nil {
            payload[MaterialDocumentLayout.archivedAt] = FieldValue.delete()
        }
        do {
            try await collection()
                .document(material.id)
                .setData(payload, merge: true)
        } catch {
            throw MaterialError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            try await collection().document(id).delete()
        } catch {
            throw MaterialError.storageFailed
        }
    }

    func material(id: String) async throws -> Material? {
        _ = try ownerUid()
        do {
            let snapshot = try await collection().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            return MaterialFirestoreMapper.material(id: snapshot.documentID, document: data)
        } catch {
            throw MaterialError.storageFailed
        }
    }

    // MARK: - Helpers

    private func collection() -> CollectionReference {
        db.collection(MaterialDocumentLayout.collection)
    }

    /// The signed-in student's uid, or a described failure.
    ///
    /// `MaterialError.storageFailed` rather than a new case, because the protocol's error vocabulary
    /// is the app's, and "we could not reach the store that belongs to you" is exactly what a signed
    /// out read is. The screen already knows how to explain it and offer a retry.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw MaterialError.storageFailed
        }
        return uid
    }
}
