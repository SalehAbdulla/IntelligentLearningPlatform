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

    private let store: any StudyPlanStore

    /// The re-plan clock. Injected so tests can pin time instead of reading the machine clock —
    /// the house rule: never assert on `Date.now` (CONTRIBUTING §7).
    private let now: () -> Date

    /// The calendar every month-level calculation runs against.
    ///
    /// NORMALISED ONCE, HERE, rather than trusted at each call site. `StudyPlanCalendar.normalized`
    /// forces the Gregorian identifier and the Monday-first week that E7/E10 require, while keeping
    /// the caller's **time zone and locale** exactly as Phase A promises. Doing it in `init` means
    /// the whole month projection (and the month/year numbers read off it) share one calendar, so
    /// they cannot disagree — the same "one place, stated once" rule Phase A applied five times over.
    ///
    /// Injected for the same reason `now` is: a test pins a zone and proves a DST boundary, which is
    /// impossible against the device's changing zone.
    private let calendar: Calendar

    /// The month the calendar is showing, at the start of its first day (G07 · D1), or — when Phase A
    /// cannot express it — whatever the calendar last accepted. Never a partial month.
    ///
    /// Seeded from the INJECTED clock in `init`, never from `Date()` here: a pinned-clock test must
    /// see the month it pinned, and the month view must agree with the week list and the planner
    /// about which day "today" is.
    private(set) var displayedMonth: Date

    /// The day the student has picked, at the start of that day, or `nil` while nothing is picked.
    ///
    /// AN APPROVED PRODUCT DECISION — "TODAY HIGHLIGHTED" (C1, approved 1 Dec 2026)
    /// -------------------------------------------------------------------------
    /// The month opens with **nothing selected** and **today highlighted**. Today is marked by the
    /// cell's own `isToday` flag, which is decided in Phase A from the injected clock and is entirely
    /// independent of this property:
    /// - today is **highlighted**, not selected;
    /// - Day Detail is **not** opened on launch, and nothing is pre-loaded;
    /// - a selection happens only from an explicit tap (`selectDate`);
    /// - once picked, the selection survives a month step and a return from Day Detail.
    ///
    /// THIS IS A PRODUCT CHOICE, NOT A FIGMA REQUIREMENT. The frame `841:2` draws exactly one filled
    /// day cell and its specification names no node `selected` or `today`, so the drawing cannot
    /// distinguish a "today" fill from a "selected" fill — it is **consistent** with this decision but
    /// does not require it. An earlier revision of this comment claimed the design *demanded* `nil`;
    /// that claim was wrong and is withdrawn here. The decision is Tasbeeh's, recorded as such.
    ///
    /// The alternative (today selected on launch) was considered and rejected: it would make
    /// `canOpenDayDetail` true on the first frame and force Phase C to distinguish "appeared" from
    /// "tapped", which is exactly the stale-navigation hazard C2 exists to remove.
    private(set) var selectedDate: Date?

    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = StudyPlanCalendar.make()
    ) {
        let resolved = StudyPlanCalendar.normalized(calendar)
        self.store = store
        self.now = now
        self.calendar = resolved
        self.displayedMonth = StudyPlanCalendar.monthStart(containing: now(), in: resolved)
        self.selectedDate = nil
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

    // MARK: Month calendar (G07 · Phase B)

    /// What one day holds, for the Day Detail screen Phase C will draw.
    ///
    /// WHY A VALUE TYPE AND NOT MORE VIEW STATE
    /// ----------------------------------------
    /// The Day Detail screen needs four facts about a day — its sessions, its exams, how many of
    /// each, and which of E9's four states it is in. All four are arithmetic over data the plan
    /// already holds, so they are computed here, once, and compared with `==` in a test. A view that
    /// derived them itself would be a second source of truth for the same numbers; this is the same
    /// reasoning that kept Phase A's grid out of the view.
    ///
    /// NOTHING IS COPIED OUT OF THE PLAN. `sessions` and `exams` are the plan's own values, already
    /// in the builder's total order, so identifiers, start times and statuses are the persisted ones
    /// and Session Detail (G08) can be opened from `sessionIDs` without a lookup or a rewrite.
    struct DayDetail: Equatable, Sendable {

        /// The day being described, at the start of that day in the view model's calendar.
        let date: Date

        /// Every session on that day — the whole day, not the three dots a cell can draw (D2).
        let sessions: [StudySession]

        /// Every exam falling on that day — all of them, so a two-exam day lists two.
        let exams: [CourseExam]

        var sessionCount: Int { sessions.count }
        var examCount: Int { exams.count }

        /// Which of E9's four states the day is in.
        ///
        /// DELEGATES TO THE ONE CLASSIFIER (approved decision C3, 1 Dec 2026). This used to restate
        /// Phase A's four-way `switch` and rely on a test to keep the two copies honest. Both now call
        /// `StudyPlanDayContent.classify(sessionCount:examCount:)`, so there is exactly one rule and
        /// nothing left to drift: the test that remains (`dayDetailContentMatchesItsGridCell`) proves
        /// the two *call sites* agree rather than policing two implementations.
        var content: StudyPlanDayContent {
            StudyPlanDayContent.classify(sessionCount: sessionCount, examCount: examCount)
        }

        /// True when the day carries neither a session nor an exam.
        ///
        /// An ordinary day, never an error (E9): the empty state is designed, not improvised.
        var isEmpty: Bool { content == .neither }

        /// The session identifiers, in list order, for navigation into Session Detail (G08).
        var sessionIDs: [String] { sessions.map(\.id) }
    }

    /// The displayed month as a whole number, 1 = January … 12 = December (B1).
    ///
    /// WHY NUMBERS AND NOT A NAME (and what Phase C should do instead — R3, 1 Dec 2026)
    /// --------------------------------------------------------------------------------
    /// This property exists so a view can ask "which month is this?" without inventing copy. An
    /// earlier recommendation suggested adding `L10n` month-name keys for Phase D; **prefer native
    /// locale-aware formatting instead**, which is what the platform already does correctly:
    ///
    /// ```swift
    /// // Phase C, when localisation is in scope — no new strings, no hardcoded names:
    /// let style = Date.FormatStyle(locale: locale, calendar: .gregorian, timeZone: zone)
    /// displayedMonth.formatted(style.month(.wide).year())
    /// ```
    ///
    /// `Date.FormatStyle` gives English, Arabic and every other locale's month name, its correct
    /// ordering and its native digits, and it honours the same Gregorian calendar and zone this view
    /// model is pinned to. Hand-written `L10n` month keys would be twelve strings × two languages that
    /// have to be kept in step with the calendar forever, and would still need RTL handling that the
    /// formatter already provides. **No `L10n` key was added in Phase B**, and `check-strings.py` still
    /// reports 920 × 2.
    ///
    /// The two numbers stay because they are the *facts* a view needs (which cell is "October"), and
    /// because a formatter needs a `Date`, not a name — Phase C reads `displayedMonth` for that.
    var displayedMonthNumber: Int { calendar.component(.month, from: displayedMonth) }

    /// The displayed year (B1), as the normalised Gregorian calendar numbers it.
    var displayedYear: Int { calendar.component(.year, from: displayedMonth) }

    /// The month grid for the displayed month, or `nil` when there is nothing to draw.
    ///
    /// READ-ONLY, AND THAT IS THE WHOLE POINT (B2/B5). It is a computed projection of `state` — the
    /// sessions and `input.examDates` of the plan already in memory. Nothing is fetched, nothing is
    /// written, and no second copy of a session or an exam is kept, so `markDone`, `skip`,
    /// `reschedule`, `replan`, `start` and `load` all show up in the calendar because they change
    /// `state` and nothing else has to be told. There is no cache to invalidate, and therefore no way
    /// for the calendar to show a session the store no longer has.
    ///
    /// `nil` means "do not draw a month": either there is no plan, or the calendar cannot express the
    /// month (Phase A returns `nil` rather than a short grid). Both are states Phase C already has to
    /// handle — the existing empty state and the existing error banner.
    ///
    /// WHAT THIS DOES NOT DO: REDRAW AT MIDNIGHT (correction, review B-R02, 1 Dec 2026)
    /// ------------------------------------------------------------------------------
    /// Reading `now()` here makes the projection **correct every time it is read**. It does **not**
    /// make the screen redraw when the date changes. A `@Observable` type tracks its *stored*
    /// properties; a computed property that calls a closure registers no observation on the passage
    /// of time, so nothing invalidates the view at 00:00. The earlier note in this change's first
    /// review claimed otherwise and was wrong.
    ///
    /// Concretely, and stated as the three separate facts they are:
    /// - **Correct recomputation on access** — yes, and pinned by
    ///   `todayIndicatorFollowsTheInjectedClockWhenItAdvances`.
    /// - **Automatic refresh at midnight** — **no**, and deliberately not added here: it needs either
    ///   a timer or a scene-phase hook, and both are Phase C decisions (see the handover note).
    /// - **Refresh after backgrounding** — also Phase C: it follows from re-reading this projection
    ///   when the scene becomes active, which is a view-lifecycle concern, not a model one.
    var monthGrid: StudyPlanMonthGrid? {
        guard let plan else { return nil }
        return StudyPlanMonthGridBuilder.grid(
            containing: displayedMonth,
            sessions: plan.sessions,
            exams: plan.input.examDates,
            selected: selectedDate,
            today: now(),
            calendar: calendar
        )
    }

    /// Whether the displayed month can be drawn at all (B3's "unavailable calendar result").
    ///
    /// `false` only when a plan IS loaded and the calendar still refused the month — not merely when
    /// the student has no plan. Phase C chooses between the grid, the existing empty state and the
    /// existing banner on this, instead of guessing from a `nil` grid.
    ///
    /// WHY IT ASKS THE GRID ITSELF (correction R1, 1 Dec 2026)
    /// ------------------------------------------------------
    /// An intermediate revision answered this with Phase A's `daysInMonth` check alone, to avoid
    /// building 35–42 cells a second time. That was **correctness traded for speed**: `grid` refuses a
    /// month for three reasons — `daysInMonth` is `nil`, the count is outside 28…31, or the assembled
    /// cells do not match the computed whole-week count — and a predicate that mirrors only the first
    /// is a second, weaker implementation of a contract it does not own. It happens to agree under a
    /// Gregorian calendar, and "happens to agree" is exactly the kind of claim that rots.
    ///
    /// So the predicate is the contract: `monthGrid != nil`. There is no duplicated guard, no mirrored
    /// arithmetic, and nothing to re-prove if Phase A's refusal rule ever changes.
    ///
    /// THE COST, STATED RATHER THAN HIDDEN. Reading both this and `monthGrid` builds the month twice.
    /// Phase C avoids that by reading `monthGrid` **once** — `if let grid = viewModel.monthGrid`,
    /// else empty/banner — and treating this property as the rare boolean-only path. It is kept
    /// because "can this month be drawn?" is a question a view legitimately asks before it decides
    /// what to construct.
    var isDisplayedMonthDrawable: Bool {
        guard plan != nil else { return false }
        return monthGrid != nil
    }

    // MARK: Month navigation and day detail (G07 · Phase B)
    //
    // THE PHASE C INTEGRATION CONTRACT — "DIRECT NAVIGATION" (approved decision C2, 1 Dec 2026)
    // ========================================================================================
    // The view navigates from the TAP. There is no navigation-event state in this view model: no
    // `pendingDayDetail`, no one-shot intent, no observable "should navigate" flag. The behaviour
    // Phase C must implement, exactly:
    //
    //   .onTapGesture { viewModel.selectDate(cell.date); openedDay = viewModel.selectedDayDetail }
    //
    // and nothing else. What each fact is, and is not:
    //
    // | Fact                            | Meaning                          | May trigger navigation? |
    // |---------------------------------|----------------------------------|-------------------------|
    // | `selectDate(_:)`                | the user's tap                   | **yes** — this is the only trigger |
    // | `selectedDate`                  | which day is picked              | no |
    // | `selectedDayDetail` / `canOpenDayDetail` | content exists for that day | **no** — data, not an event |
    // | `isSelectionInDisplayedMonth`   | is that day on screen now        | no — a guard, if the view wants one |
    // | `showPreviousMonth`/`showNextMonth` | moving the calendar         | **never** |
    //
    // The consequences the review asked for, and how each is guaranteed:
    // - **A month change alone never navigates** — it mutates `displayedMonth` only.
    // - **Returning from Day Detail never re-opens it** — dismissal is a view concern and this model
    //   holds no "open" flag that could fire again; `selectedDate` simply stays as it was.
    // - **Switching Week/Month never re-opens stale detail** — the same reasoning: no flag exists to
    //   be observed. Both tabs read the same `selectedDate`, which is data.
    // - **An earlier selection cannot open the wrong month's detail** — `isSelectionInDisplayedMonth`
    //   is `false` while the retained selection is off-screen, so a view that guards on it cannot
    //   present day detail for a day it is not showing.
    // - **Empty days are valid destinations while a plan is loaded** — `selectedDayDetail` is
    //   non-`nil` with `isEmpty == true`; "nothing planned" is content, not an absence of content.
    // - **Loading, failed and unavailable states expose no navigation** — without a plan,
    //   `dayDetail(for:)` and `selectedDayDetail` are `nil`, so there is nothing to push.

    /// Steps back one month (D5), keeping the selection.
    ///
    /// Month-and-year arithmetic through Phase A's `addingMonths`, so January 2027 steps back to
    /// December 2026 rather than to a date 31 days earlier — adding days lands in the wrong month
    /// four times a year. Safe when the calendar cannot add a month: Phase A returns the month it was
    /// given, so the state stays valid and never becomes `nil`, stale or a crash.
    func showPreviousMonth() {
        displayedMonth = StudyPlanCalendar.previousMonth(from: displayedMonth, in: calendar)
    }

    /// Steps forward one month (D5) — December 2026 → January 2027 — keeping the selection.
    func showNextMonth() {
        displayedMonth = StudyPlanCalendar.nextMonth(from: displayedMonth, in: calendar)
    }

    /// Picks a day, and moves the displayed month to the month that day belongs to (D5).
    ///
    /// THE "ADJACENT-MONTH" RULE, IN ONE PLACE. The grid draws `28 29 30` before 1 October and
    /// `1 Nov` after 31 October; tapping one of those must open **its** month, not stay on October
    /// with a stray selected cell. `monthToDisplay` is Phase A's answer to that question, so this
    /// method never re-derives it. The tapped instant is normalised to the start of its day, because
    /// every comparison in the projection works in whole days, and a raw `Date` from a tap carries a
    /// time of day that no cell has.
    func selectDate(_ date: Date) {
        let day = StudyPlanCalendar.day(of: date, in: calendar)
        selectedDate = day
        displayedMonth = StudyPlanCalendar.monthToDisplay(selecting: day, in: calendar)
    }

    /// The projection of the selected day, or `nil` when no day is picked or no plan is loaded.
    ///
    /// THIS IS A **DATA** QUESTION, NOT A NAVIGATION EVENT (clarified, review B-R03, 1 Dec 2026).
    /// It stays non-`nil` for as long as a day is selected — including while the student is looking
    /// at a different month — because clearing the selection on a month step would throw away the day
    /// the student picked, which B1's state-preservation requirement forbids. Phase C must therefore
    /// open Day Detail **from the tap**, never by observing this property become non-`nil`.
    /// `isSelectionInDisplayedMonth` is the fact that tells the two situations apart.
    var selectedDayDetail: DayDetail? {
        guard let selectedDate else { return nil }
        return dayDetail(for: selectedDate)
    }

    /// Whether the retained selection is on the screen the student is looking at (review B-R03).
    ///
    /// THE STALE-DAY-DETAIL PROBLEM THIS SOLVES. Select 5 December, press "next", and January appears
    /// while 5 December is still the selection: `selectedDayDetail` still describes 5 December and
    /// `canOpenDayDetail` is still `true`, because both are true statements about the *model*. A view
    /// that treated either as "there is a day to open" could push Day Detail for a day it is not
    /// showing. This property is `false` in exactly that case, so a view can tell "the selection is
    /// behind us" from "the selection is here" without either clearing it or inspecting dates itself.
    ///
    /// `false` when nothing is selected, which keeps the empty case unambiguous.
    var isSelectionInDisplayedMonth: Bool {
        guard let selectedDate else { return false }
        return StudyPlanCalendar.monthStart(containing: selectedDate, in: calendar) == displayedMonth
    }

    /// Whether a Day Detail screen would have content for the selected day.
    ///
    /// A named fact rather than `selectedDayDetail != nil` at the call site, so Phase C reads one
    /// thing instead of testing three (a selection exists, a plan exists, the calendar agrees).
    ///
    /// IT IS NOT A NAVIGATION TRIGGER (clarified, review B-R03, 1 Dec 2026). "There is content" and
    /// "open the screen" are different facts, and only the second belongs to the student's tap.
    /// Pair it with `isSelectionInDisplayedMonth` when deciding whether a retained selection is
    /// visible, and never open the screen because this flipped to `true`.
    var canOpenDayDetail: Bool { selectedDayDetail != nil }

    /// The projection of any day — the same function the selected day uses.
    ///
    /// - Parameter date: any instant inside the day of interest; only its calendar day is used.
    /// - Returns: the day's sessions and exams, or `nil` when no plan is loaded. An empty day comes
    ///   back as an `isEmpty` detail, never as `nil`: "nothing planned that day" and "nothing to show
    ///   because there is no plan" are different facts (E9), and only the second is a missing plan.
    func dayDetail(for date: Date) -> DayDetail? {
        guard let plan else { return nil }
        let day = StudyPlanCalendar.day(of: date, in: calendar)
        return DayDetail(
            date: day,
            sessions: StudyPlanMonthGridBuilder.sessions(on: day, in: plan.sessions, calendar: calendar),
            exams: StudyPlanMonthGridBuilder.exams(on: day, in: plan.input.examDates, calendar: calendar)
        )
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

    /// Loads the most recently updated plan.
    func load() async {
        state = .loading
        do {
            let plans = try await store.all()
            state = plans.first.map { .loaded($0) } ?? .empty
        } catch {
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
        // ONE CLOCK READ FOR THE WHOLE OPERATION (approved decision C4, 1 Dec 2026).
        // The session's marker and the plan's `updatedAt` describe the same moment, so they are taken
        // from one snapshot: reading the device clock twice can straddle a second boundary and leave a
        // plan whose marker is "later" than the write that carried it. Production behaviour is
        // unchanged — the default clock is `Date.now`.
        let clock = now()
        plan.sessions[index].startedAt = clock
        plan.updatedAt = clock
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
        plan.sessions[index].scheduledAt = Calendar.current
            .date(byAdding: .day, value: 1, to: session.scheduledAt) ?? session.scheduledAt
        plan.sessions[index].status = .pending
        plan.sessions[index].startedAt = nil
        // The write's timestamp comes from the injected clock (C4), like every other session action.
        // The ONE-DAY SHIFT above is still calendar arithmetic on the session's own time, not a clock
        // read: "the same time tomorrow" is a business rule and must not inherit the wall clock.
        plan.updatedAt = now()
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

    /// Fresh candidates that do not collide with preserved history.
    private func candidates(from fresh: [StudySession], avoiding preserved: [StudySession]) -> [StudySession] {
        fresh.filter { candidate in
            !preserved.contains { collides($0, candidate) }
        }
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
        guard var plan else { return }
        if let index = plan.sessions.firstIndex(where: { $0.id == session.id }) {
            plan.sessions[index].status = status
        }
        // The injected clock decides when the change happened (C4): `markDone` and `skip` are the two
        // status transitions a student makes, and both used to stamp the device clock, which made
        // their tests non-deterministic. Status semantics, identifiers and the persisted shape are
        // untouched — only the source of the timestamp changed.
        plan.updatedAt = now()
        await persist(plan)
    }

    private func persist(_ plan: StudyPlan) async {
        do {
            try await store.add(plan)
            state = .loaded(plan)
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}
