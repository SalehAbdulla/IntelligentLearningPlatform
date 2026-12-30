//
//  GroupListViewModel.swift
//  StudyForge
//
//  Presentation logic for I08 (`88_GroupSpace_List_{M4}`) and I09
//  (`89_GroupSpace_JoinByCode_{M4}`) — the student's group revision spaces.
//
//  WHY JOINING IS A STORE LOOKUP AND NOT A LIST SCAN
//  -------------------------------------------------
//  Joining creates a membership the student did not have a moment ago, which is a write — so it
//  belongs behind the store seam beside every other write. `GroupStore.group(withInviteCode:)` is
//  that seam, and it is also exactly the call a server-side code index replaces.
//

import Foundation

@MainActor
@Observable
final class GroupListViewModel {

    // MARK: Bound state

    var name = ""
    var code = ""
    var subject = ""

    private(set) var isCreating = false
    private(set) var isJoining = false

    private(set) var state: LoadState<[StudyGroup]> = .idle

    /// A rejected join — I09's error state, kept beside the code field rather than as a banner.
    private(set) var joinError: String?

    private let store: any GroupStore
    private let ownerUid: String?
    private let assignmentCaller: (any GroupModeratorAssignmentCaller)?

    /// The membership ceiling for a group, public or private. Above this a group is a lecture, not a
    /// revision space, and the join is refused (or redirected to another public group).
    static let memberCap = 100

    init(
        store: any GroupStore,
        ownerUid: String? = nil,
        assignmentCaller: (any GroupModeratorAssignmentCaller)? = nil
    ) {
        self.store = store
        self.ownerUid = ownerUid
        self.assignmentCaller = assignmentCaller
    }

    // MARK: Derived

    var groups: [StudyGroup] { state.value ?? [] }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    // MARK: Copy

    var title: String { L10n.groupTitle.string }
    var newGroupTitle: String { L10n.groupNewGroup.string }
    var emptyTitle: String { L10n.groupEmptyTitle.string }
    var emptyBody: String { L10n.groupEmptyBody.string }
    var nameLabel: String { L10n.groupNameLabel.string }
    var namePlaceholder: String { L10n.groupNamePlaceholder.string }
    var createTitle: String { L10n.groupCreate.string }
    var creatingTitle: String { L10n.groupCreating.string }
    var joinTitle: String { L10n.groupJoinTitle.string }
    var codeLabel: String { L10n.groupJoinCodeLabel.string }
    var codePlaceholder: String { L10n.groupJoinCodePlaceholder.string }
    var joinButtonTitle: String { L10n.groupJoin.string }
    var joiningTitle: String { L10n.groupJoining.string }
    var liveNowTitle: String { L10n.groupLiveNow.string }
    var nextSessionTitle: String { L10n.groupNextSession.string }

    func memberCount(_ group: StudyGroup) -> String {
        L10n.groupMemberCount.string(group.members.count)
    }

    /// "3 online" — I08's presence summary.
    func onlineCount(_ group: StudyGroup) -> String {
        L10n.groupPresenceOnline.string(group.members.filter(\.isOnline).count)
    }

    /// I08's "live now" badge.
    ///
    /// Driven by the SCHEDULED session time until a realtime presence feed exists: a group whose
    /// session is starting within the next few minutes reads as live. That is a real signal (the
    /// session is on the calendar) rather than a fabricated one.
    func isLive(_ group: StudyGroup) -> Bool {
        guard let at = group.nextSessionAt else { return false }
        return abs(at.timeIntervalSinceNow) <= 300
    }

    /// The next session phrased as a countdown, or `nil` when the group has none scheduled.
    func nextSessionText(_ group: StudyGroup) -> String? {
        guard let at = group.nextSessionAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "\(nextSessionTitle) \(formatter.localizedString(for: at, relativeTo: .now))"
    }

    // MARK: Actions

    func load() async {
        state = .loading
        do {
            let groups = try await store.all()
            state = groups.isEmpty ? .empty : .loaded(groups)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Creates a group owned by `ownerName`, who is the first member and the host of its quizzes.
    ///
    /// A group a student makes by hand is PRIVATE revision: it is theirs and their classmates', and
    /// competitions live in the public subject space a tutor's course opens, not here.
    func create(ownerName: String) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isCreating else { return }

        isCreating = true
        defer { isCreating = false }

        let subjectName = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !subjectName.isEmpty else {
            state = .failed(AppError.authInvalidInput(reason: "Choose a subject for this group."))
            return
        }

        do {
            let existing = try await store.all()
            let groupID = ownerUid.map { GroupLogicalIdentity.groupID(ownerUid: $0, subject: subjectName) }
            let group = StudyGroup(
                id: groupID ?? UUID().uuidString,
                name: trimmed,
                subject: subjectName,
                kind: .privateRevision,
                members: [GroupMember(name: ownerName, isOwner: true, isOnline: true)]
            )
            // Only a PRIVATE group can block this one. A public subject group is the shared space a
            // tutor's course opened; a student's own revision space for the same subject is a
            // different thing and must be allowed beside it.
            if existing.contains(where: {
                !$0.isPublicSubject
                    && $0.id != group.id
                    && $0.subject?.localizedCaseInsensitiveCompare(group.subject ?? subjectName) == .orderedSame
            }) {
                state = .failed(AppError.authInvalidInput(reason: "A group already exists for this subject."))
                return
            }

            if let ownerUid, let assignmentCaller {
                let assignment = try await assignmentCaller.createGroup(
                    id: group.id,
                    name: group.name,
                    subject: group.subject ?? subjectName,
                    inviteCode: group.inviteCode,
                    ownerUid: ownerUid,
                    ownerName: ownerName,
                    coverSeed: group.coverSeed
                )
                // A PUBLIC subject group is not "a local group using this subject": it is the shared
                // space, and adopting it here would rewrite the class's group into this student's
                // private one. Only a private group — or the server's own already-materialised id —
                // may be linked.
                let matchingLocal = existing.first(where: { candidate in
                    let sameSubject = candidate.subject?
                        .localizedCaseInsensitiveCompare(assignment.subject) == .orderedSame
                    return sameSubject
                        && (!candidate.isPublicSubject || candidate.id == assignment.groupId)
                })
                if let matchingLocal, matchingLocal.id != assignment.groupId {
                    state = .failed(AppError.authInvalidInput(
                        reason: "A local group already uses this subject and needs review before it can be linked."
                    ))
                    return
                }
                var serverGroup: StudyGroup
                if var local = matchingLocal {
                    local.name = assignment.name
                    local.coverSeed = assignment.coverSeed
                    local.inviteCode = assignment.inviteCode
                    local.subject = assignment.subject
                    local.updatedAt = .now
                    if !local.members.contains(where: { $0.isOwner }) {
                        local.members.append(GroupMember(name: ownerName, isOwner: true, isOnline: true))
                    }
                    serverGroup = local
                } else {
                    serverGroup = StudyGroup(
                        id: assignment.groupId,
                        name: assignment.name,
                        coverSeed: assignment.coverSeed,
                        inviteCode: assignment.inviteCode,
                        subject: assignment.subject,
                        kind: .privateRevision,
                        members: [GroupMember(name: ownerName, isOwner: true, isOnline: true)]
                    )
                }
                try await store.add(serverGroup)
            } else if ownerUid != nil {
                state = .failed(AppError.server(reference: "group-moderator-assignment-unavailable"))
                return
            } else {
                try await store.add(group)
            }

            name = ""
            subject = ""
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Joins the group carrying `code`.
    ///
    /// Two failures are expected and both are named rather than generic: a code no group carries, and
    /// a code for a group the student is already in. I09 designs an error state for exactly these.
    ///
    /// A PUBLIC subject group has two extra rules, both about the class rather than the code: a
    /// student belongs to one public group per subject, and a full one never turns them away — see
    /// `publicDestination(for:as:among:)`.
    func join(as me: String) async {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !trimmed.isEmpty, !isJoining else { return }

        isJoining = true
        defer { isJoining = false }
        joinError = nil

        do {
            guard let target = try await store.group(withInviteCode: trimmed) else {
                joinError = L10n.groupJoinCodeInvalid.string
                return
            }
            guard !target.contains(memberNamed: me) else {
                joinError = L10n.groupJoinAlreadyMember.string
                return
            }

            let destination: StudyGroup
            if target.isPublicSubject {
                let groups = try await store.all()
                guard let publicDestination = try await publicDestination(
                    for: target, as: me, among: groups
                ) else { return }
                destination = publicDestination
            } else {
                guard target.members.count < Self.memberCap else {
                    joinError = "This revision group has reached \(Self.memberCap) members."
                    return
                }
                destination = target
            }

            var joined = destination
            joined.members.append(GroupMember(name: me, isOnline: true))
            joined.updatedAt = .now
            try await store.add(joined)
            code = ""
            await load()
        } catch {
            joinError = AppError.from(error).message
        }
    }

    /// Where a student joining public group `target` actually lands.
    ///
    /// One public group per subject: a student who already belongs to the subject's public space is
    /// refused rather than quietly joining a second one. A full group never turns them away either —
    /// they land in another public group of the same subject that has room, and when none has room an
    /// overflow group is opened ("· 2", then "· 3") so the class is never blocked by a number.
    ///
    /// - Returns: the group to join, or `nil` when the join was refused with `joinError` set.
    private func publicDestination(
        for target: StudyGroup,
        as me: String,
        among groups: [StudyGroup]
    ) async throws -> StudyGroup? {
        let subject = target.subject ?? target.name

        let alreadyInSubject = groups.contains {
            $0.isPublicSubject
                && $0.contains(memberNamed: me)
                && isSameSubject($0.subject, subject)
        }
        guard !alreadyInSubject else {
            joinError = "You're already in the public group for \(subject)."
            return nil
        }

        if target.members.count < Self.memberCap { return target }

        let withRoom = groups
            .filter {
                $0.isPublicSubject
                    && !$0.contains(memberNamed: me)
                    && $0.members.count < Self.memberCap
                    && isSameSubject($0.subject, subject)
            }
            .sorted { $0.name < $1.name }
        if let room = withRoom.first { return room }

        // Every public group for this subject is full, so the class grows sideways instead of the
        // student being refused. The new space is stored before it is returned, so the code that
        // follows writes a membership that exists.
        let overflow = StudyGroup(
            name: overflowName(base: target.name, subject: subject, among: groups),
            subject: subject,
            kind: .publicSubject,
            members: []
        )
        try await store.add(overflow)
        return overflow
    }

    /// "<name> · 2", then "· 3" — the lowest suffix this subject has not used yet.
    private func overflowName(base: String, subject: String, among groups: [StudyGroup]) -> String {
        let stem = base.components(separatedBy: " · ").first ?? base
        let used = Set(
            groups
                .filter { $0.isPublicSubject && isSameSubject($0.subject, subject) }
                .map { $0.name.lowercased() }
        )
        var suffix = 2
        while used.contains("\(stem) · \(suffix)".lowercased()) { suffix += 1 }
        return "\(stem) · \(suffix)"
    }

    /// Case-insensitive subject match, with `nil` never matching: a group with no subject is not a
    /// space for some other group's subject.
    private func isSameSubject(_ candidate: String?, _ subject: String) -> Bool {
        guard let candidate else { return false }
        return candidate.localizedCaseInsensitiveCompare(subject) == .orderedSame
    }

    func delete(_ group: StudyGroup) async {
        do {
            try await store.delete(id: group.id)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    func clearJoinError() { joinError = nil }
}