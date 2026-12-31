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

/// A shared revision task on the group's planner.
///
/// A GROUP task, not a personal one: it lives on `StudyGroup` beside the members and the board, and it is
/// persisted by the same `GroupStore` write the chat and the pins use — so it is shared state by
/// construction rather than a local list wearing a shared label.
struct GroupTask: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var title: String

    /// The longer description, when the group wrote one. Empty is a real state.
    var detail: String

    /// When it is due, when a deadline was set. Optional: "someday" is a real answer.
    var dueAt: Date?

    /// Who is expected to do it. `nil` means "anybody in the group" — which is the honest reading of a
    /// task nobody was assigned.
    var assigneeUid: String?
    var assigneeName: String?

    var isCompleted: Bool

    /// When it was completed, or `nil` while it is open.
    ///
    /// This is what the revision streak counts, so it is stamped by `toggleComplete` and never inferred:
    /// a task that was never completed has no completion day.
    var completedAt: Date?

    var createdByUid: String?
    var createdByName: String

    let createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        title: String,
        detail: String = "",
        dueAt: Date? = nil,
        assigneeUid: String? = nil,
        assigneeName: String? = nil,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        createdByUid: String? = nil,
        createdByName: String,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.dueAt = dueAt
        self.assigneeUid = assigneeUid
        self.assigneeName = assigneeName
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.createdByUid = createdByUid
        self.createdByName = createdByName
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Whether it is past its due date and still open. `now` is injected so a test can pin the day.
    func isOverdue(at now: Date = .now) -> Bool {
        guard !isCompleted, let dueAt else { return false }
        return dueAt < now
    }

    /// Whether anybody was given the task.
    var isAssigned: Bool { assigneeUid != nil || (assigneeName?.isEmpty == false) }

    /// Marks it done, stamping the day the streak will count, or reopens it and clears that stamp.
    ///
    /// Reopening CLEARS `completedAt` rather than keeping the old date: a task that is open again has not
    /// been completed, and leaving a day behind would keep a streak alive on work that was taken back.
    mutating func setCompleted(_ completed: Bool, at moment: Date = .now) {
        isCompleted = completed
        completedAt = completed ? moment : nil
        updatedAt = moment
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
///
/// Two KINDS, because a group is created two different ways and offers different things.
///
/// A **public subject** group is created with a tutor's course: one shared space per subject, where
/// the competitions live. A **private revision** group is one a student makes by hand for their own
/// circle; it keeps its chat and its board, and offers no competitions, because nothing was published
/// to it.
enum GroupKind: String, Sendable, CaseIterable, Codable {

    /// The shared space for one subject. Competitions run here.
    case publicSubject

    /// A student's own revision space, created by hand.
    case privateRevision
}

struct StudyGroup: Identifiable, Equatable, Sendable, Codable {
    let id: String
    var name: String

    /// A stable seed for I08's cover gradient, so a group always looks the same rather than changing
    /// colour between launches. Derived from the name when the group is created.
    var coverSeed: Int

    /// The six-character code a classmate types to join (I09).
    var inviteCode: String

    /// Optional public subject key. A group is one shared revision space for a subject.
    var subject: String?

    /// What the group is for: a public subject space or a student's private revision space.
    ///
    /// The INIT default is `publicSubject`, because that is what a tutor's course creates. It is not
    /// what an old group decodes as: a group stored before this field existed reads as
    /// `privateRevision` — see `init(from:)`.
    var kind: GroupKind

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

    /// The group's shared planner.
    ///
    /// Persisted with the group, like the board and the chat, so a task created on one screen is the same
    /// task every screen reads. See `GroupTask` for why a completion date is the only revision evidence
    /// the streak will accept.
    var tasks: [GroupTask]

    /// The board's icon, chosen by the owner. `nil` means "the group's own default mark", which is what
    /// a group created before this field existed renders as.
    ///
    /// OPTIONAL for the same backward-compatibility reason `examTitle` is: a synthesized decoder treats a
    /// missing non-optional key as a hard failure, which would lose every existing group in
    /// `groups.json`.
    var iconName: String?

    /// The group's tint, chosen by the owner and stored as one of the design-system palette's NAMES
    /// (`blue`, `teal`, …) rather than a colour value: the palette belongs to the design system, and a
    /// stored hex would drift the moment a token changed. `nil` means "derive it from the name", which
    /// is exactly what the list has always done.
    var colorName: String?

    let createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        coverSeed: Int? = nil,
        inviteCode: String = StudyGroup.makeInviteCode(),
        subject: String? = nil,
        kind: GroupKind = .publicSubject,
        members: [GroupMember] = [],
        messages: [GroupMessage] = [],
        resources: [GroupResource] = [],
        nextSessionAt: Date? = nil,
        examTitle: String? = nil,
        examAt: Date? = nil,
        readMarkers: [GroupReadMarker] = [],
        tasks: [GroupTask] = [],
        iconName: String? = nil,
        colorName: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.coverSeed = coverSeed ?? Self.seed(for: name)
        self.inviteCode = inviteCode
        self.subject = subject
        self.kind = kind
        self.members = members
        self.messages = messages
        self.resources = resources
        self.nextSessionAt = nextSessionAt
        self.examTitle = examTitle
        self.examAt = examAt
        self.readMarkers = readMarkers
        self.tasks = tasks
        self.iconName = iconName
        self.colorName = colorName
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Whether this group is the shared subject space, and so the only place competitions run.
    var isPublicSubject: Bool { kind == .publicSubject }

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

    // MARK: Shared planner

    /// Open tasks first — soonest due first, then oldest — followed by the completed ones, newest first.
    ///
    /// A meaningful order rather than insertion order: the planner exists to say what still needs doing, so
    /// finished work sinks to the bottom instead of pushing the live work off the screen.
    var orderedTasks: [GroupTask] {
        let open = tasks
            .filter { !$0.isCompleted }
            .sorted { ($0.dueAt ?? .distantFuture, $0.createdAt) < ($1.dueAt ?? .distantFuture, $1.createdAt) }
        let done = tasks
            .filter(\.isCompleted)
            .sorted { ($0.completedAt ?? $0.updatedAt) > ($1.completedAt ?? $1.updatedAt) }
        return open + done
    }

    var openTasks: [GroupTask] { tasks.filter { !$0.isCompleted } }
    var completedTasks: [GroupTask] { tasks.filter(\.isCompleted) }

    /// Whether this person may DELETE `task`: the person who wrote it, or the group's owner.
    ///
    /// Completion is deliberately NOT gated this way — a shared planner that only its author could tick off
    /// would be a personal list with extra steps. Adding and completing are open to any member; deleting
    /// somebody else's task is not.
    func canDelete(_ task: GroupTask, uid: String?, name: String) -> Bool {
        if isHost(uid: uid, named: name) { return true }
        if let uid, let creator = task.createdByUid { return creator == uid }
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return false }
        return task.createdByUid == nil && task.createdByName.lowercased() == needle
    }

    // MARK: Discussion streak

    /// The group's streak, counted in DAYS OF DISCUSSION.
    ///
    /// Reads the group's own message dates, so it needs no chat screen and no second store: the
    /// messages are already on the group the board loaded. The rule itself is the pure function below.
    func discussionStreakDays(from now: Date = .now, calendar: Calendar = .current) -> Int {
        Self.discussionStreak(sentAt: messages.map(\.sentAt), from: now, calendar: calendar)
    }

    /// The streak rule, as a PURE function: message dates in, a number of days out.
    ///
    /// THE RULE
    /// --------
    ///  · A day COUNTS when at least one message was sent on it, in the group member's own calendar.
    ///  · The streak is the run of consecutive counting days ending TODAY, or ending YESTERDAY when
    ///    nothing has been sent yet today — so an evening's streak does not vanish at midnight, and a
    ///    group that talked on Monday and Tuesday still reads 2 on Wednesday morning. It does not drop
    ///    until a full day has been missed.
    ///  · A day with no message breaks the run, so the next day the group talks starts a new run of 1.
    ///  · Several messages on one day count ONCE, which is what counting DAYS means.
    ///
    /// `now` and `calendar` are injected so a test can pin a day rather than depend on when the suite
    /// runs — the same reason `examState(from:calendar:)` takes them.
    static func discussionStreak(
        sentAt dates: [Date],
        from now: Date = .now,
        calendar: Calendar = .current
    ) -> Int {
        let days = Set(dates.map { calendar.startOfDay(for: $0) })
        guard !days.isEmpty else { return 0 }

        var cursor = calendar.startOfDay(for: now)
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor),
                  days.contains(yesterday) else { return 0 }
            cursor = yesterday
        }

        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// Whether a resource is already pinned.
    func contains(resourceReferenceId referenceId: String, kind: GroupResourceKind) -> Bool {
        resources.contains { $0.referenceId == referenceId && $0.kind == kind }
    }

    // MARK: Leaving

    /// The group without `uid`/`name` in it — a leave, as a value.
    ///
    /// Resolved through `member(uid:named:)`, so the person who leaves is the SAME person the
    /// ownership check resolved: a uid match first, and a name only for a uid-less legacy member.
    func removingMember(uid: String?, named name: String) -> StudyGroup {
        guard let leaving = member(uid: uid, named: name) else { return self }
        var copy = self
        copy.members.removeAll { $0.id == leaving.id }
        copy.updatedAt = .now
        return copy
    }

    /// Whether this person may LEAVE: a member who is not the owner.
    ///
    /// The owner cannot leave. A group with no owner has nobody who can delete it or hand it on, so
    /// the owner either deletes the group or transfers it — never a silent orphan. Membership is
    /// required as well, so a non-member is not "leaving" anything.
    func canLeave(uid: String?, named name: String) -> Bool {
        guard let leaving = member(uid: uid, named: name) else { return false }
        return !leaving.isOwner
    }

    // MARK: Removing a shared item

    /// Whether this person may remove `resource` from the board.
    ///
    /// The OWNER may remove anything; otherwise only the member who shared it. Any member may OPEN a
    /// shared item — the artefact itself stays in the sharer's own store, so a reference on the board
    /// is not a copy and removing it takes nothing away from the person who shared it.
    ///
    /// `GroupResource.pinnedBy` records a display NAME and not a uid, so the sharer test is a name
    /// comparison — the same weaker guarantee every legacy member path makes. That is exactly why the
    /// owner's path is here and is checked first: a uid-backed owner does not rely on names at all.
    func canRemove(_ resource: GroupResource, uid: String?, named name: String) -> Bool {
        if isHost(uid: uid, named: name) { return true }
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return false }
        let sharer = resource.pinnedBy.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return sharer == needle
    }

    // MARK: Naming

    /// A storable group name from what somebody typed: trimmed, and `nil` when nothing is left.
    ///
    /// ONE rule, used by the create sheet and the owner's rename, so the two cannot disagree about what
    /// the app accepts — which is the only way "the edit field takes what create takes" can be true
    /// rather than merely asserted. There is no length limit: create never had one.
    static func normalisedName(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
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

// MARK: - Codable

extension StudyGroup {

    /// Keys spelled out because `init(from:)` reads `kind` leniently.
    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case coverSeed
        case inviteCode
        case subject
        case kind
        case members
        case messages
        case resources
        case nextSessionAt
        case examTitle
        case examAt
        case readMarkers
        case tasks
        case iconName
        case colorName
        case createdAt
        case updatedAt
    }

    /// Decodes a stored group, tolerating one field earlier builds never wrote.
    ///
    /// `kind` arrived with the public/private split. A group saved before it has no key at all, and a
    /// strict decoder would refuse the file — taking every group, its chat and its board with it. So
    /// the absent key reads as `privateRevision`: nobody recorded that the group was a subject space,
    /// and a private space is the reading that claims nothing — it is offered no competitions, so an
    /// old group cannot appear to have Quizzes it never had. The INIT default stays `publicSubject`,
    /// because that is what a tutor's course creates. Every field that has always existed stays
    /// required, because a missing one of those is real corruption.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decode(String.self, forKey: .id),
            name: try container.decode(String.self, forKey: .name),
            coverSeed: try container.decodeIfPresent(Int.self, forKey: .coverSeed),
            inviteCode: try container.decode(String.self, forKey: .inviteCode),
            subject: try container.decodeIfPresent(String.self, forKey: .subject),
            kind: try container.decodeIfPresent(GroupKind.self, forKey: .kind) ?? .privateRevision,
            members: try container.decodeIfPresent([GroupMember].self, forKey: .members) ?? [],
            messages: try container.decodeIfPresent([GroupMessage].self, forKey: .messages) ?? [],
            resources: try container.decodeIfPresent([GroupResource].self, forKey: .resources) ?? [],
            nextSessionAt: try container.decodeIfPresent(Date.self, forKey: .nextSessionAt),
            examTitle: try container.decodeIfPresent(String.self, forKey: .examTitle),
            examAt: try container.decodeIfPresent(Date.self, forKey: .examAt),
            readMarkers: try container.decodeIfPresent([GroupReadMarker].self, forKey: .readMarkers) ?? [],
            tasks: try container.decodeIfPresent([GroupTask].self, forKey: .tasks) ?? [],
            iconName: try container.decodeIfPresent(String.self, forKey: .iconName),
            colorName: try container.decodeIfPresent(String.self, forKey: .colorName),
            createdAt: try container.decode(Date.self, forKey: .createdAt),
            updatedAt: try container.decode(Date.self, forKey: .updatedAt)
        )
    }
}
