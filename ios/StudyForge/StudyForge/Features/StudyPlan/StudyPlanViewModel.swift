//
//  StudyPlanViewModel.swift
//  StudyForge
//
//  Presentation logic for F06's week view — the latest plan, its sessions grouped by day, and the
//  mark-done / skip / re-plan actions.
//

import Foundation

@MainActor
@Observable
final class StudyPlanViewModel {

    private(set) var state: LoadState<StudyPlan> = .idle

    /// What the most recent load could NOT read (FIX-06).
    ///
    /// Held BESIDE `state` rather than folded into it, because a partial load is still a usable
    /// week: the readable plans are shown, and the difference is that the screen must not present
    /// figures as complete. `StudyPlanLoadNotice.isBlocking` is the single place that rule is
    /// answered, so the view asks rather than deciding for itself.
    ///
    /// Reset on every load: a notice from an earlier read must never outlive the read that replaced
    /// it, or a screen would warn about a plan the student has since re-created.
    private(set) var loadNotice = StudyPlanLoadNotice()

    private let store: any StudyPlanStore

    /// The re-plan clock. Injected so tests can pin time instead of reading the machine clock —
    /// the house rule: never assert on `Date.now` (CONTRIBUTING §7).
    private let now: () -> Date

    /// The calendar every date-level calculation runs against.
    ///
    /// Injected for the same reason `now` is: a pinned week, a DST boundary and a `firstWeekday` that
    /// is not Monday are all impossible to assert against the device's changing settings. The week
    /// projection, the day the student picks and the week arithmetic ALL read this one value, so they
    /// cannot disagree about which day is which.
    private let calendar: Calendar

    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.store = store
        self.now = now
        self.calendar = calendar
        self.displayedWeekStart = StudyWeekProjector.startOfWeek(containing: now(), calendar: calendar)
    }

    // MARK: Calendar state (G06)

    /// The first day of the week on screen, at the start of that day.
    ///
    /// ONE source of truth for "which week am I looking at". A second copy on the view would let the
    /// date strip and the time grid name different weeks after a boundary step — the defect this
    /// property exists to make impossible.
    private(set) var displayedWeekStart: Date

    /// The day the student tapped, at the start of that day, or `nil` while nothing is picked.
    ///
    /// `nil` on launch, deliberately: the week opens with TODAY ringed (`StudyWeekDay.isToday`) and
    /// nothing selected, so no day is pre-expanded and no navigation is pre-armed. A selection happens
    /// only from an explicit tap.
    ///
    /// NAMED AND SHAPED TO MATCH THE MONTH SCREEN (PR #175). That branch adds `selectedDate: Date?` to
    /// this same type with the same semantics; integrating the two must keep ONE property, not two.
    /// Recorded in `research/testing/F06-tasbeeh.md`.
    private(set) var selectedDate: Date?

    /// The week on screen, projected from the live plan — the value `StudyPlanWeekView` draws.
    var week: StudyWeek {
        StudyWeekProjector.project(
            weekContaining: displayedWeekStart,
            plan: plan,
            selected: selectedDate,
            now: now(),
            calendar: calendar
        )
    }

    /// Records the day the student tapped, and moves EVERY period that shows it.
    ///
    /// THE WEEK NOW FOLLOWS THE SELECTION (corrected 2 Dec 2026) — this is the G06 ⇄ G07 integration
    /// component that can be completed on this side.
    ///
    /// It used to set `selectedDate` alone. On the week screen that was invisible, because the only day a
    /// student could tap was in the visible strip. It stops being invisible the moment G07's month grid is
    /// integrated: its rule (tapping a cell in an adjacent month opens that month) calls this method with a
    /// day that is NOT in the current week, and the week strip would then show a week that does not contain
    /// the day marked as selected — one tap, two contradictory answers.
    ///
    /// The fix is the union of the two branches' rules rather than a replacement of either: the selected day
    /// moves the week AND (once the month screen is merged) the month. There is still ONE `selectedDate`;
    /// `StudyPlanViewModel` deliberately does not gain a second, week-scoped selection.
    func selectDate(_ date: Date) {
        let day = calendar.startOfDay(for: date)
        selectedDate = day
        displayedWeekStart = StudyWeekProjector.startOfWeek(containing: day, calendar: calendar)
    }

    /// Steps the calendar by whole weeks, clamped nowhere: a plan can be looked at in any week, and
    /// refusing to move past the deadline would hide the sessions an exam clamp put there.
    func advanceWeek(by weeks: Int) {
        displayedWeekStart = StudyWeekProjector.weekStart(
            byAdding: weeks,
            to: displayedWeekStart,
            calendar: calendar
        )
    }

    /// Returns the strip to the week that contains today, keeping any selection.
    func returnToThisWeek() {
        displayedWeekStart = StudyWeekProjector.startOfWeek(containing: now(), calendar: calendar)
    }

    /// Whether the strip is already showing the current week — the "This week" title's own state.
    var isShowingCurrentWeek: Bool {
        displayedWeekStart == StudyWeekProjector.startOfWeek(containing: now(), calendar: calendar)
    }

    // MARK: Re-plan outcome (G09)

    /// What the most recent re-plan did.
    ///
    /// `insufficientCapacity` means NOTHING was saved: the plan on disk is byte-for-byte what it
    /// was, and the view shows the existing error banner (`.server(reference:
    /// "replan-insufficient-capacity")`) rather than a silently reduced schedule.
    enum ReplanOutcome: Equatable {
        case saved
        case insufficientCapacity
    }

    private(set) var lastReplanOutcome: ReplanOutcome?

    // MARK: Derived

    var plan: StudyPlan? { state.value }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// Whether the loaded week must NOT be presented as complete (FIX-06).
    ///
    /// True when a PLAN could not be read: the sessions it holds are unknown, so any total the
    /// screen shows (minutes, "3 of 4 done", adherence) would be a claim about a plan the app could
    /// not see. An unreadable SESSION is narrower — the week is known apart from that block — so it
    /// is warned about without suppressing the rest.
    var isLoadIncomplete: Bool { loadNotice.isBlocking }

    /// The sentence the week view shows when `loadNotice` is not empty.
    ///
    /// Empty when there is nothing to say, so the view can test the string rather than reach into the
    /// notice's fields — one decision, made once.
    var loadNoticeMessage: String { loadNotice.studentMessage }

    /// Sessions grouped by day, ascending, each group ordered by start time.
    var sessionsByDay: [(day: Date, sessions: [StudySession])] {
        guard let plan else { return [] }
        let grouped = Dictionary(grouping: plan.sessions) {
            Calendar.current.startOfDay(for: $0.scheduledAt)
        }
        return grouped.keys.sorted().map { day in
            (day, (grouped[day] ?? []).sorted { $0.scheduledAt < $1.scheduledAt })
        }
    }

    // MARK: Copy

    var title: String { L10n.planTitle.string }
    var emptyTitle: String { L10n.planEmptyTitle.string }
    var emptyBody: String { L10n.planEmptyBody.string }
    var newPlanTitle: String { L10n.planNewPlan.string }
    var weekHeading: String { L10n.planWeekHeading.string }
    var noSessionsTitle: String { L10n.planNoSessions.string }
    var markDoneTitle: String { L10n.planMarkDone.string }
    var skipTitle: String { L10n.planSkip.string }
    var replanTitle: String { L10n.planReplan.string }

    // MARK: Session detail (G08)

    var sessionDetailTitle: String { L10n.planSessionDetail.string }
    var durationLabel: String { L10n.planDuration.string }
    var scheduledLabel: String { L10n.planScheduledFor.string }
    var statusLabel: String { L10n.planStatusLabel.string }
    var startedLabel: String { L10n.planStarted.string }
    var startNowTitle: String { L10n.planStartNow.string }
    var rescheduleTitle: String { L10n.planReschedule.string }
    var inProgressTitle: String { L10n.planInProgress.string }

    func statusTitle(_ status: StudySessionStatus) -> String {
        switch status {
        case .pending: L10n.planStatusPending.string
        case .completed: L10n.planStatusCompleted.string
        case .skipped: L10n.planStatusSkipped.string
        }
    }

    func durationTitle(_ minutes: Int) -> String { L10n.planMinutes.string(minutes) }

    /// One session by id, re-read from the plan so the sheet reflects live state after an action.
    func session(id: String) -> StudySession? {
        plan?.sessions.first { $0.id == id }
    }

    /// The detail sheet's summary lines, built here so the view only draws them — the same split
    /// `SFDetailRow` documents.
    func detailRows(for session: StudySession) -> [DetailRow] {
        var rows: [DetailRow] = [
            DetailRow(id: "duration", label: durationLabel, value: durationTitle(session.estimatedMinutes)),
            DetailRow(
                id: "scheduled",
                label: scheduledLabel,
                value: session.scheduledAt.formatted(date: .abbreviated, time: .shortened)
            ),
            DetailRow(id: "status", label: statusLabel, value: statusTitle(session.status)),
        ]
        if let started = session.startedAt {
            rows.append(DetailRow(
                id: "started",
                label: startedLabel,
                value: started.formatted(date: .omitted, time: .shortened)
            ))
        }
        return rows
    }

    // MARK: Actions

    /// Loads the most recently updated plan, and reports what could not be read.
    func load() async {
        state = .loading
        do {
            // ONE call, so the plans and the unreadable records cannot come from different reads.
            // `all()` then `loadIssues()` would be two reads, and a concurrent write, an account
            // switch or a stale callback landing between them would pair THIS week with ANOTHER
            // read's problems — a warning about the wrong plan is worse than no warning at all.
            let result = try await store.loadAll()
            loadNotice = StudyPlanLoadNotice(issues: result.issues)
            state = result.plans.first.map { .loaded($0) } ?? .empty
        } catch {
            // A failed load makes no claim about partial reads, so a previous notice is CLEARED
            // rather than left standing beside an error it does not describe.
            loadNotice = StudyPlanLoadNotice()
            state = .failed(AppError.from(error))
        }
    }

    func markDone(_ session: StudySession) async {
        await setStatus(.completed, for: session)
    }

    func skip(_ session: StudySession) async {
        await setStatus(.skipped, for: session)
    }

    /// Marks a session as begun.
    ///
    /// A separate fact from `status`: the student has started, and has not yet said they finished.
    /// Idempotent — starting an already-started session leaves the original time alone rather than
    /// resetting the clock every time the sheet is opened.
    func start(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        guard plan.sessions[index].startedAt == nil else { return }
        // THROUGH THE GUARDED TRANSITION, NOT THE PROPERTY (FIX-03). A session whose stored status
        // came from a newer build is read-only; assigning `startedAt` directly would look like a
        // success and then persist a plan that still says "missed".
        guard applyTransition(to: &plan, at: index, { try $0.start(at: .now) }) else { return }
        plan.updatedAt = .now
        await persist(plan)
    }

    /// Moves a session to the same time the next day, back to pending.
    ///
    /// A deterministic one-day push rather than a re-solve: the design's Reschedule is a
    /// per-session nudge, and re-solving the week would move sessions the student did not ask to
    /// move — that is what Re-plan is for. The started marker is cleared, because a session moved
    /// to another day has not been started on the new one.
    func reschedule(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        let nextDay = Calendar.current
            .date(byAdding: .day, value: 1, to: session.scheduledAt) ?? session.scheduledAt
        // `reschedule(to:)` moves the session, clears the start, and refuses a session that is no
        // longer pending — so a completed or skipped session cannot have its learning evidence
        // erased by a drag (FD-11). The refusal is published rather than swallowed.
        guard applyTransition(to: &plan, at: index, { try $0.reschedule(to: nextDay) }) else { return }
        plan.updatedAt = .now
        await persist(plan)
    }

    /// Re-plans the week WITHOUT erasing what the student already did (G09).
    ///
    /// HISTORY-FREE PLANS KEEP THE PRE-G09 CONTRACT (Option A): when the stored plan has nothing
    /// to protect — no completed, no skipped, no in-progress session, only never-started
    /// placeholders — the re-plan regenerates the WHOLE week from `StudyPlanner.schedule`, exactly
    /// as every re-plan did before G09. There is no history to erase, so the preservation rules
    /// below (written solely to protect history) do not apply, and a stale placeholder count is
    /// corrected back to the planner's full schedule — one placeholder in, a whole week out. Pinned
    /// by `replanRegenerates` (StudyPlanViewModelTests) and by test #13 of this change's suite.
    ///
    /// THREE GROUPS, ONE INVARIANT — plans that carry history:
    /// - `completed` and `skipped` sessions are history — ids, times and statuses stay untouched;
    /// - an in-progress session (`.pending` with `startedAt`) is the student's live state — kept too;
    /// - only pending, NEVER-started sessions are re-placed, so the total count can neither grow
    ///   nor shrink (`preserved + target == sessions.count`).
    ///
    /// WHY TWO PASSES AND AN EXACT-COUNT GUARD
    /// `StudyPlanner.schedule` returns a pool sized from weeklyHours, and preserved sessions can sit
    /// exactly where that pool wants to place new ones (two subjects share a slot; exam clamping
    /// moves sessions off the plain grid). Pass 1 fills the target from a normal pool. If too many
    /// candidates collide, ONE bounded second pass uses a pool sized `target + 2×preserved` — enough
    /// for every app-generated schedule, deliberately NOT claimed as a proof for all inputs. If even
    /// that cannot yield the exact target, nothing is saved: a reduced plan must never be written
    /// silently. The student sees the app's existing error banner and the store keeps the original
    /// plan; tapping "Try again" reloads it unchanged.
    func replan() async {
        guard var plan else { return }

        let preserved = plan.sessions.filter { $0.status != .pending || $0.startedAt != nil }

        // Option A (approved compatibility carve-out): no history anywhere → the pre-G09
        // contract. Regenerate the entire week from a fresh planner run; nothing is "erased"
        // because nothing here was ever done, and a stale placeholder count (one leftover
        // session where the planner wants a full week) is corrected rather than preserved.
        // Outcome follows the same rule as every other exit path: `.saved` is claimed only
        // after the store accepted the write.
        if preserved.isEmpty {
            let clock = now()
            plan.sessions = StudyPlanner.schedule(plan.input, now: clock)
            plan.updatedAt = clock
            lastReplanOutcome = nil
            await persist(plan)
            if case .loaded = state { lastReplanOutcome = .saved }
            return
        }

        let target = plan.sessions.count - preserved.count

        // Nothing left to re-place: the plan is all history (completed/skipped) or live
        // (in-progress). Still save, exactly as re-plan always did, so the action has an effect.
        if target == 0 {
            plan.updatedAt = now()
            // Success is only claimed once the store accepted the write: `persist` reports
            // failures through state, so a stale `.saved` must never survive a rejected save.
            lastReplanOutcome = nil
            await persist(plan)
            if case .loaded = state { lastReplanOutcome = .saved }
            return
        }

        let clock = now()
        var eligible = candidates(
            from: StudyPlanner.schedule(plan.input, now: clock),
            avoiding: preserved
        )

        if eligible.count < target {
            // The single bounded second pass: size the pool for the worst observed collision
            // pattern (each preserved session may claim up to two candidate slots).
            let minutes = plan.input.intensity.sessionMinutes
            let requiredPool = target + 2 * preserved.count
            var expanded = plan.input
            expanded.weeklyHours = (requiredPool * minutes + 59) / 60   // ceil to whole hours
            eligible = candidates(
                from: StudyPlanner.schedule(expanded, now: clock),
                avoiding: preserved
            )
        }

        guard eligible.count >= target else {
            // Exact count unachievable → fail VISIBLY and save NOTHING. The store is not
            // touched, so every original session, id, status, timestamp and `updatedAt`
            // survive exactly as they were.
            lastReplanOutcome = .insufficientCapacity
            state = .failed(.server(reference: "replan-insufficient-capacity"))
            return
        }

        plan.sessions = preserved + Array(eligible.prefix(target))
        plan.updatedAt = clock
        // Same rule as the no-op path above: `.saved` only after the store accepted the write.
        lastReplanOutcome = nil
        await persist(plan)
        if case .loaded = state { lastReplanOutcome = .saved }
    }

    // MARK: G09 — propose → preview → confirm

    /// What the re-plan preview sheet is doing right now.
    ///
    /// ONE state value rather than four booleans, so "applying" cannot coexist with "failed" and the
    /// sheet has exactly one thing to render. `Equatable` because a test asserts the sequence.
    enum ReplanPreviewPhase: Equatable {

        /// Nothing requested; the sheet is not shown.
        case idle

        /// A proposal is on screen and nothing has been written.
        case preview(ReplanProposal)

        /// The week would come out identical — the sheet says so and offers no Accept.
        case unchanged(ReplanProposal)

        /// The re-plan cannot place every session. Nothing may be written.
        case insufficientCapacity(ReplanProposal)

        /// Accept was pressed and the write is in flight. Blocks a second Accept.
        case applying(ReplanProposal)
    }

    private(set) var replanPreview: ReplanPreviewPhase = .idle

    /// The most recent confirmation attempt's failure, or `nil`.
    ///
    /// Held SEPARATELY from `state` so a failed re-plan shows inside the preview sheet (where the
    /// decision was made) and does not replace the week behind it with an error screen. The stored plan
    /// is untouched on every failure path.
    private(set) var replanPreviewError: AppError?

    /// Whether the preview sheet is on screen. Bound by the view to the phase, so dismissal cannot
    /// leave a proposal in flight.
    var isReplanPreviewPresented: Bool {
        get { replanPreview != .idle }
        set { if !newValue { cancelReplan() } }
    }

    /// Computes a proposal WITHOUT writing anything, and opens the preview.
    ///
    /// This is the step `replan()` skips. Splitting them is the whole point of G09: the student must be
    /// able to change their mind, and `replan()` commits in the same breath it decides.
    ///
    /// - Parameter request: WHICH sessions to re-plan. The default is the whole week, so the toolbar's
    ///   action is unchanged. A targeted request — the days the student is looking at, one subject
    ///   F07 has flagged, or an explicit list of sessions — re-places only those and leaves every
    ///   other session on the plan exactly where it is. Both kinds go through the SAME
    ///   propose → preview → confirm → revalidate → write-once path; nothing about the write changes.
    func beginReplan(_ request: ReplanRequest = .wholePlan) {
        guard let plan, replanPreview == .idle else { return }
        replanPreviewError = nil
        replanStaleRejected = false

        switch ReplanProposer.assess(current: plan, now: now(), calendar: calendar, request: request) {
        case .ready(let proposal):
            replanPreview = .preview(proposal)
        case .unchanged(let proposal):
            replanPreview = .unchanged(proposal)
        case .insufficientCapacity(let proposal):
            replanPreview = .insufficientCapacity(proposal)
        }
    }

    /// Whether the last Accept was refused because the plan had moved on underneath the preview.
    ///
    /// Set instead of writing anything, and cleared by `beginReplan()`. The sheet uses it to stop
    /// presenting the refreshed comparison as though the student had already approved it: they are
    /// looking at a NEW proposal and must confirm again.
    private(set) var replanStaleRejected = false

    /// The plan as the STORE holds it right now, or `nil` when it cannot be read.
    ///
    /// WHY RE-READ RATHER THAN TRUST `plan` (corrected 2 Dec 2026)
    /// ----------------------------------------------------------
    /// `plan` is the last value THIS screen saw. Another surface can have written since — a completion
    /// tapped in the detail sheet, a reschedule, a second re-plan from elsewhere — and the two are not
    /// synchronised. Revalidating a proposal or a draft against the in-memory copy would therefore pass
    /// on evidence that is known to be out of date, and the write would then overwrite whatever landed
    /// in between. Re-reading makes the check answer the question it claims to answer: "is this still
    /// true of the document I am about to replace?"
    ///
    /// A read failure returns `nil`, and every caller treats that as a refusal. Failing closed is the
    /// only safe direction: without the current document there is nothing to verify against, and a
    /// write based on an unverified assumption is exactly what the revalidation exists to prevent.
    ///
    /// - Parameter id: the plan whose live state is wanted. Looked up by id so a store holding several
    ///   plans cannot hand back the wrong one; `all()` is the fallback for the loaded plan's own id.
    private func latestStoredPlan(id: String?) async -> StudyPlan? {
        guard let id else { return nil }
        if let exact = try? await store.plan(id: id) { return exact }
        return (try? await store.all())?.first { $0.id == id }
    }

    /// Applies the previewed proposal, after revalidating it against the plan ON DISK.
    ///
    /// THE ORDER IS THE CONTRACT: re-read → revalidate → rebuild → write → reload.
    ///
    /// 1. **Duplicate confirmation is refused**, not merely discouraged. `replanPreview` moves to
    ///    `.applying`, so a second tap finds no `.preview` case and returns. The button is also
    ///    disabled, but the guard is what makes it true.
    /// 2. **Revalidation reads the store**, not `plan`. A proposal is dropped when the stored document
    ///    has moved on — identity, fingerprint, preserved history and collisions are all re-checked
    ///    (`ReplanProposal.revalidated(against:)`). A failed READ is also a refusal.
    /// 3. **A stale proposal is replaced, not applied.** The comparison is recomputed from the live plan
    ///    and shown again, un-confirmed, with `replanStaleRejected` set. That is the only outcome that is
    ///    both honest and useful: the student sees the true current comparison and still has to accept.
    /// 4. **The plan written is the plan previewed**: `proposal.confirmed(now:)` rebuilds it from the
    ///    proposal's own baseline, so nothing is re-planned between the preview and the write.
    /// 5. **A refused write leaves the original plan in place.** `store.add` either succeeds or throws,
    ///    and `state` keeps the last loaded plan on the failure path.
    ///
    /// WHAT ATOMIC REPLACEMENT DOES AND DOES NOT BUY (recorded so nobody over-claims it)
    /// -------------------------------------------------------------------------------
    /// `FileStudyPlanStore` writes with `.atomic`, which guarantees a reader never sees a TORN file. It
    /// does **not** make a read-modify-write transactional: two writers that both read, both validate and
    /// both write will both succeed, and the second silently replaces the first. Step 2 narrows that
    /// window to the width of one write and makes the loser VISIBLE (`replanStaleRejected`), but it does
    /// not eliminate it, and this type does not claim to. Closing it properly needs a version check or a
    /// write lock in `StudyPlanStore` — a change to a protocol the owner's `AppContainer` also wires,
    /// so it is recorded as a limitation rather than invented here.
    func confirmReplan() async {
        guard case .preview(let proposal) = replanPreview else { return }
        guard let inMemory = plan else { return }

        replanPreview = .applying(proposal)
        replanPreviewError = nil

        // The stored document, not the screen's copy. A read failure refuses.
        guard let live = await latestStoredPlan(id: inMemory.id) else {
            replanPreview = .preview(proposal)
            replanPreviewError = .server(reference: "study-plan-store-failed")
            lastReplanOutcome = nil
            return
        }

        guard let valid = proposal.revalidated(against: live, calendar: calendar) else {
            // Stale. Nothing is written and the week is untouched; the comparison is rebuilt from the
            // live plan so the student is never shown numbers about a plan that has moved.
            replanStaleRejected = true
            replanPreview = .idle
            state = .loaded(live)
            beginReplan()
            return
        }

        let confirmed = valid.confirmed(now: now())
        let wrote = await persist(confirmed)

        if wrote {
            replanPreview = .idle
            replanStaleRejected = false
            lastReplanOutcome = .saved
        } else {
            // The store refused. Keep the sheet open with the reason and the plan untouched, so the
            // student can retry or keep the current plan without losing their place.
            replanPreview = .preview(proposal)
            replanPreviewError = error
            lastReplanOutcome = nil
        }
    }

    /// "Keep current plan" / dismiss: nothing written, nothing changed.
    func cancelReplan() {
        // A write already in flight is left alone, so its result is still reported.
        if case .applying = replanPreview { return }
        replanPreview = .idle
        replanPreviewError = nil
        replanStaleRejected = false
    }

    // MARK: S05 — add a session by hand

    /// True while a hand-built session is being written — the sheet's spinner and the double-tap guard.
    ///
    /// WHY THE GUARD LIVES HERE AND NOT IN THE FORM (corrected 2 Dec 2026)
    /// -----------------------------------------------------------------
    /// `ManualSessionForm` deliberately has no `isSaving`: it is a value with validation in it, and its
    /// own header says saving is a side effect that belongs to the screen's view model. The consequence
    /// was that NOTHING refused a second tap. Two taps in the same runloop turn both passed validation
    /// (each validated against the same on-disk plan, which did not yet hold the first), and both wrote —
    /// so the plan went through two transitions and a wrapped `ReminderSyncingStudyPlanStore` scheduled
    /// twice. The collision rule would usually catch the second one, but "usually" is not a guard: it
    /// depends on the write completing between the taps.
    private(set) var isSavingManualSession = false

    /// Persists one hand-built session, validating it against the plan ON DISK at save time.
    ///
    /// `StudyPlan.withManualSession` runs `ManualSessionValidator` on a plan that has just been RE-READ
    /// from the store (corrected 2 Dec 2026), so a sheet that has been open while the plan changed — a
    /// completion in the detail sheet, a re-plan, another device — cannot save something that no longer
    /// fits, and cannot overwrite the change it never saw. The earlier in-memory copy is deliberately not
    /// trusted: it is exactly the evidence that goes stale while a sheet sits open.
    ///
    /// The new plan is a value; `state` is only replaced once the store accepted the write, which is why
    /// a refusal or a storage failure leaves the calendar exactly as it was. One `add(_:)` per call, so a
    /// wrapped `ReminderSyncingStudyPlanStore` (F14, PR #177) sees exactly one plan transition and
    /// schedules exactly once.
    ///
    /// - Returns: `.saved` (the calendar is already refreshed), `.rejected` with every reason, or
    ///   `.failed` with the store's error. The sheet decides what to do with each.
    func addManualSession(_ draft: ManualSessionDraft) async -> ManualSessionCommit {
        // Duplicate-save guard FIRST, before any await: a second tap issued in the same turn finds the
        // flag already set and is refused without touching the store. See `isSavingManualSession`.
        guard !isSavingManualSession else {
            return .rejected(ManualSessionValidation(issues: [.overlapsExisting]))
        }
        guard let inMemory = plan else {
            return .rejected(ManualSessionValidation(issues: [.unknownSubject]))
        }

        isSavingManualSession = true
        defer { isSavingManualSession = false }

        // A read failure refuses: without the current document there is nothing to validate against.
        guard let live = await latestStoredPlan(id: inMemory.id) else {
            return .failed(.server(reference: "study-plan-store-failed"))
        }

        switch live.withManualSession(draft, now: now(), calendar: calendar) {
        case .rejected(let validation):
            return .rejected(validation)

        case .saved(let updated):
            let wrote = await persist(updated)
            guard wrote else {
                return .failed(error ?? .server(reference: "study-plan-store-failed"))
            }
            // The new row may sit in another week than the one on screen. Move the strip to it, so the
            // student sees the session they just added instead of hunting for it.
            let day = calendar.startOfDay(for: draft.day)
            displayedWeekStart = StudyWeekProjector.startOfWeek(containing: day, calendar: calendar)
            selectedDate = day
            return .saved
        }
    }

    // MARK: G06 — drag a session to a new time

    /// Why the last drag was refused outright, or `nil`. Set by `moveSession`.
    private(set) var lastMoveRefusal: SessionMoveRefusal?

    /// Every study rule the last drag broke, in `ManualSessionIssue`'s canonical order. Empty means the
    /// drag was accepted — so an empty list and a `nil` refusal together mean "it moved".
    private(set) var lastMoveIssues: [ManualSessionIssue] = []

    /// The start minute the last drag was dropped at, so a refusal can name the time it was about.
    ///
    /// A VALUE, not a sentence — the same construction `StudyPlanAddSessionView.issueValue` uses, and the
    /// reason a refusal can be shown at all before the 26 localisation keys land (§32.11 of the F06 log).
    /// `nil` until a drag happens.
    private(set) var lastMoveAttemptMinute: Int?

    /// Moves one session to `day` at `startMinute`, applying it to the plan ON DISK.
    ///
    /// THE ORDER MIRRORS `addManualSession`, for the same reason: re-read → validate → write → publish.
    /// A drag is a second writer into the same document, so applying it to the screen's copy would be the
    /// overwrite `confirmReplan()` and `setStatus` were both corrected to avoid. `SessionRescheduler` does
    /// the arithmetic and owns no rule; this method owns the read, the write and the calendar's reaction.
    ///
    /// NOTHING IS WRITTEN WHEN A RULE OBJECTS. A refused drop leaves `state` exactly as it was — the block
    /// the student dragged stays where it was and the store is not touched — which is the property the
    /// brief asks for ("reject invalid drops without changing the original session"), and it holds by
    /// construction because the pure layer returns no plan at all on that path.
    ///
    /// - Returns: the same value it records, so a view can `switch` on the result directly.
    @discardableResult
    func moveSession(id: String, toDay day: Date, startMinute: Int) async -> SessionMoveOutcome {
        lastMoveRefusal = nil
        lastMoveIssues = []
        lastMoveAttemptMinute = startMinute

        guard let inMemoryID = plan?.id else {
            lastMoveRefusal = .sessionNotFound
            return .refused(.sessionNotFound)
        }

        // A failed read is a refusal, not an optimistic write: without the current document there is
        // nothing to validate the drop against.
        guard let live = await latestStoredPlan(id: inMemoryID) else {
            lastMoveRefusal = .sessionNotFound
            return .refused(.sessionNotFound)
        }

        let outcome = SessionRescheduler.move(
            live,
            sessionID: id,
            toDay: day,
            startMinute: startMinute,
            now: now(),
            calendar: calendar
        )

        switch outcome {
        case .rejected(let validation):
            // Recorded for the screen, and deliberately NOT written.
            lastMoveIssues = validation.issues
            return outcome

        case .refused(let refusal):
            lastMoveRefusal = refusal
            return outcome

        case .moved(let updated):
            guard await persist(updated) else {
                lastMoveRefusal = .writeFailed
                return .refused(.writeFailed)
            }
            // The drop may have landed on another day of the same week; select it so the block the
            // student just moved is the one that is marked.
            let target = calendar.startOfDay(for: day)
            displayedWeekStart = StudyWeekProjector.startOfWeek(containing: target, calendar: calendar)
            selectedDate = target
            return outcome
        }
    }

    // MARK: Additive planning — "add study time" (F06 G09 · F07 → F06)

    /// What the add-time flow is doing right now. ONE value rather than four booleans, so "applying"
    /// cannot coexist with "failed" and the sheet has exactly one thing to render.
    enum AddTimePhase: Equatable {

        /// Nothing requested; no sheet.
        case idle

        /// A proposal is on screen and nothing has been written.
        case preview(AddStudyTimeProposal)

        /// The request itself is not offerable — an unknown subject, or a duration the control cannot
        /// produce. The sheet states the reason and offers no Accept.
        case refused(AddStudyTimeValidation)

        /// The week had no room for the whole request. NOTHING may be written.
        case insufficientCapacity(AddStudyTimeProposal)

        /// Accept was pressed and the write is in flight. Blocks a second Accept.
        case applying(AddStudyTimeProposal)
    }

    private(set) var addTimePhase: AddTimePhase = .idle

    /// The most recent confirmation's failure, held apart from `state` so a refused write shows inside
    /// the sheet (where the decision was made) instead of replacing the week behind it.
    private(set) var addTimeError: AppError?

    /// Set when a confirmation was refused because the plan moved on underneath the preview.
    private(set) var addTimeStaleRejected = false

    /// Whether the add-time sheet is on screen. Bound by the view, so dismissal cannot leave a
    /// proposal in flight.
    var isAddTimePresented: Bool {
        get { addTimePhase != .idle }
        set { if !newValue { cancelAddStudyTime() } }
    }

    /// The proposal under consideration, whichever phase holds one.
    var addTimeProposal: AddStudyTimeProposal? {
        switch addTimePhase {
        case .preview(let proposal), .insufficientCapacity(let proposal), .applying(let proposal):
            return proposal
        case .idle, .refused:
            return nil
        }
    }

    /// Why the last request was refused, when it was.
    var addTimeRefusal: AddStudyTimeValidation? {
        if case .refused(let validation) = addTimePhase { return validation }
        return nil
    }

    /// Whether Accept may be tapped: a fully placed proposal, no write in flight.
    var addTimeCanAccept: Bool {
        if case .preview = addTimePhase { return true }
        return false
    }

    /// Whether a write is in flight — the sheet's spinner and the double-tap guard.
    var addTimeIsApplying: Bool {
        if case .applying = addTimePhase { return true }
        return false
    }

    /// Proposes ADDITIONAL study time WITHOUT writing anything.
    ///
    /// This is the one operation in F06 that increases the plan's total scheduled minutes. It shares
    /// no code path with `beginReplan`, which redistributes: keeping them apart is what makes
    /// "12:00 → 12:45" a statement about the week rather than about the diff.
    func beginAddStudyTime(_ request: AddStudyTimeRequest) {
        guard let plan, addTimePhase == .idle else { return }
        addTimeError = nil
        addTimeStaleRejected = false

        switch AddStudyTimePlanner.assess(
            plan: plan, request: request, now: now(), calendar: calendar
        ) {
        case .ready(let proposal):
            addTimePhase = .preview(proposal)
        case .insufficientCapacity(let proposal):
            addTimePhase = .insufficientCapacity(proposal)
        case .rejected(let validation):
            addTimePhase = .refused(validation)
        }
    }

    /// Applies the previewed addition, after revalidating it against the plan ON DISK.
    ///
    /// THE ORDER IS THE CONTRACT, identical to `confirmReplan()`: re-read → revalidate → rebuild →
    /// write once → publish.
    ///
    /// 1. **Duplicate confirmation is refused**, not merely discouraged: the phase moves to
    ///    `.applying`, so a second tap finds no `.preview` case and returns.
    /// 2. **Revalidation reads the store**, not `plan`, because another surface may have written since
    ///    the sheet opened. A failed READ is a refusal.
    /// 3. **A stale proposal is dropped, not applied.** The plan changed underneath; the week is
    ///    untouched and the student re-asks against the real document.
    /// 4. **The plan written is the plan previewed**: `confirmed(now:)` appends the proposal's own
    ///    sessions to its own baseline, so nothing is re-placed between preview and write.
    /// 5. **A refused write leaves the original plan in place** and keeps the sheet open with the
    ///    reason, so the student can retry without losing their place.
    ///
    /// EXACTLY ONE `store.add` per call, which matters beyond tidiness: a wrapped
    /// `ReminderSyncingStudyPlanStore` reconciles once, so banners for the new sessions are scheduled
    /// exactly once.
    func confirmAddStudyTime() async {
        guard case .preview(let proposal) = addTimePhase else { return }
        guard let inMemory = plan else { return }

        addTimePhase = .applying(proposal)
        addTimeError = nil

        guard let live = await latestStoredPlan(id: inMemory.id) else {
            addTimePhase = .preview(proposal)
            addTimeError = .server(reference: "study-plan-store-failed")
            return
        }

        guard let valid = proposal.revalidated(against: live, calendar: calendar) else {
            addTimeStaleRejected = true
            addTimePhase = .idle
            state = .loaded(live)
            return
        }

        let confirmed = valid.confirmed(now: now())
        guard await persist(confirmed) else {
            addTimePhase = .preview(proposal)
            addTimeError = error
            return
        }

        addTimePhase = .idle
        addTimeStaleRejected = false
        // Show the day the new sessions landed on, so the student sees what they asked for.
        if let first = valid.addedSessions.first {
            let day = calendar.startOfDay(for: first.scheduledAt)
            displayedWeekStart = StudyWeekProjector.startOfWeek(containing: day, calendar: calendar)
            selectedDate = day
        }
    }

    /// "Keep current plan" / dismiss: nothing written, nothing changed.
    func cancelAddStudyTime() {
        // A write already in flight is left alone, so its result is still reported.
        if case .applying = addTimePhase { return }
        addTimePhase = .idle
        addTimeError = nil
        addTimeStaleRejected = false
    }

    /// Fresh candidates that collide with neither preserved history nor each other.
    ///
    /// THE SECOND FILTER IS THE ONE THAT WAS MISSING (corrected 2 Dec 2026). The original accepted
    /// every fresh session that avoided preserved history, so two FRESH sessions could still occupy
    /// the same instant — the same-start defect the planner had, surviving one layer up because the
    /// planner's pool was trusted to be collision-free. It is not trusted any more: each accepted
    /// session is added to the "taken" set, so acceptance is order-dependent and therefore
    /// deterministic (the pool is already in chronological order).
    private func candidates(from fresh: [StudySession], avoiding preserved: [StudySession]) -> [StudySession] {
        var accepted: [StudySession] = []
        accepted.reserveCapacity(fresh.count)

        for candidate in fresh {
            guard !preserved.contains(where: { collides($0, candidate) }) else { continue }
            guard !accepted.contains(where: { collides($0, candidate) }) else { continue }
            accepted.append(candidate)
        }

        return accepted
    }

    /// True when two sessions' half-open [start, start + estimatedMinutes) intervals intersect —
    /// a session ends exactly where the next one may begin, so adjacency is allowed. Minutes are
    /// converted to seconds for `Date` arithmetic.
    private func collides(_ a: StudySession, _ b: StudySession) -> Bool {
        let aEnd = a.scheduledAt.addingTimeInterval(TimeInterval(a.estimatedMinutes) * 60)
        let bEnd = b.scheduledAt.addingTimeInterval(TimeInterval(b.estimatedMinutes) * 60)
        return a.scheduledAt < bEnd && b.scheduledAt < aEnd
    }

    private func setStatus(_ status: StudySessionStatus, for session: StudySession) async {
        // THE LIVE DOCUMENT, NOT THE SCREEN'S COPY (corrected 2 Dec 2026).
        //
        // This used to mutate `plan` — the copy the screen is showing — and write it back. Between that
        // copy being loaded and this tap, the document on disk can have changed: a hand-added session, a
        // confirmed re-plan, or the same screen on another device. Writing the stale copy back silently
        // erased those changes while appearing to do one small thing.
        //
        // It now re-reads first and applies the status to the document that is actually there, so a
        // concurrent change to an UNRELATED session survives. What this does NOT do is make the
        // read-modify-write transactional: this is the same narrowing `confirmReplan()` performs, and it
        // leaves the same residue — two writers inside the window between this read and `add(_:)` still
        // both win, and the last one replaces the first. Closing that needs a version check or a write
        // lock in `StudyPlanStore`, which is a protocol change and is recorded as a limitation instead.
        guard let inMemoryID = plan?.id else { return }

        guard var live = await latestStoredPlan(id: inMemoryID),
              let index = live.sessions.firstIndex(where: { $0.id == session.id }) else {
            return
        }

        // Completed and skipped are terminal for this action: re-marking one must not rewrite the
        // timestamp of a fact the student already recorded.
        guard live.sessions[index].status != status else { return }

        // THROUGH THE GUARDED TRANSITIONS (FIX-03), so a session whose stored status came from a
        // newer build cannot be marked done OR skipped, and the refusal is published as an error
        // instead of silently doing nothing.
        let applied: Bool
        switch status {
        case .completed: applied = applyTransition(to: &live, at: index) { try $0.markDone() }
        case .skipped: applied = applyTransition(to: &live, at: index) { try $0.skip() }
        case .pending: applied = applyTransition(to: &live, at: index) { try $0.resetToPending() }
        }
        guard applied else { return }

        live.updatedAt = .now
        await persist(live)
    }

    /// Applies one guarded transition to the session at `index`, publishing a refusal.
    ///
    /// THE REFUSAL MUST BE OBSERVABLE (FIX-03). `isActionable` and the throwing mutators only matter
    /// if the screen that offers the action is told the answer: this sets `state = .failed(...)`, so
    /// a locked session produces a visible error rather than a no-op the student mistakes for a
    /// saved change. Nothing here swallows an error silently.
    ///
    /// - Returns: `true` only when the transition was applied.
    @discardableResult
    private func applyTransition(
        to plan: inout StudyPlan,
        at index: Int,
        _ transition: (inout StudySession) throws -> Void
    ) -> Bool {
        let sessionID = plan.sessions[index].id
        do {
            try transition(&plan.sessions[index])
            return true
        } catch let refusal as StudySession.TransitionError {
            switch refusal {
            case let .unsupportedStoredStatus(raw):
                state = .failed(
                    StudyPlanError.sessionTransitionRefused(
                        reason: "session \(sessionID) is locked by an unsupported stored status '\(raw)'"
                    ).asAppError
                )
            case let .invalidTransition(from, to):
                state = .failed(
                    StudyPlanError.sessionTransitionRefused(
                        reason: "session \(sessionID) cannot go from \(from.rawValue) to \(to.rawValue)"
                    ).asAppError
                )
            }
            return false
        } catch {
            state = .failed(AppError.from(error))
            return false
        }
    }

    /// Writes the plan and mirrors the result into `state`.
    ///
    /// - Returns: `true` only when the store ACCEPTED the write. Every caller that claims success reads
    ///   this, because `state` alone cannot distinguish "saved" from "still the previously loaded plan
    ///   after a refused write".
    @discardableResult
    private func persist(_ plan: StudyPlan) async -> Bool {
        do {
            // ADOPT WHAT THE STORE RETURNED (FD-17). The store owns the version number, so the plan it
            // hands back is the only copy the screen may keep. Storing the plan passed IN would leave
            // `state` holding a stale revision and the very next write would be refused as stale —
            // every second save would fail for a reason the student could never act on.
            let stored = try await store.add(plan)
            state = .loaded(stored)
            return true
        } catch {
            state = .failed(AppError.from(error))
            return false
        }
    }

    // MARK: Store change notifications (F06-N5)

    /// The object this screen's store announces a write with.
    ///
    /// NOT `store as AnyObject`. `AppContainer` hands screens a `ReminderSyncingStudyPlanStore`, while
    /// the notification is posted by the `FileStudyPlanStore` inside it — so comparing against the
    /// object the screen holds is false for every production write. `StudyPlanChangeScope` resolves
    /// through the decorator, which is the only comparison that can be true.
    var storeIdentity: AnyObject { StudyPlanChangeScope.identity(of: store) }

    /// Whether `notification` is a write from this screen's store.
    ///
    /// Exposed separately from `handleStoreChange` because "is this mine?" and "what should I do about
    /// it?" are different questions, and a test should be able to ask the first without triggering a
    /// read.
    func acceptsStoreChange(_ notification: Notification) -> Bool {
        StudyPlanChangeScope.accepts(notification, from: store)
    }

    /// Reacts to one announcement: refresh quietly, or ignore it.
    ///
    /// THE SCREEN'S OWN WRITES ARE NOT FILTERED OUT. `persist` already sets `state`, so a write by this
    /// screen costs one redundant read. Filtering them would need a counter that is decremented on a
    /// different executor from the one the notification is posted on, and a counter that can be
    /// observed mid-flight is a race dressed as an optimisation. A redundant local read is cheaper
    /// than a stale week, and correctness here does not depend on knowing who wrote.
    ///
    /// - Returns: `true` when this call caused a refresh. Returned rather than assumed so a test can
    ///   tell "ignored another account's store" from "reloaded".
    @discardableResult
    func handleStoreChange(_ notification: Notification) -> Bool {
        guard acceptsStoreChange(notification) else { return false }
        scheduleRefresh()
        return true
    }

    /// The in-flight quiet refresh, if any.
    private var refreshTask: Task<Void, Never>?

    /// Set when an announcement lands mid-refresh, so the running loop takes exactly one more lap.
    private var wantsAnotherRefresh = false

    /// Coalesces a burst of announcements into one read.
    ///
    /// Two writes in the same second must cost two reads, not four — and a read that lands while
    /// another is running must not start a second pass over the same document.
    private func scheduleRefresh() {
        guard refreshTask == nil else {
            wantsAnotherRefresh = true
            return
        }
        refreshTask = Task { [weak self] in
            guard let self else { return }
            repeat {
                self.wantsAnotherRefresh = false
                await self.quietLoad()
            } while self.wantsAnotherRefresh
            self.refreshTask = nil
        }
    }

    /// Re-reads the plan WITHOUT passing through `.loading`.
    ///
    /// `load()` clears the state first, which is right for a first read and wrong for a refresh: the
    /// week would blank and redraw behind a sheet for no reason. The refresh path therefore swaps the
    /// value in place.
    private func quietLoad() async {
        do {
            // Same coherent read as `load()`: a refresh is a load, and it must be able to CLEAR a
            // notice as well as raise one — a plan fixed on another device stops warning here.
            let result = try await store.loadAll()
            loadNotice = StudyPlanLoadNotice(issues: result.issues)
            state = result.plans.first.map { .loaded($0) } ?? .empty
        } catch {
            loadNotice = StudyPlanLoadNotice()
            state = .failed(AppError.from(error))
        }
    }
}

// MARK: - Re-plan preview (G09) copy

extension StudyPlanViewModel {

    /// The preview sheet's title and its Accept label are the SAME approved string, because they are the
    /// same action seen twice: the button that opens the comparison ("Re-plan") and the button that
    /// commits it. `plan.replan` is already in both catalogues (PR #155's set), so G09 adds no copy.
    var replanPreviewTitle: String { L10n.planReplan.string }
    var replanAcceptTitle: String { L10n.planReplan.string }

    /// "Keep current plan" is spelled with the catalogue's own `common.cancel`. The design's wording
    /// (`703:26`, "Keep current plan") has no key; Cancel is what the action MEANS — nothing is written
    /// and the sheet closes — so this is the correct existing key rather than a borrowed one. The
    /// intended key is `plan.replan.keep` in the owner's localisation patch.
    var replanKeepTitle: String { L10n.commonCancel.string }

    /// "No sessions scheduled" — reused where there is nothing to compare.
    var replanEmptyTitle: String { L10n.planNoSessions.string }

    /// A duration in the app's one duration format ("45 min").
    func replanMinutesTitle(_ minutes: Int) -> String { L10n.planMinutes.string(minutes) }

    /// The proposal currently under consideration, if any.
    var replanProposal: ReplanProposal? {
        switch replanPreview {
        case .preview(let proposal), .unchanged(let proposal),
             .insufficientCapacity(let proposal), .applying(let proposal):
            return proposal
        case .idle:
            return nil
        }
    }

    /// Whether the sheet should show the comparison rather than a "nothing to change" note.
    var replanShowsComparison: Bool {
        if case .preview = replanPreview { return true }
        return false
    }

    /// Whether Accept may be tapped right now: a previewable proposal, no write in flight.
    var replanCanAccept: Bool {
        if case .preview = replanPreview { return true }
        return false
    }

    /// Whether a write is in flight — the sheet's spinner and the double-tap guard.
    var replanIsApplying: Bool {
        if case .applying = replanPreview { return true }
        return false
    }

    /// The session-count line: two plain numbers either side of the design's own arrow.
    ///
    /// NO PROSE, deliberately. "3 → 4 sessions" needs a word for "sessions" and neither catalogue has
    /// one. `→` and `·` are separators, not translatable words — the same construction `StudyPlanView`
    /// already uses for "45 min · 17:00".
    var replanCountTitle: String {
        guard let plan else { return "" }
        return "\(plan.sessions.count) → \(replanProposal?.proposedSessions.count ?? plan.sessions.count)"
    }

    /// The plan's total minutes, formatted.
    var replanCurrentMinutesTitle: String {
        replanMinutesTitle(plan?.sessions.reduce(0) { $0 + $1.estimatedMinutes } ?? 0)
    }

    /// The proposal's total minutes, formatted.
    var replanProposedMinutesTitle: String {
        replanMinutesTitle(replanProposal?.proposedSessions.reduce(0) { $0 + $1.estimatedMinutes } ?? 0)
    }

    /// "Before → After" for one change, built only from what the row actually holds.
    ///
    /// Three shapes, each a FACT about the change rather than a word for it:
    ///   · a move      → "Mon 9:00 → Thu 19:00"
    ///   · an addition → "Thu 19:00"        (there was nothing before it)
    ///   · a removal   → "Mon 9:00"         (nothing after it)
    func replanTimesTitle(for change: SessionChange) -> String {
        switch change.kind {
        case .added:
            return change.proposed.map { instant($0.scheduledAt) } ?? ""
        case .removed:
            return change.previous.map { instant($0.scheduledAt) } ?? ""
        case .moved:
            guard let before = change.previous, let after = change.proposed else { return "" }
            return "\(instant(before.scheduledAt)) → \(instant(after.scheduledAt))"
        case .unchanged, .preserved:
            return (change.proposed ?? change.previous).map { instant($0.scheduledAt) } ?? ""
        }
    }

    /// Weekday, hour and minute — the components the design's comparison card shows (`703:17`).
    /// Formatted by `Date.FormatStyle`, so the day name, the numerals and the RTL order all come from
    /// the user's own locale rather than from this file.
    private func instant(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
    }

    // MARK: S05

    /// "Session" — the sheet's navigation title, from the catalogue's own `plan.sessionDetail`.
    ///
    /// The design calls the screen "Add Session" (`748:10`) and that key does not exist. "Session" names
    /// the OBJECT the sheet creates rather than mislabelling its action, and the control that opens the
    /// sheet is an icon with its own label, so nothing here claims to be an "Add" the copy cannot say.
    /// The intended key is `plan.addSession.title` in the owner's localisation patch.
    var addSessionTitle: String { L10n.planSessionDetail.string }

    /// "Done" — the confirmation verb, already approved, used for the sheet's Save.
    var addSessionSaveTitle: String { L10n.commonDone.string }
    var addSessionCancelTitle: String { L10n.commonCancel.string }

    /// "Duration" — G04's own label (`plan.duration`), so the sheet and the wizard agree.
    var addSessionDurationTitle: String { L10n.planDuration.string }

    /// "Scheduled" — the catalogue's word for when a session happens. Used for the DAY field, because
    /// the day is exactly what "scheduled" names; the start-time field carries a clock symbol and a
    /// formatted time instead of a caption, because `plan.startTime` does not exist and borrowing an
    /// unrelated key would be worse than a symbol that means what it draws.
    var addSessionDayTitle: String { L10n.planScheduledFor.string }

    /// The preview card's caption slot — the design's "Session preview" (`862:19`) has no key, so the
    /// card carries the session it describes (subject, day, time, length) and no caption above it.
    ///
    /// A time of day in the user's own format.
    func addSessionTimeTitle(_ minute: Int) -> String {
        var components = DateComponents()
        components.hour = minute / 60
        components.minute = minute % 60
        guard let date = Calendar.current.date(from: components) else { return "" }
        return date.formatted(date: .omitted, time: .shortened)
    }

    // MARK: Add-study-time sheet (F06 G09 · F07 → F06)

    /// The sheet's title — "Requested duration", the catalogue's own word for the number the student is
    /// choosing. The design has no "Add time" frame, so no key exists; the intended key is
    /// `plan.addTime.title` in the owner's patch, and until it lands this borrows a label that is TRUE
    /// of the screen rather than one that mislabels it.
    var addTimeTitle: String { L10n.planRequestedDuration.string }

    /// The subject field's caption — the catalogue's own plural heading, because the control offers the
    /// plan's whole subject list.
    var addTimeSubjectTitle: String { L10n.planSubjectsHeading.string }

    /// The stepper's caption — G04's own word, so the wizard, S05 and this sheet cannot describe the
    /// same quantity three different ways.
    var addTimeMinutesTitle: String { L10n.planDuration.string }

    /// A duration in the app's one duration format.
    func addTimeMinutesValue(_ minutes: Int) -> String { L10n.planMinutes.string(minutes) }

    /// Confirmation verb, the same one S05 uses for Save.
    var addTimeAcceptTitle: String { L10n.commonDone.string }
    var addTimeCancelTitle: String { L10n.commonCancel.string }

    /// What the sheet asks the student to do before a proposal exists.
    var addTimeProposeTitle: String { L10n.planGenerate.string }

    /// The line that explains WHY no availability blocks are listed, when the plan has none.
    ///
    /// It is a statement of fact about the plan, not advice: the planner falls back to its 17:00 grid,
    /// and a student wondering why 18:00 is not offered deserves to know which rule is running.
    var addTimeNoBlocksNote: String { L10n.planAvailabilityHeading.string }

    /// Before → after, for the comparison card's single accessibility label.
    ///
    /// Composed from two already-formatted values and the same arrow the visible card draws, so the
    /// spoken and drawn versions cannot disagree.
    func addTimeComparisonLabel(before: String, after: String) -> String {
        "\(before) → \(after)"
    }

    /// One added session as a sentence the student can check: day, time, length.
    func addTimeSessionLine(_ session: StudySession) -> String {
        let day = session.scheduledAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let time = session.scheduledAt.formatted(date: .omitted, time: .shortened)
        return "\(day) · \(time) · \(L10n.planMinutes.string(session.estimatedMinutes))"
    }

    /// The shortfall, in the two numbers that define it. No prose key needed.
    func addTimeCapacityNote(_ proposal: AddStudyTimeProposal) -> String {
        let requested = L10n.planMinutes.string(proposal.request.extraMinutes)
        let placed = L10n.planMinutes.string(proposal.addedMinutes)
        return "\(placed) / \(requested)"
    }

    /// Why the request was refused. Each case is a different fact, so each is a different string — and
    /// every one is built from values the app already formats, never from invented copy.
    func addTimeValidationNote(_ validation: AddStudyTimeValidation) -> String {
        switch validation {
        case .emptySubject:
            return L10n.planSubjectsHeading.string
        case .unknownSubject(let subject):
            return subject
        case .invalidDuration(let minutes), .indivisibleDuration(let minutes, _):
            return addTimeMinutesValue(minutes)
        }
    }

    /// Shown after a confirmation was dropped because the plan moved underneath the preview.
    var addTimeStaleNote: String { L10n.planAvailabilityInsufficientTitle.string }
}
