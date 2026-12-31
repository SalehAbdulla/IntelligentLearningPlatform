//
//  StudyWeekListTests.swift
//  StudyForgeTests
//
//  F06 — the "Your week" rows: the next seven days, today first, from a plan's day groups.
//
//  PINNED CLOCK, CALENDAR-CORRECT DATES
//  ------------------------------------
//  The window is decided by the calendar, so every date below is built from ONE fixed instant and
//  read back through the same `Calendar.current` the view model passes in — same inputs, same
//  answers, on any machine, in any time zone, at any hour.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Week list (F06)")
struct StudyWeekListTests {

    /// A fixed instant — never `Date.now`.
    private let now = Date(timeIntervalSince1970: 1_773_000_000)

    private var calendar: Calendar { .current }
    private var today: Date { calendar.startOfDay(for: now) }

    /// `offset` calendar days from the pinned today.
    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today) ?? today
    }

    /// A wall-clock time on the day `offset` days from today, in the local calendar.
    private func time(_ hour: Int, _ minute: Int, onDay offset: Int) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day(offset)) ?? day(offset)
    }

    private func session(_ subject: String, at date: Date) -> StudySession {
        StudySession(subject: subject, estimatedMinutes: 45, scheduledAt: date)
    }

    @Test("Seven rows, today first, even when nothing is scheduled")
    func sevenRowsWithNoSessions() {
        let projection = StudyWeekList.project(days: [], now: now, calendar: calendar)

        #expect(projection.days.count == StudyWeekList.dayCount)
        let everyRowIsFree = projection.days.allSatisfy { $0.isFree }
        #expect(everyRowIsFree)
        #expect(projection.remainingDays.isEmpty)
        #expect(projection.days.map(\.date) == (0..<7).map { day($0) }, "today, then the six days after")
    }

    @Test("A day with nothing on it keeps its row between two days that have sessions")
    func emptyDayInTheMiddle() {
        let projection = StudyWeekList.project(
            days: [
                StudyWeekList.Day(date: day(0), sessions: [session("Maths", at: time(17, 0, onDay: 0))]),
                StudyWeekList.Day(date: day(2), sessions: [session("Physics", at: time(9, 0, onDay: 2))]),
            ],
            now: now,
            calendar: calendar
        )

        #expect(projection.days.count == 7)
        #expect(projection.days[0].isFree == false)
        #expect(projection.days[1].isFree, "the day between two study days has nothing on it")
        #expect(projection.days[2].isFree == false)
        #expect(projection.days.filter { !$0.isFree }.count == 2)
    }

    @Test("Sessions on one day are ordered by time, whatever order they arrive in")
    func sessionsAreSortedWithinADay() {
        let late = session("Physics", at: time(20, 0, onDay: 0))
        let early = session("Maths", at: time(9, 30, onDay: 0))

        let projection = StudyWeekList.project(
            days: [StudyWeekList.Day(date: today, sessions: [late, early])],
            now: now,
            calendar: calendar
        )

        #expect(projection.days[0].sessions.map(\.scheduledAt) == [early.scheduledAt, late.scheduledAt])
    }

    @Test("A session on the eighth day is still there, after the seven rows")
    func dayEightStaysVisible() {
        let eighth = day(7)
        let projection = StudyWeekList.project(
            days: [
                StudyWeekList.Day(date: today, sessions: [session("Maths", at: time(17, 0, onDay: 0))]),
                StudyWeekList.Day(date: eighth, sessions: [session("Physics", at: time(9, 0, onDay: 7))]),
            ],
            now: now,
            calendar: calendar
        )

        #expect(projection.days.count == 7)
        #expect(projection.days.allSatisfy { $0.sessions.allSatisfy { $0.subject == "Maths" } })
        #expect(projection.remainingDays.count == 1, "the eighth day is kept, not dropped")
        #expect(projection.remainingDays.first?.date == eighth)
        #expect(projection.remainingDays.first?.sessions.count == 1)
    }

    @Test("Midnight splits the rows: 23:30 stays today, 00:15 is tomorrow")
    func midnightSplitsTheDays() {
        // Both sessions are handed in ONE group keyed to today, which is the caller's worst case:
        // the partition must still put each one on its own calendar day.
        let projection = StudyWeekList.project(
            days: [
                StudyWeekList.Day(
                    date: today,
                    sessions: [
                        session("Maths", at: time(23, 30, onDay: 0)),
                        session("Physics", at: time(0, 15, onDay: 1)),
                    ]
                )
            ],
            now: now,
            calendar: calendar
        )

        #expect(projection.days[0].sessions.map(\.subject) == ["Maths"], "23:30 belongs to today")
        #expect(projection.days[1].sessions.map(\.subject) == ["Physics"], "00:15 belongs to tomorrow")
        #expect(projection.remainingDays.isEmpty)
    }

    @Test("A day carried over from before today is kept, not hidden")
    func earlierDayIsKept() {
        let projection = StudyWeekList.project(
            days: [
                StudyWeekList.Day(date: day(-1), sessions: [session("Maths", at: time(17, 0, onDay: -1))])
            ],
            now: now,
            calendar: calendar
        )

        #expect(projection.days.count == 7)
        let everyRowIsFree = projection.days.allSatisfy { $0.isFree }
        #expect(everyRowIsFree)
        #expect(projection.remainingDays.map(\.date) == [day(-1)], "history stays on screen")
    }
}
