//
//  StudyGroup.swift
//  StudyForge
//
//  F09 — a group revision space: the classmates in it, the chat they share, the resources pinned to
//  its board, and its live quiz (docs/03 §I, I08–I14; docs/05 §2.4 `groups`).
//
//  WHY THE MEMBERS, MESSAGES AND RESOURCES LIVE ON THE GROUP
//  ---------------------------------------------------------
//  Firestore keeps them in subcollections (`groups/{id}/members`, `groups/{id}/messages`) so a group
//  document stays small. The local, on-device store has no such limit and every screen needs the
//  group at once, so a `StudyGroup` owns them here and the store seam hides a future split — the
//  same reasoning as `SharedFolder` and `BookmarkCollection`.
//
//  WHY THE INVITE CODE IS STORED IN THE CLEAR HERE
//  -----------------------------------------------
//  docs/05 §2.4 hashes the code server-side and keeps the map in `folderInvites/{code}`, which is
//  Cloud-Function-only. This is the LOCAL half of a local-first app: there is no server to hash
//  against, and the code has to be matchable to join a group. When the backend lands, `inviteCode`
//  becomes the hash and the seam does not move.
//

import Foundation

/// A classmate in a group.
///
/// IDENTITY IS THE UID WHEN THERE IS ONE
/// ------------------------------------
/// `name` is a LABEL, not an identity: two classmates can be called "Omar", and a membership or host
/// check that matches on the name hands the second one the first one's rights. `uid` is the Firebase
/// Auth uid, and `StudyGroup` resolves "who am I here" by it first — see `StudyGroup.member(uid:named:)`.
///
/// It is OPTIONAL, and stays optional. A member recorded before this field existed has no uid anywhere
/// in the app, and none may be invented: a fabricated uid would claim an identity the app cannot
/// verify. Such a member is a LEGACY member, matched by name as it always was; `StudyGroup` keeps that
/// fallback in exactly one place and `hostNeedsMigration` is how a screen can say so out loud.
struct GroupMember: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var name: String
    var isOwner: Bool

    /// Whether the member was last recorded as present — the STORED value, not the screens' answer.
    ///
    /// This is still what creating a group and joining one write, and what the local store persists.
    /// What changed is who READS it: I10's dots and I08's per-row count now come from an injected
    /// `PresenceProvider`, whose default implementation reads this flag until a realtime feed replaces it.
    var isOnline: Bool

    /// The member's Firebase Auth uid, when the app knows it. `nil` for a legacy member.
    ///
    /// Never derived from `name` or from `id`: it is supplied by whoever genuinely knows the person's
    /// uid, which today is the signed-in session.
    var uid: String?

    init(
        id: String = UUID().uuidString,
        name: String,
        isOwner: Bool = false,
        isOnline: Bool = false,
        uid: String? = nil
    ) {
        self.id = id
        self.name = name
        self.isOwner = isOwner
        self.isOnline = isOnline
        self.uid = uid
    }

    /// Whether this member IS the given uid. Strictly a uid comparison, and `false` whenever either
    /// side is unknown, so a uid-less legacy member can never be mistaken for the signed-in student.
    func matches(uid: String?) -> Bool {
        guard let uid, let ownUid = self.uid else { return false }
        return ownUid == uid
    }
}

/// One line in the group chat.
struct GroupMessage: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var senderName: String
    var text: String
    let sentAt: Date

    /// A system line ("Sara joined the group") rather than something a person typed. Rendered
    /// centred and undecorated, so it does not read as a message awaiting a reply.
    var isSystem: Bool

    init(
        id: String = UUID().uuidString,
        senderName: String,
        text: String,
        sentAt: Date = .now,
        isSystem: Bool = false
    ) {
        self.id = id
        self.senderName = senderName
        self.text = text
        self.sentAt = sentAt
        self.isSystem = isSystem
    }
}

/// What kind of artefact a pinned group resource points at.
enum GroupResourceKind: String, Sendable, CaseIterable, Codable, Identifiable {
    case material
    case deck
    case summary
    case quiz

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .material: "doc.richtext"
        case .deck: "rectangle.stack"
        case .summary: "text.alignleft"
        case .quiz: "checklist"
        }
    }
}

/// How far one person has read the group chat.
///
/// Keyed by uid when the app knows it, with the display name kept only as the LABEL — and as the matching
/// key for a legacy member who has no uid. It is the same identity rule `GroupMember` follows, so one
/// person cannot accumulate two markers under two different names.
struct GroupReadMarker: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var memberUid: String?
    var memberName: String
    var lastReadAt: Date

    init(
        id: String = UUID().uuidString,
        memberUid: String? = nil,
        memberName: String,
        lastReadAt: Date = .now
    ) {
        self.id = id
        self.memberUid = memberUid
        self.memberName = memberName
        self.lastReadAt = lastReadAt
    }
}

/// A resource pinned to the group board (I10).
struct GroupResource: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var kind: GroupResourceKind

    /// The id of the underlying artefact — a reference, not a copy, exactly as a folder item or a
    /// bookmark is.
    var referenceId: String
    var title: String
    var pinnedBy: String
    let pinnedAt: Date

    init(
        id: String = UUID().uuidString,
        kind: GroupResourceKind,
        referenceId: String,
        title: String,
        pinnedBy: String,
        pinnedAt: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.referenceId = referenceId
        self.title = title
        self.pinnedBy = pinnedBy
        self.pinnedAt = pinnedAt
    }
}

/// A group revision space.
struct StudyGroup: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var name: String

    /// A stable seed for I08's cover gradient, so a group always looks the same rather than changing
    /// colour between launches. Derived from the name when the group is created.
    var coverSeed: Int

    /// The six-character code a classmate types to join (I09).
    var inviteCode: String

    var members: [GroupMember]
    var messages: [GroupMessage]
    var resources: [GroupResource]

    /// The next live session, when the group has one. Drives I08's countdown.
    var nextSessionAt: Date?

    /// The group's exam, when the cohort is revising towards one.
    ///
    /// A GROUP date, deliberately distinct from `nextSessionAt`: that one is when this group next
    /// meets, this one is what they are all working towards. Two optional fields rather than one
    /// overloaded date, because collapsing them would make "next session" and "exam" the same thing
    /// the moment a group schedules a session on exam day.
    ///
    /// OPTIONAL on purpose, and that is the whole backward-compatibility story: `StudyGroup` is
    /// `Codable` with a synthesized decoder, which uses `decodeIfPresent` for an optional property, so
    /// a group stored before these fields existed still decodes with both `nil`. A non-optional field
    /// would fail that decode and lose every existing group in `groups.json`.
    var examTitle: String?
    var examAt: Date?

    /// How far each member has read the chat.
    ///
    /// F09-owned unread state, deliberately NOT a field on a chat message or a chat screen: the messages
    /// are this group's own records and the read position is a per-person fact about those records, so
    /// the count can be derived honestly from both without any lane having to invent a number. One marker
    /// per person, resolved by uid first and by name only for a legacy member — the same rule
    /// `member(uid:named:)` uses, so a person cannot end up with two.
    var readMarkers: [GroupReadMarker]

    let createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        coverSeed: Int? = nil,
        inviteCode: String = StudyGroup.makeInviteCode(),
        members: [GroupMember] = [],
        messages: [GroupMessage] = [],
        resources: [GroupResource] = [],
        nextSessionAt: Date? = nil,
        examTitle: String? = nil,
        examAt: Date? = nil,
        readMarkers: [GroupReadMarker] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.coverSeed = coverSeed ?? Self.seed(for: name)
        self.inviteCode = inviteCode
        self.members = members
        self.messages = messages
        self.resources = resources
        self.nextSessionAt = nextSessionAt
        self.examTitle = examTitle
        self.examAt = examAt
        self.readMarkers = readMarkers
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Decodes a group, defaulting every field this lane ADDED so an older stored group still loads.
    ///
    /// WHY A HAND-WRITTEN DECODER
    /// -------------------------
    /// `FileGroupStore` reads the student's groups from one JSON file, and that file may have been
    /// written by an earlier build: such a group has no `readMarkers` array, and a synthesized decoder
    /// treats a missing non-optional key as a hard failure — which would lose EVERY group in the file,
    /// not just the new field. Each added field is therefore decoded with `decodeIfPresent` and a safe
    /// default, which is what makes adding a field backward compatible instead of a data-loss bug.
    ///
    /// Only `init(from:)` is hand-written: `encode(to:)` stays synthesized, so a group always writes its
    /// full shape and nothing is silently dropped on save.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        // Derived from the name when absent, which is exactly what the initialiser would have produced
        // for that name — so this repairs a record rather than inventing a value.
        coverSeed = try container.decodeIfPresent(Int.self, forKey: .coverSeed) ?? Self.seed(for: name)
        inviteCode = try container.decode(String.self, forKey: .inviteCode)
        members = try container.decodeIfPresent([GroupMember].self, forKey: .members) ?? []
        messages = try container.decodeIfPresent([GroupMessage].self, forKey: .messages) ?? []
        resources = try container.decodeIfPresent([GroupResource].self, forKey: .resources) ?? []
        nextSessionAt = try container.decodeIfPresent(Date.self, forKey: .nextSessionAt)
        examTitle = try container.decodeIfPresent(String.self, forKey: .examTitle)
        examAt = try container.decodeIfPresent(Date.self, forKey: .examAt)
        readMarkers = try container.decodeIfPresent([GroupReadMarker].self, forKey: .readMarkers) ?? []
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    var memberCount: Int { members.count }

    /// The most recent message, for I08's "last activity" line and unread dot.
    var lastMessage: GroupMessage? {
        messages.max { $0.sentAt < $1.sentAt }
    }

    /// Whether a member with this name is already present — the duplicate-invite guard, matching
    /// `SharedFolder.contains(memberNamed:)`.
    ///
    /// Kept for LEGACY members (those with no uid). Where a uid is known, prefer
    /// `contains(memberWithUid:named:)` — a name is not an identity and two classmates can share one.
    func contains(memberNamed name: String) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return members.contains { $0.name.lowercased() == needle }
    }

    /// Whether this person is already a member, resolved the same way `member(uid:named:)` resolves
    /// them: by uid when the app knows one, otherwise by name against uid-less legacy members.
    func contains(memberWithUid uid: String?, named name: String) -> Bool {
        member(uid: uid, named: name) != nil
    }

    /// The member this person IS: uid first, and a name match only against a member with NO uid.
    ///
    /// THE RULE, IN ONE PLACE
    /// ---------------------
    ///   1. A member whose uid IS this uid — that member, whatever their name says.
    ///   2. Otherwise, a member with no recorded uid whose name matches — the legacy fallback, which
    ///      is all a group created before uids existed can offer.
    ///   3. A member that HAS a uid, but a different one, never matches by name. That is the point: a
    ///      different person who happens to be called "Omar" must not inherit Omar's rights.
    ///   4. No match at all → `nil`, so a non-member is a non-member.
    func member(uid: String?, named name: String) -> GroupMember? {
        if let uid, let byUid = members.first(where: { $0.matches(uid: uid) }) {
            return byUid
        }
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return nil }
        return members.first { $0.uid == nil && $0.name.lowercased() == needle }
    }

    /// The recorded owner, when one is flagged.
    var owner: GroupMember? { members.first { $0.isOwner } }

    /// The owner's uid, when the owner carries one.
    var ownerUid: String? { owner?.uid }

    /// Whether this person may host — the group's owner, resolved by uid.
    ///
    /// FAILS SAFE: no matching member means not the host, and a group whose owner is a legacy member
    /// with no uid falls back to the name, which is exactly the weaker guarantee
    /// `hostNeedsMigration` reports.
    func isHost(uid: String?, named name: String) -> Bool {
        member(uid: uid, named: name)?.isOwner ?? false
    }

    /// A group whose OWNER has no uid, so host rights rest on a display name.
    ///
    /// An explicit state rather than a silent fallback: a screen can say "this group predates stable
    /// identity" instead of implying the check is as strong as a uid one.
    var hostNeedsMigration: Bool {
        guard let owner else { return false }
        return owner.uid == nil
    }

    // MARK: Exam countdown

    /// Where the group's exam stands, from its own date.
    ///
    /// FOUR STATES, not one number: "no exam set", "the exam is today", "it is N days away" and "it
    /// has passed" need four different sentences, and a countdown that renders a passed exam as
    /// "in -3 days" is the kind of thing a student notices at exactly the wrong moment. The
    /// difference is in WHOLE CALENDAR DAYS, so an exam at 09:00 tomorrow is "1 day away" at 23:00
    /// tonight rather than "0".
    enum ExamState: Equatable {
        /// No exam date is recorded.
        case none
        /// The exam is today.
        case today
        /// The exam is `days` whole calendar days ahead (always ≥ 1).
        case upcoming(days: Int)
        /// The exam was `days` whole calendar days ago (always ≥ 1).
        case passed(days: Int)

        /// Whether the group still has the exam ahead of it (today counts as ahead: it has not gone).
        var isAhead: Bool {
            switch self {
            case .today, .upcoming: true
            case .none, .passed: false
            }
        }
    }

    /// The exam's state, in whole calendar days from `now`.
    ///
    /// `now` and `calendar` are injected so a test can pin a date rather than depend on when the suite
    /// runs — the same reason `CohortSnapshot.from(_:now:)` takes one.
    func examState(from now: Date = .now, calendar: Calendar = .current) -> ExamState {
        guard let examAt else { return .none }
        let today = calendar.startOfDay(for: now)
        let examDay = calendar.startOfDay(for: examAt)
        guard let days = calendar.dateComponents([.day], from: today, to: examDay).day else {
            return .none
        }
        if days == 0 { return .today }
        return days > 0 ? .upcoming(days: days) : .passed(days: -days)
    }

    /// Whether an exam date is recorded at all.
    var hasExam: Bool { examAt != nil }

    // MARK: Unread chat

    /// This person's read marker, resolved by uid first and by name only against a uid-less marker.
    func readMarker(uid: String?, named name: String) -> GroupReadMarker? {
        if let uid, let byUid = readMarkers.first(where: { $0.memberUid == uid }) {
            return byUid
        }
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return nil }
        return readMarkers.first { $0.memberUid == nil && $0.memberName.lowercased() == needle }
    }

    /// How many chat messages this person has NOT seen.
    ///
    /// Derived from real data on both sides: the messages are this group's own records, and the read
    /// position is a stored timestamp. Someone with no marker has read nothing — which is exactly what a
    /// brand-new member has done — so they see every message as unread rather than a fabricated count.
    func unreadMessageCount(uid: String?, named name: String) -> Int {
        guard let marker = readMarker(uid: uid, named: name) else { return messages.count }
        return messages.filter { $0.sentAt > marker.lastReadAt }.count
    }

    /// Whether this person has anything unread in the chat.
    func hasUnreadChat(uid: String?, named name: String) -> Bool {
        unreadMessageCount(uid: uid, named: name) > 0
    }

    /// Records that this person has read the chat up to `moment`.
    ///
    /// Updates the ONE marker this person already has rather than appending a second, so a chat opened
    /// fifty times leaves one row behind — and two people with the same display name do not share a
    /// marker when both have uids.
    mutating func markChatRead(uid: String?, named name: String, at moment: Date = .now) {
        if let uid, let index = readMarkers.firstIndex(where: { $0.memberUid == uid }) {
            readMarkers[index].lastReadAt = moment
            return
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = readMarkers.firstIndex(where: {
            $0.memberUid == nil && $0.memberName.lowercased() == trimmed.lowercased()
        }) {
            readMarkers[index].lastReadAt = moment
            return
        }
        readMarkers.append(GroupReadMarker(memberUid: uid, memberName: trimmed, lastReadAt: moment))
    }

    /// Whether a resource is already pinned.
    func contains(resourceReferenceId referenceId: String, kind: GroupResourceKind) -> Bool {
        resources.contains { $0.referenceId == referenceId && $0.kind == kind }
    }

    // MARK: Cover seed

    /// A deterministic seed from the name, so the same group always draws the same cover.
    ///
    /// A stable hash rather than `hashValue`, which is randomised per launch and would reshuffle
    /// every group's colour on every cold start.
    static func seed(for name: String) -> Int {
        name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7fff_ffff }
    }

    /// A six-character invite code from an unambiguous alphabet.
    ///
    /// I, O, 0 and 1 are excluded on purpose: a code is read off a screen and typed by hand, and a
    /// code containing `0`/`O` is a support ticket waiting to happen.
    static func makeInviteCode() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in alphabet.randomElement() ?? "A" })
    }
}