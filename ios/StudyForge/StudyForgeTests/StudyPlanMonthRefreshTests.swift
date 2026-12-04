//
//  StudyPlanMonthRefreshTests.swift
//  StudyForgeTests
//
//  Tests for F06's G07 Phase D: when the month screen must re-read its projection.
//
//  WHY THIS IS A SEPARATE, PROVABLE UNIT
//  ------------------------------------
//  Phase B established (review B-R02) that `monthGrid` is correct on every read but does NOT redraw
//  at midnight, because `@Observable` tracks stored properties and a closure read inside a computed
//  property registers no observation on the passage of time. "Does this event require a re-read?" is
//  therefore real logic, not glue — and logic that lived in a `body` could only be tested by
//  rendering, which this project cannot do on its author's platform.
//
//  The clock is injected, so every case below pins an instant instead of waiting for one.
//

import Foundation
import Observation
import Testing
@testable import StudyForge

@Suite("Study plan month refresh (F06 · G07 Phase D)")
@MainActor
struct StudyPlanMonthRefreshTests {

    /// A mutable "device clock" the controller reads through its injected closure.
    private final class Clock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    private func makeCalendar(_ zone: String = "Asia/Bahrain") -> Calendar {
        _ = TimeZone.knownTimeZoneIdentifiers
        guard let timeZone = TimeZone(identifier: zone) else {
            Issue.record("time zone \(zone) did not resolve on this platform")
            return StudyPlanCalendar.make(timeZone: TimeZone(secondsFromGMT: 0)!)
        }
        return StudyPlanCalendar.make(timeZone: timeZone)
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        hour: Int = 0,
        minute: Int = 0,
        in calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    // MARK: - Starting state

    @Test("the controller starts on today, not on a stale day")
    func startsOnToday() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 9, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        #expect(controller.renderedDay == date(2026, 10, 6, in: calendar))
        #expect(controller.generation == 0)
    }

    // MARK: - Midnight

    @Test("a day-changed notice on the same day does nothing")
    func sameDayNoticeIsIgnored() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 9, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        // The system can post this around a clock or zone adjustment that did not move the day.
        #expect(controller.handle(.calendarDayChanged) == nil)
        #expect(controller.generation == 0, "no redraw is asked for when nothing moved")
    }

    @Test("crossing midnight refreshes and moves the rendered day")
    func midnightRefreshes() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 23, minute: 59, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        clock.now = date(2026, 10, 7, hour: 0, minute: 1, in: calendar)

        #expect(controller.handle(.calendarDayChanged) == .dayChanged)
        #expect(controller.renderedDay == date(2026, 10, 7, in: calendar))
        #expect(controller.generation == 1)
    }

    // MARK: - Foreground

    @Test("returning to the foreground on the same day still refreshes")
    func foregroundRefreshesOnTheSameDay() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 9, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        // The plan may have been edited on another screen while the app was away, so a re-read is
        // right even when the day has not moved.
        #expect(controller.handle(.sceneActivated) == .sceneActivated)
        #expect(controller.generation == 1)
    }

    @Test("a day change delivered on foreground is reported as the day change, not as a plain resume")
    func foregroundAfterMidnightReportsTheDayChange() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 22, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        // On most devices `NSCalendarDayChanged` is not delivered while the app is suspended; the
        // scene activation is the first thing that sees the new day.
        clock.now = date(2026, 10, 8, hour: 8, in: calendar)

        #expect(controller.handle(.sceneActivated) == .dayChanged)
        #expect(controller.renderedDay == date(2026, 10, 8, in: calendar))
    }

    // MARK: - Time zone

    @Test("a time-zone change refreshes, because every day boundary moved")
    func timeZoneChangeRefreshes() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 23, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        #expect(controller.handle(.timeZoneChanged) == .timeZoneChanged)
        #expect(controller.generation == 1)
    }

    // MARK: - The counter

    @Test("the counter moves once per accepted refresh and never on a refused one")
    func generationCountsOnlyAcceptedRefreshes() {
        let calendar = makeCalendar()
        let clock = Clock(date(2026, 10, 6, hour: 9, in: calendar))
        let controller = StudyPlanMonthRefreshController(calendar: calendar, now: { clock.now })

        _ = controller.handle(.calendarDayChanged)   // refused: same day
        #expect(controller.generation == 0)

        _ = controller.handle(.sceneActivated)       // accepted
        _ = controller.handle(.calendarDayChanged)   // refused: still the same day
        #expect(controller.generation == 1)

        clock.now = date(2026, 10, 9, hour: 1, in: calendar)
        _ = controller.handle(.calendarDayChanged)   // accepted
        #expect(controller.generation == 2)
    }
}

