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

    /// The calendar every date-level calculation runs against.
    ///
    /// NORMALISED ONCE, HERE, rather than trusted at each call site. `StudyPlanCalendar.normalized`
    /// forces the Gregorian identifier and the Monday-first week that the week strip and the month grid
    /// both require, while keeping the caller's **time zone and locale** — which the DST cases depend on.
    /// Doing it in `init` means the week projection, the day the student picks and the month projection
    /// all share ONE calendar, so they cannot disagree about which day is which.
    ///
    /// Injected for the same reason `now` is: a pinned week, a DST boundary and a `firstWeekday` that is
    /// not Monday are all impossible to assert against the device's changing settings.
    ///
    /// INTEGRATION NOTE (4 Dec 2026, PR #175 ⇄ #176). Both branches added a calendar HERE, at this exact
    /// line, each with its own `init`. They are one property, and the NORMALISING form is the one kept:
    /// every existing week suite already pins `firstWeekday = 2` (Monday), so normalising changes no
    /// expectation on either side (measured — `F06-tasbeeh.md` §38.3) while removing the disagreement it
    /// exists to prevent.
    private let calendar: Calendar

    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = StudyPlanCalendar.make()
    ) {
        let resolved = StudyPlanCalendar.normalized(calendar)
        self.store = store
        self.now = now
        self.calendar = resolved
        // BOTH projections are seeded from the injected clock, so a pinned-clock test sees the week and
        // the month it pinned, and neither can disagree with "today" in the other.
        self.displayedWeekStart = StudyWeekProjector.startOfWeek(containing: now(), calendar: resolved)
        self.displayedMonth = StudyPlanCalendar.monthStart(containing: now(), in: resolved)
        // Nothing is selected on launch: today is HIGHLIGHTED, not selected (C1), and a selection happens
        // only from an explicit tap.
        self.selectedDate = nil
    }

    // MARK: Calendar state (G06)

    /// The first day of the week on screen, at the start of that day.
    ///
    /// ONE source of truth for "which week am I looking at". A second copy on the view would let the
    /// date strip and the time grid name different weeks after a boundary step — the defect this
    /// property exists to make impossible.
    private(set) var displayedWeekStart: Date

    /// The month the calendar is showing, at the start of its first day (G07 · D1).
    ///
    /// Seeded from the INJECTED clock in `init`, never from `Date()` here, so a pinned-clock test sees the
    /// month it pinned. ONE value on purpose: the grid draws a month and the header names it, and a second
    /// copy would let the header name a different month from the cells beneath it.
    private(set) var displayedMonth: Date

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
            // D-09 (approved 12 Dec 2026): a pending session that was never started, whose end time
            // has passed, is MISSED. `afterSessionEnds` is exactly `StudySession.derivedStatus`'s
            // rule, so the week and the adherence maths cannot disagree about the same session.
            missedRule: .afterSessionEnds,
            calendar: calendar
        )
    }

    // `selectDate` is defined ONCE — further down, beside the month navigation — and it now moves the
    // WEEK and the MONTH in a single call. That is precisely the union the note above predicted, so the
    // week-scoped copy that used to live here was removed rather than kept alongside it: two definitions
    // of one selection rule is the defect, not the fix.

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
        // THE WEEK FOLLOWS THE SAME SELECTION (PR #176 ⇄ #175, 4 Dec 2026). Without this line, tapping a
        // cell in an ADJACENT month would move the grid to that month while the week strip went on showing
        // a week that does not contain the day marked selected — one tap, two contradictory answers. There
        // is still exactly ONE `selectedDate`; the week is derived from it, not stored twice.
        displayedWeekStart = StudyWeekProjector.startOfWeek(containing: day, calendar: calendar)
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

    func isMissed(_ session: StudySession) -> Bool {
        session.derivedStatus(at: now()) == .missed
    }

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

        let clock = now()
        let preserved = ReplanRequest.wholePlan.keptSessions(in: plan, calendar: calendar, now: clock)
        let movable = ReplanRequest.wholePlan.movableSessions(in: plan, calendar: calendar, now: clock)

        // Option A (approved compatibility carve-out): no history anywhere → the pre-G09
        // contract. Regenerate the entire week from a fresh planner run; nothing is "erased"
        // because nothing here was ever done, and a stale placeholder count (one leftover
        // session where the planner wants a full week) is corrected rather than preserved.
        // Outcome follows the same rule as every other exit path: `.saved` is claimed only
        // after the store accepted the write.
        if preserved.isEmpty {
            plan.sessions = ReplanProposer.reidentified(
                StudyPlanner.schedule(plan.input, now: clock), from: movable
            )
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

        plan.sessions = preserved + ReplanProposer.reidentified(Array(eligible.prefix(target)), from: movable)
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

        guard let valid = proposal.revalidated(against: live, calendar: calendar, now: now()) else {
            // Stale. Nothing is written and the week is untouched; the comparison is rebuilt from the
            // live plan so the student is never shown numbers about a plan that has moved.
            replanStaleRejected = true
            replanPreview = .idle
            state = .loaded(live)
            beginReplan(proposal.request)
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

        live.sessions[index].status = status
        // The INJECTED clock decides when the change happened (C4, from PR #175): `markDone` and `skip`
        // are the two transitions a student makes, and both used to stamp the device clock, which made
        // their tests non-deterministic. Applied to `live` — the document just re-read above — and NOT to
        // `plan`, the screen's copy: PR #176 removed that write for the reason in the comment above, and
        // taking the month branch's `plan.updatedAt = now()` verbatim would silently reintroduce it.
        live.updatedAt = now()
        await persist(live)
    }

    /// Writes the plan and mirrors the result into `state`.
    ///
    /// - Returns: `true` only when the store ACCEPTED the write. Every caller that claims success reads
    ///   this, because `state` alone cannot distinguish "saved" from "still the previously loaded plan
    ///   after a refused write".
    @discardableResult
    private func persist(_ plan: StudyPlan) async -> Bool {
        do {
            try await store.add(plan)
            state = .loaded(plan)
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
            let plans = try await store.all()
            state = plans.first.map { .loaded($0) } ?? .empty
        } catch {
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

    /// The sheet's title — "Add study time".
    ///
    /// It used to return `plan.requestedDuration` ("Requested: %@"), because the design has no
    /// "Add time" frame and the sheet borrowed the closest existing key. A navigation title has no
    /// argument, so the bar rendered the raw format specifier. The catalogue now carries its own
    /// `plan.addStudyTime` key — declared in `L10n`, paired in `Localizable.strings` — which names
    /// the action without a placeholder.
    var addTimeTitle: String { L10n.planAddStudyTime.string }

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
    var addTimeNoBlocksNote: String { L10n.planNoAvailabilityNote.string }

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

    /// The shortfall, as a sentence rather than a bare ratio: "Only 30 of 90 min fit before your plan
    /// ends." `addedMinutes` is what the window can hold, `extraMinutes` is what the student asked for —
    /// both come from the proposal the planner produced, so the words cannot disagree with the numbers
    /// the sheet is acting on.
    func addTimeCapacityNote(_ proposal: AddStudyTimeProposal) -> String {
        L10n.planAddTimeShortfall.string(proposal.addedMinutes, proposal.request.extraMinutes)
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
