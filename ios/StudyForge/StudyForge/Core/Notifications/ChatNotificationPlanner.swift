//
//  ChatNotificationPlanner.swift
//  StudyForge
//
//  F14 × F09 — which group-chat messages deserve a notification.
//
//  WHY THIS IS A PURE FUNCTION, LIKE THE OTHER TWO PLANNERS
//  --------------------------------------------------------
//  "Should this message notify?" is a question with a right answer, and it should not need a
//  store, a clock or a screen to ask. `NotificationReminderPlanner` and `NotificationEventPlanner`
//  already set the shape; this is the same idea for a chat message, so the rules are a table
//  rather than an if-chain buried in a view model.
//
//  THE FOUR RULES
//  --------------
//    1. NOT MY OWN MESSAGE — the student's own line never notifies them.
//    2. NOT THE CHAT I AM LOOKING AT — if the group chat is open on screen the message is
//       already being read; a banner on top of it would be noise (`ChatPresence`).
//    3. NOT A SYSTEM LINE — "Sara joined the group" is a notice the chat draws itself, not a
//       message awaiting a reply.
//    4. NOT ALREADY NOTIFIED — the id is derived from (group, message), and the caller passes
//       the ids it has already emitted, so a re-read of the same store is a no-op rather than a
//       second banner. That is what makes the poll idempotent.
//
//  And the student's own choice: `preferences.groupActivity` gates chat messages the same way it
//  gates a group session coming up — one switch for "group things", not two.
//

import Foundation

/// One chat message that has earned a notification, plus the ids the caller must remember.
struct ChatNotificationEvent: Equatable, Sendable {
    let notification: StudyNotification
    /// The id the caller records as already emitted (`notification.id`), kept as its own field so
    /// a future change to the row's id shape cannot silently re-notify.
    let messageKey: String
}

/// Turns new group-chat messages into inbox notifications, honouring the four rules.
enum ChatNotificationPlanner {

    /// The stable key for one message, so a re-read cannot notify twice.
    static func messageKey(groupId: String, messageId: String) -> String {
        "\(groupId)|\(messageId)"
    }

    /// The notifications the given groups imply right now.
    ///
    /// - Parameters:
    ///   - groups: every group the student can see.
    ///   - viewerName: the signed-in student's display name — their own messages never notify.
    ///   - activeChatGroupID: the chat on screen right now, or `nil` (not in any chat).
    ///   - alreadyNotified: the `messageKey`s already emitted; excluded so a re-read is a no-op.
    ///   - preferences: `groupActivity` gates chat messages.
    ///   - now: injected for tests.
    static func events(
        groups: [StudyGroup],
        viewerName: String,
        activeChatGroupID: String?,
        alreadyNotified: Set<String>,
        preferences: NotificationPreferences,
        now: Date = .now
    ) -> [ChatNotificationEvent] {
        guard preferences.groupActivity else { return [] }

        var result: [ChatNotificationEvent] = []
        for group in groups {
            // Rule 2: the chat is open on screen — read, not notified.
            if group.id == activeChatGroupID { continue }

            for message in group.messages {
                // Rule 1: my own message.
                if message.senderName == viewerName { continue }
                // Rule 3: a system line the chat already draws.
                if message.isSystem { continue }
                // Rule 4: already emitted.
                let key = messageKey(groupId: group.id, messageId: message.id)
                if alreadyNotified.contains(key) { continue }

                result.append(ChatNotificationEvent(
                    notification: StudyNotification(
                        id: "chat-\(group.id)-\(message.id)",
                        kind: .groupActivity,
                        title: group.name,
                        body: body(for: message),
                        target: .group,
                        createdAt: message.sentAt
                    ),
                    messageKey: key
                ))
            }
        }

        // Oldest first, so the caller's "already notified" set grows in the order the messages
        // were sent and a mid-loop failure cannot skip an earlier message.
        return result.sorted { $0.notification.createdAt < $1.notification.createdAt }
    }

    /// "Sara: are we still on for 8pm?" — sender plus a trimmed first line, so a long message is
    /// readable in a banner instead of truncated by the system at an arbitrary point.
    private static func body(for message: GroupMessage) -> String {
        let flat = message.text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let preview = flat.count > 80 ? String(flat.prefix(80)).trimmingCharacters(in: .whitespaces) + "…" : flat
        return "\(message.senderName): \(preview)"
    }
}
