//
//  StaffAnnouncement.swift
//  StudyForge
//
//  F14-g — a notification one member of staff sends to a chosen audience (a user, a group, a role
//  or everyone), from the Profile screen of a tutor or admin.
//
//  WHY THIS IS AN ANNOUNCEMENT AND NOT A `StudyNotification` WRITTEN TO SOMEBODY ELSE'S INBOX
//  ---------------------------------------------------------------------------------------
//  The rules let a client create a notification only for ITSELF (`request.resource.data.uid ==
//  uid()`): a tutor cannot write into a student's inbox document, and must never be able to (the
//  inbox is a personal space). So a staff announcement is stored ONCE, addressed by audience, and
//  each recipient's own app folds the ones that match them into their own inbox on load — the same
//  "derive on read" shape the planner and the event planner use. The fold id is `staff-<id>`, so
//  re-opening never duplicates the row, and marking it read marks the recipient's own copy.
//
//  WHY THE KIND IS `.system` AND NOT MUTEABLE
//  ------------------------------------------
//  A staff message is an announcement about the platform, not a study nudge — the `system` kind is
//  the one kind with no mute switch, and its icon (info.circle) is what it is.
//
//  WHY A TUTOR IS NOT AN ADMIN HERE
//  --------------------------------
//  A tutor's remit is their own groups. They can address their groups, the students in them and
//  other tutors — not admins and not "everyone". An admin can address any audience. The rule lives
//  in `StaffAudience.isAllowed(for:)` so the composer, the validation and the tests read one place.
//

import Foundation

/// Who a staff announcement is addressed to.
enum StaffAudience: Equatable, Sendable, Codable {
    /// One named account.
    case user(uid: String, name: String)
    /// Everyone in one study group.
    case group(id: String, name: String)
    /// Everyone with one role.
    case role(AppRole)
    /// Every account on the platform.
    case everyone

    /// A stable, comparable key for the picker and the tests.
    var key: String {
        switch self {
        case .user(let uid, _): "user:\(uid)"
        case .group(let id, _): "group:\(id)"
        case .role(let role): "role:\(role.rawValue)"
        case .everyone: "everyone"
        }
    }

    /// The one line shown on the picker row.
    var title: String {
        switch self {
        case .user(_, let name): name
        case .group(_, let name): name
        case .role(let role): role.pluralDisplayName
        case .everyone: L10n.staffAudienceEveryone.string
        }
    }

    /// Whether a tutor/admin is allowed to address this audience. A tutor's remit is their groups
    /// (and the people in them) — not admins and not the whole platform.
    func isAllowed(for senderRole: AppRole) -> Bool {
        switch senderRole {
        case .admin: true
        case .tutor:
            switch self {
            case .group, .role(.student), .role(.tutor), .user: true
            case .role(.admin), .everyone: false
            }
        case .student: false
        }
    }

    /// Whether this announcement is addressed to `recipient`.
    ///
    /// `recipientGroupIds` are the groups the recipient belongs to (on the recipient's device:
    /// `UserSession.groupIds`). A `user` audience matches on uid; a `group` audience matches when
    /// the recipient is a member; `role` compares the recipient's role; `everyone` is everyone.
    func matches(recipient: UserSession, recipientGroupIds: [String]) -> Bool {
        switch self {
        case .user(let uid, _): recipient.id == uid
        case .group(let id, _): recipientGroupIds.contains(id)
        case .role(let role): recipient.role == role
        case .everyone: true
        }
    }
}

/// One staff-authored announcement.
struct StaffAnnouncement: Identifiable, Equatable, Sendable, Codable {

    let id: String
    var audience: StaffAudience
    var title: String
    var message: String

    /// Where a tap should land on the recipient's device. `nil` = a notice with no destination.
    var target: NotificationTarget?

    /// The sender's display name, so the row can say who it is from.
    var senderName: String

    let createdAt: Date

    init(
        id: String = UUID().uuidString,
        audience: StaffAudience,
        title: String,
        message: String,
        target: NotificationTarget? = nil,
        senderName: String,
        createdAt: Date = .now
    ) {
        self.id = id
        self.audience = audience
        self.title = title
        self.message = message
        self.target = target
        self.senderName = senderName
        self.createdAt = createdAt
    }

    /// The recipient's copy of this announcement, as a notification row. The id is prefixed so it
    /// is derived from the announcement — folding twice replaces rather than duplicates, and an
    /// announcement never collides with a planner/event notification.
    var notification: StudyNotification {
        StudyNotification(
            id: "staff-\(id)",
            kind: .system,
            title: title,
            body: message,
            target: target,
            isRead: false,
            createdAt: createdAt
        )
    }
}
