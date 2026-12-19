//
//  AuditEntry.swift
//  StudyForge
//
//  F12 — the admin action trail (docs/03 §K, K08; docs/05 §2.1 `auditLog`).
//
//  WHY THE TRAIL IS APPEND-ONLY
//  ----------------------------
//  docs/05 §2.1 gives `auditLog` no client write access at all and describes it as append-only, and
//  §9 lists auditability as a security property. The reason is simple: a record of what administrators
//  did is worth nothing if an administrator can edit it. Locally that means the store only ever ADDS —
//  there is no update or delete — so the seam already has the shape the server will enforce.
//
//  WHY `detail` IS STORED TEXT
//  ---------------------------
//  An audit line has to say what changed ("Daily limit 20 → 50"), and that is a sentence with numbers
//  in it. Storing it is the honest choice for a record whose whole job is to be a faithful account of
//  a moment; localising it later would rewrite history rather than describe it.
//

import Foundation

/// What an admin did. A small vocabulary, because each case is a thing the app can actually do.
enum AuditAction: String, Sendable, CaseIterable, Codable, Identifiable {
    /// The routing policy or the quota changed (K07).
    case aiConfigChanged

    /// An account's role changed (K03).
    case roleChanged

    /// An account was suspended or reactivated (K03).
    case accountSuspended

    /// A report was decided in the content's favour, so the content stays (K04).
    case moderationApproved

    /// A report was upheld and the content was removed (K04).
    case moderationRemoved

    /// A report was escalated for a second review (K04).
    case moderationEscalated

    /// The subject and tag vocabulary changed (K06).
    case taxonomyChanged

    /// An announcement was sent or scheduled (K09).
    case broadcastSent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .aiConfigChanged: L10n.adminAuditConfigChanged.string
        case .roleChanged: L10n.adminAuditRoleChanged.string
        case .accountSuspended: L10n.adminAuditAccountChanged.string
        case .moderationApproved: L10n.adminAuditModerationApproved.string
        case .moderationRemoved: L10n.adminAuditModerationRemoved.string
        case .moderationEscalated: L10n.adminAuditModerationEscalated.string
        case .taxonomyChanged: L10n.adminAuditTaxonomyChanged.string
        case .broadcastSent: L10n.adminAuditBroadcastSent.string
        }
    }

    var symbolName: String {
        switch self {
        case .aiConfigChanged: "bolt.badge.clock"
        case .roleChanged: "person.badge.key"
        case .accountSuspended: "person.crop.circle.badge.xmark"
        case .moderationApproved: "checkmark.seal"
        case .moderationRemoved: "trash"
        case .moderationEscalated: "arrow.up.circle"
        case .taxonomyChanged: "tag"
        case .broadcastSent: "megaphone"
        }
    }
}

/// One line of the trail.
struct AuditEntry: Identifiable, Equatable, Sendable, Codable {

    let id: String
    var action: AuditAction

    /// Who did it. An admin's own name, so the trail is attributable.
    var actorName: String

    /// What exactly changed, as a sentence for a human auditor.
    var detail: String

    let createdAt: Date

    /// Field names this entry records as REDACTED, for privacy compliance (K08).
    ///
    /// The model only CARRIES the fact that a field was redacted. It never decides what to redact and
    /// never edits `actorName` or `detail`, so this stays a record of what happened rather than a
    /// transformation of it. An empty list — and a JSON document written before this field existed —
    /// means "nothing was redacted", which is why an ordinary entry renders exactly as it always has.
    var redactedFields: [String]

    init(
        id: String = UUID().uuidString,
        action: AuditAction,
        actorName: String,
        detail: String,
        createdAt: Date = .now,
        redactedFields: [String] = []
    ) {
        self.id = id
        self.action = action
        self.actorName = actorName
        self.detail = detail
        self.createdAt = createdAt
        self.redactedFields = redactedFields
    }

    /// Decoded by hand, for one reason: a trail that is already on disk must still load.
    ///
    /// Swift's synthesised decoder treats a non-optional `Array` as a REQUIRED key, so every
    /// `audit-log.json` written before `redactedFields` existed would throw `keyNotFound`.
    /// `FileAIConfigurationStore.loadAudit()` maps ANY throw to `AdminError.storageFailed`, so the
    /// whole trail would become unreadable rather than cost one optional field. `decodeIfPresent ?? []`
    /// makes a missing key mean "nothing redacted", which is exactly what every pre-existing entry
    /// means. Mirrors `StudyPlan.init(from:)`, which made the same choice for the same reason.
    ///
    /// `encode(to:)` stays synthesised from `CodingKeys`, so the key is always written from now on.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.action = try container.decode(AuditAction.self, forKey: .action)
        self.actorName = try container.decode(String.self, forKey: .actorName)
        self.detail = try container.decode(String.self, forKey: .detail)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.redactedFields = try container.decodeIfPresent([String].self, forKey: .redactedFields) ?? []
    }

    /// Declared rather than left to the compiler so the wire format is readable in one place
    /// here; a missing property would fail the build rather than fail silently at runtime.
    private enum CodingKeys: String, CodingKey {
        case id, action, actorName, detail, createdAt, redactedFields
    }
}

#if DEBUG
extension AuditEntry {

    /// A short, obviously-fake trail, for previews.
    ///
    /// DEBUG only, and never seeded on device: a real trail is written by real admin actions, and a
    /// shipping build showing invented audit lines would undermine the whole point of a trail.
    static let samples: [AuditEntry] = [
        AuditEntry(
            id: "a_3",
            action: .roleChanged,
            actorName: "Shahad Ashoor",
            detail: "Omar Hassan: Student -> Tutor",
            createdAt: .now.addingTimeInterval(-600)
        ),
        AuditEntry(
            id: "a_2",
            action: .aiConfigChanged,
            actorName: "Shahad Ashoor",
            detail: "Daily limit 20 -> 50",
            createdAt: .now.addingTimeInterval(-3_600 * 4)
        ),
        AuditEntry(
            id: "a_1",
            action: .accountSuspended,
            actorName: "Saleh Abdulla",
            detail: "Sara Ali: Suspended",
            createdAt: .now.addingTimeInterval(-86_400)
        ),
    ]
}
#endif