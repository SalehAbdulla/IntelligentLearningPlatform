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
    private let materials: any MaterialStore

    /// The three other artefact stores the board can pin from.
    ///
    /// Read-only seams: F09 adds a REFERENCE to the group and never writes to another feature's store,
    /// so M2's data stays M2's. They are defaulted so every existing construction — the board's own
    /// initialiser, a test, a preview — keeps compiling; a caller that has the real stores passes them
    /// and the pin sheet offers that kind.
    private let decks: any DeckStore
    private let summaries: any SummaryStore
    private let quizzes: any QuizStore

    /// Where the member dots get their answer. Optional at the call site and defaulted from the store
    /// above, so an existing call site keeps the behaviour it had and a test — or a future realtime
    /// source — passes its own.
    private let presence: any PresenceProvider

    /// The ids the provider last reported online. Empty until it has spoken, which the UI renders the
    /// same way it renders "nobody online": no dot lit.
    private(set) var onlineMemberIds: Set<String> = []

    /// Which observation owns `onlineMemberIds`. Only the newest one writes; an older one may still be
    /// awaiting its cancellation for a moment while the switch happens.
    private var presenceGeneration = 0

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

    init(
        groupId: String,
        store: any GroupStore,
        materials: any MaterialStore,
        decks: any DeckStore = InMemoryDeckStore(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        quizzes: any QuizStore = InMemoryQuizStore(),
        presence: (any PresenceProvider)? = nil
    ) {
        self.groupId = groupId
        self.store = store
        self.materials = materials
        self.decks = decks
        self.summaries = summaries
        self.quizzes = quizzes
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

    /// Whether the signed-in student owns this group — and so hosts its quizzes.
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
    var startQuizTitle: String { L10n.groupStartQuiz.string }
    var liveNowTitle: String { L10n.groupLiveNow.string }

    func memberCountTitle(_ count: Int) -> String { L10n.groupMemberCount.string(count) }
    func onlineTitle(_ count: Int) -> String { L10n.groupPresenceOnline.string(count) }

    // MARK: Loading

    func load() async {
        state = .loading
        error = nil
        do {
            guard let group = try await store.group(id: groupId) else {
                let notFound = AppError.from(GroupError.storageFailed)
                error = notFound
                state = .failed(notFound)
                return
            }
            state = .loaded(group)
        } catch {
            let appError = AppError.from(error)
            self.error = appError
            state = .failed(appError)
        }
    }

    /// Materials not already pinned here, for the pin picker.
    func availableMaterials() async -> [Material] {
        guard let group else { return [] }
        do {
            return try await materials.all().filter {
                !group.contains(resourceReferenceId: $0.id, kind: .material)
            }
        } catch {
            self.error = AppError.from(error)
            return []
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

    // MARK: Actions

    func pin(_ material: Material, by me: String, uid: String? = nil) async {
        await mutate { group in
            guard !group.contains(resourceReferenceId: material.id, kind: .material) else { return }
            group.resources.append(
                GroupResource(
                    kind: .material,
                    referenceId: material.id,
                    title: material.title,
                    pinnedBy: me,
                    sharedByUID: uid
                )
            )
        }
    }

    func unpin(_ resource: GroupResource) async {
        await mutate { $0.resources.removeAll { $0.id == resource.id } }
    }

    // MARK: The board takes every kind of artefact, not only materials

    /// Decks not already pinned here, for the pin picker.
    ///
    /// Same shape as `availableMaterials()`: a read through the store the app already keeps, filtered
    /// by what is already on the board. Never a fabricated list — an unreadable store answers with an
    /// empty one, which the sheet renders as "nothing to pin".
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

    /// Quizzes not already pinned here, for the pin picker.
    func availableQuizzes() async -> [Quiz] {
        guard let group else { return [] }
        do {
            return try await quizzes.all().filter {
                !group.contains(resourceReferenceId: $0.id, kind: .quiz)
            }
        } catch {
            self.error = AppError.from(error)
            return []
        }
    }

    /// Pins a deck, keeping the deck itself in the flashcard store.
    func pin(_ deck: Deck, by me: String, uid: String? = nil) async {
        await pin(referenceId: deck.id, kind: .deck, title: deck.title, by: me, uid: uid)
    }

    /// Pins a summary, keeping the summary itself in the summary store.
    func pin(_ summary: Summary, by me: String, uid: String? = nil) async {
        await pin(referenceId: summary.id, kind: .summary, title: summary.title, by: me, uid: uid)
    }

    /// Pins a quiz, keeping the quiz itself in the quiz store.
    func pin(_ quiz: Quiz, by me: String, uid: String? = nil) async {
        await pin(referenceId: quiz.id, kind: .quiz, title: quiz.title, by: me, uid: uid)
    }

    /// The one place a resource is added.
    ///
    /// A new kind reaches this rather than growing its own copy of the rules, so duplicate prevention
    /// and the `pinnedBy` stamp cannot be forgotten by one of them: the board records a REFERENCE, and
    /// pinning the same deck twice is the same mistake as pinning the same material twice.
    private func pin(
        referenceId: String,
        kind: GroupResourceKind,
        title: String,
        by me: String,
        uid: String? = nil
    ) async {
        await mutate { group in
            guard !group.contains(resourceReferenceId: referenceId, kind: kind) else { return }
            group.resources.append(
                GroupResource(
                    kind: kind,
                    referenceId: referenceId,
                    title: title,
                    pinnedBy: me,
                    sharedByUID: uid
                )
            )
        }
    }

    // MARK: Ratings

    /// Whether this person may leave a star rating on `resource`.
    ///
    /// FOUR REFUSALS, each an honest answer rather than an error: no uid (the app cannot prove who they
    /// are), a uid that is not a member of this group, an item with no recorded sharer (there is no
    /// quorum to reach), and the sharer's own item — you do not rate what you pinned. The name is never
    /// consulted: a display name is not an identity, which is the same rule the rest of the board keeps.
    func canRate(_ resource: GroupResource, uid: String?) -> Bool {
        guard let uid else { return false }
        guard let sharedByUID = resource.sharedByUID, uid != sharedByUID else { return false }
        return members.contains { $0.matches(uid: uid) }
    }

    /// The stars this person gave `resource`, or `nil` if they have not rated it — what fills the row.
    func myRating(_ resource: GroupResource, uid: String?) -> Int? {
        guard let uid else { return nil }
        return RatingRules.rating(of: resource, by: uid)
    }

    /// How many raters the item needs before its average may be shown.
    func quorum(_ resource: GroupResource) -> Int {
        guard let group else { return 0 }
        return RatingRules.quorum(of: resource, in: group)
    }

    /// How many people have rated the item.
    func raterCount(_ resource: GroupResource) -> Int {
        RatingRules.raterCount(of: resource)
    }

    /// The item's average stars, or `nil` when nobody has rated it.
    func averageRating(_ resource: GroupResource) -> Double? {
        RatingRules.averageRating(of: resource)
    }

    /// Whether the board shows the hidden line instead of the average: fewer raters than the quorum, or
    /// no ratings at all (there is no mean of nothing to show).
    func isRatingHidden(_ resource: GroupResource) -> Bool {
        averageRating(resource) == nil || raterCount(resource) < quorum(resource)
    }

    /// The line under the stars — the hidden count below the quorum, the average at or above it.
    ///
    /// The average is one decimal place, formatted for the device's locale rather than assembled from a
    /// `String(format:)`, so a comma decimal separator is rendered correctly wherever the app runs.
    func ratingSummaryTitle(_ resource: GroupResource) -> String {
        let count = raterCount(resource)
        guard !isRatingHidden(resource), let average = averageRating(resource) else {
            return L10n.groupRatingHidden.string(count, quorum(resource))
        }
        return L10n.groupRatingAverage.string(averageText(average), count)
    }

    /// The accessibility label for one star button — "3 of 5 stars".
    func ratingStarLabel(_ star: Int) -> String {
        L10n.groupRatingStar.string(star)
    }

    /// Records `stars` from `uid`, replacing any rating they already left.
    ///
    /// A no-op unless `canRate` allows it, so the four refusals cannot be bypassed by a caller that
    /// forgets to gate the button. The stars are clamped to 1–5 on the way in — the one seam every
    /// rating passes through — and the write goes through `mutateKeepingOrder`, because a rating must
    /// not reorder the board.
    func rate(_ resource: GroupResource, stars: Int, uid: String?) async {
        guard let uid, canRate(resource, uid: uid) else { return }
        let stars = RatingRules.clamp(stars)
        await mutateKeepingOrder { board in
            guard let index = board.resources.firstIndex(where: { $0.id == resource.id }) else { return }
            var ratings = board.resources[index].ratings ?? []
            let rating = ResourceRating(raterUID: uid, stars: stars)
            if let existing = ratings.firstIndex(where: { $0.raterUID == uid }) {
                ratings[existing] = rating
            } else {
                ratings.append(rating)
            }
            board.resources[index].ratings = ratings
        }
    }

    /// A mean rendered to one decimal place, in the device's locale.
    private func averageText(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    // MARK: Exam countdown

    /// The exam card's heading, its date label and the "not set" line.
    ///
    /// Reused from F06's plan keys — `plan.examDatesHeading`, `plan.examDateLabel` and
    /// `plan.noDeadline` — because the shared catalogue has no `group.exam*` keys and adding them is
    /// M1's lane (`Core/Localisation/`). M3's plan wizard took the same route for the same reason and
    /// left a note asking M1 for the word "exam"; this is that same note, one lane over.
    var examHeading: String { L10n.planExamDatesHeading.string }
    var examDateLabel: String { L10n.planExamDateLabel.string }
    var noExamTitle: String { L10n.planNoDeadline.string }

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

    /// The group's revision streak: consecutive days with a completed shared task.
    ///
    /// Derived from the planner's real completion days — never from chat, presence or a made-up number.
    func revisionStreakDays(from now: Date = .now, calendar: Calendar = .current) -> Int {
        group?.revisionStreakDays(from: now, calendar: calendar) ?? 0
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