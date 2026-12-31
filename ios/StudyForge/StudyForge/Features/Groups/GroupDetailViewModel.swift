//
//  GroupDetailViewModel.swift
//  StudyForge
//
//  Presentation logic for I10 (`90_GroupSpace_Detail_Board_{M4}`) — the group board: pinned
//  resources, the member list, and the way into the chat and the live quiz.
//
//  WHY IT RELOADS BY ID
//  --------------------
//  Pinning a resource rewrites the group, so the screen reads it back from the store rather than
//  mutating a held copy. One source of truth is what keeps the member count and the pins in step.
//
//  WHY PRESENCE ARRIVES THROUGH A SEAM
//  -----------------------------------
//  A member's dot is presence, not membership: `GroupMember.isOnline` is only whatever the store last
//  saved. So the board asks a `PresenceProvider` instead, and that provider is defaulted from the SAME
//  store this view model already holds — behaviour is unchanged until a realtime provider is passed
//  in, and passing one changes no call site.
//

import Foundation

@MainActor
@Observable
final class GroupDetailViewModel {

    private(set) var state: LoadState<StudyGroup> = .idle

    /// Kept SEPARATE from `state` so a failed action does not blank out the board already on screen.
    private(set) var error: AppError?

    private let groupId: String
    private let store: any GroupStore

    /// The two artefact stores the board shares from: the member's own flashcard sets and AI summaries.
    ///
    /// NOTHING ELSE is offered. A private revision group trades flashcards and summaries — the two
    /// things a group revises WITH — so materials and quizzes are deliberately absent from the picker.
    ///
    /// Read-only seams: F09 adds a REFERENCE to the group and never writes to another feature's store,
    /// so M2's data stays M2's. Defaulted so every existing construction — the board's own initialiser,
    /// a test, a preview — keeps compiling.
    private let decks: any DeckStore
    private let summaries: any SummaryStore

    /// Where the member dots get their answer. Optional at the call site and defaulted from the store
    /// above, so an existing call site keeps the behaviour it had and a test — or a future realtime
    /// source — passes its own.
    private let presence: any PresenceProvider

    /// Where the OWNER's plan is read from, for the member ceiling the header shows.
    ///
    /// Defaulted to the on-device file store — the same file `AppContainer` wires for
    /// `subscriptions` — so the ceiling is the student's real entitlement without this lane reaching
    /// into the container. A test passes its own.
    private let subscriptions: any SubscriptionStore

    /// The owner's member ceiling, read with the group. `nil` until that read lands, which renders as
    /// the plain "5 members" rather than inventing a limit.
    private(set) var memberLimit: Int?

    /// The ids the provider last reported online. Empty until it has spoken, which the UI renders the
    /// same way it renders "nobody online": no dot lit.
    private(set) var onlineMemberIds: Set<String> = []

    /// Which observation owns `onlineMemberIds`. Only the newest one writes; an older one may still be
    /// awaiting its cancellation for a moment while the switch happens.
    private var presenceGeneration = 0

    /// Whether a RELOAD found this group GONE — the owner deleted it while this member had it open.
    ///
    /// Read by the board, which pops back to the list and says why. Set only for a group that had
    /// loaded: see `read(showingLoading:)`.
    private(set) var wasDeleted = false

    /// Whether the FIRST load has finished.
    ///
    /// The view uses it to tell the two appearances apart: the first one is already handled by the
    /// board's `.task`, and every later one is a return to the screen — which is exactly when a group
    /// deleted a screen deeper needs noticing.
    private(set) var hasLoadedOnce = false

    /// How the newest observation ends the one it replaces — by `finish()`ing the interrupt stream the
    /// older call is waiting on.
    ///
    /// A continuation rather than a `Task`, deliberately: `finish()` is the only handle needed to wake
    /// the older observation, and a continuation cannot keep anything running on its own. That is what
    /// lets a second observation genuinely cancel the first without introducing an unstructured task
    /// that could outlive the view's `.task`.
    ///
    /// The observation that installs a handle also clears it again when it exits — see the cleanup in
    /// `observePresence()`, which is generation-aware so that a replaced observation cannot clear the
    /// handle belonging to the observation that replaced it.
    private var presenceInterrupt: AsyncStream<Void>.Continuation?

    /// `materials` and `quizzes` are RETAINED as parameters but no longer read.
    ///
    /// The board's call site — `GroupDetailView`, and `GroupListView` above it — is built by
    /// `SignedInHomeView`, which this lane may not edit, so dropping the labels here would break a file
    /// nobody in this lane owns. They are defaulted so a new construction can simply omit them, and
    /// they can be deleted the day that call site is updated.
    init(
        groupId: String,
        store: any GroupStore,
        materials: any MaterialStore = InMemoryMaterialStore(),
        decks: any DeckStore = InMemoryDeckStore(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        quizzes: any QuizStore = InMemoryQuizStore(),
        presence: (any PresenceProvider)? = nil,
        subscriptions: any SubscriptionStore = FileSubscriptionStore()
    ) {
        self.groupId = groupId
        self.store = store
        self.decks = decks
        self.summaries = summaries
        self.subscriptions = subscriptions
        // Resolved HERE rather than as a default argument, because a default value cannot reference
        // another parameter — and the store is the only thing the default provider needs.
        self.presence = presence ?? StoredPresenceProvider(store: store)
    }

    // MARK: Derived

    var group: StudyGroup? { state.value }
    var isLoading: Bool { state.isLoading }
    var resources: [GroupResource] { state.value?.resources.sorted { $0.pinnedAt > $1.pinnedAt } ?? [] }
    var members: [GroupMember] { state.value?.members ?? [] }
    var hasResources: Bool { !resources.isEmpty }

    /// Whether this member's dot is lit, according to the provider.
    func isOnline(_ member: GroupMember) -> Bool { onlineMemberIds.contains(member.id) }

    /// "· N online" — counted against the members the board is actually showing, so the header can
    /// never claim more people online than it has rows for.
    var onlineCount: Int { members.filter { isOnline($0) }.count }

    /// Whether the signed-in student owns this group — and so may name it, restyle it or delete it.
    ///
    /// UID FIRST, because a display name is not a credential: two classmates can share one, and the
    /// previous `{ $0.name == me && $0.isOwner }` handed the second one the owner's rights. The name
    /// is used only for a LEGACY member with no recorded uid — the most a group created before uids
    /// existed can prove — and `hostIdentityIsLegacy` reports when that weaker check is in force.
    func isHost(uid: String?, name: String) -> Bool {
        group?.isHost(uid: uid, named: name) ?? false
    }

    /// Whether host rights here rest on a display name, because this group's owner has no uid.
    var hostIdentityIsLegacy: Bool { group?.hostNeedsMigration ?? false }

    // MARK: Copy

    var boardHeading: String { L10n.groupBoardHeading.string }
    var membersHeading: String { L10n.groupMembersHeading.string }
    var noResourcesTitle: String { L10n.groupNoResources.string }
    var addResourceTitle: String { L10n.groupBoardHeading.string }
    var inviteCodeLabel: String { L10n.groupInviteCodeLabel.string }
    var chatTitle: String { L10n.groupChatTitle.string }
    var liveNowTitle: String { L10n.groupLiveNow.string }

    func memberCountTitle(_ count: Int) -> String { L10n.groupMemberCount.string(count) }
    func onlineTitle(_ count: Int) -> String { L10n.groupPresenceOnline.string(count) }

    /// "5 of 7 members" while the OWNER's ceiling is known, and the plain "5 members" otherwise.
    ///
    /// The ceiling is the owner's, because the seats in a group are theirs to give — the same rule the
    /// join path applies, so what the header shows and what refuses a join agree.
    func membersTitle() -> String {
        guard let memberLimit else { return memberCountTitle(members.count) }
        return GroupCopy.membersOfLimit(members.count, limit: memberLimit)
    }

    /// Reads the owner's member ceiling, beside the group.
    ///
    /// A legacy owner with no uid, or a failed read, leaves the limit UNSET rather than inventing one:
    /// the header then reads the plain count, and nothing is blocked on a number the app cannot know.
    private func loadMemberLimit() async {
        guard let ownerUid = group?.ownerUid else {
            memberLimit = nil
            return
        }
        do {
            let plan = GroupLimits.effectivePlan(try await subscriptions.subscription(for: ownerUid))
            memberLimit = GroupLimits(plan: plan).maxMembers
        } catch {
            memberLimit = nil
        }
    }

    // MARK: Board restyle copy (F09)

    /// The pinned-resources header. Reuses `group.boardHeading`, which already reads exactly
    /// "Pinned resources", so no new key is needed.
    var resourcesHeading: String { L10n.groupBoardHeading.string }
    var membersWord: String { L10n.groupMembersHeading.string }
    var backLabel: String { L10n.commonBack.string }

    var examCountdownLabel: String { GroupCopy.examCountdownLabel }
    var noExamDateTitle: String { GroupCopy.noExamDate }
    var setDateTitle: String { GroupCopy.setDate }
    var editExamLabel: String { GroupCopy.editExam }
    var addTaskLabel: String { GroupCopy.addTask }
    var pinNewTitle: String { GroupCopy.pinNew }
    var unreadMessagesLabel: String { GroupCopy.unreadMessages }
    var unshareLabel: String { GroupCopy.unshare }

    // MARK: Streak

    /// The board's streak chip: "3-day streak", or the hint that says what would start one.
    ///
    /// ALWAYS drawn, deliberately. It used to be a footer inside the study-plan card and only when the
    /// streak was above zero, which is exactly how it went unseen on the simulator: with no completed
    /// tasks there was no card footer at all, so a student had no way to learn the feature existed.
    /// The number is the DISCUSSION streak — consecutive calendar days with a message.
    var streakTitle: String {
        let days: Int = revisionStreakDays()
        return days > 0 ? GroupCopy.streakDays(days) : GroupCopy.streakNone
    }

    /// Whether there is a streak to celebrate — what the chip's tint reads.
    var hasStreak: Bool { revisionStreakDays() > 0 }

    /// The chip read as one statement, so VoiceOver hears the flame and the words together.
    var streakAccessibilityLabel: String { streakTitle }

    // MARK: Appearance copy

    var editTitle: String { GroupCopy.editGroup }
    var nameFieldLabel: String { L10n.groupNameLabel.string }
    var iconHeading: String { GroupCopy.iconHeading }
    var colourHeading: String { GroupCopy.colourHeading }

    // MARK: Group options copy

    var optionsTitle: String { GroupCopy.options }
    var deleteTitle: String { GroupCopy.deleteGroup }
    var deleteConfirmTitle: String { GroupCopy.deleteConfirmTitle }
    var deleteConfirmBody: String { GroupCopy.deleteConfirmBody }
    var deleteActionTitle: String { L10n.commonDelete.string }
    var leaveTitle: String { GroupCopy.leaveGroup }
    var leaveConfirmTitle: String { GroupCopy.leaveConfirmTitle }
    var leaveConfirmBody: String { GroupCopy.leaveConfirmBody }

    /// "Leave group" — the destructive action in the leave confirmation.
    ///
    /// The menu item's OWN words, reused rather than duplicated: the button that leaves says what it
    /// does, and a second key saying the same thing would be a second thing to keep in step with it.
    var leaveActionTitle: String { GroupCopy.leaveGroup }

    var leaveBlockedTitle: String { GroupCopy.leaveBlockedTitle }
    var leaveBlockedBody: String { GroupCopy.leaveBlockedBody }

    /// "X of Y done" — the study plan's progress line, from the planner's real counts.
    func planProgressTitle() -> String {
        GroupCopy.planProgress(done: completedTaskCount, total: tasks.count)
    }

    /// The big countdown line: "Today", "1 day", "N days" ahead, or "N days ago" once it has passed.
    func examCountdownTitle() -> String {
        examCountdownTitle(for: examState)
    }

    /// The same phrase for an explicit state.
    ///
    /// Split out from the computed value so the rule is a PURE function a test can drive without a
    /// clock. `.none` answers with an empty string, because the card renders its own "no date"
    /// state rather than a countdown.
    func examCountdownTitle(for state: StudyGroup.ExamState) -> String {
        switch state {
        case .none:               ""
        case .today:              GroupCopy.countdownToday
        case .upcoming(let days): days == 1 ? GroupCopy.countdownOneDay : GroupCopy.countdownDays(days)
        case .passed(let days):   days == 1 ? GroupCopy.countdownOneDayAgo : GroupCopy.countdownDaysAgo(days)
        }
    }

    /// "Fri 8 Jan · Trees revision" — the exam's date, and its title when one was recorded.
    ///
    /// Built from the group's own `examAt` and `examTitle`; when no title was stored it is just the
    /// date, so the line never trails a separator with nothing after it.
    func examDateLine() -> String? {
        guard let examAt = group?.examAt else { return nil }
        let day = examAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        guard let title = examTitle else { return day }
        return "\(day) · \(title)"
    }

    // MARK: Loading

    func load() async {
        await read(showingLoading: true)
    }

    /// Re-reads the group WITHOUT blanking the board first.
    ///
    /// What the view calls when it comes BACK to the screen — returning from the chat, the quiz or a
    /// sheet, or the app becoming active again. A reload that set `.loading` would flash the spinner over
    /// a board that is still perfectly good, so only `load()` does that.
    func reload() async {
        await read(showingLoading: false)
    }

    /// The one read, shared by both entry points above.
    ///
    /// `wasDeleted` is set ONLY when a group that HAD loaded is gone: the difference between "the owner
    /// deleted it" and "this id never resolved". A first read that finds nothing is a stale id or a bad
    /// link, and telling that student their owner deleted the group would be a lie. A read that FAILS
    /// (offline, permission) leaves the flag alone, so a network error can never be mistaken for a delete.
    private func read(showingLoading: Bool) async {
        // Whether the board was showing a group a moment ago.
        let hadGroup = group != nil
        defer { hasLoadedOnce = true }
        if showingLoading { state = .loading }
        error = nil
        do {
            guard let group = try await store.group(id: groupId) else {
                let notFound = AppError.from(GroupError.storageFailed)
                error = notFound
                state = .failed(notFound)
                wasDeleted = hadGroup
                return
            }
            wasDeleted = false
            state = .loaded(group)
            await loadMemberLimit()
        } catch {
            let appError = AppError.from(error)
            self.error = appError
            state = .failed(appError)
        }
    }

    // MARK: Presence

    /// Watches presence for this group and keeps `onlineMemberIds` current.
    ///
    /// Meant to be driven by the view's `.task`, which SwiftUI cancels when the board goes away. That
    /// cancellation reaches the reading below because everything here is STRUCTURED: the work runs in
    /// child tasks of this call, so it cannot outlive the caller's task, and when the provider's stream
    /// is dropped its own `onTermination` runs — which is what stops its read and leaves nothing
    /// subscribed behind.
    ///
    /// Starting a second observation ENDS the first. The older observation is woken through
    /// `presenceInterrupt`, and its group then cancels the reader it shares the group with — so a
    /// provider whose stream stays open without ever emitting again cannot leave a loop suspended.
    /// That is precisely the case a generation check alone could not fix: it could stop the old loop
    /// from WRITING, but it could not stop it WAITING.
    ///
    /// The reader is a child task rather than this task itself for that reason — the caller's task is
    /// not ours to cancel, so a design that claims to end the older observation has to own the work it
    /// ends. A cancellation that only looks like one is worse than none at all.
    func observePresence() async {
        presenceGeneration += 1
        let generation = presenceGeneration

        // Wake the observation this one replaces: finishing its interrupt ends the child that was
        // waiting on it, and cancelling the group is what stops the reader.
        presenceInterrupt?.finish()
        let (interrupted, interrupt) = AsyncStream<Void>.makeStream()
        presenceInterrupt = interrupt

        // On the way out — finished, replaced or cancelled — this observation drops the handle it put
        // there, so the view model keeps no reference to a stream nobody is reading any more.
        //
        // The generation IS the ownership test. The stored continuation belongs to whichever call last
        // incremented `presenceGeneration`, so comparing that number with this call's own decides
        // whether the handle above is still ours. An older observation that exits after a newer one has
        // started sees a different generation and leaves the newer handle alone — clearing it
        // unconditionally is the bug this guard prevents, because it would silently disable the
        // cancellation of the observation that is still running.
        defer {
            if generation == presenceGeneration {
                // Finishing first is idempotent (a replaced observation's handle is already finished),
                // and it also ends the interrupt child deterministically rather than leaving that to
                // cancellation reaching it. Then the handle itself goes.
                presenceInterrupt?.finish()
                presenceInterrupt = nil
            }
        }

        await withTaskGroup(of: Void.self) { group in
            // The reader: every emission is applied on the main actor, and only if this observation
            // is still the newest one.
            group.addTask { [presence, groupId] in
                for await ids in presence.presenceChanges(in: groupId) {
                    await self.applyPresence(ids, generation: generation)
                }
            }

            // The interrupt: it spends its whole life waiting to be told this observation is over.
            group.addTask {
                for await _ in interrupted { return }
            }

            // Whichever finishes first ends the observation, and takes the other with it. `cancelAll`
            // is what ends the reader's `for await` — which finishes a stream that never emitted again.
            // Discarded explicitly: `next()` is not `@discardableResult`.
            _ = await group.next()
            group.cancelAll()
        }
    }

    /// Stores an emission, unless this observation has already been replaced by a newer one.
    ///
    /// A separate main-actor method because the reader is a child task: it is not main-actor isolated,
    /// so the hop is explicit here rather than assumed.
    private func applyPresence(_ ids: Set<String>, generation: Int) {
        guard generation == presenceGeneration else { return }
        onlineMemberIds = ids
    }

    // MARK: Sharing

    /// Shares a flashcard set with the group, keeping the deck itself in the member's own store.
    func pin(_ deck: Deck, by me: String) async {
        await pin(referenceId: deck.id, kind: .deck, title: deck.title, by: me)
    }

    /// Shares an AI summary with the group, keeping the summary itself in the member's own store.
    func pin(_ summary: Summary, by me: String) async {
        await pin(referenceId: summary.id, kind: .summary, title: summary.title, by: me)
    }

    /// Records that a shared item is off the board, when this person may remove it.
    ///
    /// Gated on `StudyGroup.canRemove`: the sharer or the group's owner. The artefacts themselves are
    /// untouched — the board holds references — so this removes the group's copy of the pointer, not
    /// anybody's deck or summary.
    func unpin(_ resource: GroupResource, uid: String?, name: String) async {
        guard group?.canRemove(resource, uid: uid, named: name) == true else { return }
        await mutate { $0.resources.removeAll { $0.id == resource.id } }
    }

    /// Whether this person may remove this shared item.
    func canRemove(_ resource: GroupResource, uid: String?, name: String) -> Bool {
        group?.canRemove(resource, uid: uid, named: name) ?? false
    }

    // MARK: What may be shared

    /// Decks not already on the board, for the share sheet.
    ///
    /// A read through the store the app already keeps, filtered by what is already shared. Never a
    /// fabricated list — an unreadable store answers with an empty one, which the sheet renders as
    /// "nothing to pin".
    func availableDecks() async -> [Deck] {
        guard let group else { return [] }
        do {
            return try await decks.all().filter {
                !group.contains(resourceReferenceId: $0.id, kind: .deck)
            }
        } catch {
            self.error = AppError.from(error)
            return []
        }
    }

    /// Summaries not already pinned here, for the pin picker.
    func availableSummaries() async -> [Summary] {
        guard let group else { return [] }
        do {
            return try await summaries.all().filter {
                !group.contains(resourceReferenceId: $0.id, kind: .summary)
            }
        } catch {
            self.error = AppError.from(error)
            return []
        }
    }

    /// The one place a resource is added.
    ///
    /// A new kind reaches this rather than growing its own copy of the rules, so duplicate prevention
    /// and the `pinnedBy` stamp cannot be forgotten by one of them: the board records a REFERENCE, and
    /// sharing the same deck twice is the same mistake as sharing the same summary twice.
    private func pin(
        referenceId: String,
        kind: GroupResourceKind,
        title: String,
        by me: String
    ) async {
        await mutate { group in
            guard !group.contains(resourceReferenceId: referenceId, kind: kind) else { return }
            group.resources.append(
                GroupResource(kind: kind, referenceId: referenceId, title: title, pinnedBy: me)
            )
        }
    }

    // MARK: Exam countdown

    /// The exam card's heading, its date label and the "not set" line.
    ///
    /// The card's heading is `examCountdownLabel` up in the board-restyle block (the feature's own
    /// `group.examCountdown`, "Exam countdown"); the DATE row reuses F06's `plan.examDateLabel`
    /// ("Exam date"). Both read as they should, so only the sheet's field needed new wording.
    var examDateLabel: String { L10n.planExamDateLabel.string }
    var noExamTitle: String { L10n.planNoDeadline.string }

    /// "Exam or subject name" — the exam SHEET's field label.
    ///
    /// This used to be `L10n.planExamDatesHeading` ("When are your exams?"), borrowed from F06's plan
    /// catalogue, and the same string served BOTH the sheet's navigation title and the field's label.
    /// The question fit the title and not the field: the field takes the name of the exam or subject
    /// ("Database revision"), and the date has its own row underneath. Hence two feature-local keys —
    /// the title is the card's wording, the label asks for the name.
    var examNameLabel: String { GroupCopy.examNameLabel }

    /// "e.g. Database revision" — the example the field shows before anything is typed.
    var examNamePlaceholder: String { GroupCopy.examNamePlaceholder }

    /// Where the exam stands, from its own date.
    var examState: StudyGroup.ExamState { group?.examState() ?? .none }

    /// How long until the exam, as a phrase — "in 3 days", "2 weeks ago".
    ///
    /// A `RelativeDateTimeFormatter` rather than a hand-built "%d days": the formatter pluralises and
    /// localises every unit correctly, which a sentence assembled from a number and a noun cannot
    /// without a catalogue key per phrasing. It is the same helper the next-session line uses, so the
    /// two countdowns on this screen read the same way.
    func examRelativeText() -> String? {
        guard let examAt = group?.examAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: examAt, relativeTo: .now)
    }

    /// The exam's title, or `nil` when the group has none recorded.
    var examTitle: String? {
        let trimmed = group?.examTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Sets or replaces the group's exam.
    ///
    /// A blank title is stored as `nil` rather than an empty string, so "no title" is one value and the
    /// card cannot render a stray blank line.
    func setExam(title: String, at date: Date) async {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        await mutate { group in
            group.examTitle = trimmed.isEmpty ? nil : trimmed
            group.examAt = date
        }
    }

    /// Clears the exam. "No deadline" is a real state, not an error.
    func clearExam() async {
        await mutate { group in
            group.examTitle = nil
            group.examAt = nil
        }
    }

    // MARK: Unread chat

    /// Records that the signed-in student has now seen this group's chat.
    ///
    /// Called when the chat screen appears — the one moment the app genuinely knows the messages have been
    /// looked at. It writes a read position, so the indicator is derived from real evidence rather than
    /// being cleared on a timer or by opening the group.
    func markChatRead(uid: String?, name: String) async {
        await mutateKeepingOrder { $0.markChatRead(uid: uid, named: name) }
    }

    // MARK: Shared planner

    /// The group's tasks, open first — see `StudyGroup.orderedTasks`.
    var tasks: [GroupTask] { group?.orderedTasks ?? [] }
    var openTaskCount: Int { group?.openTasks.count ?? 0 }
    var completedTaskCount: Int { group?.completedTasks.count ?? 0 }
    var hasTasks: Bool { !(group?.tasks.isEmpty ?? true) }

    /// The planner's heading.
    ///
    /// Reused from F06's `plan.title` ("Study plan"): the catalogue has no `group.plan*` key — adding one is
    /// M1's lane (`Core/Localisation/`) — and those words are literally right for a shared study plan. M1
    /// should add the `group.`-scoped key and this should point at it.
    var plannerHeading: String { L10n.planTitle.string }

    /// The streak card's label and value.
    ///
    /// Reused from F07's `progress.streak` / `progress.streakValue` — the same words for the same idea, one
    /// lane over, for the same missing-key reason as `plannerHeading`.
    var streakLabel: String { L10n.progressStreak.string }
    func streakValueTitle(_ days: Int) -> String { L10n.progressStreakValue.string(days) }

    /// Adds a task to the group's planner.
    ///
    /// Any member may add: a planner only the owner could fill in would not be shared. The creator is
    /// recorded so `canDelete(_:uid:name:)` can tell whose work it is.
    func addTask(
        title: String,
        detail: String = "",
        dueAt: Date? = nil,
        byUid uid: String?,
        byName name: String
    ) async {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        await mutate { group in
            group.tasks.append(
                GroupTask(
                    title: trimmed,
                    detail: detail.trimmingCharacters(in: .whitespacesAndNewlines),
                    dueAt: dueAt,
                    createdByUid: uid,
                    createdByName: name
                )
            )
        }
    }

    /// Ticks a task off, or puts it back.
    ///
    /// Open to any member, deliberately: completing is the point of a shared planner, and gating it on the
    /// author would make it a personal list with extra steps. Reopening CLEARS the completion day, so the
    /// streak cannot rest on work that was taken back.
    func toggleTask(_ task: GroupTask, at moment: Date = .now) async {
        await mutate { group in
            guard let index = group.tasks.firstIndex(where: { $0.id == task.id }) else { return }
            group.tasks[index].setCompleted(!group.tasks[index].isCompleted, at: moment)
        }
    }

    /// Removes a task, when the signed-in student wrote it or owns the group.
    func removeTask(_ task: GroupTask, uid: String?, name: String) async {
        guard group?.canDelete(task, uid: uid, name: name) == true else { return }
        await mutate { group in
            group.tasks.removeAll { $0.id == task.id }
        }
    }

    /// Whether the signed-in student may delete this task.
    func canDelete(_ task: GroupTask, uid: String?, name: String) -> Bool {
        group?.canDelete(task, uid: uid, name: name) ?? false
    }

    /// The group's revision streak: consecutive days on which the group TALKED.
    ///
    /// Counted in days of discussion now — a private revision group is a conversation first — read from
    /// the message dates the board already holds, so this needs no extra store read and touches no chat
    /// file. The rule itself lives in `StudyGroup.discussionStreak(sentAt:from:calendar:)`, a pure
    /// function the tests drive directly.
    func revisionStreakDays(from now: Date = .now, calendar: Calendar = .current) -> Int {
        StudyGroup.discussionStreak(
            sentAt: group?.messages.map(\.sentAt) ?? [],
            from: now,
            calendar: calendar
        )
    }

    /// Whether the signed-in student may delete this group — the owner, and nobody else.
    func canManage(uid: String?, name: String) -> Bool {
        group?.isHost(uid: uid, named: name) ?? false
    }

    /// Whether this person may leave — a member who is not the owner.
    func canLeave(uid: String?, name: String) -> Bool {
        group?.canLeave(uid: uid, named: name) ?? false
    }

    /// Deletes the group — and with it everything the group owns.
    ///
    /// ONE call, because the deletion IS the cascade: the chat messages, the pinned resources, the
    /// planner's tasks and every read marker all live ON the group record, so removing the record
    /// leaves none of them behind for anyone. Presence is read from this same store
    /// (`StoredPresenceProvider`), so it goes with the record too — there is no second place holding
    /// a member's dots, a message or a pin.
    ///
    /// Gated on ownership, so a member cannot delete the group out from under its owner.
    ///
    /// - Returns: `true` when the group was removed, so the screen can pop.
    @discardableResult
    func deleteGroup(uid: String?, name: String) async -> Bool {
        guard canManage(uid: uid, name: name), let group else { return false }
        do {
            try await store.delete(id: group.id)
            state = .empty
            return true
        } catch {
            self.error = AppError.from(error)
            return false
        }
    }

    /// Leaves the group, freeing this member's seat.
    ///
    /// Refused for the owner — see `StudyGroup.canLeave` — and refused for someone who is not a
    /// member at all, so the call cannot be a way to edit a group the student has no part in.
    ///
    /// - Returns: `true` when the membership was removed, so the screen can pop.
    @discardableResult
    func leave(uid: String?, name: String) async -> Bool {
        guard canLeave(uid: uid, name: name), let group else { return false }
        do {
            try await store.add(group.removingMember(uid: uid, named: name))
            state = .empty
            return true
        } catch {
            self.error = AppError.from(error)
            return false
        }
    }

    // MARK: Appearance

    /// Saves the owner's name, icon and colour in one write, so the sheet cannot half-apply.
    ///
    /// The name goes through `StudyGroup.normalisedName` — the SAME rule the create sheet uses — and an
    /// empty name is REFUSED rather than stored, so a group can never lose its name to a stray
    /// backspace. Gated on ownership: a member cannot rename the group out from under its owner.
    ///
    /// - Returns: `true` when the change was stored, so the sheet can close.
    @discardableResult
    func setAppearance(
        name newName: String,
        iconName: String?,
        colorName: String?,
        byUid uid: String?,
        byName name: String
    ) async -> Bool {
        guard canManage(uid: uid, name: name),
              let trimmed = StudyGroup.normalisedName(newName),
              var group else { return false }

        group.name = trimmed
        group.iconName = iconName
        group.colorName = colorName
        group.updatedAt = .now

        do {
            try await store.add(group)
            state = .loaded(group)
            return true
        } catch {
            self.error = AppError.from(error)
            return false
        }
    }

    // MARK: Mutation

    private func mutate(_ change: (inout StudyGroup) -> Void) async {
        await mutate(change, bumpsUpdatedAt: true)
    }

    /// Applies a change and persists it WITHOUT moving the group's `updatedAt`.
    ///
    /// Reading the chat changes the group RECORD but not the group, and `updatedAt` is what orders the
    /// list — bumping it would shuffle the student's groups every time they opened a chat.
    private func mutateKeepingOrder(_ change: (inout StudyGroup) -> Void) async {
        await mutate(change, bumpsUpdatedAt: false)
    }

    private func mutate(_ change: (inout StudyGroup) -> Void, bumpsUpdatedAt: Bool) async {
        guard var group else { return }
        change(&group)
        if bumpsUpdatedAt { group.updatedAt = .now }
        do {
            try await store.add(group)
            state = .loaded(group)
        } catch {
            self.error = AppError.from(error)
        }
    }
}