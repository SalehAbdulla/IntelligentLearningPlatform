//
//  StudyPlanWizardViewModel.swift
//  StudyForge
//
//  Presentation logic for F06's wizard — subjects, availability, deadline, intensity — collecting
//  the input the scheduler turns into a week of sessions.
//
//  WHY THE INPUT IS A VALUE TYPE
//  -----------------------------
//  `StudyPlanInput` is the reusable "recipe" the re-plan re-runs. Keeping it a plain struct means a
//  re-plan is `schedule(input, now:)` again — no hidden state to reconstruct.
//

import Foundation

@MainActor
@Observable
final class StudyPlanWizardViewModel {

    enum Step: Int, CaseIterable {
        case subjects = 0
        case availability
        case deadline
        case intensity
    }

    var step: Step = .subjects

    // Step 1 — subjects
    var subjectText = ""
    var subjects: [String] = []

    // Step 2 — availability
    var weeklyHours: Int? = 8

    /// Weekdays the student cannot study — `Calendar` numbering, 1 = Sunday … 7 = Saturday.
    /// Sorted and unique (`toggleBlockedDay` keeps it that way), matching `StudyPlanInput`'s
    /// canonical form, so what the planner reads, what a test asserts and what disk holds is
    /// always the same list.
    private(set) var blockedDays: [Int] = []

    // Step 2 — the availability grid (F06-A)

    /// What the student has painted on the 7 × 18 hourly grid.
    ///
    /// HELD AS THE RAW SELECTION, not the effective one. A day can be blocked *after* cells on it
    /// were selected, and P01-B5 requires those cells to survive the block and return when it is
    /// lifted — so the taps live here untouched and `effectiveSlots` is a projection of them.
    ///
    /// Kept on the view model (not in `@State` inside the view) for the same reason `blockedDays`
    /// is: step navigation must not clear it, and `generate()` has to read the same value the grid
    /// drew.
    var selection = TimeBlockSelection()

    /// Whether a plan may be finalised with an **empty** grid.
    ///
    /// DECISION J-1, ISOLATED. Strict availability ("Continue needs at least one effective cell")
    /// is the intended behaviour for the new flow, but J-1 is not confirmed, and turning it on
    /// would also change the legacy path every existing `F06 Task 02` test covers — including
    /// `generatePersistsBlockedDays`, which legitimately generates with no grid at all. So the rule
    /// exists, is tested in both positions, and its DEFAULT is the approved legacy behaviour.
    /// Confirming J-1 is a one-line change to `.atLeastOneEffectiveSlot` in `init`.
    enum AvailabilityRequirement: Equatable, Sendable {
        /// Approved today: any non-blocked weekday may be finalised with no grid selection.
        case atLeastOneWeekday
        /// Intended for the grid flow, pending J-1: at least one cell that is not on a blocked day.
        case atLeastOneEffectiveSlot
    }

    var availabilityRequirement: AvailabilityRequirement

    /// Whether a shortfall may be **persisted** after the student accepts it (F06-C, decision J-4).
    ///
    /// DECISION J-4, ISOLATED. The warning, the numbers and the explicit accept action are all
    /// implemented and testable; whether accepting may WRITE is the owner's call. `pending` keeps
    /// the button visible but inert (no silent partial write, no lost plan); `permitted` enables
    /// the write and stamps `StudyPlan.partial`. Nothing else in the app changes when it flips.
    enum PartialPlanPolicy: Equatable, Sendable {
        case pendingBusinessDecision
        case permitted

        /// The single question `acceptPartialPlan()` and the sheet's enablement both ask.
        var permitsPersistence: Bool { self == .permitted }
    }

    var partialPlanPolicy: PartialPlanPolicy

    /// The un-saved plan and the numbers behind it, when generation scheduled less than was asked.
    ///
    /// A value rather than a `Bool` so the sheet can show WHAT was short, and so the plan the
    /// student is being asked about is the EXACT plan that will be saved — not a second generation
    /// that might differ.
    struct Shortfall: Identifiable, Equatable, Sendable {
        let id: String
        /// `weeklyHours` × 60.
        let requestedMinutes: Int
        /// What the generated plan actually holds.
        let schedulableMinutes: Int
        /// The generated plan, complete, unsaved.
        let plan: StudyPlan

        var missingMinutes: Int { max(0, requestedMinutes - schedulableMinutes) }

        init(id: String = UUID().uuidString, requestedMinutes: Int, schedulableMinutes: Int, plan: StudyPlan) {
            self.id = id
            self.requestedMinutes = requestedMinutes
            self.schedulableMinutes = schedulableMinutes
            self.plan = plan
        }
    }

    /// Set when a generation produced fewer minutes than were requested. `nil` at every other time.
    /// A non-nil value means **nothing was written**.
    private(set) var shortfall: Shortfall?

    // Step 3 — deadline
    var hasDeadline = false

    /// The plan-level deadline. The default remains a week out — seeded in `init` from the
    /// injected clock, so a pinned test sees the same default a student does.
    var deadline: Date

    /// Per-course exam dates, keyed by subject.
    ///
    /// A dictionary rather than the plan's `[CourseExam]` because this step edits one row at a
    /// time and already has the subject to hand, and the subjects step de-duplicates, so a
    /// subject is a sound key. `generate()` turns it into the array the plan stores, in subject
    /// order, so the plan is written in the order the student saw the rows.
    var examDates: [String: Date] = [:]

    // Step 4 — intensity
    var intensity: StudyIntensity? = .balanced

    /// G04's session length, or `nil` to follow the intensity.
    ///
    /// `nil` is the default on purpose: every existing plan and test keeps the intensity's length
    /// (30/45/60), and the extra control only records a choice the student actually made. Seeded to
    /// `SessionDurationRule.defaultMinutes` when the student first touches the stepper.
    var sessionMinutes: Int?

    private(set) var isSaving = false
    private(set) var error: AppError?
    private(set) var savedPlan: StudyPlan?

    private let store: any StudyPlanStore

    /// The wizard's clock. Injected so a test can pin "today": the deadline rule is relative to the
    /// start of the current local day, and a test that read the machine clock could only assert it
    /// by luck (house rule — never assert on `Date.now`).
    private let now: () -> Date

    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        availabilityRequirement: AvailabilityRequirement = .atLeastOneWeekday,
        partialPlanPolicy: PartialPlanPolicy = .pendingBusinessDecision
    ) {
        self.store = store
        self.now = now
        self.availabilityRequirement = availabilityRequirement
        self.partialPlanPolicy = partialPlanPolicy
        self.deadline = Calendar.current.date(byAdding: .day, value: 7, to: now()) ?? now()
    }

    // MARK: Deadline validation (docs/02 §6 edge case: "deadline in the past")

    /// The earliest date the plan-level deadline may take: the start of today, local calendar.
    var deadlineMinimum: Date {
        deadlineMinimum(at: now())
    }

    /// The same floor, derived from an EXPLICIT instant. `generate()` uses this form so the deadline
    /// it validates and the schedule it builds are judged against one clock reading — see the
    /// snapshot at the top of `generate()`.
    private func deadlineMinimum(at instant: Date) -> Date {
        Calendar.current.startOfDay(for: instant)
    }

    /// Whether the deadline may reach the planner. With the deadline switched off there is nothing
    /// to judge and the step is clear; with one, today counts — a "revise by tonight" deadline is
    /// legal — and only a date before today's start is rejected. Without this rule the planner
    /// silently compresses a past deadline into a one-day plan: `StudyPlanner` clamps a negative
    /// horizon to `max(1, …)` days, so the student gets a schedule that quietly ignores the date
    /// they entered rather than being told it is impossible.
    var deadlineIsValid: Bool {
        // Short-circuit preserved: with the deadline switched off there is nothing to judge, so the
        // clock is not read at all — exactly the behaviour before this correction.
        !hasDeadline || deadlineIsValid(at: now())
    }

    /// The same rule, judged against an explicit instant — the form `generate()` uses. Behaviour is
    /// identical for every other reader: `deadlineIsValid` simply passes the current instant in.
    private func deadlineIsValid(at instant: Date) -> Bool {
        !hasDeadline || deadline >= deadlineMinimum(at: instant)
    }

    // MARK: Copy

    var title: String { L10n.planTitle.string }
    var commonBackTitle: String { L10n.commonBack.string }
    var commonNextTitle: String { L10n.commonNext.string }
    var stepIndicator: String { L10n.planStepIndicator.string(step.rawValue + 1, Step.allCases.count) }
    var subjectsHeading: String { L10n.planSubjectsHeading.string }
    var subjectPlaceholder: String { L10n.planSubjectPlaceholder.string }
    var addSubjectTitle: String { L10n.planAddSubject.string }
    var availabilityHeading: String { L10n.planAvailabilityHeading.string }
    var deadlineHeading: String { L10n.planDeadlineHeading.string }
    var noDeadlineTitle: String { L10n.planNoDeadline.string }
    var intensityHeading: String { L10n.planIntensityHeading.string }
    var generateTitle: String { L10n.planGenerate.string }

    func intensityTitle(_ intensity: StudyIntensity) -> String {
        switch intensity {
        case .light: L10n.planIntensityLight.string
        case .balanced: L10n.planIntensityBalanced.string
        case .intensive: L10n.planIntensityIntensive.string
        }
    }

    var isLastStep: Bool { step == .intensity }

    // MARK: Availability

    /// The blocked weekdays as a set — the form every exclusion rule wants.
    var blockedWeekdaySet: Set<Int> { Set(blockedDays) }

    /// Every cell the student painted, blocked days included. A fact about the taps.
    var rawSlots: [TimeSlot] { selection.canonicalSlots }

    /// The cells the plan may actually use: `rawSlots` minus blocked weekdays, removed **once**
    /// (`AvailabilityMinutes.effectiveSlots` — membership, never subtraction).
    var effectiveSlots: [TimeSlot] { selection.slots(excluding: blockedWeekdaySet) }

    /// Whether at least one weekday remains studyable, AND — when the requirement is strict — at
    /// least one usable cell. docs/02 §6 lists "No availability selected" as an edge case: a week
    /// with every day blocked has no time to schedule into, so Continue stays disabled and
    /// `generate()` refuses; both entry points check, so skipping the step cannot bypass the rule.
    var availabilityIsValid: Bool {
        guard !(1...7).allSatisfy({ blockedDays.contains($0) }) else { return false }
        switch availabilityRequirement {
        case .atLeastOneWeekday:
            return true
        case .atLeastOneEffectiveSlot:
            return !effectiveSlots.isEmpty
        }
    }

    // MARK: Capacity readout (F06-B)

    /// The days the planner will spread the plan over: today → deadline, or a week with none.
    /// Mirrors `StudyPlanner.schedule`'s own span so the readout and the plan cannot disagree.
    var capacityWindowDays: Int {
        let clock = now()
        let end = hasDeadline ? deadline : clock.addingTimeInterval(7 * 86_400)
        let span = Calendar.current.dateComponents([.day], from: clock, to: end).day ?? 7
        return max(1, span)
    }

    /// Requested / effective / genuinely schedulable minutes for the current selection.
    ///
    /// `nil` when nothing is selected: with an empty grid there is nothing to report, and showing
    /// "0 min schedulable" to a student who has not started would read as an error rather than as
    /// a state. (The strict J-1 rule is what would make an empty grid a blocker; it is separate.)
    var capacity: AvailabilityCapacity? {
        guard let weeklyHours, !selection.isEmpty else { return nil }
        return AvailabilityCapacityCalculator.evaluate(
            slots: rawSlots,
            blockedWeekdays: blockedWeekdaySet,
            requestedMinutes: weeklyHours * 60,
            sessionMinutes: effectiveSessionMinutes,
            windowDays: capacityWindowDays,
            baseDay: Calendar.current.startOfDay(for: now())
        )
    }

    func isSelected(_ slot: TimeSlot) -> Bool { selection.contains(slot) }

    /// The grid's only gesture, routed through the view model so a cell on a blocked day can never
    /// enter the selection (the view also disables it — this is the second line of defence, and the
    /// one a keyboard/switch-control activation also goes through).
    func toggleTimeSlot(_ slot: TimeSlot) {
        guard !blockedDays.contains(slot.weekday) else { return }
        selection.toggle(slot)
    }

    /// Seeds the selection from a stored plan (a draft reopened for editing).
    func setSelection(_ slots: [TimeSlot]) {
        selection = TimeBlockSelection(slots: slots)
    }


    var canContinue: Bool {
        switch step {
        case .subjects: !subjects.isEmpty
        case .availability: weeklyHours != nil && availabilityIsValid
        case .deadline: deadlineIsValid
        case .intensity: intensity != nil && sessionDurationIsValid
        }
    }

    /// Whether the chosen session length is one the control can produce.
    ///
    /// `nil` (no choice) is valid by definition — it means "follow the intensity". An explicitly
    /// supplied length that is out of range or off the step is NOT quietly replaced by the intensity:
    /// it is reported, so `canContinue` blocks and the student sees that something is wrong instead
    /// of generating a plan at a length they did not choose. (`StudyPlanInput` still canonicalises as
    /// a last line of defence, but a value can no longer reach it unseen.)
    var sessionDurationIsValid: Bool {
        guard let sessionMinutes else { return true }
        return SessionDurationRule.isAllowed(sessionMinutes)
    }

    /// The length the wizard should report and schedule with.
    ///
    /// An unacceptable form value is NOT silently replaced here either (corrected 2 Dec 2026): it is
    /// reported by `sessionDurationIsValid`, which blocks Continue, so this property is only ever read
    /// while the form is usable. The fallback is stated once so the capacity readout and `generate()`
    /// cannot disagree about which length the plan will use.
    var effectiveSessionMinutes: Int {
        let chosen = sessionMinutes.flatMap { SessionDurationRule.isAllowed($0) ? $0 : nil }
        return chosen ?? (intensity ?? .balanced).sessionMinutes
    }

    // MARK: Actions

    func addSubject() {
        let name = subjectText.trimmingCharacters(in: .whitespacesAndNewlines)
        // Clear the field whatever happens: a blank entry is a no-op, not a reason to leave the
        // stray spaces sitting in the field.
        subjectText = ""
        guard !name.isEmpty else { return }
        if !subjects.contains(name) { subjects.append(name) }
    }

    func removeSubject(_ subject: String) {
        subjects.removeAll { $0 == subject }
        // Take the exam date with the subject. Keeping it would leave the wizard holding a date
        // for a course the student has just removed — a stale date by exactly the argument in
        // docs/09 Q11, which is the whole reason exam dates live on the plan instead of the profile.
        examDates[subject] = nil
    }

    /// Switches one subject's exam date on or off.
    ///
    /// Enabling seeds a date rather than leaving an empty entry, because `DatePicker` always holds
    /// a value: an empty slot would render the row as switched on with nothing visible to change.
    /// A week out is the plan-level deadline's own default, so the two controls on this step do not
    /// open disagreeing with each other.
    func setExamDate(enabled: Bool, for subject: String) {
        if enabled {
            // Seed ONLY when the row has no date yet, so re-enabling can never overwrite a date the
            // student picked. The default is measured from the INJECTED clock — the same clock `init`
            // uses for the plan-level deadline default — so the two "a week out" defaults on this
            // step cannot disagree about which day today is.
            if examDates[subject] == nil {
                let clock = now()
                examDates[subject] = Calendar.current.date(byAdding: .day, value: 7, to: clock) ?? clock
            }
        } else {
            examDates[subject] = nil
        }
    }

    /// Moves one subject's exam date. Called by that row's own picker.
    func setExamDate(_ date: Date, for subject: String) {
        examDates[subject] = date
    }

    /// Adds or removes one weekday from the blocked set. Range-guarded and kept sorted, so an
    /// out-of-range tap is a no-op rather than a value the planner would have to interpret.
    func toggleBlockedDay(_ weekday: Int) {
        guard (1...7).contains(weekday) else { return }
        if let index = blockedDays.firstIndex(of: weekday) {
            blockedDays.remove(at: index)
        } else {
            blockedDays.append(weekday)
            blockedDays.sort()
        }
    }

    func next() {
        guard let next = Step(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func generate() async {
        // ONE clock reading for the WHOLE generation. The deadline check below and the schedule at
        // the bottom of this method must judge "today" against the same instant: reading the clock
        // twice — once in the guard, once at the planner call — would let a student tapping Generate
        // across midnight validate against one day and be scheduled onto the next. That is precisely
        // the disagreement `deadlineMinimum` exists to prevent, so the guard takes the snapshot.
        let clock = now()

        // `availabilityIsValid` is re-checked here as well as in `canContinue`, so nothing that
        // reaches the store can carry a week with no studyable day — a caller that skips the
        // availability step cannot bypass the rule.
        // `deadlineIsValid(at:)` is re-checked here as well as in `canContinue`, so nothing that
        // reaches the store can carry a deadline the wizard would not have let the student continue
        // past — a caller that skips the deadline step cannot bypass the rule. It is judged against
        // `clock`, the same instant the plan is scheduled from.
        guard !isSaving, let weeklyHours, let intensity, !subjects.isEmpty,
              availabilityIsValid, deadlineIsValid(at: clock) else { return }

        // G04 GATE — AN UNUSABLE LENGTH NEVER BECOMES THE INTENSITY'S LENGTH (added 2 Dec 2026).
        //
        // `canContinue` already blocks the intensity step while `sessionDurationIsValid` is false, so the
        // SCREEN cannot reach here. A CALLER can: this method is `internal` and its guard did not include
        // the check, so anything holding the view model — a restored form, a future deep link, a test that
        // sets `sessionMinutes = 7` and calls `generate()` — built a `StudyPlanInput` carrying 7, and then
        // `StudyPlanInput.effectiveSessionMinutes` quietly scheduled the whole week at the intensity's 45
        // minutes. The student's number was accepted on screen and discarded on disk.
        //
        // The refusal is REPORTED, not silent: an early `return` with no state change is indistinguishable
        // from a dead button. This is the one place the three-state `SessionDurationChoice` becomes a
        // decision, and the decision is "do not generate what the student did not ask for".
        //
        // WHAT IS NOT AFFECTED, DELIBERATELY. `sessionMinutes == nil` stays valid: it is a plan written
        // before G04, and "follow the intensity" is the approved legacy behaviour that must keep working
        // forever. Only a value that WAS supplied and cannot be produced is refused.
        guard sessionDurationIsValid else {
            error = .server(reference: "plan-session-duration-refused")
            return
        }

        isSaving = true
        defer { isSaving = false }

        // G05 — OFFER THE RENDERER A TURN BEFORE THE WORK RUNS, AND CLAIM NOTHING MORE.
        //
        // Generation is a pure, synchronous computation, so without a suspension point `isSaving` goes
        // true and false inside one runloop turn and `StudyPlanGeneratingView` may never be drawn.
        // `await Task.yield()` creates a real suspension, which lets the main actor service anything
        // already queued — including a SwiftUI update — before the planner starts.
        //
        // WHAT THIS DOES NOT GUARANTEE (corrected 2 Dec 2026). A yield is not a frame. SwiftUI batches
        // its own work and may coalesce an update that lives for a few microseconds, so on a fast device
        // with a small plan the overlay can still go unrendered. This is a reasonable *opportunity* for
        // a frame, not a promise of one, and no test and no comment here may say otherwise.
        //
        // What makes the overlay genuinely visible in practice is the second suspension: `await
        // store.add(…)` inside `save(_:)`, which crosses into an actor and back. That one is a real
        // round trip and the state is `.isSaving == true` across it. It is still not asserted, because
        // asserting it needs a simulator.
        await Task.yield()

        // A new generation supersedes any previous question: leaving a stale shortfall on screen
        // while a fresh plan is built would let the student accept numbers that no longer describe
        // anything.
        shortfall = nil

        // In the order the student sees the subjects, so the plan is written the way the wizard
        // listed it. A subject whose row was never switched on contributes nothing.
        let courseExams: [CourseExam] = subjects.compactMap { subject in
            examDates[subject].map { CourseExam(subject: subject, date: $0) }
        }

        let input = StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            deadline: hasDeadline ? deadline : nil,
            examDates: courseExams,
            intensity: intensity,
            blockedDays: blockedDays,
            // F06-A's SINGLE crossing point (handoff §10). Canonical order, so what a test
            // asserts, what the grid drew and what is persisted are one sequence.
            timeBlocks: rawSlots,
            // G04: the student's chosen length travels with the input, so the plan they reload is the
            // plan they chose — `nil` means "follow the intensity", exactly as before.
            sessionMinutes: sessionMinutes
        )
        // The INJECTED-clock SNAPSHOT taken at the top of this method — not a second clock read:
        // a pinned test must schedule the week it pinned, and the deadline above was validated
        // against that same instant. Re-reading it here is what made the two disagree by however
        // long the wizard had been open.
        let sessions = StudyPlanner.schedule(input, now: clock)
        let draft = StudyPlan(input: input, sessions: sessions)

        // NEVER REPORT AN EMPTY PLAN AS SUCCESS (P01-B11). A generation that placed nothing is a
        // failure with a reason, not a plan — and any previous plan is left exactly as it was,
        // because the store is never touched on this path.
        guard !sessions.isEmpty else {
            error = .server(reference: "plan-empty-generation")
            return
        }

        // F06-C. Only the block path can come up short: the weekday path always places exactly
        // `weeklyHours` of sessions, so a "shortfall" there would be arithmetic noise (a 45-minute
        // intensity cannot divide 20 h) rather than a statement about the student's availability —
        // and inventing a warning for it would change behaviour the merged PRs already own.
        let requestedMinutes = weeklyHours * 60
        let scheduledMinutes = sessions.reduce(0) { $0 + $1.estimatedMinutes }
        if !input.timeBlocks.isEmpty, scheduledMinutes < requestedMinutes {
            // NOTHING IS SAVED HERE. The student is asked; `acceptPartialPlan()` is the only path
            // that may write a short plan, and only when the policy permits it.
            error = nil
            shortfall = Shortfall(
                requestedMinutes: requestedMinutes,
                schedulableMinutes: scheduledMinutes,
                plan: draft
            )
            return
        }

        await save(draft)
    }

    // MARK: Partial plan (F06-C)

    /// Accepts the plan the student was shown and persists it, flagged as partial.
    ///
    /// GATED TWICE, deliberately: the UI disables the button unless the policy permits, and this
    /// guard refuses the call anyway, so no future caller can bypass a pending business decision by
    /// invoking the method directly.
    func acceptPartialPlan() async {
        guard partialPlanPolicy.permitsPersistence, let shortfall, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        // THE SHORTFALL IS NOT RECORDED ON THE PLAN, AND THAT IS DELIBERATE.
        // `StudyPlan` carries no `partial` flag while J-4 is unapproved: a persisted property that
        // production may never legally write is schema weight, not a feature, and the promise it
        // would keep ("never silently save a partial plan") is already kept by this method existing
        // as the only path that can save one. See the essay above `StudyPlan`.
        await save(shortfall.plan)
        // Only clear the question once the store accepted the write — otherwise a failed save
        // would leave the student with neither the question nor the plan.
        if savedPlan != nil { self.shortfall = nil }
    }

    /// "Edit availability": back to step 2 with every tap still where the student left it.
    func adjustAvailability() {
        shortfall = nil
        step = .availability
    }

    /// "Cancel": dismiss the warning and write nothing.
    func cancelGeneration() {
        shortfall = nil
    }

    /// The one write path, so "saved only after the store accepted it" is structural.
    private func save(_ plan: StudyPlan) async {
        do {
            // Keep the STORE'S copy, not the one passed in (FD-17): it carries the authoritative
            // revision, and `savedPlan` is what the wizard reports and later writes from.
            savedPlan = try await store.add(plan)
            error = nil
        } catch {
            self.error = AppError.from(error)
        }
    }
}


// MARK: - Warning copy (F06-C)

extension StudyPlanWizardViewModel {

    /// "Not enough study time" — the warning's own title, already in both catalogues (PR #155).
    var shortfallTitle: String { L10n.planAvailabilityInsufficientTitle.string }

    /// The sentence under it.
    var shortfallBody: String { L10n.planAvailabilityInsufficientBody.string }

    var editAvailabilityTitle: String { L10n.planEditAvailability.string }
    var acceptPartialTitle: String { L10n.planAcceptPartialPlan.string }
    var cancelTitle: String { L10n.commonCancel.string }

    /// "Retry" — G05's recovery action, already in the catalogue.
    var retryTitle: String { L10n.commonRetry.string }

    /// No session fitted at all — its own key, because "3 h short" and "none of your blocks can
    /// hold a session" are different findings.
    var noSessionsSchedulableTitle: String { L10n.planNoSessionsSchedulable.string }

    /// A duration in the app's one duration format (`plan.minutes`, "%d min").
    func durationTitle(_ minutes: Int) -> String { L10n.planMinutes.string(minutes) }

    /// "Duration" — the catalogue's existing `plan.duration`, used as G04's stepper label so the
    /// control adds no new copy.
    var durationFieldTitle: String { L10n.planDuration.string }

    /// "Requested: 480 min".
    func requestedRowTitle(_ minutes: Int) -> String {
        L10n.planRequestedDuration.string(durationTitle(minutes))
    }

    /// "Schedulable: 300 min".
    func schedulableRowTitle(_ minutes: Int) -> String {
        L10n.planSchedulableDuration.string(durationTitle(minutes))
    }

    /// Whether the student's own grid selection can hold what they asked for — the readout's
    /// one-line summary, used by the wizard's availability step.
    ///
    /// Two LABELLED values joined by a separator, which is the existing convention in this feature
    /// (`StudyPlanView` composes "45 min · 17:00" the same way). No new copy, and nothing here is a
    /// borrowed label: each half carries its own.
    var capacitySummary: String? {
        guard let capacity else { return nil }
        return "\(requestedRowTitle(capacity.requestedMinutes)) · \(schedulableRowTitle(capacity.schedulableMinutes))"
    }
}

