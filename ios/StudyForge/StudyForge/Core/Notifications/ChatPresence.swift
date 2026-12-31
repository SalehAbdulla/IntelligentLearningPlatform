//
//  ChatPresence.swift
//  StudyForge
//
//  F14 × F09 — "which group chat is the student looking at right now".
//
//  WHY THIS EXISTS
//  ---------------
//  A chat message should notify when it arrives and the student is NOT reading that chat, and
//  stay silent when they ARE in it. The second half needs a fact the notification layer cannot
//  derive: which chat is on screen. The chat view is the only thing that knows, so it records it
//  here on appear and clears it on disappear; `ChatNotificationCenter` reads it before deciding
//  whether a message earns a notification.
//
//  One id, not a set: a student can only be in one chat at a time, so a set would only raise the
//  question of what to do with two. `nil` means "not in any chat", which is the common case and
//  the one that notifies.
//
//  `@Observable` so a test (or a view) can read it directly, matching `NotificationRoute`.
//

import Foundation

/// Which group chat is currently open, if any.
@MainActor
@Observable
final class ChatPresence {

    /// The group id whose chat is on screen, or `nil` when no chat is open.
    private(set) var activeChatGroupID: String?

    init(activeChatGroupID: String? = nil) {
        self.activeChatGroupID = activeChatGroupID
    }

    /// Records that the chat of `groupId` appeared.
    ///
    /// Only sets it if nothing else is already claiming the screen: a pushed chat's `onAppear`
    /// can fire before the previous one's `onDisappear` in a navigation transition, and the
    /// newer chat is the one on screen.
    func enter(_ groupId: String) {
        activeChatGroupID = groupId
    }

    /// Records that `groupId`'s chat went away. A no-op for a chat that is not the current one:
    /// an older screen's late `onDisappear` must not clear the chat that replaced it.
    func leave(_ groupId: String) {
        guard activeChatGroupID == groupId else { return }
        activeChatGroupID = nil
    }

    /// Whether a message in `groupId` should stay silent because the student is reading it.
    func isViewing(_ groupId: String) -> Bool {
        activeChatGroupID == groupId
    }
}
