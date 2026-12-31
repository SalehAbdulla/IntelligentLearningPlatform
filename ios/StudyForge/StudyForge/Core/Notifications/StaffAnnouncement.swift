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
    /// One named account. Carries the email too because a session's `id` is its Firebase auth
    /// uid, which a seeded roster row may not know — but the address matches on both sides
    /// (`matches` accepts a uid OR the email), so "a specific user" reaches the account the
    /// sender picked in the picker even when the ids differ.
    case user(uid: String, name: String, email: String)
    /// Everyone in one study group.
    case group(id: String, name: String)
    /// Everyone with one role.
    case role(AppRole)
    /// Every account on the platform.
    case everyone

    /// A stable, comparable key for the picker and the tests.
    var key: String {
        switch self {
        case .user(let uid, _, let email): email.isEmpty ? "user:\(uid)" : "user:\(email)"
        case .group(let id, _): "group:\(id)"
        case .role(let role): "role:\(role.rawValue)"
        case .everyone: "everyone"
        }
    }

    /// The one line shown on the picker row.
    var title: String {
        switch self {
        case .user(_, let name, _): name
        case .group(_, let name): name
        case .role(let role): role.pluralDisplayName
        case .everyone: L10n.staffAudienceEveryone.string
        }
    }

    /// The email of a `.user` audience, for the picker's second line (so a sender can tell two
    /// people with the same name apart and confirm the address they meant). `nil` for the rest.
    var emailDetail: String? {
        if case .user(_, _, let email) = self, !email.isEmpty { return email }
        return nil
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
        case .user(let uid, _, let email):
            // The uid OR the email — a live session's id is its Firebase auth uid, which the
            // directory row a sender picked may not carry, but the address is on both sides.
            recipient.id == uid
                || (!email.isEmpty && recipient.email.caseInsensitiveCompare(email) == .orderedSame)
        case .group(let id, _): recipientGroupIds.contains(id)
        case .role(let role): recipient.role == role
        case .everyone: true
        }
    }
}

// MARK: - Codable (tolerant of the pre-email `.user` shape)

extension StaffAudience {

    private enum Keys: String, CodingKey { case user, group, role, everyone }
    private enum UserKeys: String, CodingKey { case uid, name, email }

    /// Decodes the synthesised enum shape, but an OLD `.user` written before the audience carried
    /// an email (`{"uid":…,"name":…}` with no `email`) reads as `email: ""` instead of failing
    /// the whole file — otherwise one pre-email entry on a device makes the feed undecodable and
    /// every send fails silently.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        if let user = try? container.nestedContainer(keyedBy: UserKeys.self, forKey: .user) {
            self = .user(
                uid: (try? user.decode(String.self, forKey: .uid)) ?? "",
                name: (try? user.decode(String.self, forKey: .name)) ?? "",
                email: (try? user.decode(String.self, forKey: .email)) ?? ""
            )
        } else if let group = try? container.nestedContainer(keyedBy: UserKeys.self, forKey: .group) {
            self = .group(
                id: (try? group.decode(String.self, forKey: .uid)) ?? "",
                name: (try? group.decode(String.self, forKey: .name)) ?? ""
            )
        } else if let role = try? container.decode(AppRole.self, forKey: .role) {
            self = .role(role)
        } else if container.contains(.everyone) {
            self = .everyone
        } else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Unknown StaffAudience"))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: Keys.self)
        switch self {
        case .user(let uid, let name, let email):
            var user = container.nestedContainer(keyedBy: UserKeys.self, forKey: .user)
            try user.encode(uid, forKey: .uid)
            try user.encode(name, forKey: .name)
            try user.encode(email, forKey: .email)
        case .group(let id, let name):
            var group = container.nestedContainer(keyedBy: UserKeys.self, forKey: .group)
            try group.encode(id, forKey: .uid)
            try group.encode(name, forKey: .name)
        case .role(let role):
            try container.encode(role, forKey: .role)
        case .everyone:
            try container.encodeNil(forKey: .everyone)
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
            // The body keeps the message and says who sent it — a staff announcement is from a
            // person, and a row that only shows the words leaves the recipient guessing.
            body: senderName.isEmpty ? message : "\(message) · from \(senderName)",
            target: target,
            isRead: false,
            createdAt: createdAt
        )
    }
}
