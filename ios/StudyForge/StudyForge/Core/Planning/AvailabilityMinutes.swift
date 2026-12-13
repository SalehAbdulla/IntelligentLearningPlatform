//
//  AvailabilityMinutes.swift
//  StudyForge
//
//  F06 Task 03 part two (F06-B) — the ARITHMETIC of availability, with no policy in it.
//
//  WHY THERE IS NO `capacity(...)` FUNCTION HERE YET
//  ------------------------------------------------
//  Decision **J-2 / J-12** (unconfirmed) decides whether capacity is the sum of the selected blocks,
//  `weeklyHours`, or something between them, and whether a blocked weekday subtracts once or twice.
//  Writing that function now would be encoding a rule the owner has not given, so this file stops at
//  the two facts that need no decision:
//
//    · **raw availability** — the total the student has painted, and
//    · **availability on a named set of weekdays** — the same total restricted to whatever days a
//      caller considers usable.
//
//  The second is deliberately parameterised rather than "minus blocked days": subtracting is a POLICY
//  (J-2), and a caller that has been given the rule supplies the day set. That keeps this file valid
//  whichever way J-2 is answered, which is the whole point of building it before the answer.
//

import Foundation

/// Totals over a set of grid cells. Pure, deterministic, and free of business rules.
enum AvailabilityMinutes {

    /// Every minute the student painted, blocked weekdays included.
    ///
    /// This is the "raw availability" half of J-2: it is a fact about the grid, not about which days
    /// may be used. Summing `durationMinutes` (never assuming 60) means a future non-hourly grid is
    /// still counted correctly.
    static func rawMinutes(_ slots: [TimeSlot]) -> Int {
        slots.reduce(0) { $0 + $1.durationMinutes }
    }

    /// The minutes available on `weekdays` only.
    ///
    /// A cell on a weekday outside the set contributes nothing. Cells from any other weekday are
    /// counted exactly once, because the set is a membership test, not a list to iterate — so a caller
    /// cannot subtract the same day twice by passing it twice.
    static func minutes(_ slots: [TimeSlot], on weekdays: Set<Int>) -> Int {
        slots.reduce(0) { total, slot in
            weekdays.contains(slot.weekday) ? total + slot.durationMinutes : total
        }
    }

    /// The selected cells on weekdays the student has **not** blocked, in the caller's order.
    ///
    /// THE ONE PLACE A BLOCKED DAY IS REMOVED FROM A SELECTION. Elimination is by **membership**
    /// (`Set<Int>`), never by subtraction, so a weekday listed twice cannot be excluded twice — the
    /// "exclude blocked days exactly once" rule is structural here rather than a comment elsewhere.
    ///
    /// The input is never mutated: blocking a day is a temporary statement, and the student's taps
    /// must still be there when the block is lifted (P01-B5).
    static func effectiveSlots(_ slots: [TimeSlot], excluding blockedWeekdays: Set<Int>) -> [TimeSlot] {
        guard !blockedWeekdays.isEmpty else { return slots }
        return slots.filter { !blockedWeekdays.contains($0.weekday) }
    }

    /// The cells grouped by weekday, each group in the model's canonical order.
    ///
    /// Offered because a per-day view (the design's day column, a capacity table) needs the groups
    /// rather than the total, and re-grouping at three call sites would let two of them sort differently.
    static func slotsByWeekday(_ slots: [TimeSlot]) -> [Int: [TimeSlot]] {
        Dictionary(grouping: slots, by: \.weekday).mapValues { group in
            group.sorted { $0.startMinute < $1.startMinute }
        }
    }

    /// The raw minutes per weekday — the same numbers as `slotsByWeekday`, without the cells.
    static func rawMinutesByWeekday(_ slots: [TimeSlot]) -> [Int: Int] {
        slotsByWeekday(slots).mapValues { rawMinutes($0) }
    }

    /// How many cells are selected, and how many the grid could offer.
    ///
    /// A ratio the wizard may want later; stated as two counts rather than a percentage so the rounding
    /// rule stays with whoever displays it.
    static func selectedCellCount(_ slots: [TimeSlot]) -> Int { slots.count }

    /// Every cell the grid offers in a week (7 × 18 = 126), derived from the grid's own configuration.
    static var totalCellCount: Int {
        7 * WeeklyAvailabilityGrid.slotsPerDay
    }
}
