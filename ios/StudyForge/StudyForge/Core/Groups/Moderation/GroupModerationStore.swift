//  GroupModerationStore.swift
//  StudyForge
//
//  F16 — persistent moderation behind a seam.
//
//  WHY ITS OWN PROTOCOL
//  --------------------
//  Moderation state is read whenever a group chat opens and written whenever a
//  moderator acts. Keeping it behind a protocol means the chat view model never
//  talks to Firestore directly, so tests and previews can swap in `InMemoryGroupModerationStore`
//  and the real store can be swapped in at the composition root without touching a view.

import Foundation

/// Reads and writes the moderation state of a group's chat.
protocol GroupModerationStore: Sendable {

    /// The permanently assigned moderator of a group, or `nil` when no moderator is assigned.
    /// A missing moderator means moderation is unavailable — the feature fails closed.
    func moderator(for groupId: String) async throws -> GroupModerator?

    /// Every moderation action for a group, oldest first — the local mirror of the append-only log.
    func moderationActions(for groupId: String) async throws -> [ModerationAction]

    /// Records a moderation action and returns the persisted copy (server-confirmed).
    ///
    /// Only the assigned moderator may record an action; the store enforces that server-side
    /// through `firestore.rules` (`groups/{id}/moderation/{actionId}` creates are restricted
    /// to `isAdmin() && moderatorUid == uid()`).
    /// - Throws: `GroupModerationError.storageFailed` when the write cannot reach Firestore.
    func record(_ action: ModerationAction, for groupId: String) async throws -> ModerationAction
}

/// Failures from the group moderation layer, in the app's own vocabulary.
enum GroupModerationError: Error, Equatable {

    /// The local store could not be read or written, or Firestore rejected the write.
    case storageFailed
    /// The signed-in user is not the moderator assigned to this group.
    case notAssignedModerator

    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "group-moderation-store-failed")
        case .notAssignedModerator:
            .notPermitted
        }
    }
}
