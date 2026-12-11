//
//  ManualSessionForm.swift
//  StudyForge
//
//  F06 S05 (`748:2`) — the state of the "Add session" sheet, as a VALUE.
//
//  WHY THE FORM IS NOT `@State` INSIDE THE VIEW
//  -------------------------------------------
//  The sheet has four controls, a derived preview line and a validation verdict. If that lives in a
//  `View`'s `@State`, none of it can be asserted on a machine without SwiftUI — and this developer has
//  no Mac. As a Foundation-only value type it runs in `tools/tests/f06` alongside the planner, so
//  "choosing a blocked day forbids Save" is a checked fact rather than a screenshot.
//
//  It holds NO rules. Every verdict comes from `ManualSessionValidator`, which already owns them; this
//  type supplies the defaults a form needs, the option lists a control needs, and the day range a
//  `DatePicker` needs. Duplicating a rule here is how the sheet and the write path start disagreeing.
//
//  WHAT IT DELIBERATELY DOES NOT HAVE
//  ----------------------------------
//  No `isSaving`, no store, no `Task`. Saving is a side effect and belongs to the screen's view model,
//  which is the one owner of the store seam. This value only says what the student typed and whether it
//  would be accepted.
//

import Foundation

/// What the student has filled in on the Add-session sheet.
struct ManualSessionForm: Equatable, Sendable {

    /// The subjects this plan may schedule. Supplied once, from `plan.input.subjects`.
    let subjects: [String]

    /// The chosen subject, or `nil` when the plan has none to choose from.
    var subject: String?

    /// Any instant on the intended day; only the calendar's `startOfDay` matters.
    var day: Date

    /// Minutes from local midnight — always one of `startMinuteOptions`.
    var startMinute: Int

    /// Minutes — always one of `durationOptions`.
    var durationMinutes: Int

    // MARK: Construction

    /// Seeds the sheet from the plan and the day the student was looking at.
    ///
    /// DEFAULTS ARE CHOSEN SO THE FORM OPENS VALID, not so it opens empty. The design (`748:2`) draws
    /// every field filled — "Data Structures", "Thu 1 October 2026", "19:00", "45 min" — so an empty
    /// sheet would be a different screen from the one specified. A day that has already passed is
    /// moved forward to today rather than shown as an error on launch: offering to add a session to
    /// yesterday is not a question anybody asks.
    init(plan: StudyPlan, day: Date, now: Date, calendar: Calendar = .current) {
        self.subjects = plan.input.subjects
        self.subject = plan.input.subjects.first

        let today = calendar.startOfDay(for: now)
        let proposed = calendar.startOfDay(for: day)
        self.day = proposed < today ? today : proposed

        self.startMinute = Self.defaultStartMinute
        // The plan's usable length, not its raw stored value: an unacceptable stored value must not
        // seed the sheet with a length the stepper cannot produce (corrected 2 Dec 2026).
        self.durationMinutes = plan.input.sessionDurationChoice.minutes
            ?? SessionDurationRule.defaultMinutes
    }

    /// An explicit initialiser for tests, which must be able to describe an invalid form on purpose.
    init(
        subjects: [String],
        subject: String?,
        day: Date,
        startMinute: Int,
        durationMinutes: Int
    ) {
        self.subjects = subjects
        self.subject = subject
        self.day = day
        self.startMinute = startMinute
        self.durationMinutes = durationMinutes
    }

    // MARK: Options

    /// When a session may start: every quarter hour the availability grid can hold, 06:00 … 23:45.
    ///
    /// WHY 15 AND NOT 60 (approved 10 Dec 2026). This list used to step by `slotMinutes` — a whole
    /// hour — so a student could not ask for 06:15 or 06:30 even though the availability grid, the
    /// planner and the drag gesture all work in quarter hours. It now steps by
    /// `SessionDurationRule.incrementMinutes`, the SAME increment the duration control and the drag
    /// snap use, and it is still derived from the grid rather than restated, so the sheet cannot offer
    /// a start the grid would refuse. Nothing is rounded: an unrepresentable start is not offered at
    /// all, and the validator still names a start that runs past midnight.
    static var startMinuteOptions: [Int] {
        stride(
            from: WeeklyAvailabilityGrid.dayStartMinute,
            to: WeeklyAvailabilityGrid.dayEndMinute - SessionDurationRule.incrementMinutes + 1,
            by: SessionDurationRule.incrementMinutes
        ).map { $0 }
    }

    /// The lengths the sheet offers — G04's own rule, so the two controls cannot disagree.
    static var durationOptions: [Int] { SessionDurationRule.options }

    /// 19:00 — a plausible evening slot, and the instant the F06 calendar frames show (`748:2`,
    /// `889:2`). Not 06:00: a sheet that opens at the first selectable hour would put every new
    /// session at dawn.
    static let defaultStartMinute = 19 * 60

    // MARK: Day range

    /// The days the chosen subject may be scheduled on, for the sheet's `DatePicker`.
    ///
    /// The plan-level deadline is INCLUSIVE (a session on the deadline day is inside it); a subject's
    /// exam date is EXCLUSIVE (the exam day is the boundary, and `ManualSessionValidator` refuses a
    /// session on it — see `.afterExam`).
    ///
    /// WHY THE PICKER IS BOUNDED AT ALL
    /// -------------------------------
    /// The validator is the gate, but a control that lets a student choose a day it will then reject is
    /// a trap. Bounding the picker removes the rejection at the source, and the validator still checks,
    /// because a sheet can sit open across midnight and "today" can move underneath it.
    ///
    /// - Returns: a closed range that is never empty: when the boundaries leave no legal day, both ends
    ///   collapse to today and the validator reports the real reason instead of the picker silently
    ///   offering nothing.
    func allowedDays(in plan: StudyPlan, now: Date, calendar: Calendar = .current) -> ClosedRange<Date> {

        let today = calendar.startOfDay(for: now)
        var upper = plan.input.deadline.map { calendar.startOfDay(for: $0) } ?? today

        if let subject,
           let exam = plan.input.examDates.first(where: { $0.subject == subject }) {
            let lastLegal = calendar.date(
                byAdding: .day,
                value: -1,
                to: calendar.startOfDay(for: exam.date)
            )
            if let lastLegal { upper = min(upper, lastLegal) }
        }

        return today...max(today, upper)
    }

    // MARK: Verdict

    /// What the student asked for, in the shape the validator reads.
    ///
    /// `subject ?? ""` rather than an optional: an empty name is not a subject the plan contains, so it
    /// is reported as `.unknownSubject` — the honest verdict for "nothing chosen yet" — instead of
    /// forcing every caller to special-case a missing draft.
    var draft: ManualSessionDraft {
        ManualSessionDraft(
            subject: subject ?? "",
            day: day,
            startMinute: startMinute,
            durationMinutes: durationMinutes
        )
    }

    /// Every reason this form may not be saved.
    func validation(
        in plan: StudyPlan,
        now: Date,
        calendar: Calendar = .current
    ) -> ManualSessionValidation {
        ManualSessionValidator.validate(draft, in: plan, now: now, calendar: calendar)
    }

    /// Whether Save may be tapped. The same verdict the write path will re-derive.
    func canSave(in plan: StudyPlan, now: Date, calendar: Calendar = .current) -> Bool {
        validation(in: plan, now: now, calendar: calendar).isValid
    }

    /// The session the form describes, once it is valid — the sheet's preview card, and the row the
    /// calendar will draw. `nil` while the form would be refused.
    func previewSession(
        in plan: StudyPlan,
        now: Date,
        calendar: Calendar = .current
    ) -> StudySession? {
        ManualSessionValidator.session(from: draft, in: plan, now: now, calendar: calendar)
    }

    // MARK: Editing

    mutating func select(subject: String?) {
        self.subject = subject
    }

    /// Steps the day by whole calendar days, clamped to `allowedDays`.
    mutating func stepDay(
        by days: Int,
        in plan: StudyPlan,
        now: Date,
        calendar: Calendar = .current
    ) {
        guard let moved = calendar.date(byAdding: .day, value: days, to: day) else { return }
        let range = allowedDays(in: plan, now: now, calendar: calendar)
        day = min(max(calendar.startOfDay(for: moved), range.lowerBound), range.upperBound)
    }
}

/// What happened when the student pressed Save.
///
/// A value, so the screen can render the outcome without interpreting an error, and so a test can
/// assert "nothing was written" as a case rather than by inspecting a store.
enum ManualSessionCommit: Equatable, Sendable {

    /// The store accepted the new plan. The calendar should be refreshed.
    case saved

    /// The draft was refused — at SAVE time, not at the time the field was edited. Nothing was written.
    case rejected(ManualSessionValidation)

    /// A valid draft the store refused to persist. The previous plan is untouched.
    case failed(AppError)

    /// Whether the sheet may close: only a completed save ends the flow.
    var didSave: Bool { self == .saved }

    /// The refusal, when the draft was rejected.
    var validation: ManualSessionValidation? {
        if case .rejected(let validation) = self { return validation }
        return nil
    }
}
