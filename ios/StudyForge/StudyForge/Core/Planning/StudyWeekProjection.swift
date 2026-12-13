//
//  StudyWeekProjection.swift
//  StudyForge
//
//  F06 G06 (`85:2175`) — the weekly calendar as VALUES, not as a view body.
//
//  WHY A PROJECTION, AND WHY IT MIRRORS THE MONTH SCREEN
//  -----------------------------------------------------
//  G07 (PR #175, untouched here) is built as grid → projection → screen model, precisely so its
//  arithmetic can be asserted on a machine without SwiftUI. The week screen is the same problem one
//  dimension down: seven columns, blocks positioned by TIME rather than by count. Reusing the proven
//  shape means one architecture for both projections instead of two that drift.
//
//  NUMBERS, NOT STRINGS
//  --------------------
//  Every value here is a number or a subject name. Day numerals, times and month names are formatted
//  by the VIEW with `Date.FormatStyle`, because that is the only layer that knows the user's locale,
//  calendar and (for numerals) numbering system. A projection that formatted its own labels would
//  bake English digits into a Core type and could not be checked on Windows.
//
//  THE VISIBLE WINDOW, AND WHY IT IS NO LONGER FIXED (corrected 2 Dec 2026)
//  ---------------------------------------------------------------------
//  Blocks used to be positioned inside a FIXED 06:00–24:00 window and CLAMPED into it, so a session at
//  02:00 was drawn at the top of the 06:00 grid and a session ending at 25:00 was drawn ending at 24:00.
//  The projection's own comment called that "a block slightly out of place"; it is worse than that. A
//  calendar block's vertical position IS its time, so a clamped block states a time the session does not
//  hold. A student reading it would arrive two hours late.
//
//  The window is therefore COMPUTED FROM THE WEEK ITSELF: it is the grid's own 06:00–24:00 extended to
//  cover every session in view. Inside the grid that is byte-identical to before, so nothing moves for a
//  normal week; outside it, the axis grows to include the session at its TRUE position and `isOutsideGrid`
//  marks it, so the view can distinguish "your plan reaches outside the hours you declared" from ordinary
//  content. Extending an axis is honest; moving the mark is not.
//

import Foundation

/// One positioned session block in a day column.
struct StudyWeekBlock: Identifiable, Equatable, Sendable {

    let sessionID: String
    let subject: String
    let estimatedMinutes: Int
    let status: StudySessionStatus

    /// Start, in minutes from local midnight. Exposed as a number for tests and for the view to
    /// format; NOT pre-formatted here.
    let startMinute: Int

    /// Position within the visible window, `0...1` from the top.
    let startFraction: Double

    /// Height within the visible window, `0...1`.
    let heightFraction: Double

    /// Whether this session is presented as missed. Always `false` unless the caller chose a rule
    /// that infers it — see `MissedSessionRule`.
    let isMissed: Bool

    /// Whether the session sits OUTSIDE the availability grid's own 06:00–24:00 window.
    ///
    /// It is still drawn at its true time — `startFraction` is computed against the week's EXTENDED
    /// window — but the view marks it differently, because "a session at 02:00" is a fact worth
    /// flagging: either the plan predates the grid, or a session was placed on a day whose declared
    /// availability does not cover it. Neither is an error in the calendar; both are worth seeing.
    let isOutsideGrid: Bool

    var id: String { sessionID }

    /// The session's own instant, so the view can open its detail sheet.
    let scheduledAt: Date
}

/// One day column.
struct StudyWeekDay: Identifiable, Equatable, Sendable {

    /// Start of the day, in the projection's calendar.
    let date: Date

    /// Day-of-month number, as a number — the view formats it.
    let dayNumber: Int

    /// `Calendar` weekday, 1 = Sunday … 7 = Saturday.
    let weekday: Int

    let isToday: Bool
    let isSelected: Bool

    /// Blocks, ascending by start minute.
    let blocks: [StudyWeekBlock]

    var hasSessions: Bool { !blocks.isEmpty }

    var id: Date { date }
}

/// The whole week.
struct StudyWeek: Equatable, Sendable {

    /// Exactly seven days, in the calendar's own week order.
    let days: [StudyWeekDay]

    /// The first day of the week, at the start of that day.
    let weekStart: Date

    /// Whether any day holds a session — the empty-state switch.
    var hasSessions: Bool { days.contains { $0.hasSessions } }

    /// The day the student has chosen, if any.
    let selectedDate: Date?

    /// The first minute the day columns actually show: the grid's 06:00, or earlier when a session in
    /// this week starts before it.
    ///
    /// Exposed so the view can label its axis with the truth instead of assuming 06:00. Together with
    /// `windowEndMinute` it is the ONE definition the block fractions are computed against.
    let windowStartMinute: Int

    /// The last minute the day columns show: the grid's 24:00, or later when a session in this week
    /// ends after it.
    let windowEndMinute: Int

    /// Whether the week needed a wider axis than the grid provides.
    var extendsBeyondGrid: Bool {
        windowStartMinute < StudyWeekProjector.gridStartMinute
            || windowEndMinute > StudyWeekProjector.gridEndMinute
    }
}

/// Whether a pending session in the past is presented as missed.
///
/// DECISION D-09, ISOLATED. The F06 frame `85:2175` shows a "You missed 2 sessions" banner, but no
/// approved rule says when a session BECOMES missed. `notInferred` therefore ships as the default:
/// nothing is called missed until the owner answers, and no copy is invented for a count that may be
/// wrong. `afterSessionEnds` is the proposed rule, fully implemented and testable, so answering D-09
/// is a one-line change at the call site rather than a new feature.
enum MissedSessionRule: Equatable, Sendable {
    /// Approved default: the clock alone never decides.
    case notInferred
    /// Proposed (D-09): pending, and its end has passed.
    case afterSessionEnds
}

/// Builds a `StudyWeek` from a plan. Pure; deterministic; no clock beyond the injected `now`.
enum StudyWeekProjector {

    /// The availability grid's own first minute — 06:00.
    static var gridStartMinute: Int { WeeklyAvailabilityGrid.dayStartMinute }

    /// The availability grid's own last minute — 24:00.
    static var gridEndMinute: Int { WeeklyAvailabilityGrid.dayEndMinute }

    /// The MINIMUM window a day column shows, kept under its original names so existing callers and
    /// assertions still read correctly. The week's ACTUAL window is `StudyWeek.windowStartMinute` /
    /// `.windowEndMinute`, which is this or wider.
    static var visibleStartMinute: Int { gridStartMinute }
    static var visibleEndMinute: Int { gridEndMinute }

    /// One session's true extent on the clock, before any window is applied.
    private struct Span {
        let session: StudySession
        let startMinute: Int
        let endMinute: Int
    }

    /// Projects the week containing `day`.
    ///
    /// - Parameters:
    ///   - day: any instant in the week to show.
    ///   - plan: the plan to draw, or `nil` for an empty week (the empty state).
    ///   - selected: the day the student has chosen; it is marked, not filtered.
    ///   - now: injected so "today" and the missed rule are testable.
    ///   - missedRule: see `MissedSessionRule`; the default infers nothing.
    static func project(
        weekContaining day: Date,
        plan: StudyPlan?,
        selected: Date? = nil,
        now: Date,
        missedRule: MissedSessionRule = .notInferred,
        calendar: Calendar = .current
    ) -> StudyWeek {
        let start = startOfWeek(containing: day, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        let selectedDay = selected.map { calendar.startOfDay(for: $0) }

        let byDay = plan.map { plan in
            Dictionary(grouping: plan.sessions) { calendar.startOfDay(for: $0.scheduledAt) }
        } ?? [:]

        // ── 1. Every session's TRUE extent, computed once. ────────────────────────────────────
        // Minutes are taken from the calendar rather than from arithmetic on a `Date`, so a DST day is
        // still drawn at the wall-clock time the student will actually see on their phone.
        var spansByDay: [Date: [Span]] = [:]
        for (day_, sessions) in byDay {
            spansByDay[day_] = sessions.map { session in
                let minute = calendar.component(.hour, from: session.scheduledAt) * 60
                    + calendar.component(.minute, from: session.scheduledAt)
                return Span(
                    session: session,
                    startMinute: minute,
                    endMinute: minute + session.estimatedMinutes
                )
            }
        }

        // ── 2. The window: the grid, widened to include everything actually in view. ─────────
        // Widening is the whole correction. A session at 02:00 makes the axis start at 02:00; it is
        // never re-drawn at 06:00. Inside the grid nothing changes, so a normal week is untouched.
        let allSpans = spansByDay.values.flatMap { $0 }
        let windowStart = min(gridStartMinute, allSpans.map(\.startMinute).min() ?? gridStartMinute)
        let windowEnd = max(gridEndMinute, allSpans.map(\.endMinute).max() ?? gridEndMinute)

        var days: [StudyWeekDay] = []
        days.reserveCapacity(7)

        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
            let spans = (spansByDay[date] ?? []).sorted { $0.startMinute < $1.startMinute }
            let blocks = spans.map { span in
                block(
                    for: span,
                    windowStart: windowStart,
                    windowEnd: windowEnd,
                    now: now,
                    missedRule: missedRule,
                    calendar: calendar
                )
            }

            days.append(StudyWeekDay(
                date: date,
                dayNumber: calendar.component(.day, from: date),
                weekday: calendar.component(.weekday, from: date),
                isToday: date == today,
                isSelected: date == selectedDay,
                blocks: blocks
            ))
        }

        return StudyWeek(
            days: days,
            weekStart: start,
            selectedDate: selectedDay,
            windowStartMinute: windowStart,
            windowEndMinute: windowEnd
        )
    }

    /// The start of the week containing `day`, honouring the calendar's `firstWeekday`.
    ///
    /// Uses the calendar's own week interval rather than arithmetic on a hard-coded Monday, so a
    /// user whose region starts the week on Saturday gets Saturday — the same rule the availability
    /// grid's header follows.
    static func startOfWeek(containing day: Date, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: day)
        components.weekday = calendar.firstWeekday
        let resolved = calendar.date(from: components).map { calendar.startOfDay(for: $0) }
        return resolved ?? calendar.startOfDay(for: day)
    }

    /// The day a week step from `weekStart` by `weeks`.
    ///
    /// Calendar arithmetic, so a DST week is still seven days even when it holds 167 hours.
    static func weekStart(
        byAdding weeks: Int,
        to weekStart: Date,
        calendar: Calendar = .current
    ) -> Date {
        let shifted = calendar.date(byAdding: .weekOfYear, value: weeks, to: weekStart) ?? weekStart
        return startOfWeek(containing: shifted, calendar: calendar)
    }

    // MARK: One block

    private static func block(
        for span: Span,
        windowStart: Int,
        windowEnd: Int,
        now: Date,
        missedRule: MissedSessionRule,
        calendar: Calendar
    ) -> StudyWeekBlock {

        let window = Double(windowEnd - windowStart)
        // NO CLAMPING (corrected 2 Dec 2026). `min(max(...))` used to move a session to the edge of the
        // window, which drew it at a time it does not hold. The extent is used verbatim; a session that
        // begins before the grid or runs past it makes the WINDOW wider instead (see `project`), so the
        // fraction is always a true statement about the clock.
        let startFraction = window > 0 ? Double(span.startMinute - windowStart) / window : 0
        let heightFraction = window > 0 ? Double(span.endMinute - span.startMinute) / window : 0

        return StudyWeekBlock(
            sessionID: span.session.id,
            subject: span.session.subject,
            estimatedMinutes: span.session.estimatedMinutes,
            status: span.session.status,
            startMinute: span.startMinute,
            startFraction: startFraction,
            heightFraction: heightFraction,
            isMissed: isMissed(span.session, now: now, rule: missedRule, calendar: calendar),
            isOutsideGrid: span.startMinute < gridStartMinute || span.endMinute > gridEndMinute,
            scheduledAt: span.session.scheduledAt
        )
    }

    /// Whether a session is presented as missed under `rule`.
    ///
    /// Only a `pending` session can be missed: completed, skipped and in-progress sessions have a
    /// state of their own, and re-labelling them would overwrite what the student said happened.
    private static func isMissed(
        _ session: StudySession,
        now: Date,
        rule: MissedSessionRule,
        calendar: Calendar
    ) -> Bool {
        switch rule {
        case .notInferred:
            return false
        case .afterSessionEnds:
            guard session.status == .pending, session.startedAt == nil else { return false }
            let ends = session.scheduledAt.addingTimeInterval(TimeInterval(session.estimatedMinutes) * 60)
            return ends < now
        }
    }
}

/// Where one block is drawn inside its day column, in points.
///
/// WHY THIS IS FOUNDATION CODE AND NOT A `body`. A block's drawn height is a RULE — "never taller than
/// the gap to the next block, never shorter than a legible minimum" — and this project can only assert
/// rules that are not inside SwiftUI (the author builds on Windows, the simulator belongs to the
/// runner). Same reason `StudyWeekProjector` exists at all: the projection decides, the view draws.
///
/// It takes and returns `Double` POINTS, so it stays free of `CGFloat` and CoreGraphics and can be
/// compiled and run on a machine with no SwiftUI at all. The view converts once, at the call site.
enum StudyWeekBlockLayout {

    /// Where to draw one block, and how tall.
    ///
    /// - Parameters:
    ///   - startFraction: the block's start from the top of the axis, `0...1`.
    ///   - heightFraction: its duration as a share of the axis, `0...1`.
    ///   - columnHeight: the axis height in points.
    ///   - minimumHeight: the shortest a block may be drawn, so a 15-minute session stays visible.
    ///   - gap: the space kept between this block and the next one.
    ///   - nextStartFraction: the next block's start in the same column, or `nil` for the last one.
    /// - Returns: `top`, the offset from the top of the column, and `height`.
    static func layout(
        startFraction: Double,
        heightFraction: Double,
        columnHeight: Double,
        minimumHeight: Double,
        gap: Double,
        nextStartFraction: Double? = nil
    ) -> (top: Double, height: Double) {
        let axis = max(0, columnHeight)
        let top = axis * unit(startFraction)
        let natural = axis * unit(heightFraction)
        // The room this block has: up to the next block's top, or to the floor of the column for the
        // last one. `gap` is subtracted from it so two blocks never share an edge — the minimum used
        // to be applied WITHOUT this cap, which is exactly how three 17:00–19:15 sessions ended up
        // stacked on each other.
        let space = (nextStartFraction.map { axis * unit($0) } ?? axis) - top
        // `max(0, …)` last: a block with no room left below it is drawn zero-height rather than
        // spilling past the next block or past the floor of the column.
        let height = max(0, min(max(minimumHeight, natural), space - gap))
        return (top, height)
    }

    /// The HIT TARGET for one block: the drawn rect, grown to `minimumTarget` where the neighbouring
    /// blocks leave room, and never past the MIDPOINT of a gap.
    ///
    /// WHY A SEPARATE RECT. At 44 pt an hour a 15-minute session is 11 pt of axis and, next to another
    /// short session, is DRAWN at 7 pt — honest, but not a tappable target. Growing the drawn rect would
    /// be a lie (the block would appear to last longer than it does); growing only the hit rect keeps the
    /// picture truthful. The midpoint rule is what stops two grown targets from overlapping: each
    /// neighbour claims at most half of the space between them, so they can meet but never overlap.
    ///
    /// - Parameter previousEndFraction: where the block before this one ends, `0...1`; `nil` at the top
    ///   of the column.
    /// - Returns: `top` and `height` of the rect to hit-test.
    static func interaction(
        startFraction: Double,
        heightFraction: Double,
        previousEndFraction: Double?,
        nextStartFraction: Double?,
        columnHeight: Double,
        minimumTarget: Double
    ) -> (top: Double, height: Double) {
        let axis = max(0, columnHeight)
        let top = axis * unit(startFraction)
        let bottom = top + axis * unit(heightFraction)
        let roomAbove = max(0, top - (previousEndFraction.map { axis * unit($0) } ?? 0))
        let roomBelow = max(0, (nextStartFraction.map { axis * unit($0) } ?? axis) - bottom)
        let deficit = max(0, minimumTarget - (bottom - top))
        // Split evenly, then spend any deficit one side could not take on the side that still has room —
        // still capped at HALF the gap to that neighbour, which is what keeps two targets apart.
        var above = min(deficit / 2, roomAbove / 2)
        var below = min(deficit - above, roomBelow / 2)
        let leftover = deficit - above - below
        if leftover > 0 {
            let extraAbove = min(leftover, roomAbove / 2 - above)
            above += extraAbove
            below += min(leftover - extraAbove, roomBelow / 2 - below)
        }
        return (top - above, (bottom - top) + above + below)
    }

    /// Clamps a fraction into `0...1`, so a projection mid-write cannot draw a block above the column
    /// or below its floor.
    private static func unit(_ fraction: Double) -> Double {
        guard fraction.isFinite else { return 0 }
        return min(max(fraction, 0), 1)
    }
}

