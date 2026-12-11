//
//  SessionReschedule.swift
//  StudyForge
//
//  F06 G06 (`65_StudyPlan_Calendar_Week_{M3}`) — moving a session by dragging its handle.
//
//  ONE RULEBOOK, NOT TWO
//  --------------------
//  A dragged session must obey exactly the rules a hand-built one does: inside the student's
//  availability, not on a blocked day, not before their deadline or on/after the exam, never across
//  midnight, never in the past, and never on top of another session. `ManualSessionValidator` already
//  decides all ten of those, for S05. Writing a second, drag-shaped copy of that arithmetic is how two
//  callers end up disagreeing about whether 23:30 + 60 minutes is legal — so this file owns NO rule. It
//  builds the SAME `ManualSessionDraft` the add-session sheet builds and asks the SAME validator.
//
//  WHY THE MOVED SESSION IS REMOVED FIRST
//  --------------------------------------
//  The validator's overlap check compares the draft against every session already on that day. The
//  session being dragged is one of them, so validating in place would report a collision with ITSELF and
//  a one-hour nudge inside the same day would be refused — the most common drag of all. The session is
//  therefore taken OUT of a copy, the copy is validated, and the session is put back only when the
//  verdict is clean. That also gives the rejection path its needed property for free: a refused move
//  returns nothing at all, so the caller's plan is untouched by construction rather than by discipline.
//
//  WHAT A DRAG MAY NOT TOUCH (preserved history)
//  --------------------------------------------
//  Only a `pending` session may move. A completed or skipped session is a record of what the student
//  said happened; relocating it would restate that record. The F06 re-plan flow already refuses to
//  disturb completed sessions (`ReplanProposal`), and the week view must not have a second, weaker
//  answer. In-progress sessions (`startedAt != nil`) are refused for the same reason — the student is
//  in them.
//
//  NO MUTATION, NO CLOCK
//  ---------------------
//  Pure. `now` and `calendar` are parameters, exactly as in `ManualSessionValidator`, so a Windows
//  harness can assert every branch without a simulator.
//

import Foundation

/// Why a move could not even be attempted — distinct from a move that was attempted and REFUSED by a
/// study rule, because the two need different words on screen and different tests.
enum SessionMoveRefusal: Equatable, Sendable {

    /// No session with that id in this plan. Happens legitimately: the sheet was opened, the plan was
    /// re-planned underneath it, and the block the student grabbed no longer exists.
    case sessionNotFound

    /// The session is completed, skipped or in progress. History does not move.
    case notPending

    /// The day and minute could not be turned into an instant in this calendar. Treated as a refusal
    /// rather than an assertion, because a calendar that cannot express a date is a runtime condition,
    /// not a programmer error — the same stance `StudyPlanMonthScreen` takes.
    case unrepresentableTime

    /// The session's stored status came from a build that knows more than this one, so moving it
    /// would overwrite evidence this app cannot read (FIX-03).
    case sessionLocked

    /// The move was legal and the STORE refused the write. Distinct from `rejected`, because no study rule
    /// objected — the failure is the storage layer's, and the plan on disk is unchanged.
    case writeFailed
}

/// The result of one drag, as a value.
///
/// `moved` carries the WHOLE plan rather than a mutated session, so the caller has one object to write
/// and the two failure cases cannot accidentally leave a half-updated plan behind.
enum SessionMoveOutcome: Equatable, Sendable {
    case moved(StudyPlan)
    case rejected(ManualSessionValidation)
    case refused(SessionMoveRefusal)

    /// The plan to write, or `nil` when nothing may be written.
    var plan: StudyPlan? {
        if case .moved(let plan) = self { return plan }
        return nil
    }

    /// Whether the store should be touched at all.
    var isMovable: Bool { plan != nil }
}

/// Moves one session to a new day and start minute, subject to the ten rules S05 already enforces.
enum SessionRescheduler {

    /// Reschedules `sessionID` to `day` at `startMinute` (minutes from local midnight).
    ///
    /// - Parameters:
    ///   - plan: the CURRENT document. Pass the store's copy, not a screen's — a drag applied to a stale
    ///     plan is the same overwrite the re-plan flow was corrected to avoid.
    ///   - now: injected, so "the move is into the past" is testable.
    ///   - calendar: injected, so a DST day and a non-Monday `firstWeekday` are testable and so the
    ///     wall-clock time survives a clock change.
    /// - Returns: `.moved` with the new plan, `.rejected` with EVERY rule the move broke, or `.refused`
    ///   when no rule was consulted at all.
    static func move(
        _ plan: StudyPlan,
        sessionID: String,
        toDay day: Date,
        startMinute: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> SessionMoveOutcome {

        guard let index = plan.sessions.firstIndex(where: { $0.id == sessionID }) else {
            return .refused(.sessionNotFound)
        }

        let session = plan.sessions[index]

        // History does not move. In-progress counts as history for this purpose: the student is inside
        // the session, and quietly relocating the block they are looking at is worse than refusing.
        guard session.status == .pending, session.startedAt == nil else {
            return .refused(.notPending)
        }

        // The copy WITHOUT the session under test, so the overlap rule cannot fire on itself.
        var stripped = plan
        stripped.sessions.remove(at: index)

        // The SAME draft shape S05 builds, handed to the SAME validator.
        let draft = ManualSessionDraft(
            subject: session.subject,
            day: day,
            startMinute: startMinute,
            durationMinutes: session.estimatedMinutes
        )
        let validation = ManualSessionValidator.validate(
            draft,
            in: stripped,
            now: now,
            calendar: calendar
        )

        // Nothing is written and nothing is returned when any rule objects. `stripped` is a local copy,
        // so the caller's plan has not been touched by a single byte.
        guard validation.isValid else { return .rejected(validation) }

        let newStart = calendar.startOfDay(for: day)
        guard let scheduledAt = calendar.date(
            bySettingHour: startMinute / 60,
            minute: startMinute % 60,
            second: 0,
            of: newStart
        ) else {
            return .refused(.unrepresentableTime)
        }

        // `id` is `let` on `StudySession` on purpose — a session's identity survives being moved, so the
        // detail sheet, the reminder and the plan diff all still refer to the same session afterwards.
        // `startedAt` is cleared: that property's own doc says a reschedule clears it, because a session
        // moved to another day has not been started on the new one.
        var moved = session
        do {
            try moved.reschedule(to: scheduledAt)
        } catch {
            // A locked session cannot be dragged: its stored status is evidence from a newer build,
            // and moving it would rewrite the record. Refused, not silently skipped (FIX-03).
            return .refused(.sessionLocked)
        }

        stripped.sessions.append(moved)
        // Sorted, so two plans that differ only in insertion order cannot compare unequal and a diff
        // report cannot depend on where the dragged session happened to sit.
        stripped.sessions.sort { $0.scheduledAt < $1.scheduledAt }
        stripped.updatedAt = now

        return .moved(stripped)
    }
}

