//
//  MirroredFolderStore.swift
//  StudyForge
//
//  F08: keeps a copy of the student's new folders in Firestore while the device stays the source of
//  truth.
//
//  WHY A MIRROR AND NOT A FIRESTORE STORE
//  --------------------------------------
//  A `SharedFolder` carries its members, items and activity, and the store protocol rewrites the whole
//  folder on every change. The security rules let anyone signed in CREATE `folders/{id}` for themselves,
//  but every later read, update and delete needs a membership document, and the first member (the owner)
//  cannot be added without already being one. A Firestore-first store would therefore lose the folder
//  the moment it was saved. This store reads and writes the local file exactly as before, and afterwards
//  copies the folder's summary to `folders/{id}` the first time it is saved.
//
//  THE COPY NEVER BREAKS THE APP
//  -----------------------------
//  A failed copy (offline, rules refusing, nobody signed in) is ignored on purpose: the local save has
//  already succeeded, and the folder screen must not fail because a backup could not be written. For the
//  same reason later edits and deletes are attempted but their refusal is ignored.
//

import Foundation
import FirebaseFirestore

actor MirroredFolderStore: FolderStore {

    private let local: any FolderStore
    private let auth: any AuthService

    // Created on first use, like `FirestoreBookmarkStore`: touching Firestore before `FirebaseApp` is
    // configured would crash a test host.
    private var db: Firestore { Firestore.firestore() }

    init(local: any FolderStore, auth: any AuthService) {
        self.local = local
        self.auth = auth
    }

    // MARK: FolderStore

    func all() async throws -> [SharedFolder] {
        try await local.all()
    }

    func discoverableFolders(
        matching query: String,
        excludingOwnerUid ownerUid: String?
    ) async throws -> [SharedFolder] {
        try await local.discoverableFolders(matching: query, excludingOwnerUid: ownerUid)
    }

    func folder(id: String) async throws -> SharedFolder? {
        try await local.folder(id: id)
    }

    func add(_ folder: SharedFolder) async throws {
        try await local.add(folder)
        await copyToFirestore(folder)
    }

    func delete(id: String) async throws {
        try await local.delete(id: id)
        await removeFromFirestore(id: id)
    }

    // MARK: Copy

    private func copyToFirestore(_ folder: SharedFolder) async {
        guard let uid = auth.currentSession()?.id else { return }

        // Only a folder this student owns is copied under their uid. A folder owned by someone else
        // must never be written as if it were this student's.
        if let ownerUid = folder.owner?.uid, ownerUid != uid { return }

        let document = FolderFirestoreMapper.newFolderDocument(folder, ownerUid: uid)
        do {
            try await db.collection("folders").document(folder.id).setData(document)
        } catch {
            return
        }
    }

    private func removeFromFirestore(id: String) async {
        guard auth.currentSession() != nil else { return }
        do {
            try await db.collection("folders").document(id).delete()
        } catch {
            return
        }
    }
}
