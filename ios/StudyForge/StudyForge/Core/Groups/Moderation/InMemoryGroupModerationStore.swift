//  InMemoryGroupModerationStore.swift
//  StudyForge
//
//  F16 — in-memory moderation store for previews and tests.
//
//  A REAL conformance rather than a stub, mirroring `InMemoryGroupStore`, so a screen driven by it
//  behaves exactly as it does against the Firestore store.

import Foundation

actor InMemoryGroupModerationStore: GroupModerationStore {

    private var moderators: [String: GroupModerator] = [:]
    private var actions: [String: [ModerationAction]] = [:]

    /// When set, every call fails with it until cleared.
    private var failure: GroupModerationError?

    init() {}

    // MARK: GroupModerationStore

    func moderator(for groupId: String) async throws -> GroupModerator? {
        try failIfForced()
        return moderators[groupId]
    }

    func moderationActions(for groupId: String) async throws -> [ModerationAction] {
        try failIfForced()
        return (actions[groupId] ?? []).sorted {
            $0.at == $1.at ? $0.id < $1.id : $0.at < $1.at
        }
    }

    func record(_ action: ModerationAction, for groupId: String) async throws -> ModerationAction {
        try failIfForced()
        guard moderators[groupId]?.id == action.moderatorUid else {
            throw GroupModerationError.notAssignedModerator
        }
        var groupActions = actions[groupId] ?? []
        guard !groupActions.contains(where: { $0.id == action.id }) else {
            throw GroupModerationError.storageFailed
        }
        groupActions.append(action)
        actions[groupId] = groupActions
        return action
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: GroupModerationError?) {
        failure = error
    }

    /// Seeds a moderator for a group — previews and tests only.
    func seed(moderator: GroupModerator, for groupId: String) {
        moderators[groupId] = moderator
    }

    /// Seeds moderation actions for a group — previews and tests only.
    func seed(actions: [ModerationAction], for groupId: String) {
        self.actions[groupId] = actions.sorted {
            $0.at == $1.at ? $0.id < $1.id : $0.at < $1.at
        }
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
