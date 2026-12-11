//
//  BlockPlacement.swift
//  StudyForge
//
//  F06 Task 03 part two (F06-D) — where a session of a given length COULD go, given the blocks.
//
//  PRIMITIVES ONLY. NOTHING IS SCHEDULED HERE.
//  ------------------------------------------
//  `StudyPlanner.schedule` is untouched by this change. F06-D's DoD is that a plan without blocks is
//  byte-identical to today's output, and the workflow is not finished until **J-12** (which input is
//  authoritative when blocks and `weeklyHours` both exist) is answered — so this file computes the
//  candidate positions and stops. A later change activates them behind `!input.timeBlocks.isEmpty`,
//  where inertness is provable.
//
//  WHY CANDIDATES AND NOT A SCHEDULE
//  --------------------------------
//  Choosing WHICH candidate to use is a policy: round-robin by subject, earliest-first, and what to do
//  when none fits are all decisions. What is arithmetic — and therefore assertable today — is that a
//  45-minute session needs a contiguous 45 minutes, that two adjacent hours form one such run, and that
//  a gap breaks it.
//

import Foundation

/// Deterministic placement candidates inside a set of selected blocks.
enum BlockPlacement {

    /// The gap the approved availability-grid work keeps between two sessions placed inside the
    /// student's declared blocks (`feat/F06-availability-grid`, 77053fd3).
    ///
    /// RESTORED 10 Dec 2026. The integration into `local/sprint2` dropped this constant, its
    /// `conflicts(_:_:breakMinutes:)` helper, the step in `candidateStarts` and the break-aware
    /// `capacity`, so the planner packed sessions back to back again — visible as 06:00/06:45 where
    /// the approved branch produces 06:00/07:00. Nothing here is new: it is the approved rule, put back.
    static let minimumBreakMinutes = 15

    /// Whether two sessions are too close to co-exist, measured with an optional break on the end.
    static func conflicts(_ first: StudySession, _ second: StudySession, breakMinutes: Int = 0) -> Bool {
        let firstEnd = first.scheduledAt.addingTimeInterval(TimeInterval(first.estimatedMinutes + breakMinutes) * 60)
        let secondEnd = second.scheduledAt.addingTimeInterval(TimeInterval(second.estimatedMinutes + breakMinutes) * 60)
        return first.scheduledAt < secondEnd && second.scheduledAt < firstEnd
    }

    /// The selected cells of one weekday as intervals, ascending.
    static func intervals(on weekday: Int, in slots: [TimeSlot]) -> [StudyInterval] {
        AvailabilityMinutes.slotsByWeekday(slots)[weekday]?
            .compactMap(StudyInterval.init) ?? []
    }

    /// The maximal contiguous runs available on `weekday` — the unit a session must fit inside.
    ///
    /// 18:00–19:00 and 19:00–20:00 merge into one 120-minute run, which is exactly the case that makes
    /// a 90-minute session placeable; 18:00–19:00 and 20:00–21:00 stay two runs, because the unselected
    /// hour between them is not available.
    static func runs(on weekday: Int, in slots: [TimeSlot]) -> [StudyInterval] {
        StudyInterval.mergedRuns(intervals(on: weekday, in: slots))
    }

    /// Every minute a session of `sessionMinutes` could start at on `weekday`, ascending.
    ///
    /// A start is offered only when the WHOLE session fits inside one run, so a candidate can never
    /// imply an appointment running into an hour the student did not select. Consecutive candidates are
    /// one session and one minimum break apart, producing a stable, repeatable list
    /// rather than an arbitrary selection of minutes.
    ///
    /// - Returns: `[]` for a non-positive duration, an unknown weekday, or no run long enough — never a
    ///   partial answer.
    static func candidateStarts(
        on weekday: Int,
        in slots: [TimeSlot],
        sessionMinutes: Int
    ) -> [Int] {
        guard sessionMinutes > 0 else { return [] }
        var starts: [Int] = []
        for run in runs(on: weekday, in: slots) {
            var minute = run.startMinute
            while minute + sessionMinutes <= run.endMinute {
                starts.append(minute)
                minute += sessionMinutes + minimumBreakMinutes
            }
        }
        return starts
    }

    /// How many sessions of `sessionMinutes` fit on `weekday` — the count behind the candidate list.
    static func capacity(on weekday: Int, in slots: [TimeSlot], sessionMinutes: Int) -> Int {
        guard sessionMinutes > 0 else { return 0 }
        return candidateStarts(on: weekday, in: slots, sessionMinutes: sessionMinutes).count
    }

    /// The same two answers for the whole week, keyed by weekday — for a capacity table or a test that
    /// wants every day at once without re-grouping.
    static func candidateStartsByWeekday(
        in slots: [TimeSlot],
        sessionMinutes: Int
    ) -> [Int: [Int]] {
        AvailabilityMinutes.slotsByWeekday(slots).mapValues { daySlots in
            let weekday = daySlots.first?.weekday ?? 0
            return candidateStarts(on: weekday, in: daySlots, sessionMinutes: sessionMinutes)
        }
    }
}
