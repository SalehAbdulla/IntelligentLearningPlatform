
//
//  MirroredGroupStore.swift
//  StudyForge
//
//  F09: keeps a copy of the student's groups in Firestore while the device stays the source of truth.
//
//  WHY A MIRROR AND NOT A FIRESTORE STORE
//  --------------------------------------
//  A `StudyGroup` carries its members, chat and board, and the store protocol rewrites the whole group
//  on every change. The security rules only let the OWNER update `groups/{id}`, and a classmate joins by
//  an invite code that no server-side index resolves yet, so a Firestore-first store would break joining
//  and chat for everyone but the owner. This store therefore reads and writes the local file exactly as
//  before, and afterwards copies a small summary of the group to `groups/{id}` and the owner's
//  membership to `groups/{id}/members/{uid}`.
//
//  THE COPY NEVER BREAKS THE APP
//  -----------------------------
//  A failed copy (offline, rules not published, nobody signed in) is ignored on purpose: the local save
//  has already succeeded, and the group screen must not fail because a backup could not be written.
//  The invite code is not copied, because it is stored in the clear locally and must not be.
//

import Foundation
import FirebaseFirestore

actor MirroredGroupStore: GroupStore {

    private let local: any GroupStore
    private let auth: any AuthService

    // Created on first use, like `FirestoreBookmarkStore`: touching Firestore before `FirebaseApp` is
    // configured would crash a test host.
    private var db: Firestore { Firestore.firestore() }

    init(local: any GroupStore, auth: any AuthService) {
        self.local = local
        self.auth = auth
    }

    // MARK: GroupStore

    func all() async throws -> [StudyGroup] {
        try await local.all()
    }

    func group(id: String) async throws -> StudyGroup? {
        try await local.group(id: id)
    }

    func group(withInviteCode code: String) async throws -> StudyGroup? {
        try await local.group(withInviteCode: code)
    }

    func add(_ group: StudyGroup) async throws {
        try await local.add(group)
        await copyToFirestore(group)
    }

    func delete(id: String) async throws {
        try await local.delete(id: id)
        await removeFromFirestore(id: id)
    }

    // MARK: Copy

    private func copyToFirestore(_ group: StudyGroup) async {
        guard let session = auth.currentSession() else { return }
        let uid = session.id

        var data: [String: Any] = [
            "ownerUid": uid,
            "name": group.name,
            "kind": group.kind.rawValue,
            "coverSeed": group.coverSeed,
            "memberCount": group.memberCount,
            "messageCount": group.messages.count,
            "resourceCount": group.resources.count,
            "createdAt": Timestamp(date: group.createdAt),
            "updatedAt": Timestamp(date: group.updatedAt)
        ]
        if let subject = group.subject {
            data["subject"] = subject
        }

        let groupRef = db.collection("groups").document(group.id)

        // The group first. Its rule needs `ownerUid` to match the signed-in user.
        do {
            try await groupRef.setData(data, merge: true)
        } catch {
            return
        }

        // Then the owner's membership, which is what later lets the owner read and update the group.
        let member: [String: Any] = [
            "memberId": uid,
            "displayName": session.displayName,
            "role": "owner"
        ]
        do {
            try await groupRef.collection("members").document(uid).setData(member, merge: true)
        } catch {
            return
        }
    }

    private func removeFromFirestore(id: String) async {
        guard let uid = auth.currentSession()?.id else { return }
        let groupRef = db.collection("groups").document(id)

        // The membership goes first: once the group document is gone its rule can no longer be checked.
        do {
            try await groupRef.collection("members").document(uid).delete()
            try await groupRef.delete()
        } catch {
            return
        }
    }
}
