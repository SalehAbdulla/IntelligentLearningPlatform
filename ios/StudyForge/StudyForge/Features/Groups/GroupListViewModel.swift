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
//  WHERE THE PER-GROUP ONLINE COUNT COMES FROM
//  -------------------------------------------
//  Each row's "3 online" is read from an injected `PresenceProvider`, not from the `isOnline` flags
//  the list happened to load with — the same seam the board uses. The provider is asked once per load,
//  for every group at a time: I08 shows them all at once, and one subscription per row would be one
//  watcher per row, which is why the live watch lives on the board instead.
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

    /// The signed-in student's Firebase uid, when the app knows it.
    ///
    /// Optional on purpose: a preview, a test or an older session may have no uid, and the uid-less
    /// path is the legacy name match rather than a made-up identifier. When it IS known, creating and
    /// joining record it, so the member this student becomes is identifiable by uid from then on.
    private let meUid: String?

    /// Where each row's online count comes from. Optional at the call site and defaulted from the store
    /// below, so an existing call site keeps the behaviour it had and a test — or a future realtime
    /// source — passes its own.
    private let presence: any PresenceProvider

    /// The signed-in student's display label, when the app knows it.
    ///
    /// Defaulted for the same reason as `meUid`: `GroupListView` is built by `SignedInHomeView`, which
    /// this lane does not own. It is used ONLY for the legacy name match when a group's owner has no
    /// uid, and for counting the groups this student owns.
    private let me: String

    /// Where the OWNER's plan is read from, for the group and member limits.
    ///
    /// Defaulted to the on-device file store, which is the SAME file `AppContainer` wires for
    /// `subscriptions: FileSubscriptionStore()` — so the limits see the student's real entitlement
    /// without this lane reaching into the container. A test passes its own.
    private let subscriptions: any SubscriptionStore

    /// The ids the provider last reported online, per group id. Empty until a load has read them, which
    /// renders as "0 online" — the same thing an all-offline group renders as.
    private(set) var onlineMemberIdsByGroup: [String: Set<String>] = [:]

    /// The plan the limits are decided by: this student's own, read while `.isEntitled` and Free
    /// otherwise. Free until the first load has asked, which is the honest default.
    private(set) var plan: SubscriptionPlan = .free

    /// The message shown when a CREATE was refused by the plan's ceiling, or `nil`.
    private(set) var limitMessage: String?

    /// Whether the FIRST load has finished, so the view can tell the first appearance (already handled
    /// by the screen's `.task`) from a return to the screen, which is when a group deleted from its
    /// board — or a slot freed by a delete or a leave — has to be noticed.
    private(set) var hasLoadedOnce = false
    static let memberCap = 100

    init(
        store: any GroupStore,
        meUid: String? = nil,
        me: String = "",
        presence: (any PresenceProvider)? = nil,
        subscriptions: any SubscriptionStore = FileSubscriptionStore(),
        ownerUid: String? = nil,
        assignmentCaller: (any GroupModeratorAssignmentCaller)? = nil
    ) {
        self.store = store
        self.meUid = meUid
        self.me = me
        self.subscriptions = subscriptions
        self.ownerUid = ownerUid
        self.assignmentCaller = assignmentCaller
        // Resolved HERE rather than as a default argument, because a default value cannot reference
        // another parameter — and the store is the only thing the default provider needs.
        self.presence = presence ?? StoredPresenceProvider(store: store)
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

    /// "Group deleted" — the notice a member gets when the owner deleted the group their board showed.
    var groupDeletedTitle: String { GroupCopy.groupDeletedTitle }

    /// "This group was deleted by its owner" — the same notice's message.
    var groupDeletedMessage: String { GroupCopy.groupDeletedMessage }

    func memberCount(_ group: StudyGroup) -> String {
        L10n.groupMemberCount.string(group.members.count)
    }

    /// "3 online" — I08's presence summary, counted from what the provider last reported rather than
    /// from the flags the group was loaded with.
    ///
    /// Counted against the members the row is showing, so the number can never exceed the member count
    /// beside it — a provider that still lists someone who has left cannot inflate it.
    func onlineCount(_ group: StudyGroup) -> String {
        let ids = onlineMemberIdsByGroup[group.id] ?? []
        return L10n.groupPresenceOnline.string(group.members.filter { ids.contains($0.id) }.count)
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
        await read(showingLoading: true)
    }

    /// Re-reads the list WITHOUT blanking it first.
    ///
    /// What the screen calls when it comes BACK — returning from a group's board, or the app becoming
    /// active again. `load()` shows the spinner, which is right on a first read and wrong on a return to a
    /// list that is already on screen.
    func reload() async {
        await read(showingLoading: false)
    }

    /// The one read, shared by both entry points above.
    private func read(showingLoading: Bool) async {
        defer { hasLoadedOnce = true }
        if showingLoading { state = .loading }
        // The plan is read WITH the list, so the usage line and the create gate are right on the
        // first render rather than correcting themselves a moment later.
        await loadPlan()
        do {
            let groups = try await store.all()
            // Presence is read BEFORE the list is published, so the counts are right on the first
            // render instead of correcting themselves a moment later.
            await refreshPresence(for: groups)
            state = groups.isEmpty ? .empty : .loaded(groups)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Reads the provider's snapshot for every group just loaded, replacing what was known before.
    ///
    /// A snapshot per group rather than a subscription, because this screen lists all of them at once:
    /// a stream per row would be a watcher per row with no screen to show them on. Asking the provider
    /// is not polling — it happens exactly once per load, and a load happens when the list appears and
    /// after the three actions that change its contents.
    ///
    /// Nothing here throws or sets `error`: a presence read that fails answers with an empty set, so a
    /// group with no answer simply counts nobody online — the list itself is unaffected.
    private func refreshPresence(for groups: [StudyGroup]) async {
        var onlineIds: [String: Set<String>] = [:]
        for group in groups {
            onlineIds[group.id] = await presence.onlineMemberIds(in: group.id)
        }
        onlineMemberIdsByGroup = onlineIds
    }

    /// Creates a group owned by `ownerName`, who is the first member and the host of its quizzes, wearing
    /// the look the create sheet chose.
    ///
    /// Both appearance values are OPTIONAL and default `nil` — "the group's own default mark, and the hue
    /// its name seeds" — so every existing call site and test keeps the behaviour it had, and a group
    /// stored before these fields existed still decodes (`StudyGroup.init(from:)` reads them with
    /// `decodeIfPresent`).
    func create(ownerName: String, iconName: String? = nil, colorName: String? = nil) async {
        guard let trimmed = StudyGroup.normalisedName(name), !isCreating else { return }

        // The PLAN's ceiling, checked against what this student owns RIGHT NOW, so a group they
        // deleted a moment ago has already freed the slot. A plan downgraded below what exists keeps
        // every group it has — this only refuses the NEXT one.
        guard canCreateAnotherGroup else {
            limitMessage = GroupCopy.groupsLimit(limit: limits.maxGroups, plan: plan.displayName)
            return
        }
        limitMessage = nil
        isCreating = true
        defer { isCreating = false }

        // A hand-made revision group has no separate subject: its own name stands in for it, which
        // keeps the group's identity and the one-group-per-subject rule working.
        let subjectName = StudyGroup.normalisedName(subject) ?? trimmed

        do {
            let existing = try await store.all()
            let groupID = ownerUid.map { GroupLogicalIdentity.groupID(ownerUid: $0, subject: subjectName) }
            let group = StudyGroup(
                id: groupID ?? UUID().uuidString,
                name: trimmed,
                subject: subjectName,
                kind: .privateRevision,
                members: [GroupMember(name: ownerName, isOwner: true, isOnline: true, uid: meUid)],
                iconName: iconName,
                colorName: colorName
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

            // The moderator for the group is assigned by a server function. This project has no Cloud
            // Functions, so when that service is unavailable the group is still created on the device:
            // moderation simply stays unavailable for it, which is the fail-closed state.
            var assignedByServer = false
            if let ownerUid, let assignmentCaller {
                do {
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
                    assignedByServer = true
                } catch GroupModeratorAssignmentError.unavailable {
                    assignedByServer = false
                } catch GroupModeratorAssignmentError.noSystemModerator {
                    assignedByServer = false
                }
            }
            if !assignedByServer {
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
            guard !target.contains(memberWithUid: meUid, named: me) else {
                joinError = L10n.groupJoinAlreadyMember.string
                return
            }
            // The seats in a group are the OWNER's to give, so their plan decides — not the joiner's.
            var destination = target
            if target.isPublicSubject {
                let groups = try await store.all()
                guard let publicDestination = try await publicDestination(
                    for: target, as: me, among: groups
                ) else { return }
                destination = publicDestination
            } else {
                let seats = await ownerPlan(of: target)
                guard GroupLimits.canAddMember(currentCount: target.members.count, plan: seats) else {
                    joinError = GroupCopy.membersLimit(limit: GroupLimits(plan: seats).maxMembers, plan: seats.displayName)
                    return
                }
            }
            destination.members.append(GroupMember(name: me, isOnline: true, uid: meUid))
            destination.updatedAt = .now
            try await store.add(destination)
            code = ""
            await load()
        } catch {
            joinError = AppError.from(error).message
        }
    }

    /// Whether the signed-in student has anything unread in this group's chat.
    ///
    /// `name` is the display label the list already has; the uid, when the app knows it, is what the read
    /// marker is matched on.
    func hasUnreadChat(_ group: StudyGroup, for name: String) -> Bool {
        group.hasUnreadChat(uid: meUid, named: name)
    }

    /// Deletes a group — the OWNER's act, enforced HERE and not only by hiding the swipe action.
    ///
    /// The list offers the swipe only on a group this student owns, but a UI that hides a control is not
    /// an authorisation: this gate is what makes a non-owner's call do NOTHING rather than rely on a
    /// button never being tapped. It is the same `isHost` rule the board's delete and the usage count
    /// use, so the three cannot disagree about who owns what.
    ///
    /// The deletion IS the cascade — the chat messages, the shared resources, the planner's tasks and
    /// every read marker are fields of the record — so there is nothing else to clean up here.
    /// `load()` then refreshes the list and the "Private groups used" line together.
    ///
    /// - Returns: `true` when the group was removed, so a caller can reason about it.
    @discardableResult
    func delete(_ group: StudyGroup) async -> Bool {
        guard group.isHost(uid: meUid, named: me) else { return false }
        do {
            try await store.delete(id: group.id)
            await load()
            return true
        } catch {
            state = .failed(AppError.from(error))
            return false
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

    func clearJoinError() { joinError = nil }

    // MARK: Plan limits

    /// How many groups this student OWNS — a CURRENT count, so deleting one frees a slot at once.
    ///
    /// Resolved through the same ownership rule the board uses (`isHost`), so the count and the
    /// controls that appear on each row cannot disagree about which groups are this student's.
    var ownedCount: Int {
        groups.filter { $0.isHost(uid: meUid, named: me) }.count
    }

    /// What this student's plan allows.
    var limits: GroupLimits { GroupLimits(plan: plan) }

    /// "Private groups used: 1 of 3".
    var usageTitle: String { GroupCopy.groupsUsed(ownedCount: ownedCount, limit: limits.maxGroups) }

    /// Whether the plan has room for one more group.
    var canCreateAnotherGroup: Bool { limits.canCreateGroup(ownedCount: ownedCount) }

    func clearLimitMessage() { limitMessage = nil }

    /// Reads this student's plan — the one that decides how many groups they may own.
    ///
    /// A read that fails leaves the plan at FREE rather than assuming an upgrade: an unreadable
    /// entitlement must never widen access.
    private func loadPlan() async {
        guard let meUid else { return }
        do {
            plan = GroupLimits.effectivePlan(try await subscriptions.subscription(for: meUid))
        } catch {
            plan = .free
        }
    }

    /// The OWNER's plan for a group this student is trying to join.
    ///
    /// A group whose owner is a legacy member with no uid answers Free: the most the app can prove
    /// about that account, and the same fallback the ownership check makes.
    private func ownerPlan(of group: StudyGroup) async -> SubscriptionPlan {
        guard let ownerUid = group.ownerUid else { return .free }
        do {
            return GroupLimits.effectivePlan(try await subscriptions.subscription(for: ownerUid))
        } catch {
            return .free
        }
    }
}
