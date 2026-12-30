//
//  ProgressCompletionDateTests.swift
//  StudyForgeTests
//
//  F06/F07 — a completed session counts on the day it was COMPLETED, not the day it was scheduled.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `ProgressCalculatorTests` is an existing suite, and `check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing suite as OUT OF LANE —
//  the same reason `StudyPlanCountdownTests` and `StudyPlanWeekViewTests` are their own files.
//
//  WHAT THESE CASES PIN
//  --------------------
//  Marking tomorrow's session done today is work done TODAY. Counting it on its scheduled date moved
//  the minutes, the streak and the week's total forward a day, to a day on which nothing happened.
//  The second case is the compatibility half: a session finished before `completedAt` existed has no
//  completion moment, so its scheduled date stays the only thing the app can go by.
//
//  The clock is pinned (`now` below); no case reads `Date.now` (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress — completion date")
struct ProgressCompletionDateTests {

    private let calendar = Calendar.current

    /// The pinned clock: 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    /// Local midnight today — the key `activityDays` files a day under.
    private var today: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    private func moment(hour: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    private func plan(sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions
        )
    }

    private func totals(for session: StudySession) -> [Date: ProgressCalculator.DayTotals] {
        ProgressCalculator.activityDays(
            ProgressInput(plan: plan(sessions: [session]), now: now),
            calendar: calendar
        )
    }

    @Test("A session done today but scheduled for tomorrow counts today, not tomorrow")
    func completedEarlyCountsOnTheDayItWasDone() {
        let session = StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: moment(hour: 19, on: day(1)),
            status: .completed,
            startedAt: today,
            completedAt: moment(hour: 20, on: today)
        )

        let days = totals(for: session)

        #expect(days[today]?.minutes == 45, "the work happened today")
        #expect(days[today]?.items == 1)
        #expect(days[day(1)] == nil, "tomorrow was never studied: the session was done early")
    }

    @Test("A completed session with no completion moment keeps counting on its scheduled date")
    func completedWithoutAMomentUsesTheScheduledDate() {
        // A plan written before `completedAt` existed: status done, no recorded finish.
        let session = StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: moment(hour: 19, on: day(-1)),
            status: .completed,
            completedAt: nil
        )

        let days = totals(for: session)

        #expect(days[day(-1)]?.minutes == 45, "with no finish time, the plan's own date is all there is")
        #expect(days[day(-1)]?.items == 1)
        #expect(days[today] == nil, "nothing is invented for today")
    }
}
