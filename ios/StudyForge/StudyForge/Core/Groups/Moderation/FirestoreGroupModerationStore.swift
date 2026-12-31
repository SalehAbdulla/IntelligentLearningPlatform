//  FirestoreGroupModerationStore.swift
//  StudyForge
//
//  F16 — Firestore-backed persistent moderation.
//
//  WHY A FIRESTORE STORE
//  ---------------------
//  The append-only action log survives reopening the chat. `ChatModerationState` replays that log
//  to render hide/delete tombstones and pins alongside messages from the injected GroupStore.
//
//  DATA MODEL
//  ----------
//  · The moderator is a member document in `groups/{groupId}/members/{uid}` whose `role` field is
//    `'moderator'`. This is set once when a group is created and is permanent — firestore.rules refuse
//    any update or delete of a moderator member document, even by an admin.
//  · Each moderation action is a document in `groups/{groupId}/moderation/{actionId}`. The rules make
//    this append-only: create is restricted to `isAdmin() && moderatorUid == uid()`; update and delete
//    are denied outright.
//  · Group messages currently come from the local `GroupStore`; this actor must not mutate or
//    hard-delete a separate Firestore message document. The audit action is the durable source for
//    deriving the tombstone. A shared Firestore message store is a separate integration.
//
//  WHY AN ACTOR
//  ------------
//  Mirrors `FirestoreBookmarkStore`: both are actors, so every serialised call sees a consistent
//  view of Firestore without the caller managing locks.
//
//  SECURITY
//  --------
//  The store never trusts the client for authorisation:
//  · It writes `moderatorUid` itself from the signed-in session, never from caller input.
//  · It reads the moderator from Firestore, never infers it from the current user's role
//    ("not every admin is the moderator of this group").
//  · All writes go through Firestore rules, which enforce the same restrictions server-side.
//
//  NEVER CLAIM SUCCESS BEFORE FIRESTORE CONFIRMS
//  ---------------------------------------------
//  `record(_:for:)` returns the persisted copy only after `batch.commit()` succeeds. The view model
//  updates local state only on that success; on any failure the local state is untouched and the
//  error is surfaced.

import Foundation
import FirebaseFirestore

/// A `GroupModerationStore` backed by Firestore.
actor FirestoreGroupModerationStore: GroupModerationStore {

    /// Created on first use, not in `init`. `Firestore.firestore()` requires a configured
    /// `FirebaseApp`, and the app deliberately skips `FirebaseApp.configure()` under tests
    /// (`FirebaseBootstrap.isRunningTests`). Touching Firestore from the initializer therefore
    /// threw `FIRIllegalStateException` and crashed the test host at launch, before any test
    /// could run. Deferring keeps `AppContainer.live` free of Firestore so the app launches,
    /// and the store only reaches for Firestore when moderation state is actually read or written.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: GroupModerationStore

    func moderator(for groupId: String) async throws -> GroupModerator? {
        do {
            let snapshot = try await db.collection("groups")
                .document(groupId)
                .collection("members")
                .whereField("role", isEqualTo: "moderator")
                .getDocuments()

            guard snapshot.documents.count == 1,
                  let document = snapshot.documents.first else {
                return nil
            }

            return GroupModerationFirestoreMapper.moderator(
                from: document.data(),
                id: document.documentID
            )
        } catch {
            throw GroupModerationError.storageFailed
        }
    }

    func moderationActions(for groupId: String) async throws -> [ModerationAction] {
        do {
            let snapshot = try await db.collection("groups")
                .document(groupId)
                .collection("moderation")
                .order(by: "at")
                .getDocuments()

            var actions: [ModerationAction] = []
            for document in snapshot.documents {
                let data = document.data()
                guard let action = GroupModerationFirestoreMapper.action(from: data, id: document.documentID) else {
                    throw GroupModerationError.storageFailed
                }
                actions.append(action)
            }
            return actions
        } catch {
            throw GroupModerationError.storageFailed
        }
    }

    func record(_ action: ModerationAction, for groupId: String) async throws -> ModerationAction {
        guard let session = auth.currentSession() else {
            throw GroupModerationError.storageFailed
        }
        guard session.role == .admin else {
            throw GroupModerationError.notAssignedModerator
        }
        guard let assignedModerator = try await moderator(for: groupId),
              assignedModerator.id == session.id,
              assignedModerator.isSystemAdmin else {
            throw GroupModerationError.notAssignedModerator
        }

        do {
            // The moderatorUid is stamped from the authenticated session, never from caller input.
            // firestore.rules enforce `moderatorUid == uid()` on create.
            let uid = session.id
            let serverAction = ModerationAction(
                id: action.id,
                kind: action.kind,
                messageId: action.messageId,
                moderatorUid: uid,
                reason: action.reason,
                note: action.note,
                at: action.at
            )

            let batch = db.batch()
            let ref = db.collection("groups")
                .document(groupId)
                .collection("moderation")
                .document(serverAction.id)

            batch.setData(
                GroupModerationFirestoreMapper.actionDocument(serverAction),
                forDocument: ref
            )

            try await batch.commit()

            return serverAction
        } catch {
            throw GroupModerationError.storageFailed
        }
    }
}

// MARK: - Mapper

/// Converts between `GroupModerator`/`ModerationAction` and Firestore dictionaries.
///
/// Kept as a separate type so the store stays focused on transport and the mapping logic
/// can be tested in isolation without a Firebase project.
private enum GroupModerationFirestoreMapper {

    /// Decodes a moderator member document.
    static func moderator(from data: [String: Any], id memberId: String) -> GroupModerator? {
                guard let displayName = data["displayName"] as? String ?? data["name"] as? String,
                            !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                        return nil
                }
        let isSystemAdmin = data["isSystemAdmin"] as? Bool ?? false
        return GroupModerator(id: memberId, displayName: displayName, isSystemAdmin: isSystemAdmin)
    }

    /// Encodes a moderator member document for creation.
    static func moderatorDocument(_ moderator: GroupModerator, memberId: String) -> [String: Any] {
        [
            "role": "moderator",
            "displayName": moderator.displayName,
            "isSystemAdmin": moderator.isSystemAdmin,
            "memberId": memberId,
            "updatedAt": FieldValue.serverTimestamp(),
        ]
    }

    /// Decodes a moderation action document.
    static func action(from data: [String: Any], id: String) -> ModerationAction? {
        guard let kindRaw = data["kind"] as? String,
              let kind = ModerationActionKind(rawValue: kindRaw),
              let messageId = data["messageId"] as? String,
              let moderatorUid = data["moderatorUid"] as? String,
              let reasonRaw = data["reason"] as? String,
              let reason = ModerationReason(rawValue: reasonRaw),
              let atInterval = data["at"] as? TimeInterval else {
            return nil
        }
        let note = data["note"] as? String
        return ModerationAction(
            id: id,
            kind: kind,
            messageId: messageId,
            moderatorUid: moderatorUid,
            reason: reason,
            note: note,
            at: Date(timeIntervalSince1970: atInterval)
        )
    }

    /// Encodes a moderation action document for Firestore.
    static func actionDocument(_ action: ModerationAction) -> [String: Any] {
        [
            "kind": action.kind.rawValue,
            "messageId": action.messageId,
            "moderatorUid": action.moderatorUid,
            "reason": action.reason.rawValue,
            "note": action.note ?? NSNull(),
            "at": action.at.timeIntervalSince1970,
            "createdAt": FieldValue.serverTimestamp(),
        ]
    }
}
