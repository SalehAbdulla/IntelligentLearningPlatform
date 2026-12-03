//
//  FirestoreFolderStore.swift
//  StudyForge
//
//  A Firestore-backed `FolderStore`: `folders/{id}` + `members/{uid}` + `items/{id}`.
//
//  THE READ IS A MEMBERSHIP QUERY, NOT AN OWNERSHIP QUERY
//  ------------------------------------------------------
//  Every other store says `whereField("ownerUid", isEqualTo: uid)`. A folder cannot: the rules let any
//  MEMBER read it, so an ownership query would hide folders shared with this student, and an unfiltered
//  query would be rejected for the documents they cannot see. The filter is therefore
//  `memberUids arrayContains uid`, which returns exactly what the rules will allow, and
//  `firestore.indexes.json` already declares that index.
//
//  WRITING MEMBERSHIP IS NOT OPTIONAL
//  ----------------------------------
//  `exists(/folders/{id}/members/{uid})` IS the read permission, so `add` writes `members/{ownerUid}` in
//  the same batch as the folder. Skip it and the student creates a folder they can never open again, with
//  no error anywhere: the write succeeds and the read is denied. The rules test beside this file pins that
//  behaviour down.
//

import Foundation
import FirebaseFirestore

/// A `FolderStore` backed by `folders/{id}` and its subcollections.
actor FirestoreFolderStore: FolderStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// Folders per read. Each also costs a members query and an items query.
    private static let pageSize = 50

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - FolderStore

    func all() async throws -> [SharedFolder] {
        let (uid, _) = try session()
        do {
            let snapshot = try await folders()
                .whereField(FolderDocumentLayout.memberUids, arrayContains: uid)
                .order(by: FolderDocumentLayout.updatedAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            var folders: [SharedFolder] = []
            for document in snapshot.documents {
                let id = document.documentID
                let members = try await loadedMembers(of: id, folderDocument: document.data())
                let items = try await loadedItems(of: id)
                if let folder = FolderFirestoreMapper.folder(
                    id: id,
                    document: document.data(),
                    members: members,
                    items: items
                ) {
                    folders.append(folder)
                }
            }
            return folders
        } catch {
            throw FolderError.storageFailed
        }
    }

    func folder(id: String) async throws -> SharedFolder? {
        _ = try session()
        do {
            let snapshot = try await folders().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let members = try await loadedMembers(of: id, folderDocument: data)
            let items = try await loadedItems(of: id)
            return FolderFirestoreMapper.folder(id: id, document: data, members: members, items: items)
        } catch {
            throw FolderError.storageFailed
        }
    }


    func add(_ folder: SharedFolder) async throws {
        let (uid, displayName) = try session()
        do {
            // Which items are already stored, so a share that was removed does not return.
            let storedItemIds = Set(try await loadedItems(of: folder.id).map(\.id))
            let keptItemIds = Set(folder.items.map(\.id))

            // PARENT FIRST, COMMITTED, THEN MEMBERSHIP AND ITEMS. A member document is authorised through
            // the folder, and a rule's `get()` inside a batch sees the state before the batch, so the
            // folder and its membership cannot be created in one write (see FirestoreDeckStore.add for the
            // deck version of this defect, 3 Dec 2026).
            try await folders().document(folder.id).setData(
                FolderFirestoreMapper.folderDocument(
                    for: folder,
                    ownerUid: uid,
                    ownerName: displayName,
                    resolvedMemberUids: []
                ),
                merge: true
            )

            let batch = db.batch()

            // The membership document that IS the read permission.
            batch.setData(
                FolderFirestoreMapper.ownerMemberDocument(name: displayName),
                forDocument: members(of: folder.id).document(uid),
                merge: true
            )

            for item in folder.items {
                batch.setData(
                    FolderFirestoreMapper.itemDocument(for: item),
                    forDocument: items(of: folder.id).document(item.id),
                    merge: true
                )
            }
            for removedId in storedItemIds.subtracting(keptItemIds) {
                batch.deleteDocument(items(of: folder.id).document(removedId))
            }

            try await batch.commit()
        } catch {
            throw FolderError.storageFailed
        }
    }

    func delete(id: String) async throws {
        let (uid, _) = try session()
        do {
            // Children before the parent: once the folder document goes, the rules cannot resolve
            // `folder()` and every child write would be denied.
            let storedItems = try await loadedItems(of: id)
            let batch = db.batch()
            for item in storedItems {
                batch.deleteDocument(items(of: id).document(item.id))
            }
            batch.deleteDocument(members(of: id).document(uid))
            batch.deleteDocument(folders().document(id))
            try await batch.commit()
        } catch {
            throw FolderError.storageFailed
        }
    }


    // MARK: - Helpers

    private func folders() -> CollectionReference {
        db.collection(FolderDocumentLayout.collection)
    }

    private func members(of folderId: String) -> CollectionReference {
        folders().document(folderId).collection(FolderDocumentLayout.members)
    }

    private func items(of folderId: String) -> CollectionReference {
        folders().document(folderId).collection(FolderDocumentLayout.items)
    }

    /// Everyone the folder knows about: real memberships first, then unresolved invites.
    private func loadedMembers(
        of folderId: String,
        folderDocument: [String: Any]
    ) async throws -> [FolderMember] {
        let snapshot = try await members(of: folderId).getDocuments()
        let resolved = snapshot.documents.map {
            FolderFirestoreMapper.member(uid: $0.documentID, document: $0.data())
        }
        return resolved + FolderFirestoreMapper.invitedMembers(folderDocument)
    }

    /// The shared references in a folder, newest first.
    private func loadedItems(of folderId: String) async throws -> [FolderItem] {
        let snapshot = try await items(of: folderId).getDocuments()
        return snapshot.documents
            .compactMap { FolderFirestoreMapper.item(id: $0.documentID, document: $0.data()) }
            .sorted { $0.addedAt > $1.addedAt }
    }

    /// The signed-in student's uid and display name, or a described failure.
    private func session() throws -> (uid: String, displayName: String) {
        guard let session = auth.currentSession(), !session.id.isEmpty else {
            throw FolderError.storageFailed
        }
        let name = session.displayName.isEmpty ? "Owner" : session.displayName
        return (session.id, name)
    }
}
