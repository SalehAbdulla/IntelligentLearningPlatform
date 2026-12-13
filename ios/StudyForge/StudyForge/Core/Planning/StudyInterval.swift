//
//  StudyInterval.swift
//  StudyForge
//
//  F06 Task 03 part two (F06-D / F06-E) — interval arithmetic, and nothing else.
//
//  WHY THIS EXISTS SEPARATELY FROM `TimeSlot`
//  -----------------------------------------
//  A `TimeSlot` is a GRID CELL: one hour, always, decided by `WeeklyAvailabilityGrid`. An interval is
//  any half-open span on one weekday, which is what a session, a merged run of blocks and a candidate
//  placement all need. Collapsing the two would tie session arithmetic to the grid's configuration and
//  make a 45-minute session unrepresentable.
//
//  SEMANTICS INHERITED, NOT INVENTED
//  ---------------------------------
//  Half-open, and "adjacent is not overlapping" — the same rule `StudyPlanViewModel.collides` already
//  uses for re-plan preservation (`start < otherEnd && otherStart < end`). That rule is established and
//  tested; restating it differently here would be a second definition of the same fact.
//
//  NO BUSINESS RULE LIVES HERE. Whether overnight sessions are allowed (J-13), whether a session may
//  run past midnight, and what happens when nothing fits are DECISIONS, not arithmetic. An interval
//  that ends before it starts is not a policy violation, it is not an interval — so `init?` refuses it.
//

import Foundation

/// A half-open span of minutes on one weekday: `[startMinute, endMinute)`.
///
/// `weekday` uses `Calendar` numbering (1 = Sunday … 7 = Saturday) — the same convention as
/// `TimeSlot.weekday` and `StudyPlanInput.blockedDays`, so no conversion table exists to get wrong.
struct StudyInterval: Equatable, Hashable, Sendable {

    /// Minutes in a nominal day. Intervals never cross it: a span that ends at 24:00 is the last one
    /// a day can hold, which is exactly what the 06:00–24:00 grid implies.
    static let minutesPerDay = 24 * 60

    let weekday: Int
    let startMinute: Int
    let endMinute: Int

    /// Fails rather than producing a nonsensical span.
    ///
    /// - Returns: `nil` for a weekday outside 1...7, a start before midnight, an end past midnight, or
    ///   an empty/negative length. `startMinute < endMinute` makes a zero-length interval impossible,
    ///   so nothing downstream has to special-case one.
    init?(weekday: Int, startMinute: Int, endMinute: Int) {
        guard (1...7).contains(weekday),
              startMinute >= 0,
              endMinute <= Self.minutesPerDay,
              startMinute < endMinute
        else { return nil }
        self.weekday = weekday
        self.startMinute = startMinute
        self.endMinute = endMinute
    }

    /// The same span a grid cell occupies.
    init?(_ slot: TimeSlot) {
        self.init(
            weekday: slot.weekday,
            startMinute: slot.startMinute,
            endMinute: slot.startMinute + slot.durationMinutes
        )
    }

    var durationMinutes: Int { endMinute - startMinute }

    /// True when the two spans share at least one minute **on the same weekday**.
    ///
    /// Adjacency is allowed: a session ending at 19:00 and one starting at 19:00 do not overlap, which
    /// is the rule `StudyPlanViewModel.collides` documents for re-plan preservation.
    func overlaps(_ other: StudyInterval, minimumBreak: Int = 0) -> Bool {
        guard weekday == other.weekday else { return false }
        return startMinute < other.endMinute + minimumBreak && other.startMinute < endMinute + minimumBreak
    }

    /// True when the two spans touch end-to-start on the same weekday.
    func isAdjacent(to other: StudyInterval) -> Bool {
        guard weekday == other.weekday else { return false }
        return endMinute == other.startMinute || other.endMinute == startMinute
    }

    /// True when `other` lies entirely inside this span (inclusive of equal bounds).
    func contains(_ other: StudyInterval) -> Bool {
        weekday == other.weekday
            && startMinute <= other.startMinute
            && other.endMinute <= endMinute
    }

    /// The maximal contiguous runs of a set of intervals, per weekday, ascending.
    ///
    /// Used by block placement: two selected hours 18:00–19:00 and 19:00–20:00 are ONE two-hour run,
    /// and a 90-minute session fits there but not in either hour alone. A gap closes the run.
    ///
    /// Overlaps are merged too, so a hand-built selection can never produce two runs that share a minute.
    static func mergedRuns(_ intervals: [StudyInterval]) -> [StudyInterval] {
        let ordered = intervals.sorted {
            $0.weekday != $1.weekday ? $0.weekday < $1.weekday : $0.startMinute < $1.startMinute
        }
        var runs: [StudyInterval] = []
        for interval in ordered {
            if let last = runs.last,
               last.weekday == interval.weekday,
               interval.startMinute <= last.endMinute,
               let merged = StudyInterval(
                   weekday: last.weekday,
                   startMinute: last.startMinute,
                   endMinute: max(last.endMinute, interval.endMinute)
               ) {
                runs[runs.count - 1] = merged
            } else {
                runs.append(interval)
            }
        }
        return runs
    }
}
