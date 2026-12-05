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

    /// Whether at least one weekday remains studyable. docs/02 §6 lists "No availability
    /// selected" as an edge case: a week with every day blocked has no time to schedule into,
    /// so Continue stays disabled and `generate()` refuses — checked at both entry points so
    /// skipping the step cannot bypass the rule.
    var availabilityIsValid: Bool {
        !(1...7).allSatisfy { blockedDays.contains($0) }
    }

    var canContinue: Bool {
        switch step {
        case .subjects: !subjects.isEmpty
        case .availability: weeklyHours != nil && availabilityIsValid
        case .deadline: deadlineIsValid
        case .intensity: intensity != nil
        }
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
        isSaving = true
        defer { isSaving = false }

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
            blockedDays: blockedDays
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
