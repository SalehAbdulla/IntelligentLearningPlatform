//
//  StudyWeekList.swift
//  StudyForge
//
//  F06 — "Your week": the next seven days, today first, as the rows the plan screen draws.
//
//  WHY THIS IS A PURE FUNCTION
//  ---------------------------
//  Which day a session belongs to is decided by the CALENDAR, not by the view, and a mistake there
//  is invisible until a session appears under the wrong day. Taking `now` and a `Calendar` and
//  returning plain values makes the partition assertable on a machine with no SwiftUI and no clock —
//  the same reason `StudyPlanner` is hand-written and pure.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  It does not re-group the plan: the caller passes the day groups the plan screen already builds
//  (`StudyPlanViewModel.sessionsByDay`), so the app keeps ONE grouping rule. Each day's sessions are
//  sorted by time here anyway, because a row that lists 17:00 above 09:00 is wrong however it came.
//
//  DAYS OUTSIDE THE WINDOW ARE NOT DROPPED
//  --------------------------------------
//  `remainingDays` carries every other day that has sessions — later ones after the seven rows, and
//  an earlier one too (a re-plan keeps history), so nothing on screen today can vanish.
//

import Foundation

enum StudyWeekList {

    /// How many rows the window always has.
    static let dayCount = 7

    /// One row: a day and the sessions on it, earliest first.
    struct Day: Equatable, Identifiable {
        /// Start of the day, in the calendar that produced it.
        let date: Date
        var sessions: [StudySession]

        var id: Date { date }

        /// True when the student has nothing planned that day — the row that says "Free".
        var isFree: Bool { sessions.isEmpty }
    }

    /// The seven days from today, plus every other day the plan holds sessions on.
    struct Projection: Equatable {
        /// Exactly `dayCount` rows, `startOfDay(now)` first, even when nothing is scheduled.
        var days: [Day]
        /// Every other day that has sessions, ascending: later days after the seven rows, and any
        /// earlier day so a plan with history keeps it on screen.
        var remainingDays: [Day]
    }

    /// Partitions `days` into the next seven days and everything else.
    ///
    /// - Parameters:
    ///   - days: the plan's day groups, in any order.
    ///   - now: the instant "today" is measured from — never `Date()` inside, so a test can pin it.
    ///   - calendar: the calendar that decides where a day starts (normally `.current`), so a
    ///     session at 23:30 can never slide into the next row.
    static func project(days: [Day], now: Date, calendar: Calendar) -> Projection {
        let today = calendar.startOfDay(for: now)

        // One entry per calendar day, sessions earliest first. The key is the day each SESSION
        // falls on, not the group it arrived in, so a row never holds another day's session.
        var byDay: [Date: [StudySession]] = [:]
        for session in days.flatMap(\.sessions) {
            byDay[calendar.startOfDay(for: session.scheduledAt), default: []].append(session)
        }
        byDay = byDay.mapValues { $0.sorted { $0.scheduledAt < $1.scheduledAt } }

        var window: [Day] = []
        window.reserveCapacity(dayCount)
        for offset in 0..<dayCount {
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            window.append(Day(date: date, sessions: byDay[date] ?? []))
        }

        let windowDays = Set(window.map(\.date))
        let remaining = byDay.keys
            .filter { !windowDays.contains($0) }
            .sorted()
            .map { Day(date: $0, sessions: byDay[$0] ?? []) }

        return Projection(days: window, remainingDays: remaining)
    }
}
