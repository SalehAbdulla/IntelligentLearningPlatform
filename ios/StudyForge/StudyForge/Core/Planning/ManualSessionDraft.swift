//
//  ManualSessionDraft.swift
//  StudyForge
//
//  F06 S05 — what the student typed into "add a session", and whether it may be saved.
//
//  WHY THE RULES ARE NOT IN THE VIEW
//  ---------------------------------
//  "You cannot put a session there" is a claim about the plan, not about a form. Six screens could
//  ask it (the sheet, a future drag-to-create, an import), and a rule written into one of them is a
//  rule the others will contradict. Every check below is a pure function of (draft, plan, now),
//  which is also the only way it can be asserted without a simulator.
//
//  WHAT IS *NOT* DECIDED HERE
//  --------------------------
//  Which durations a student may choose is a design decision (`F06-S1-DURATION` is exploratory and
//  the G04 stepper's range is unconfirmed), so this validator accepts **any** positive duration and
//  checks only that it is usable. The offered values belong to the view and to the owner's decision.
//
//  A REJECTED DRAFT IS NEVER "FIXED"
//  --------------------------------
//  Nothing here relocates, shortens or merges the student's choice. Validation reports; the caller
//  decides. A manually placed session that cannot be placed is refused, never quietly moved.
//

import Foundation

/// What the student asked for, before it becomes a `StudySession`.
struct ManualSessionDraft: Equatable, Sendable {
    var subject: String
    /// Any instant on the intended day; the calendar's `startOfDay` is what matters.
    var day: Date
    /// Minutes from local midnight.
    var startMinute: Int
    var durationMinutes: Int
}

/// Everything that can be wrong with a draft, in the order a sheet should list it.
enum ManualSessionIssue: String, Equatable, Sendable, CaseIterable {
    case unknownSubject
    case invalidDuration
    case invalidStart
    /// The session would run past midnight — outside the approved no-overnight direction.
    case crossesMidnight
    case inThePast
    case blockedDay
    case afterDeadline
    case afterExam
    case outsideAvailability
    case overlapsExisting
}

/// The verdict: every issue found, not just the first.
///
/// ALL issues rather than one, because a sheet that reveals its objections one at a time makes the
/// student reload the form to discover the next problem.
struct ManualSessionValidation: Equatable, Sendable {
    let issues: [ManualSessionIssue]

    var isValid: Bool { issues.isEmpty }

    init(issues: [ManualSessionIssue] = []) {
        // Canonical order, so two verdicts with the same content are equal and a test can assert the
        // sequence rather than a set.
        self.issues = ManualSessionIssue.allCases.filter { issues.contains($0) }
    }
}

/// The rules for one manual session. Pure; no clock, no store, no policy beyond what is approved.
enum ManualSessionValidator {

    /// Validates `draft` against `plan`.
    ///
    /// - Parameter now: the current instant, injected so "in the past" is testable.
    static func validate(
        _ draft: ManualSessionDraft,
        in plan: StudyPlan,
        now: Date,
        calendar: Calendar = .current
    ) -> ManualSessionValidation {

        var issues: [ManualSessionIssue] = []

        let dayStart = calendar.startOfDay(for: draft.day)
        let weekday = calendar.component(.weekday, from: dayStart)
        let start = draft.startMinute
        let end = start + draft.durationMinutes

        if !plan.input.subjects.contains(draft.subject) { issues.append(.unknownSubject) }
        if draft.durationMinutes <= 0 { issues.append(.invalidDuration) }

        if start < 0 || start >= 24 * 60 {
            issues.append(.invalidStart)
        } else if end > 24 * 60 {
            // No overnight sessions (approved direction). Ending exactly at 24:00 is allowed: the
            // session occupies the last minute of the day and none of the next.
            issues.append(.crossesMidnight)
        }

        if dayStart < calendar.startOfDay(for: now) { issues.append(.inThePast) }
        if plan.input.blockedDays.contains(weekday) { issues.append(.blockedDay) }

        if let deadline = plan.input.deadline,
           dayStart > calendar.startOfDay(for: deadline) {
            issues.append(.afterDeadline)
        }

        if let exam = plan.input.examDates.first(where: { $0.subject == draft.subject }),
           dayStart >= calendar.startOfDay(for: exam.date) {
            issues.append(.afterExam)
        }

        // Inside the student's declared availability, when they declared any.
        //
        // A plan with no `timeBlocks` predates the grid and says nothing about availability, so the
        // check is skipped rather than failing every slot — "no data" is not "no time".
        if !plan.input.timeBlocks.isEmpty, start >= 0, end > start {
            let runs = BlockPlacement.runs(on: weekday, in: plan.input.timeBlocks)
            if !runs.contains(where: { $0.startMinute <= start && end <= $0.endMinute }) {
                issues.append(.outsideAvailability)
            }
        }

        // No overlap with an existing session on the same day — with the approved ONE MINIMUM BREAK
        // between sessions placed inside declared blocks (`BlockPlacement.minimumBreakMinutes`), which is
        // the same rule the planner and `AddStudyTime` use. Without it a drag could land a session 15
        // minutes after another one ends and the strip would call that free time.
        let breakMinutes = plan.input.timeBlocks.isEmpty ? 0 : BlockPlacement.minimumBreakMinutes
        if start >= 0, end > start,
           let candidate = StudyInterval(
               weekday: weekday,
               startMinute: start,
               endMinute: min(end + breakMinutes, 24 * 60)
           ) {
            let sameDay = plan.sessions.filter { calendar.startOfDay(for: $0.scheduledAt) == dayStart }
            let clash = sameDay.contains { session in
                let existingStart = calendar.component(.hour, from: session.scheduledAt) * 60
                    + calendar.component(.minute, from: session.scheduledAt)
                guard let span = StudyInterval(
                    weekday: weekday,
                    startMinute: existingStart,
                    endMinute: existingStart + session.estimatedMinutes + breakMinutes
                ) else {
                    // A neighbour that cannot be expressed inside one day occupies the rest of its
                    // start day. Conservative on purpose: refusing because of an unreadable neighbour
                    // is recoverable; accepting an overlap is not.
                    return existingStart < end
                }
                return span.overlaps(candidate)
            }
            if clash { issues.append(.overlapsExisting) }
        }

        return ManualSessionValidation(issues: issues)
    }

    /// The session a **valid** draft describes, or `nil` when it is invalid.
    ///
    /// The `nil` is the point: no call path can obtain a session from a rejected draft, so none can
    /// save one by forgetting to check the verdict first.
    static func session(
        from draft: ManualSessionDraft,
        in plan: StudyPlan,
        now: Date,
        calendar: Calendar = .current
    ) -> StudySession? {
        guard validate(draft, in: plan, now: now, calendar: calendar).isValid else { return nil }
        let dayStart = calendar.startOfDay(for: draft.day)
        guard let instant = calendar.date(byAdding: .minute, value: draft.startMinute, to: dayStart)
        else { return nil }
        return StudySession(
            subject: draft.subject,
            estimatedMinutes: draft.durationMinutes,
            scheduledAt: instant
        )
    }
}

/// The outcome of trying to add a hand-built session: a NEW plan, or the reasons it was refused.
///
/// A value, not a mutation: the plan passed in is never changed, so a refused draft cannot leave the
/// calendar half-updated and a cancelled sheet cannot have written anything.
enum ManualSessionSave: Equatable, Sendable {
    /// A new plan with the session appended, ready to persist.
    case saved(StudyPlan)
    /// Nothing to save, and every reason why.
    case rejected(ManualSessionValidation)

    var plan: StudyPlan? {
        if case .saved(let plan) = self { return plan }
        return nil
    }

    var validation: ManualSessionValidation? {
        if case .rejected(let validation) = self { return validation }
        return nil
    }
}

extension StudyPlan {

    /// Adds one validated manual session, returning a NEW plan.
    ///
    /// VALIDATION RUNS HERE, IMMEDIATELY BEFORE THE WRITE — not only when the form was edited. A
    /// sheet can sit open for minutes while the plan changes underneath (a session completed, a
    /// re-plan), so the check that matters is the one taken at save time. The form's earlier check
    /// exists to give feedback early, not to be trusted later.
    ///
    /// - Returns: `.saved` with the new plan, or `.rejected` with the full verdict. There is no third
    ///   outcome: an invalid draft cannot become a plan by any call path.
    func withManualSession(
        _ draft: ManualSessionDraft,
        now: Date,
        calendar: Calendar = .current
    ) -> ManualSessionSave {
        let verdict = ManualSessionValidator.validate(draft, in: self, now: now, calendar: calendar)
        guard verdict.isValid,
              let session = ManualSessionValidator.session(
                  from: draft, in: self, now: now, calendar: calendar
              )
        else {
            return .rejected(verdict)
        }

        var updated = self
        updated.sessions = sessions + [session]
        updated.updatedAt = now
        return .saved(updated)
    }
}
