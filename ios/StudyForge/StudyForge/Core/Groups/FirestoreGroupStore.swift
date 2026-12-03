//
//  FirestoreGroupStore.swift
//  StudyForge
//
//  A Firestore-backed `GroupStore`: `groups/{id}` + `members/{uid}` + `messages/{id}`.
//
//  MESSAGES ARE APPEND-ONLY HERE, AND THAT IS A DECISION
//  ----------------------------------------------------
//  `firestore.rules` lets a message be updated only by its author and only for non-moderation fields, so
//  a store that rewrote the message list on every save would either fail (once a message belongs to
//  somebody else) or, with `merge`, silently do nothing. So `add` CREATES the messages it has not seen and
//  never touches the ones it has: the chat accumulates, exactly as a conversation does. Editing a message
//  is a different operation with its own rule, and it is not what saving a group means.
//
//  JOINING BY CODE CANNOT WORK FROM THE CLIENT
//  ------------------------------------------
//  `group(withInviteCode:)` queries `inviteCode == code`, but a group may be read only by a member
//  (`isAdmin() || isMember()`), so a student who is not yet in the group is denied by the rules and the
//  query returns nothing for every genuine invitee. The honest implementation therefore reports
//  `.codeNotFound` and the header says why: joining needs a callable Cloud Function that resolves the code
//  server-side and writes the membership. Returning a plausible-looking `nil` from a query that can never
//  succeed would be the kind of silence this project keeps finding on device.
//

import Foundation
import FirebaseFirestore

/// A `GroupStore` backed by `groups/{id}` and its subcollections.
actor FirestoreGroupStore: GroupStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// Groups per read; each also costs a members query and a messages query.
    private static let pageSize = 50

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - GroupStore

    func all() async throws -> [StudyGroup] {
        let (uid, _) = try session()
        do {
            let snapshot = try await groups()
                .whereField(GroupDocumentLayout.memberUids, arrayContains: uid)
                .order(by: GroupDocumentLayout.updatedAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            var groups: [StudyGroup] = []
            for document in snapshot.documents {
                let id = document.documentID
                let members = try await loadedMembers(of: id, groupDocument: document.data())
                let messages = try await loadedMessages(of: id)
                if let group = GroupFirestoreMapper.group(
                    id: id,
                    document: document.data(),
                    members: members,
                    messages: messages
                ) {
                    groups.append(group)
                }
            }
            return groups
        } catch {
            throw GroupError.storageFailed
        }
    }

    func group(id: String) async throws -> StudyGroup? {
        _ = try session()
        do {
            let snapshot = try await groups().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let members = try await loadedMembers(of: id, groupDocument: data)
            let messages = try await loadedMessages(of: id)
            return GroupFirestoreMapper.group(
                id: id,
                document: data,
                members: members,
                messages: messages
            )
        } catch {
            throw GroupError.storageFailed
        }
    }

    func group(withInviteCode code: String) async throws -> StudyGroup? {
        _ = try session()
        // The rules deny this read to a non-member, so the query can only ever find a group the caller is
        // already in. Reported as "no such code" rather than as a failure, and documented in the header:
        // a real invite needs a server-side lookup.
        throw GroupError.codeNotFound
    }


    func add(_ group: StudyGroup) async throws {
        let (uid, displayName) = try session()
        do {
            // Append-only chat: which messages are already stored.
            let storedMessageIds = Set(try await loadedMessages(of: group.id).map(\.id))

            // PARENT FIRST, COMMITTED, THEN MEMBERS AND MESSAGES. Both are authorised through the group
            // (`group().ownerUid == uid()` / `isMember()`), and a rule's `get()` inside a batch sees the
            // state before the batch, so creating all three together is denied.
            try await groups().document(group.id).setData(
                GroupFirestoreMapper.groupDocument(
                    for: group,
                    ownerUid: uid,
                    resolvedMemberUids: []
                ),
                merge: true
            )

            let batch = db.batch()
            // The membership document that IS the read permission.
            batch.setData(
                GroupFirestoreMapper.ownerMemberDocument(name: displayName),
                forDocument: members(of: group.id).document(uid),
                merge: true
            )
            // Only messages this device has not written yet: an existing message belongs to its author
            // and the rules refuse any update to it from here.
            for message in group.messages where !storedMessageIds.contains(message.id) {
                batch.setData(
                    GroupFirestoreMapper.messageDocument(for: message, authorUid: uid),
                    forDocument: messages(of: group.id).document(message.id)
                )
            }
            try await batch.commit()
        } catch {
            throw GroupError.storageFailed
        }
    }

    func delete(id: String) async throws {
        let (uid, _) = try session()
        do {
            // Children before the parent: once the group document goes, `group()` cannot be resolved and
            // every child write is denied.
            let messageIds = try await loadedMessageIDs(of: id)
            let batch = db.batch()
            for messageId in messageIds {
                batch.deleteDocument(messages(of: id).document(messageId))
            }
            batch.deleteDocument(members(of: id).document(uid))
            batch.deleteDocument(groups().document(id))
            try await batch.commit()
        } catch {
            throw GroupError.storageFailed
        }
    }

    // MARK: - Helpers

    private func groups() -> CollectionReference {
        db.collection(GroupDocumentLayout.collection)
    }

    private func members(of groupId: String) -> CollectionReference {
        groups().document(groupId).collection(GroupDocumentLayout.members)
    }

    private func messages(of groupId: String) -> CollectionReference {
        groups().document(groupId).collection(GroupDocumentLayout.messages)
    }

    /// Real memberships first, then people invited but not yet joined.
    private func loadedMembers(
        of groupId: String,
        groupDocument: [String: Any]
    ) async throws -> [GroupMember] {
        let snapshot = try await members(of: groupId).getDocuments()
        let resolved = snapshot.documents.map {
            GroupFirestoreMapper.member(uid: $0.documentID, document: $0.data())
        }
        return resolved + GroupFirestoreMapper.invitedMembers(groupDocument)
    }

    /// The conversation, oldest first: a chat reads from the top down.
    private func loadedMessages(of groupId: String) async throws -> [GroupMessage] {
        let snapshot = try await messages(of: groupId)
            .order(by: GroupDocumentLayout.sentAt)
            .getDocuments()
        return snapshot.documents.compactMap {
            GroupFirestoreMapper.message(id: $0.documentID, document: $0.data())
        }
    }

    private func loadedMessageIDs(of groupId: String) async throws -> [String] {
        let snapshot = try await messages(of: groupId).getDocuments()
        return snapshot.documents.map(\.documentID)
    }

    /// The signed-in student's uid and display name, or a described failure.
    private func session() throws -> (uid: String, displayName: String) {
        guard let session = auth.currentSession(), !session.id.isEmpty else {
            throw GroupError.storageFailed
        }
        let name = session.displayName.isEmpty ? "Member" : session.displayName
        return (session.id, name)
    }
}
