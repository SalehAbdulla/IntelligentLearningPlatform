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

    // Step 2 — availability ("When can you study?")

    /// Which part of the day the sessions may use: ONE choice for every selected day, or
    /// `.customHours` when the student sets their own window.
    enum PartChoice: Hashable, Sendable {
        case part(AvailabilityPart)
        case customHours
    }

    /// The chosen option. `.evening` by default because its 17:00 start is exactly where the
    /// planner placed a day's first session before this step existed, so a student who accepts
    /// every default gets the schedule they have always got.
    var partChoice: PartChoice? = .part(.evening)

    /// The days the student can study — `Calendar` numbering, 1 = Sunday … 7 = Saturday, the same
    /// numbering `blockedDays` and `TimeSlot.weekday` use.
    ///
    /// A set, because a day is either available or it is not; the order the chips are DRAWN in
    /// lives in `AvailabilityWeek.displayOrder` and never here, so there is one numbering in play.
    /// EMPTY by default: the step is a question, and preselecting days would answer it for the
    /// student. Continue stays disabled until one is chosen (`availabilityIsValid`), which is also
    /// why the summary lines stay hidden while there is nothing to describe.
    var selectedDays: Set<Int> = []

    /// The custom window's start hour and length.
    ///
    /// Both defaults sit inside the grid, so the option is usable the moment it is chosen; the
    /// pickers then move either value, and the pair is reported INVALID rather than trimmed when
    /// it no longer fits.
    var customStartHour = 18
    var customHourCount = 2

    /// The window the choice describes, or `nil` when nothing is chosen yet or the custom window
    /// does not fit the grid. The one place both kinds of choice become the same thing.
    var chosenWindow: AvailabilityWindow? {
        guard let partChoice else { return nil }
        switch partChoice {
        case .part(let part):
            return part.window
        case .customHours:
            let window = AvailabilityWindow(startHour: customStartHour, hours: customHourCount)
            return window.isValid ? window : nil
        }
    }

    /// Every weekday the student did NOT select, sorted — the complement of `selectedDays`.
    ///
    /// The planner and the stored plan keep reading `blockedDays`, exactly as before; what changed
    /// is where the list comes from. Deriving it here means the chip row and the restriction the
    /// scheduler honours cannot disagree.
    var blockedDays: [Int] { (1...7).filter { !selectedDays.contains($0) } }

    /// The weekly budget handed to the planner: the selected days times the chosen part's hours.
    ///
    /// Zero when there is nothing to plan — no day selected, or a custom window that does not fit
    /// — a state the wizard refuses to continue from, so it never reaches the planner. Otherwise it
    /// is clamped to `AvailabilityWindow.maxWeeklyHours` (168), the most a calendar week holds and
    /// the ceiling the planner's own week implies. The four parts top out at 7 × 6 = 42, so the
    /// clamp is a guard rail rather than something a student can hit.
    var weeklyHours: Int {
        guard let window = chosenWindow, !selectedDays.isEmpty else { return 0 }
        return min(selectedDays.count * window.hours, AvailabilityWindow.maxWeeklyHours)
    }

    /// The grid cells the choice covers — the chosen window on every selected day.
    ///
    /// This is what travels to the plan beside `blockedDays`, so what the student tapped is
    /// recorded as availability instead of being inferred later.
    var timeBlocks: [TimeSlot] {
        guard let window = chosenWindow else { return [] }
        return AvailabilityWeek.displayOrder
            .filter { selectedDays.contains($0) }
            .flatMap { window.slots(on: $0) }
    }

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

    // MARK: Blocks (F06 "Plan your day")

    /// The blocks the new plan will carry: the classes carried over from the last plan, plus any
    /// study block the student adds here.
    ///
    /// WHY THE CLASSES CARRY OVER AND THE STUDY BLOCKS DO NOT
    /// ------------------------------------------------------
    /// A class is a fact about the student's term — it must keep constraining every plan until it
    /// is deleted. A study block is a decision about the plan being replaced; copying it into the
    /// new one would silently re-commit the student to hours they are re-planning precisely because
    /// they changed.
    private(set) var blockDraft: [StudyBlock] = []

    /// Only the busy blocks, which is what the conflict card reads.
    var classBlocks: [StudyBlock] { blockDraft.filter { $0.kind == .class } }

    /// Every class block that overlaps the chosen window on a chosen day.
    ///
    /// Computed from real blocks through the pure rule in `Core/Planning`, so the count on screen
    /// and the sentence under it cannot describe different sets.
    var conflicts: [StudyConflict] {
        guard let window = chosenWindow else { return [] }
        return StudyBlockConflicts.conflicts(days: selectedDays, window: window, blocks: classBlocks)
    }

    /// "1 conflict" / "2 conflicts", or `nil` when there is nothing to report.
    var conflictTitle: String? {
        switch conflicts.count {
        case 0: return nil
        case 1: return L10n.planConflictTitleOne.string
        default: return L10n.planConflictTitle.string(conflicts.count)
        }
    }

    /// "Tue 17:00-19:00 overlaps Networks. Move it or keep it anyway."
    func conflictLine(_ conflict: StudyConflict) -> String {
        let day = AvailabilityWeek.abbreviatedName(for: conflict.weekday)
        return L10n.planConflictLine.string("\(day) \(conflict.rangeText)", conflict.blockTitle)
    }

    /// Loads the classes the last plan already carries, so the conflict card is grounded in what
    /// the student actually entered rather than in nothing.
    func loadBlocks() async {
        do {
            blockDraft = StudyBlock.sorted(try await store.all().first?.input.blocks.filter { $0.kind == .class } ?? [])
        } catch {
            // A failure here only means the conflict card starts empty; it must not block the
            // wizard, and `generate()` still writes whatever the student adds.
            blockDraft = []
        }
    }

    /// Replaces the draft — the Blocks sheet's callback.
    func updateBlocks(_ blocks: [StudyBlock]) {
        blockDraft = StudyBlock.sorted(blocks)
    }

    /// "Step 2 of 4. Tap the days, then choose when."
    var stepHint: String {
        L10n.planAvailabilityStepHint.string(step.rawValue + 1, Step.allCases.count)
    }

    private(set) var isSaving = false
    private(set) var error: AppError?
    private(set) var savedPlan: StudyPlan?

    private let store: any StudyPlanStore

    /// The wizard's clock. Injected so a test can pin "today": the deadline rule is relative to the
    /// start of the current local day, and a test that read the machine clock could only assert it
    /// by luck (house rule — never assert on `Date.now`).
    private let now: () -> Date

    init(store: any StudyPlanStore, now: @escaping () -> Date = { .now }) {
        self.store = store
        self.now = now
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
    var availabilityTitle: String { L10n.planAvailabilityTitle.string }
    var availabilitySubtitle: String { L10n.planAvailabilitySubtitle.string }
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

    /// Whether the step is answerable at all: at least one day to study on, and a part of the day
    /// (or custom window) that fits the grid.
    ///
    /// docs/02 §6 lists "No availability selected" as an edge case, and decision 2 adds its
    /// companion: a window that runs past midnight must be shown as invalid, never quietly trimmed.
    /// Continue reads this, and `generate()` checks it again, so a caller that skips the step
    /// cannot bypass either rule.
    var availabilityIsValid: Bool {
        !selectedDays.isEmpty && chosenWindow != nil
    }

    var canContinue: Bool {
        switch step {
        case .subjects: !subjects.isEmpty
        case .availability: availabilityIsValid
        case .deadline: deadlineIsValid
        case .intensity: intensity != nil
        }
    }

    // MARK: Availability — copy

    /// "Part of the day (applies to Sat, Sun and Mon)".
    ///
    /// The day list is the SAME string the summary prints, so the heading and the summary cannot
    /// describe different days. With NO day selected the parenthetical used to read "(applies to no
    /// days)" — true, but it only described the state and left the student to work out the fix, so
    /// the heading now carries an instruction instead.
    var availabilityPartHeading: String {
        guard !selectedDaysText.isEmpty else { return L10n.planAvailabilityPartHeadingNoDays.string }
        return L10n.planAvailabilityPartHeading.string(selectedDaysText)
    }

    func partTitle(_ part: AvailabilityPart) -> String {
        switch part {
        case .morning: L10n.planAvailabilityPartMorning.string
        case .afternoon: L10n.planAvailabilityPartAfternoon.string
        case .evening: L10n.planAvailabilityPartEvening.string
        case .late: L10n.planAvailabilityPartLate.string
        }
    }

    /// "06:00 - 12:00" — the part's own hours, so each option explains itself.
    func partDetail(_ part: AvailabilityPart) -> String { part.window.rangeText }

    func isPartSelected(_ part: AvailabilityPart) -> Bool { partChoice == .part(part) }

    func select(_ part: AvailabilityPart) { partChoice = .part(part) }

    var customHoursTitle: String { L10n.planAvailabilityCustomHours.string }

    /// Whether the custom draft window does not fit the grid.
    ///
    /// The DRAFT's own verdict, independent of which option is chosen: the pickers keep their numbers
    /// after the student switches to a part of the day, so the two facts have to be separable.
    var customWindowIsInvalid: Bool {
        !AvailabilityWindow(startHour: customStartHour, hours: customHourCount).isValid
    }

    /// Whether the "those hours run past midnight" reason may be shown — only while Custom hours is
    /// the SELECTED option.
    ///
    /// Gating on validity alone is what made the message contradict the screen: the draft numbers
    /// stay behind after the student picks Evening, and a stale 22:00 + 6 h then reported an error
    /// about a window that was not in force while the grid beside it showed Evening selected.
    var showsCustomHoursInvalidMessage: Bool { isCustomHoursSelected && customWindowIsInvalid }

    /// The custom option's supporting line: the window it would use, or — while Custom hours is
    /// chosen and the draft no longer fits — the reason it cannot be used, which is the same state
    /// that disables Continue.
    var customHoursDetail: String {
        let window = AvailabilityWindow(startHour: customStartHour, hours: customHourCount)
        if showsCustomHoursInvalidMessage { return L10n.planAvailabilityCustomInvalid.string }
        // Unselected and stale: an unselected option has no window in force, so the row says nothing
        // rather than print a range the grid does not offer.
        return window.isValid ? window.rangeText : ""
    }

    var customStartTitle: String { L10n.planAvailabilityCustomStart.string }
    var customDurationTitle: String { L10n.planAvailabilityCustomDuration.string }
    var isCustomHoursSelected: Bool { partChoice == .customHours }

    func selectCustomHours() { partChoice = .customHours }

    func isDaySelected(_ weekday: Int) -> Bool { selectedDays.contains(weekday) }

    /// "Sat, Sun and Mon" — the selected days in chip order, named by the OS.
    ///
    /// The conjunction is the catalogue's (`plan.availabilityDayJoiner`), not a literal: Arabic
    /// joins the same list with its own word, and a sentence assembled in code cannot be localised.
    var selectedDaysText: String {
        let names = AvailabilityWeek.displayOrder
            .filter { selectedDays.contains($0) }
            .map(AvailabilityWeek.abbreviatedName(for:))
        guard let last = names.last else { return "" }
        guard names.count > 1 else { return last }
        return L10n.planAvailabilityDayJoiner.string(names.dropLast().joined(separator: ", "), last)
    }

    /// "6 days · Evening · about 24 h a week" — selected days × the chosen window's hours.
    ///
    /// `nil` when there is nothing selectable to describe (no day, or a window that does not fit),
    /// so the screen shows no figure at all rather than a misleading zero.
    var availabilitySummary: String? {
        guard chosenWindow != nil, !selectedDays.isEmpty else { return nil }
        let days = selectedDays.count
        let hours = weeklyHours
        let name = selectedWindowTitle
        // "1 days" is not English; the plural forms arrive with the Arabic catalogue, so the
        // singular has its own key in the meantime (the same two-key shape the profile step uses
        // for its hours readout, without needing a .stringsdict yet).
        return days == 1
            ? L10n.planAvailabilitySummaryOne.string(days, name, hours)
            : L10n.planAvailabilitySummary.string(days, name, hours)
    }

    /// "Tue, Wed and Thu, 17:00 - 21:00" — the day list and the raw minutes of the chosen window.
    ///
    /// `nil` under the same conditions as `availabilitySummary`: the line would otherwise start
    /// with a comma and describe a window that is not in force.
    var availabilityWindowSummary: String? {
        guard let window = chosenWindow, !selectedDays.isEmpty else { return nil }
        return L10n.planAvailabilityWindow.string(selectedDaysText, window.startText, window.endText)
    }

    /// What the `%@` in the summary line calls the choice.
    private var selectedWindowTitle: String {
        if case .part(let part) = partChoice { return partTitle(part) }
        // Reached while `.customHours` is chosen — the only other state a drawn summary can be in.
        return customHoursTitle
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

    /// Adds or removes one weekday from the SELECTED set.
    ///
    /// The name is kept because the question it answers is still "can this day be studied?"; what
    /// changed is the storage — `blockedDays` is now the complement, computed from `selectedDays`.
    /// Range-guarded, so an out-of-range tap is a no-op rather than a value the planner would have
    /// to interpret.
    func toggleBlockedDay(_ weekday: Int) {
        guard (1...7).contains(weekday) else { return }
        if selectedDays.contains(weekday) {
            selectedDays.remove(weekday)
        } else {
            selectedDays.insert(weekday)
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
        // reaches the store can carry a week with no studyable day or a window the student was
        // shown as invalid — a caller that skips the availability step cannot bypass either rule.
        // `deadlineIsValid(at:)` is re-checked here as well as in `canContinue`, so nothing that
        // reaches the store can carry a deadline the wizard would not have let the student continue
        // past — a caller that skips the deadline step cannot bypass the rule. It is judged against
        // `clock`, the same instant the plan is scheduled from.
        guard !isSaving, let intensity, !subjects.isEmpty, availabilityIsValid,
              deadlineIsValid(at: clock), let window = chosenWindow else { return }
        isSaving = true
        defer { isSaving = false }

        // In the order the student sees the subjects, so the plan is written the way the wizard
        // listed it. A subject whose row was never switched on contributes nothing.
        let courseExams: [CourseExam] = subjects.compactMap { subject in
            examDates[subject].map { CourseExam(subject: subject, date: $0) }
        }

        // `weeklyHours` and `timeBlocks` are derived from the selection, and `blockedDays` from its
        // complement — so what is written is exactly what the chips and the summary showed.
        // `partStartHour` and `partHours` are the whole of what the scheduler learns from step 2:
        // where the window opens and how wide it is, so it can stop at its end.
        let input = StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            deadline: hasDeadline ? deadline : nil,
            examDates: courseExams,
            intensity: intensity,
            blockedDays: blockedDays,
            timeBlocks: timeBlocks,
            partStartHour: window.startHour,
            partHours: window.hours,
            blocks: blockDraft
        )
        let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: clock))

        do {
            try await store.add(plan)
            savedPlan = plan
        } catch {
            self.error = AppError.from(error)
        }
    }
}
