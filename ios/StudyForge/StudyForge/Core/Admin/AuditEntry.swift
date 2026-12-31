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
//  An audit line has to say what changed ("Monthly limit 20 → 50"), and that is a sentence with numbers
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

    /// An administrator carried out a supported account-recovery action (K02).
    case accountRecoveryActioned

    /// An administrator refused or could not complete a recovery request (K02).
    ///
    /// A refusal is recorded rather than dropped: "we were asked and could not help" is exactly the
    /// fact an auditor needs, and it is the difference between a documented gap and a silent one.
    case accountRecoveryRefused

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
        // F12's own table for F12's own actions, deliberately: `L10n` and the shared `Localizable.strings`
        // are the project level's lane and have to move together, so a new case there is an edit outside
        // this feature. `AuditAction`'s other cases predate that boundary and keep their `L10n` keys.
        case .accountRecoveryActioned: AdminCopy.auditActionRecoveryActioned
        case .accountRecoveryRefused: AdminCopy.auditActionRecoveryRefused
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
        case .accountRecoveryActioned: "key.horizontal"
        case .accountRecoveryRefused: "hand.raised"
        }
    }
}

/// Where ONE moderation lifecycle record stands.
///
/// WHY THIS IS OPTIONAL ON `AuditEntry`, AND WHY IT DID NOT ALWAYS EXIST
/// --------------------------------------------------------------------
/// The trail is append-only and already on disk. Every entry written before this field existed carries
/// no outcome, and `nil` is the honest reading of it: the entry records an action that was taken, at a
/// time when the app did not separate an ATTEMPT from its OUTCOME. The decoder treats a missing key as
/// `nil` (see `AuditEntry.init(from:)`), so an older `audit-log.json` still loads, and a legacy entry
/// keeps rendering exactly as it always has — as a historical completed action.
///
/// WHY A SEPARATE FIELD RATHER THAN A NEW `AuditAction`
/// ---------------------------------------------------
/// The action names WHAT was decided ("a report was removed"); the outcome says whether that decision
/// actually landed. Splitting the two is what stops an attempt from ever being read as a completed
/// action, and it needs no new action case and no new shared `L10n` key.
///
/// This type is deliberately copy-free: `AuditLogViewModel` and `AIAdminViewModel` render the wording
/// from F12's own `AdminCopy` table, so nothing in `Core/` gains a dependency on a feature's strings.
enum AuditOutcome: String, Sendable, CaseIterable, Codable, Identifiable {

    /// The admin asked for the action. Whether it took effect is NOT yet known.
    case attempted

    /// The action was carried out and confirmed. The only outcome that claims an effect.
    case applied

    /// The action was refused, or its write failed. It did NOT take effect.
    case failed

    var id: String { rawValue }

    /// Whether this record claims the action happened.
    ///
    /// Only `applied` does. This is the predicate that keeps an unanswered attempt from reading as a
    /// completed decision anywhere in the app.
    var claimsApplied: Bool { self == .applied }

    /// Whether this record is an attempt whose outcome has not been recorded — the one state an admin
    /// has to be able to see, because it is the state that needs a retry.
    var isUnresolved: Bool { self == .attempted }

    /// The glyph a row shows beside the outcome. Not localised, like `AuditAction.symbolName`.
    var symbolName: String {
        switch self {
        case .attempted: "clock.arrow.circlepath"
        case .applied: "checkmark.circle"
        case .failed: "xmark.octagon"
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

    /// Where this entry stands, when it is part of a moderation lifecycle.
    ///
    /// `nil` for every entry that is not a lifecycle step — every action written before the field
    /// existed, and every non-moderation action — which reads as a completed historical action.
    var outcome: AuditOutcome?

    /// The id that links the records of ONE lifecycle step group: the `attempted` entry and the
    /// `applied`/`failed` entry that resolves it.
    ///
    /// A retry after a failure gets a NEW value, so two attempts on the same report stay
    /// distinguishable, and the eventual `applied` record can never be suppressed by an earlier
    /// attempt's identifier. `nil` for entries that are not a lifecycle step.
    var correlationID: String?

    /// The STABLE identifier of the thing this entry acted on, when the writer has one to give.
    ///
    /// WHY A FIELD AND NOT JUST THE `detail` SENTENCE
    /// ----------------------------------------------
    /// `detail` is written for a person ("Sara Ali: Student → Tutor") and embeds a display NAME, which
    /// is editable and not unique. An auditor asking "what happened to account `u_2`?" cannot filter on
    /// a sentence, and a renamed account breaks the match entirely. This field carries the identifier —
    /// a uid, a report id, a tag name — so the trail can be filtered and joined on something stable.
    ///
    /// WHAT IS DELIBERATELY NOT ALLOWED IN IT: nothing sensitive and nothing personal. A target is an
    /// opaque handle (`u_2`, `reports/r_1`), never an email, a name, a token or a payload — the same
    /// rule the rest of the trail follows, expressed as a field an auditor can rely on.
    ///
    /// `nil` when the writer has no stable identifier for the action — an AI-policy change, say, which
    /// targets a setting rather than a record. It is never fabricated to fill the column.
    var target: String?

    init(
        id: String = UUID().uuidString,
        action: AuditAction,
        actorName: String,
        detail: String,
        createdAt: Date = .now,
        redactedFields: [String] = [],
        outcome: AuditOutcome? = nil,
        correlationID: String? = nil,
        target: String? = nil
    ) {
        self.id = id
        self.action = action
        self.actorName = actorName
        self.detail = detail
        self.createdAt = createdAt
        self.redactedFields = redactedFields
        self.outcome = outcome
        self.correlationID = correlationID
        self.target = target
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
    /// `encode(to:)` stays synthesised from `CodingKeys`, so a non-optional field is always written.
    /// The two lifecycle keys are OPTIONAL, and the synthesised encoder OMITS a nil one — which is
    /// exactly what keeps the written shape of an ordinary entry identical to what it always was.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.action = try container.decode(AuditAction.self, forKey: .action)
        self.actorName = try container.decode(String.self, forKey: .actorName)
        self.detail = try container.decode(String.self, forKey: .detail)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.redactedFields = try container.decodeIfPresent([String].self, forKey: .redactedFields) ?? []
        // Same reasoning as `redactedFields`, for the same reason: the key is OPTIONAL, and an entry
        // written before the field existed has none — which must decode to `nil` rather than fail the
        // load of the whole trail.
        self.outcome = try container.decodeIfPresent(AuditOutcome.self, forKey: .outcome)
        self.correlationID = try container.decodeIfPresent(String.self, forKey: .correlationID)
        // And again for `target`: OPTIONAL, so every entry persisted before the field existed decodes to
        // `nil` instead of failing the load of the whole trail. No migration rewrites those records —
        // they simply have no target, which is the truth about them.
        self.target = try container.decodeIfPresent(String.self, forKey: .target)
    }

    /// Declared rather than left to the compiler so the wire format is readable in one place
    /// here; a missing property would fail the build rather than fail silently at runtime.
    private enum CodingKeys: String, CodingKey {
        case id, action, actorName, detail, createdAt, redactedFields, outcome, correlationID, target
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
            detail: "Monthly limit 20 -> 50",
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