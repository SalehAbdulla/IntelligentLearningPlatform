//
//  SharedFolder.swift
//  StudyForge
//
//  A shared study folder: the members who can see it, the artefacts inside it, and each member's
//  permission.
//
//  WHY THE MEMBERS AND ITEMS LIVE ON THE FOLDER
//  -------------------------------------------
//  Firestore splits them (`folders/{id}/members`, `folders/{id}/items`) so a folder document stays
//  small and each item can be granted individually. The local, on-device store has no such limit and
//  every screen needs the whole folder at once, so a `SharedFolder` owns its members and items here,
//  and the store seam hides a future split.
//
//  PERMISSIONS ARE A VOCABULARY, NOT A FEATURE
//  -------------------------------------------
//  `FolderPermission` is the same three words the security rules and F12's admin screens use
//  (`view` / `comment` / `edit`). What each one ALLOWS is expressed here as capability properties, so
//  the UI and the tests agree about it — while the actual ENFORCEMENT stays where it belongs, in
//  `backend/firestore.rules`, because a client can always lie about its own permission.
//

import Foundation

/// What a member is allowed to do in a folder. The stored vocabulary from docs/05 §2.4.
enum FolderPermission: String, Sendable, CaseIterable, Codable, Identifiable {
    case view
    case comment
    case edit

    var id: String { rawValue }

    /// Whether this permission allows adding items to the folder.
    ///
    /// Only `edit` can. `comment` may discuss what is already shared; `view` may only read — which is
    /// why the "Add item" control is hidden rather than merely disabled for those members.
    var canAddItems: Bool { self == .edit }
}

/// A person the folder is shared with.
///
/// IDENTITY IS THE UID, AND THE NAME IS ONLY A LABEL
/// ------------------------------------------------
/// `backend/firestore.rules` keys a member document by uid (`folders/{id}/members/{uid}`) and
/// authorises a reader through `exists(…/members/$(uid()))`, so the uid IS the identity. A display
/// name is not: two students called "Omar" are two people, and matching by name would let one of
/// them act as the other — the bug `FolderRole` was written to end.
///
/// `uid` is therefore OPTIONAL, and stays optional. A member added before this field existed has
/// no uid anywhere in the app, and no uid may be invented for them: a fabricated identifier would
/// key a document the rules would not honour and would claim an identity the app cannot verify.
/// A uid-less member is a LEGACY member, matched by name as it always was, and `role(forMemberUid:name:)`
/// is where that fallback lives — in one place, not scattered through the screens.
struct FolderMember: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var name: String
    var permission: FolderPermission

    /// The folder's owner. Exactly one member carries this, and the owner's permission is not
    /// editable — there is no "edit the owner's access" that makes sense.
    var isOwner: Bool

    /// The member's Firebase Auth uid, when the app knows it. `nil` for a legacy name-only member.
    ///
    /// Not written by the model itself and never derived from `name` or from `id`: it is supplied
    /// by whoever genuinely knows the person's uid, which today is the signed-in session (the
    /// owner, and anyone invited through the picker).
    var uid: String?

    init(
        id: String = UUID().uuidString,
        name: String,
        permission: FolderPermission = .view,
        isOwner: Bool = false,
        uid: String? = nil
    ) {
        self.id = id
        self.name = name
        self.permission = permission
        self.isOwner = isOwner
        self.uid = uid
    }

    /// Whether this member IS the given Firebase uid.
    ///
    /// Strictly a uid comparison, and `false` whenever either side is unknown — a member with no
    /// recorded uid never matches a uid, so a legacy member can never be mistaken for the
    /// signed-in student.
    func matches(uid: String?) -> Bool {
        guard let uid, let ownUid = self.uid else { return false }
        return ownUid == uid
    }
}

/// What kind of artefact a folder item points at.
enum FolderItemKind: String, Sendable, CaseIterable, Codable {
    case material
    case deck
    case summary
    case quiz

    var symbolName: String {
        switch self {
        case .material: "doc.richtext"
        case .deck: "rectangle.stack"
        case .summary: "text.alignleft"
        case .quiz: "checklist"
        }
    }
}

/// A reference to an artefact shared into a folder.
///
/// A REFERENCE, not a copy: the artefact keeps living in the owner's own stores, and the folder only
/// records that it is shared and under what name it appears. Copying would fork the student's deck
/// the moment they shared it.
struct FolderItem: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var kind: FolderItemKind

    /// The id of the underlying artefact (a material, deck, summary or quiz).
    var referenceId: String

    /// A copied label, so the folder can list an item without loading the artefact.
    var title: String

    let addedAt: Date

    init(
        id: String = UUID().uuidString,
        kind: FolderItemKind,
        referenceId: String,
        title: String,
        addedAt: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.referenceId = referenceId
        self.title = title
        self.addedAt = addedAt
    }
}

/// A folder shared with a study group.
struct SharedFolder: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var name: String
    var members: [FolderMember]
    var items: [FolderItem]

    /// The folder's accent colour. A stored vocabulary, not a hex value — see `FolderColor`.
    var color: FolderColor

    /// The folder's icon. A closed set of SF Symbols — see `FolderIcon`.
    var icon: FolderIcon

    /// The course this folder is filed under, when it is linked to one. `nil` for an unlinked
    /// folder, which is a complete state rather than a missing one.
    ///
    /// The IDENTIFIER, never the course's display name: a title is copy and can be re-worded,
    /// whereas the id is what `Material.courseId` and `courses/{courseId}` agree on. A link whose
    /// course can no longer be resolved is shown as unavailable rather than silently renamed.
    var linkedCourseId: String?

    /// Who the folder is for — its owner alone, or the members it is shared with.
    /// See `FolderVisibility` for what the backend can and cannot enforce.
    var visibility: FolderVisibility

    /// What this record IS: an ordinary folder, or a course.
    ///
    /// Defaulted to `.folder` everywhere — the memberwise initialiser, the decoder and the Firestore
    /// mapper — because every record that exists today is an ordinary folder and every one written by
    /// an earlier build has no `kind` key at all. See `FolderKind`.
    var kind: FolderKind

    /// What has happened in this folder, oldest first as recorded.
    ///
    /// EMPTY for a folder created before the log existed, and deliberately not back-filled — see
    /// the note at the top of `FolderActivity.swift`. Read newest-first through
    /// `FolderActivityEvent.newestFirst(_:)`.
    var activity: [FolderActivityEvent]

    let createdAt: Date
    var updatedAt: Date

    /// Declared explicitly so the manual init(from:) and the added() helper can reference it.
    private enum CodingKeys: String, CodingKey {
        case id, name, members, items, color, icon, linkedCourseId, visibility, kind, activity, createdAt, updatedAt
    }

    init(
        id: String = UUID().uuidString,
        name: String,
        members: [FolderMember] = [],
        items: [FolderItem] = [],
        color: FolderColor = .default,
        icon: FolderIcon = .default,
        linkedCourseId: String? = nil,
        visibility: FolderVisibility = .default,
        activity: [FolderActivityEvent] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now,
        kind: FolderKind = .folder
    ) {
        self.id = id
        self.name = name
        self.members = members
        self.items = items
        self.color = color
        self.icon = icon
        self.linkedCourseId = linkedCourseId
        self.visibility = visibility
        self.kind = kind
        self.activity = activity
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Decodes a folder, defaulting every field this branch ADDED so an older record still loads.
    ///
    /// WHY A HAND-WRITTEN DECODER
    /// -------------------------
    /// `FileFolderStore` reads the student's folders from one JSON file that may have been written
    /// by an earlier build, so a stored folder has none of `color`, `icon`, `linkedCourseId`,
    /// `visibility` or `activity`. With a synthesized decoder a missing non-optional key is a hard
    /// failure, and a whole file of folders would fail to load because one of them predates this
    /// feature. Decoding each added field with `decodeIfPresent` and a safe default is what makes
    /// the change backward compatible instead of a data-loss bug.
    ///
    /// Only `init(from:)` is hand-written: `encode(to:)` stays synthesized, so a folder always
    /// writes every field (including the new ones) and nothing is silently dropped on save.
    ///
    /// `createdAt` and `updatedAt` remain required — a folder without them was never one of ours,
    /// and inventing a date would hide a corrupt record rather than surface it.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // An UNKNOWN value for an added field degrades to its default rather than failing the whole
        // record: a colour or icon name this build does not recognise is not a reason to lose the
        // folder, and the file holds many folders that must all still load.
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        members = try container.decodeIfPresent([FolderMember].self, forKey: .members) ?? []
        items = try container.decodeIfPresent([FolderItem].self, forKey: .items) ?? []
        color = Self.added(container, .color, as: FolderColor.self) ?? .default
        icon = Self.added(container, .icon, as: FolderIcon.self) ?? .default
        linkedCourseId = (try? container.decodeIfPresent(String.self, forKey: .linkedCourseId)) ?? nil
        visibility = Self.added(container, .visibility, as: FolderVisibility.self) ?? .default
        kind = Self.added(container, .kind, as: FolderKind.self) ?? .default
        activity = ((try? container.decodeIfPresent([FolderActivityEvent].self, forKey: .activity)) ?? nil) ?? []
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    /// Reads an added, enumerable field, treating a missing key, a wrong type and an unknown value
    /// all as "not set" so the default applies.
    private static func added<T: RawRepresentable>(
        _ container: KeyedDecodingContainer<CodingKeys>,
        _ key: CodingKeys,
        as type: T.Type
    ) -> T? where T.RawValue == String {
        guard let raw = (try? container.decodeIfPresent(String.self, forKey: key)) ?? nil else {
            return nil
        }
        return T(rawValue: raw)
    }


    /// The owner, when one is recorded.
    var owner: FolderMember? { members.first { $0.isOwner } }

    /// Whether the folder already contains a reference to the given artefact.
    ///
    /// Guards against the duplicate the design calls out ("inviting an existing member" has a sibling
    /// here): adding the same material twice would show it twice and share it once.
    func contains(referenceId: String, kind: FolderItemKind) -> Bool {
        items.contains { $0.referenceId == referenceId && $0.kind == kind }
    }

    /// Whether a member with this name is already present.
    ///
    /// Kept for LEGACY members (those with no uid) and for the name-based fixtures the existing
    /// tests use. Where a uid is known, prefer `contains(memberWithUid:)` — a name is not an
    /// identity and two students can share one.
    func contains(memberNamed name: String) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return members.contains { $0.name.lowercased() == needle }
    }

    /// Whether a member with this Firebase uid is already present.
    ///
    /// Strictly a uid comparison, and the duplicate guard a real invitation goes through: two
    /// classmates who happen to share a display name are two members, and only the second
    /// invitation OF THE SAME PERSON is refused.
    func contains(memberWithUid uid: String) -> Bool {
        members.contains { $0.matches(uid: uid) }
    }

    /// The owner, when one is recorded, identified by uid rather than by name.
    ///
    /// Used by the owner-invitation and self-invitation guards. Falls back to the `isOwner` flag
    /// when no member carries a uid, so a legacy folder's owner is still recognised.
    func owner(uid: String?) -> FolderMember? {
        if let uid, let match = members.first(where: { $0.matches(uid: uid) }) { return match }
        return owner
    }

    /// The role the signed-in student holds, resolved by UID first and by name only for legacy
    /// members.
    ///
    /// THE RULE, IN ONE PLACE
    /// ---------------------
    ///   1. A member whose uid IS the student's uid — that member's role, whatever its name says.
    ///   2. Otherwise, a member with NO recorded uid whose name matches — the legacy fallback,
    ///      which is all a folder created before uids existed can offer.
    ///   3. A member that HAS a uid, but a different one, never matches by name. That is the whole
    ///      point: a different person who happens to be called "Omar" must not inherit Omar's
    ///      access, and matching names across uids is exactly how that happened before.
    ///   4. No match at all → `.none`, so a non-member is not an editor.
    func role(forMemberUid uid: String?, name: String) -> FolderRole {
        if let uid {
            if let byUid = members.first(where: { $0.matches(uid: uid) }) {
                return FolderRole(member: byUid)
            }
            let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !needle.isEmpty,
               let legacy = members.first(where: { $0.uid == nil && $0.name.lowercased() == needle }) {
                return FolderRole(member: legacy)
            }
            return .none
        }

        return role(forMemberNamed: name)
    }

    // MARK: Activity

    /// Appends an activity event, at the end, as it happened.
    ///
    /// The actor name is required because a log entry nobody did is not an entry; the uid and the
    /// detail are optional and are recorded only when they are genuinely known, so the log never
    /// holds a fabricated identifier or a guessed subject.
    mutating func record(
        _ kind: FolderActivityKind,
        actorName: String,
        actorUid: String? = nil,
        detail: String? = nil,
        at timestamp: Date = .now
    ) {
        activity.append(
            FolderActivityEvent(
                kind: kind,
                actorName: actorName,
                actorUid: actorUid,
                detail: detail,
                timestamp: timestamp
            )
        )
    }

    /// The activity log newest first, for the Activity tab.
    var activityNewestFirst: [FolderActivityEvent] {
        FolderActivityEvent.newestFirst(activity)
    }

    /// Whether anything has been recorded. A legacy folder answers `false` rather than being
    /// handed a synthesised creation event.
    var hasActivity: Bool { !activity.isEmpty }
}