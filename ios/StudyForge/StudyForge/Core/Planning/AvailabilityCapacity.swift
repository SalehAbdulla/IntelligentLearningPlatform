//
//  AvailabilityCapacity.swift
//  StudyForge
//
//  F06-B / F06-C — how much study time the student's selection can ACTUALLY hold.
//
//  THE DISTINCTION THIS FILE EXISTS TO PRESERVE
//  --------------------------------------------
//  Three different numbers get called "available time", and conflating them is how a planner
//  promises hours it cannot place:
//
//    · **raw**       — every cell the student tapped, blocked days included. A fact about the tap.
//    · **effective** — the same cells with blocked weekdays removed ONCE. A fact about the week.
//    · **schedulable** — whole sessions that fit inside CONTIGUOUS runs. The only number a planner
//      can honestly promise, because two 60-minute blocks separated by an unselected hour cannot
//      hold a 90-minute session however many minutes they add up to.
//
//  Raw ≥ effective ≥ schedulable. A UI that shows only the first is optimistic; a planner driven by
//  the first over-books. `schedulableMinutes` is what the wizard warns against.
//
//  WHAT IS DELIBERATELY NOT DECIDED HERE
//  ------------------------------------
//  J-2 / J-12 (unconfirmed) decide whether `weeklyHours` or the blocks are the capacity AUTHORITY.
//  This file does not answer that: it reports the capacity the blocks offer and leaves the
//  comparison with the student's request to the caller, which displays both. No rule is encoded.
//

import Foundation

/// The four availability figures for one requested plan, with no policy in them.
struct AvailabilityCapacity: Equatable, Sendable {

    /// What the student asked for — `weeklyHours` × 60.
    let requestedMinutes: Int

    /// Every selected cell, blocked weekdays included.
    let rawSelectedMinutes: Int

    /// Selected cells on weekdays that are not blocked, each weekday removed exactly once.
    let effectiveMinutes: Int

    /// Whole sessions that fit inside contiguous runs across the window.
    let schedulableMinutes: Int

    /// How many of those sessions there are — the count behind `schedulableMinutes`.
    let schedulableSessions: Int

    /// The session length the count was computed with.
    let sessionMinutes: Int

    /// How many days the count covered: the plan window, so a nearer deadline reports less.
    let windowDays: Int

    /// Time the student asked for that the selection cannot hold. Never negative: a selection that
    /// offers MORE than was asked for is not a negative shortfall, it is a surplus.
    var missingMinutes: Int { max(0, requestedMinutes - schedulableMinutes) }

    /// Whether the request exceeds what can be placed. The wizard's warning hangs on this.
    var isInsufficient: Bool { requestedMinutes > 0 && schedulableMinutes < requestedMinutes }

    /// Whether nothing at all fits — `plan.noSessionsSchedulable`'s exact condition.
    var hasNoSchedulableSession: Bool { schedulableSessions == 0 }

    /// Effective time that no session can use, because it is fragmented into runs shorter than one
    /// session or is a remainder. Stated so the UI can explain a gap between two numbers instead of
    /// leaving the student to wonder why 90 minutes produced 0.
    var unusableMinutes: Int { max(0, effectiveMinutes - schedulableMinutes) }
}

/// Pure arithmetic over a selection. Deterministic; no clock, no store, no policy.
enum AvailabilityCapacityCalculator {

    /// Evaluates the selection against the window the planner will actually schedule into.
    ///
    /// - Parameters:
    ///   - slots: the student's RAW selection, blocked days included.
    ///   - blockedWeekdays: weekdays removed exactly once (membership, never subtraction).
    ///   - requestedMinutes: `weeklyHours` × 60.
    ///   - sessionMinutes: the intensity's session length — capacity is counted in whole sessions.
    ///   - windowDays: the days from today to the deadline (or a week). A two-day window reports
    ///     two days of capacity, which is why a nearer deadline warns earlier.
    ///   - baseDay: the window's first day, at the start of that day.
    static func evaluate(
        slots: [TimeSlot],
        blockedWeekdays: Set<Int>,
        requestedMinutes: Int,
        sessionMinutes: Int,
        windowDays: Int,
        baseDay: Date,
        calendar: Calendar = .current
    ) -> AvailabilityCapacity {

        let effective = AvailabilityMinutes.effectiveSlots(slots, excluding: blockedWeekdays)
        let byWeekday = AvailabilityMinutes.slotsByWeekday(effective)
        let days = max(1, windowDays)
        let sessions = max(1, sessionMinutes)

        var sessionsPlaced = 0
        var schedulable = 0

        // Walk the ACTUAL dates of the window rather than "seven weekdays": a five-day window holds
        // five days, not seven, and a deadline two days out must not be told it has a week of room.
        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: baseDay) else { continue }
            let weekday = calendar.component(.weekday, from: day)
            // Belt and braces: the weekday set is already filtered out of `effective`, so this can
            // never subtract a second time — it can only fail to add.
            guard !blockedWeekdays.contains(weekday) else { continue }

            let fits = BlockPlacement.capacity(
                on: weekday,
                in: byWeekday[weekday] ?? [],
                sessionMinutes: sessions
            )
            sessionsPlaced += fits
            schedulable += fits * sessions
        }

        return AvailabilityCapacity(
            requestedMinutes: requestedMinutes,
            rawSelectedMinutes: AvailabilityMinutes.rawMinutes(slots),
            effectiveMinutes: AvailabilityMinutes.rawMinutes(effective),
            schedulableMinutes: schedulable,
            schedulableSessions: sessionsPlaced,
            sessionMinutes: sessions,
            windowDays: days
        )
    }
}
