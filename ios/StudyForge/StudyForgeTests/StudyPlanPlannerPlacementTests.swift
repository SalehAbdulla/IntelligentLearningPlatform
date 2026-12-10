//
//  StudyPlanPlannerPlacementTests.swift
//  StudyForgeTests
//
//  F06-D / F06-E — placement inside the student's selected blocks, and the invariant that two
//  sessions never occupy the same interval.
//
//  WHY THIS SUITE EXISTS
//  ---------------------
//  The planner used to give every subject the SAME start minute for the same occurrence, so a
//  two-subject plan overlapped on every day. `StudyPlanAvailabilityTests` pinned that output, so the
//  fix is only trustworthy if something now pins the opposite. These are the cases that fail against
//  the pre-fix implementation and pass against the fixed one.
//
//  CLOCK AND CALENDAR
//  ------------------
//  One pinned instant (never `Date.now`), and either `Calendar.current` or an explicit
//  `Europe/London` for the DST case. The planner takes its calendar as a parameter precisely so the
//  DST claim can be checked instead of asserted in prose.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Planner placement and collision freedom (F06 D/E)")
struct StudyPlanPlannerPlacementTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private var calendar: Calendar { .current }
    private var baseDay: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: baseDay) ?? baseDay
    }

    private func weekday(of date: Date) -> Int { calendar.component(.weekday, from: date) }

    private func startMinute(_ session: StudySession) -> Int {
        calendar.component(.hour, from: session.scheduledAt) * 60
            + calendar.component(.minute, from: session.scheduledAt)
    }

    private func startDay(_ session: StudySession) -> Date {
        calendar.startOfDay(for: session.scheduledAt)
    }

    private func slots(_ weekday: Int, _ hours: [Int]) -> [TimeSlot] {
        hours.map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
    }

    private func describe(_ sessions: [StudySession]) -> CollisionReport {
        SessionCollisions.report(sessions, calendar: calendar)
    }

    private func legacy(
        subjects: [String] = ["Maths", "Physics"],
        weeklyHours: Int = 8,
        examDates: [CourseExam] = [],
        blockedDays: [Int] = []
    ) -> [StudySession] {
        let input = StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            examDates: examDates,
            intensity: .light,
            blockedDays: blockedDays
        )
        return StudyPlanner.schedule(input, now: now, calendar: calendar)
    }

    private func withBlocks(
        subjects: [String] = ["Maths", "Physics"],
        weeklyHours: Int = 4,
        examDates: [CourseExam] = [],
        blockedDays: [Int] = [],
        blocks: [TimeSlot],
        intensity: StudyIntensity = .light,
        deadline: Date? = nil,
        calendar planCalendar: Calendar? = nil
    ) -> [StudySession] {
        let input = StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            deadline: deadline,
            examDates: examDates,
            intensity: intensity,
            blockedDays: blockedDays,
            timeBlocks: blocks
        )
        return StudyPlanner.schedule(input, now: now, calendar: planCalendar ?? calendar)
    }

    // MARK: The defect, and its absence

    @Test("Two subjects on one day never share an interval")
    func twoSubjectsNeverOverlap() {
        let sessions = legacy()
        let report = describe(sessions)

        #expect(sessions.count == 16, "8 h ÷ 30 min, both subjects")
        #expect(report.isComplete)
        #expect(report.overlappingPairs.isEmpty, "overlaps: \(report.overlappingPairs)")
    }

    @Test("Three subjects never share an interval")
    func threeSubjectsNeverOverlap() {
        let report = describe(legacy(subjects: ["Maths", "Physics", "Chem"]))
        #expect(report.isComplete)
        #expect(report.overlappingPairs.isEmpty, "overlaps: \(report.overlappingPairs)")
    }

    @Test("One subject keeps the arithmetic it always had")
    func singleSubjectIsUnchanged() {
        // With one subject the per-day counter and the old `occurrence / dayCount` are the same
        // number, so a one-subject plan must be byte-for-byte what it was before the fix.
        let sessions = legacy(subjects: ["Maths"])
        #expect(sessions.count == 16)
        #expect(sessions[0].scheduledAt == calendar.date(byAdding: .minute, value: 17 * 60, to: day(0)))
        #expect(sessions[7].scheduledAt == calendar.date(byAdding: .minute, value: 17 * 60 + 30, to: day(0)))
        #expect(sessions[14].scheduledAt == calendar.date(byAdding: .minute, value: 18 * 60, to: day(0)))
    }

    // MARK: Placement inside blocks

    @Test("Every session lies inside a selected run")
    func sessionsStayInsideTheSelectedBlocks() {
        let evening = (2...6).flatMap { slots($0, [18, 19]) }   // Mon–Fri 18:00–20:00
        let sessions = withBlocks(blocks: evening)

        #expect(!sessions.isEmpty, "a 4 h request produces sessions")
        for session in sessions {
            #expect((2...6).contains(weekday(of: session.scheduledAt)), "a selected weekday")
            #expect(startMinute(session) >= 18 * 60)
            #expect(startMinute(session) + session.estimatedMinutes <= 20 * 60)
        }
        #expect(describe(sessions).overlappingPairs.isEmpty)
    }

    @Test("A session never spans an unselected gap")
    func aSessionNeverSpansAGap() {
        // Tuesday 18:00–19:00 and 20:00–21:00, with 19:00–20:00 NOT selected.
        let sessions = withBlocks(
            subjects: ["Maths"], weeklyHours: 2, blocks: slots(3, [18, 20]), intensity: .intensive
        )

        #expect(sessions.count == 2, "one 60-minute session per run")
        for session in sessions {
            #expect(startMinute(session) == 18 * 60 || startMinute(session) == 20 * 60,
                    "19:00 would run through the gap and is never offered")
        }
        #expect(describe(sessions).overlappingPairs.isEmpty)
    }

    @Test("A blocked weekday holds nothing, even when it is selected")
    func blockedWeekdayHoldsNothing() {
        let sessions = withBlocks(
            blockedDays: [weekday(of: day(0))],
            blocks: (1...7).flatMap { slots($0, [18, 19]) }
        )
        #expect(sessions.allSatisfy { weekday(of: $0.scheduledAt) != weekday(of: day(0)) })
        #expect(!sessions.isEmpty, "the rest of the week still receives the work")
    }

    @Test("An exam horizon is respected inside blocks")
    func examHorizonRespected() {
        let sessions = withBlocks(
            examDates: [CourseExam(subject: "Maths", date: day(2))],
            blocks: (1...7).flatMap { slots($0, [18, 19]) }
        )
        let maths = sessions.filter { $0.subject == "Maths" }
        #expect(!maths.isEmpty)
        #expect(maths.allSatisfy { startDay($0) < day(2) }, "never on or after the exam day")
    }

    @Test("Capacity, not optimism, decides how many sessions are placed")
    func capacityLimitsPlacement() {
        // One selected hour holds only one 30-minute session with a 15-minute break.
        let sessions = withBlocks(weeklyHours: 4, blocks: slots(6, [19]))
        #expect(sessions.count == 1)
        #expect(sessions.first.map(startMinute) == 19 * 60)
    }

    @Test("Block generation enforces breaks and the exact deadline")
    func approvedBlockConstraints() throws {
        let start = try #require(calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day(0)))
        let deadline = start.addingTimeInterval(80 * 60)
        let weekday = calendar.component(.weekday, from: start)
        var input = StudyPlanInput(
            subjects: ["Maths"], weeklyHours: 4, deadline: deadline, intensity: .light,
            timeBlocks: slots(weekday, [18, 19])
        )

        let sessions = StudyPlanner.schedule(input, now: start, calendar: calendar)
        #expect(sessions.map { $0.scheduledAt } == [start, start.addingTimeInterval(45 * 60)])

        input.blockedDays = [weekday]
        #expect(StudyPlanner.schedule(input, now: start, calendar: calendar).isEmpty)
    }

    @Test("Placement is deterministic")
    func placementIsDeterministic() {
        let evening = (2...6).flatMap { slots($0, [18, 19]) }
        let first = withBlocks(blocks: evening)
        let second = withBlocks(blocks: evening)
        #expect(first.map(\.scheduledAt) == second.map(\.scheduledAt))
        #expect(first.map(\.subject) == second.map(\.subject))
    }

    // MARK: DST

    @Test("A session keeps its wall-clock hour across spring-forward")
    func wallClockSurvivesSpringForward() {
        // UK: 29 March 2026, 01:00 GMT → 02:00 BST. Adding ELAPSED minutes from midnight moves an
        // 18:00 session to 19:00 on that one day — this is not hypothetical: `tools/tests/f06`
        // caught exactly that in the first implementation, and it is fixed by setting the
        // wall-clock components explicitly (`StudyPlanner.StudyDay.instant`).
        guard let london = TimeZone(identifier: "Europe/London") else {
            Issue.record("Europe/London did not resolve on this platform")
            return
        }
        var lc = Calendar(identifier: .gregorian)
        lc.timeZone = london
        lc.firstWeekday = 2

        let start = lc.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 12))!
        let input = StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            examDates: [],
            intensity: .light,
            blockedDays: [],
            timeBlocks: (1...7).flatMap { weekday in
                [18, 19].map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
            }
        )
        let sessions = StudyPlanner.schedule(input, now: start, calendar: lc)

        #expect(!sessions.isEmpty)
        for session in sessions {
            let hour = lc.component(.hour, from: session.scheduledAt)
            let minute = lc.component(.minute, from: session.scheduledAt)
            #expect(hour == 18 || hour == 19, "hour \(hour) was shifted by the transition")
            #expect([0, 30, 45].contains(minute), "a 30-minute session plus a 15-minute break")
        }
        #expect(sessions.contains { lc.component(.day, from: $0.scheduledAt) == 29 },
                "the 23-hour day is scheduled, not skipped")
    }
}
