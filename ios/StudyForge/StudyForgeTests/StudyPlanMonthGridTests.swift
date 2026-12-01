//
//  StudyPlanMonthGridTests.swift
//  StudyForgeTests
//
//  Tests for F06's G07 month projection: the grid's shape, its dates, the session dots and their
//  overflow, the exam markers, and the calendar arithmetic underneath all of it.
//
//  WHY THESE TESTS CARRY THEIR OWN CALENDAR
//  ---------------------------------------
//  The suite runs on a CI runner that is not in Bahrain, in a process whose `Calendar.current` is
//  whatever the image's region says. Every expectation below is therefore computed against an
//  EXPLICIT `Calendar` with an explicit zone, so a runner in UTC and a student's iPad in Manama
//  disagree about nothing. That is also why `StudyPlanCalendar.make(timeZone:)` takes the zone as
//  a parameter at all.
//
//  WHAT THESE TESTS DO NOT PROVE
//  -----------------------------
//  They prove arithmetic, not appearance: nothing here renders a view, and no assertion below is
//  evidence that a grid is legible, mirrored in Arabic, or reachable by VoiceOver. Those are the
//  UI and localisation rows, and they stay `Not Run` until a simulator run exists.
//
//  One arithmetic case is also UNVERIFIED rather than merely unrun: the non-Gregorian branch of
//  `StudyPlanCalendar.normalized` cannot be exercised on the author's Windows toolchain, because
//  `Calendar(identifier: .islamic)` traps inside swift-corelibs-foundation before it returns (see
//  `03-Verification/islamic-calendar-platform-check.swift`). Every calendar built here is Gregorian,
//  so the *inputs* those tests use are all already conforming. That branch must be proven on
//  macOS/iOS and is NOT claimed as tested by anything in this file.
//
//  A second, more useful platform trap was found on 1 Dec 2026: on Windows,
//  `TimeZone(identifier:)` returns `nil` for EVERY identifier until `TimeZone.knownTimeZoneIdentifiers`
//  has been touched once. `makeCalendar(_:)` used to fall back to UTC silently in that state, which
//  would have made every "London" DST test run in a zone with no DST. The fixture now records that
//  failure instead of swallowing it, and `fixturesObserveDaylightSaving` pins the two zones' offsets
//  and the 23- and 25-hour days directly. CI runs on macOS, where the identifiers resolve normally.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan month grid (F06 · G07)")
@MainActor
struct StudyPlanMonthGridTests {

    // MARK: - Fixtures

    /// A Gregorian, Monday-first calendar in a fixed zone.
    ///
    /// Bahrain is the default because that is where the course, the students and the design's
    /// "9:41" all are; London is used separately because it observes DST and Bahrain does not,
    /// and a DST bug cannot be found in a zone that never has one.
    ///
    /// WHY THERE IS NO `?? UTC` FALLBACK (correction, 1 Dec 2026)
    /// -------------------------------------------------------
    /// This used to be `TimeZone(identifier: zone) ?? TimeZone(secondsFromGMT: 0)!`, which silently
    /// turned every "London" test into a GMT test — a zone with no DST — and let the DST assertions
    /// pass for the wrong reason. The failure is recorded instead of swallowed, and
    /// `fixturesObserveDaylightSaving` independently proves the two zones really differ.
    private func makeCalendar(_ zone: String = "Asia/Bahrain") -> Calendar {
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
        in calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    private func session(
        id: String,
        subject: String = "Maths",
        at instant: Date,
        minutes: Int = 45,
        status: StudySessionStatus = .pending
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: instant,
            status: status
        )
    }

    private func exam(_ subject: String, _ instant: Date) -> CourseExam {
        CourseExam(subject: subject, date: instant)
    }

    private func grid(
        month: Date,
        sessions: [StudySession] = [],
        exams: [CourseExam] = [],
        selected: Date? = nil,
        today: Date? = nil,
        in calendar: Calendar
    ) -> StudyPlanMonthGrid {
        // `grid` returns `nil` when the calendar cannot produce a whole-week month (Fix 01). A test
        // that silently substituted an empty grid would hide exactly the defect that guard exists to
        // expose, so the fallback is an EMPTY GRID THAT IS OBVIOUSLY WRONG, not a plausible one.
        StudyPlanMonthGridBuilder.grid(
            containing: month,
            sessions: sessions,
            exams: exams,
            selected: selected,
            today: today ?? month,
            calendar: calendar
        ) ?? StudyPlanMonthGrid(monthStart: month, cells: [])
    }

    // MARK: - The grid's shape (E7)

    @Test("October 2026 is five weeks of thirty-five cells")
    func october2026Shape() {
        let calendar = makeCalendar()
        let month = date(2026, 10, 1, in: calendar)
        let monthGrid = grid(month: month, in: calendar)

        #expect(monthGrid.dayCount == 35)
        #expect(monthGrid.rowCount == 5)
        #expect(monthGrid.monthCells.count == 31)
        // The design's own worked example: 28 29 30 | 1 … 31 | 1 Nov
        #expect(monthGrid.cells.first?.date == date(2026, 9, 28, in: calendar))
        #expect(monthGrid.cells.last?.date == date(2026, 11, 1, in: calendar))
    }

    @Test("February 2027 is four weeks of twenty-eight cells")
    func february2027FourRows() {
        let calendar = makeCalendar()
        let month = date(2027, 2, 1, in: calendar)
        let monthGrid = grid(month: month, in: calendar)

        // 1 February 2027 is a Monday, so there is no leading day at all.
        #expect(monthGrid.dayCount == 28)
        #expect(monthGrid.rowCount == 4)
        #expect(monthGrid.monthCells.count == 28)
        #expect(monthGrid.cells.first?.date == month)
    }

    @Test("August 2026 is six weeks of forty-two cells")
    func august2026SixRows() {
        let calendar = makeCalendar()
        let month = date(2026, 8, 1, in: calendar)
        let monthGrid = grid(month: month, in: calendar)

        // 1 August 2026 is a Saturday: five leading days (27–31 July) + 31 days = 36 → 42.
        #expect(monthGrid.dayCount == 42)
        #expect(monthGrid.rowCount == 6)
        #expect(monthGrid.monthCells.count == 31)
        #expect(monthGrid.cells.first?.date == date(2026, 7, 27, in: calendar))
    }

    // MARK: - Leap years (E10)

    @Test("February 2026 has twenty-eight days")
    func february2026NonLeap() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 2, 1, in: calendar), in: calendar)

        #expect(monthGrid.monthCells.count == 28)
        #expect(monthGrid.monthCells.last?.date == date(2026, 2, 28, in: calendar))
    }

    @Test("February 2028 has twenty-nine days, leap day included")
    func february2028Leap() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2028, 2, 1, in: calendar), in: calendar)

        #expect(monthGrid.monthCells.count == 29)
        #expect(monthGrid.monthCells.last?.date == date(2028, 2, 29, in: calendar))
    }

    // MARK: - Leading and trailing dates (D4)

    @Test("The three leading cells of October 2026 belong to September")
    func leadingDates() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)
        let leading = monthGrid.cells.prefix(3)

        #expect(leading.map(\.isInMonth) == [false, false, false])
        #expect(leading.map(\.date) == [
            date(2026, 9, 28, in: calendar),
            date(2026, 9, 29, in: calendar),
            date(2026, 9, 30, in: calendar),
        ])
    }

    @Test("The trailing cell of October 2026 is 1 November")
    func trailingDates() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)
        let trailing = monthGrid.cells.suffix(1)

        #expect(trailing.first?.isInMonth == false)
        // The design writes "1 Nov" in that cell — the month name is part of the cell, which is
        // why the model needs the whole date and not a day number.
        #expect(trailing.first?.date == date(2026, 11, 1, in: calendar))
    }

    // MARK: - Monday-first ordering (E7)

    @Test("The week starts on Monday and 1 October 2026 sits in the Thursday column")
    func mondayFirstOrdering() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        // Cell 0 is the Monday of the week that contains 1 October: 28 September.
        #expect(calendar.component(.weekday, from: monthGrid.cells[0].date) == 2)
        // Cell 3 is 1 October, a Thursday (weekday 5). A Sunday-first grid would put it in cell 4.
        #expect(monthGrid.cells[3].date == date(2026, 10, 1, in: calendar))
        #expect(calendar.component(.weekday, from: monthGrid.cells[3].date) == 5)
    }

    // MARK: - Month and year navigation (D5)

    @Test("October 2026 steps back to September 2026")
    func previousMonthTransition() {
        let calendar = makeCalendar()
        let october = StudyPlanCalendar.monthStart(
            containing: date(2026, 10, 15, in: calendar),
            in: calendar
        )

        #expect(
            StudyPlanCalendar.previousMonth(from: october, in: calendar)
                == date(2026, 9, 1, in: calendar)
        )
    }

    @Test("October 2026 steps forward to November 2026")
    func nextMonthTransition() {
        let calendar = makeCalendar()
        let october = date(2026, 10, 1, in: calendar)

        #expect(
            StudyPlanCalendar.nextMonth(from: october, in: calendar)
                == date(2026, 11, 1, in: calendar)
        )
    }

    @Test("December 2026 steps forward into January 2027")
    func decemberToJanuary() {
        let calendar = makeCalendar()
        let december = date(2026, 12, 1, in: calendar)

        #expect(
            StudyPlanCalendar.nextMonth(from: december, in: calendar)
                == date(2027, 1, 1, in: calendar)
        )
    }

    @Test("January 2027 steps back into December 2026")
    func januaryToDecember() {
        let calendar = makeCalendar()
        let january = date(2027, 1, 1, in: calendar)

        #expect(
            StudyPlanCalendar.previousMonth(from: january, in: calendar)
                == date(2026, 12, 1, in: calendar)
        )
    }

    // MARK: - Today and selection (D5)

    @Test("Only the day matching today is marked today")
    func todayIdentification() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            today: date(2026, 10, 15, hour: 21, in: calendar),
            in: calendar
        )

        #expect(monthGrid.cells.filter(\.isToday).count == 1)
        #expect(monthGrid.cells.first(where: \.isToday)?.date == date(2026, 10, 15, in: calendar))
    }

    @Test("Only the picked day is marked selected")
    func selectedDateIdentification() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            selected: date(2026, 10, 15, hour: 8, in: calendar),
            in: calendar
        )

        #expect(monthGrid.cells.filter(\.isSelected).count == 1)
        #expect(monthGrid.cells.first(where: \.isSelected)?.date == date(2026, 10, 15, in: calendar))
    }

    @Test("A selection in the next month keeps that date selected in that month")
    func selectionPreservedAcrossMonths() {
        let calendar = makeCalendar()
        let firstNovember = date(2026, 11, 1, in: calendar)

        // D5, corrected: tapping "1 Nov" moves the calendar to NOVEMBER — the month follows the
        // selection — and 1 November is the selected cell there, not a trailing cell of October.
        let november = StudyPlanCalendar.monthToDisplay(selecting: firstNovember, in: calendar)
        #expect(november == date(2026, 11, 1, in: calendar))

        let monthGrid = grid(month: november, selected: firstNovember, in: calendar)
        #expect(monthGrid.cells.filter(\.isSelected).count == 1)
        #expect(monthGrid.cells.first(where: \.isSelected)?.isInMonth == true)
    }

    // MARK: - Time zones and DST (E10)

    @Test("A DST month neither repeats nor drops a day")
    func dstMonthKeepsEveryDay() {
        // London changes its clocks on 29 March 2026. A grid built by adding 86 400 seconds per
        // cell would drift by an hour across that boundary and can repeat a date; a grid built
        // with calendar arithmetic cannot.
        let calendar = makeCalendar("Europe/London")
        let monthGrid = grid(month: date(2026, 3, 1, in: calendar), in: calendar)

        #expect(monthGrid.monthCells.count == 31)
        #expect(Set(monthGrid.cells.map(\.date)).count == monthGrid.dayCount)

        // FIX 04 (1 Dec 2026). Uniqueness is not enough on its own: a grid could drop 29 March and
        // duplicate 30 March and still have 42 distinct cells. Assert the LOCAL DATES themselves —
        // every neighbour exactly one calendar day apart, and the in-month cells running 1…31 with
        // no gap and no repeat.
        for (earlier, later) in zip(monthGrid.cells, monthGrid.cells.dropFirst()) {
            #expect(calendar.dateComponents([.day], from: earlier.date, to: later.date).day == 1)
        }
        #expect(monthGrid.monthCells.map { calendar.component(.day, from: $0.date) } == Array(1...31))
    }

    @Test("The Bahrain month is laid out identically to any other fixed zone")
    func bahrainTimeZone() {
        let calendar = makeCalendar("Asia/Bahrain")
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        #expect(monthGrid.dayCount == 35)
        #expect(monthGrid.monthCells.count == 31)
        #expect(monthGrid.cells[3].date == date(2026, 10, 1, in: calendar))
    }

    @Test("A session keeps its calendar day whatever zone the grid is built in")
    func differentTimeZoneKeepsSessionDay() {
        let bahrain = makeCalendar("Asia/Bahrain")
        let utc = makeCalendar("UTC")
        // 21:00 in Manama is 18:00 UTC — the same October day in both zones.
        let instant = date(2026, 10, 15, hour: 21, in: bahrain)

        let bahrainGrid = grid(
            month: date(2026, 10, 1, in: bahrain),
            sessions: [session(id: "s1", at: instant)],
            in: bahrain
        )
        let utcGrid = grid(
            month: date(2026, 10, 1, in: utc),
            sessions: [session(id: "s1", at: instant)],
            in: utc
        )

        // FIX 04: counting occupied cells proves almost nothing - one cell is occupied either way,
        // even if the day is WRONG. Assert the local date each calendar says the session falls on.
        // 21:00 in Manama and 18:00 in UTC are the same instant and the same date, so both grids
        // must place it on 15 October; a fixed-offset bug would move it to the 14th or the 16th.
        #expect(bahrainGrid.monthCells.filter { $0.sessionCount > 0 }.map(\.date)
                == [date(2026, 10, 15, in: bahrain)])
        #expect(utcGrid.monthCells.filter { $0.sessionCount > 0 }.map(\.date)
                == [date(2026, 10, 15, in: utc)])

        // And the reverse case the brief names: 01:00 on 16 October in Manama is 22:00 on 15 October
        // in UTC - a DIFFERENT local date for the same instant. Each grid must follow its own zone.
        let lateNight = date(2026, 10, 16, hour: 1, in: bahrain)
        let bahrainLate = grid(
            month: date(2026, 10, 1, in: bahrain),
            sessions: [session(id: "s2", at: lateNight)],
            in: bahrain
        )
        let utcLate = grid(
            month: date(2026, 10, 1, in: utc),
            sessions: [session(id: "s2", at: lateNight)],
            in: utc
        )
        #expect(bahrainLate.monthCells.filter { $0.sessionCount > 0 }.map(\.date)
                == [date(2026, 10, 16, in: bahrain)])
        #expect(utcLate.monthCells.filter { $0.sessionCount > 0 }.map(\.date)
                == [date(2026, 10, 15, in: utc)])
    }

    @Test("The grid's calendar is Gregorian and Monday-first")
    func gregorianMondayFirstConfiguration() {
        let calendar = makeCalendar()

        #expect(calendar.identifier == .gregorian)
        #expect(calendar.firstWeekday == StudyPlanCalendar.mondayFirstWeekday)
        #expect(StudyPlanCalendar.mondayFirstWeekday == 2)
    }

    // MARK: - Session dots (D2)

    @Test("A day with no sessions shows no dots and no badge")
    func zeroSessions() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.sessionCount == 0)
        #expect(day?.dotCount == 0)
        #expect(day?.overflowCount == 0)
    }

    @Test("One session is one dot")
    func oneSession() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [session(id: "s1", at: date(2026, 10, 15, hour: 18, in: calendar))],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.sessionCount == 1)
        #expect(day?.dotCount == 1)
        #expect(day?.overflowCount == 0)
    }

    @Test("Two sessions are two dots")
    func twoSessions() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [
                session(id: "s1", at: date(2026, 10, 15, hour: 18, in: calendar)),
                session(id: "s2", at: date(2026, 10, 15, hour: 19, in: calendar)),
            ],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.dotCount == 2)
        #expect(day?.overflowCount == 0)
    }

    @Test("Overflow cannot overflow at the integer extremes")
    func overflowAtIntegerExtremes() {
        // Fix 03 (1 Dec 2026). The old form was `max(0, count - visibleDotLimit)`, and `Int.min - 3`
        // traps. These three assertions are the reason the formula changed.
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: Int.min) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: -5) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 0) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 1) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 2) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 3) == 0)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 4) == 1)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 8) == 5)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: Int.max) == Int.max - 3)
        // The cap itself must also survive the extremes rather than trapping on the way to the badge.
        #expect(StudyPlanMonthCell.visibleDotCount(forSessionCount: Int.min) == 0)
        #expect(StudyPlanMonthCell.visibleDotCount(forSessionCount: Int.max) == 3)
    }

    @Test("Three sessions fill the dots with no badge")
    func threeSessions() {
        #expect(StudyPlanMonthCell.visibleDotCount(forSessionCount: 3) == 3)
        #expect(StudyPlanMonthCell.overflowCount(forSessionCount: 3) == 0)
    }

    @Test("Four sessions draw three dots and +1")
    func fourSessionsOverflow() {
        let calendar = makeCalendar()
        let start = date(2026, 10, 15, hour: 17, in: calendar)
        let sessions = (0..<4).map { index in
            session(
                id: "s\(index)",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: sessions,
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.sessionCount == 4)
        #expect(day?.dotCount == 3)
        #expect(day?.overflowCount == 1)
    }

    @Test("Eight sessions draw three dots and +5")
    func eightSessionsOverflow() {
        let calendar = makeCalendar()
        let start = date(2026, 10, 15, hour: 8, in: calendar)
        let sessions = (0..<8).map { index in
            session(
                id: "s\(index)",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: sessions,
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.sessionCount == 8)
        #expect(day?.dotCount == 3)
        #expect(day?.overflowCount == 5)
    }

    @Test("Two sessions of one subject are two dots, not one")
    func sameSubjectCountsSessions() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [
                session(id: "s1", subject: "Maths", at: date(2026, 10, 15, hour: 18, in: calendar)),
                session(id: "s2", subject: "Maths", at: date(2026, 10, 15, hour: 19, in: calendar)),
            ],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.subjectIDs == ["Maths", "Maths"])
        #expect(day?.dotCount == 2)
    }

    @Test("Dots follow time order across different subjects")
    func multipleSubjects() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [
                session(id: "s2", subject: "Physics", at: date(2026, 10, 15, hour: 19, in: calendar)),
                session(id: "s1", subject: "Maths", at: date(2026, 10, 15, hour: 18, in: calendar)),
            ],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        #expect(day?.subjectIDs == ["Maths", "Physics"])
    }

    @Test("Sessions starting at the same minute are ordered by subject, then id")
    func equalStartTimeOrdering() {
        let calendar = makeCalendar()
        let sameInstant = date(2026, 10, 15, hour: 18, in: calendar)

        let bySubject = StudyPlanMonthGridBuilder.orderedSessions([
            session(id: "s1", subject: "Physics", at: sameInstant),
            session(id: "s2", subject: "Maths", at: sameInstant),
        ])
        #expect(bySubject.map(\.subject) == ["Maths", "Physics"])

        // Same subject AND the same minute: only the id can break the tie, and it must, or the
        // dots swap places between two launches of the same plan.
        let byID = StudyPlanMonthGridBuilder.orderedSessions([
            session(id: "b", subject: "Maths", at: sameInstant),
            session(id: "a", subject: "Maths", at: sameInstant),
        ])
        #expect(byID.map(\.id) == ["a", "b"])
    }

    @Test("The day screen sees every session, not the three the dots show")
    func fullSessionRetrieval() {
        let calendar = makeCalendar()
        let start = date(2026, 10, 15, hour: 8, in: calendar)
        let sessions = (0..<8).map { index in
            session(
                id: "s\(index)",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }

        let onDay = StudyPlanMonthGridBuilder.sessions(
            on: date(2026, 10, 15, in: calendar),
            in: sessions,
            calendar: calendar
        )

        #expect(onDay.count == 8)
        #expect(onDay.first?.id == "s0")
        #expect(onDay.last?.id == "s7")
    }

    @Test("Sessions land on their own days and nowhere else")
    func sessionDayGrouping() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [
                session(id: "s1", at: date(2026, 10, 3, hour: 9, in: calendar)),
                session(id: "s2", at: date(2026, 10, 4, hour: 9, in: calendar)),
                session(id: "s3", at: date(2026, 10, 4, hour: 11, in: calendar)),
            ],
            in: calendar
        )
        let busy = monthGrid.monthCells.filter { $0.sessionCount > 0 }

        #expect(busy.count == 2)
        #expect(busy.first?.date == date(2026, 10, 3, in: calendar))
        #expect(busy.first?.sessionCount == 1)
        #expect(busy.last?.sessionCount == 2)
    }

    @Test("No session anywhere means no dot anywhere")
    func noFabricatedIndicators() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        #expect(monthGrid.cells.allSatisfy { $0.sessionCount == 0 && $0.dotCount == 0 })
    }

    // MARK: - Exam markers (E8)

    @Test("A plan with no exams marks no day")
    func noExams() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        #expect(monthGrid.cells.allSatisfy { $0.examCount == 0 && $0.hasExam == false })
    }

    @Test("One exam marks its own day once")
    func oneExam() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            exams: [exam("Databases", date(2026, 10, 12, hour: 9, in: calendar))],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 12, in: calendar) }

        #expect(day?.examCount == 1)
        #expect(day?.hasExam == true)
        #expect(monthGrid.cells.filter(\.hasExam).count == 1)
    }

    @Test("Two exams on one day are counted, not drawn twice")
    func twoExamsSameDay() {
        let calendar = makeCalendar()
        let examDay = date(2026, 10, 21, hour: 9, in: calendar)
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            exams: [exam("Maths", examDay), exam("Physics", examDay)],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 21, in: calendar) }

        #expect(day?.examCount == 2)
        #expect(monthGrid.cells.filter(\.hasExam).count == 1)
    }

    @Test("Exams on different days each mark their own day")
    func examsOnDifferentDays() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            exams: [
                exam("Maths", date(2026, 10, 12, in: calendar)),
                exam("Physics", date(2026, 10, 28, in: calendar)),
            ],
            in: calendar
        )

        #expect(monthGrid.cells.filter(\.hasExam).count == 2)
    }

    @Test("A day's exams are all retrievable, in subject order")
    func completeExamRetrieval() {
        let calendar = makeCalendar()
        let examDay = date(2026, 10, 21, hour: 9, in: calendar)
        let found = StudyPlanMonthGridBuilder.exams(
            on: date(2026, 10, 21, in: calendar),
            in: [exam("Physics", examDay), exam("Maths", examDay)],
            calendar: calendar
        )

        #expect(found.count == 2)
        #expect(found.map(\.subject) == ["Maths", "Physics"])
    }

    // MARK: - What a day contains (E9)

    @Test("A day with only an exam is not an empty day")
    func examOnlyDay() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            exams: [exam("Databases", date(2026, 10, 12, in: calendar))],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 12, in: calendar) }

        #expect(day?.content == .examsOnly)
    }

    @Test("A day with only sessions is a sessions day")
    func sessionsOnlyDay() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [session(id: "s1", at: date(2026, 10, 12, hour: 18, in: calendar))],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 12, in: calendar) }

        #expect(day?.content == .sessionsOnly)
    }

    @Test("A day with a session and an exam is both")
    func combinedDay() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [session(id: "s1", at: date(2026, 10, 12, hour: 18, in: calendar))],
            exams: [exam("Databases", date(2026, 10, 12, hour: 9, in: calendar))],
            in: calendar
        )
        let day = monthGrid.cells.first { $0.date == date(2026, 10, 12, in: calendar) }

        #expect(day?.content == .both)
        #expect(day?.dotCount == 1)
        #expect(day?.hasExam == true)
    }

    @Test("An empty day inside a real plan is empty, not an error")
    func emptyDayInExistingPlan() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [session(id: "s1", at: date(2026, 10, 12, hour: 18, in: calendar))],
            in: calendar
        )
        let quiet = monthGrid.cells.first { $0.date == date(2026, 10, 13, in: calendar) }

        #expect(quiet?.content == .neither)
        #expect(quiet?.sessionCount == 0)
        #expect(quiet?.examCount == 0)
    }

    @Test("A plan with no sessions still renders the whole month")
    func planWithNoSessions() {
        let calendar = makeCalendar()
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        #expect(monthGrid.dayCount == 35)
        #expect(monthGrid.cells.allSatisfy { $0.content == .neither })
    }

    // MARK: - Regression: the week view and F07 are untouched

    @Test("The week projection still groups sessions by day")
    func weekProjectionUnchanged() async {
        let calendar = makeCalendar()
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: [
                session(id: "s1", at: date(2026, 10, 15, hour: 18, in: calendar)),
                session(id: "s2", at: date(2026, 10, 16, hour: 18, in: calendar)),
                // FIX 05 (1 Dec 2026): a second session on the FIRST day. With one session per day
                // the test could not tell "grouped by day" from "one group per session", could not
                // check the membership of a group, and could not see ordering INSIDE a group at all.
                // `s1` and `s1b` deliberately share 18:00, because `sessionsByDay` sorts on
                // `scheduledAt` alone: the test must hold for any tolerated tie order rather than
                // pretending the view model breaks ties.
                session(id: "s1b", at: date(2026, 10, 15, hour: 18, in: calendar)),
            ]
        )
        let viewModel = StudyPlanViewModel(store: InMemoryStudyPlanStore(seededWith: [plan]))
        await viewModel.load()

        // CORRECTED 1 Dec 2026. This test used to assert
        // `calendar.startOfDay(for: day) == viewModel.sessionsByDay.first?.day`, which compares an
        // instant computed in THIS suite's fixed zone against an instant computed by the view model
        // with `Calendar.current` — the runner's zone. In Manama those differ only near midnight,
        // but on a UTC CI runner they differ by three hours for every session at 00:00–03:00, so
        // the assertion was one time zone away from being wrong. `sessionsByDay` is a production
        // path that groups by DAY; the time-zone-independent facts to assert are the group
        // boundaries, the membership of each group, and the chronological order of the whole week.
        let groups = viewModel.sessionsByDay

        // Two calendar days, with the first day holding two sessions.
        #expect(groups.count == 2)
        #expect(groups.map { $0.sessions.count } == [2, 1])

        // MEMBERSHIP, not just group size. Asserting only the counts would still pass if the two
        // sessions had been split across the two days and 16 October's session landed on the 15th —
        // three sessions in two groups either way.
        #expect(Set(groups[0].sessions.map(\.id)) == ["s1", "s1b"])
        #expect(groups[1].sessions.map(\.id) == ["s2"])

        // Nothing lost, nothing duplicated.
        #expect(groups.flatMap { $0.sessions }.count == 3)
        #expect(Set(groups.flatMap { $0.sessions }.map(\.id)).count == 3)

        // Chronological order across the whole week: start times are non-decreasing. `s1` and `s1b`
        // share an instant, so this asserts the CROSS-DAY ordering and merely tolerates the
        // same-instant pair — `sessionsByDay` sorts on `scheduledAt` alone, so asserting a specific
        // order inside that tie would pin an implementation detail the production code never
        // promised (FIX 05, 1 Dec 2026).
        let starts = groups.flatMap { $0.sessions }.map(\.scheduledAt)
        #expect(starts == starts.sorted())

        // Day-group BOUNDARIES, as far as this suite can assert them without the runner's zone:
        // every session in a group must fall on the group's own day in the VM's calendar, the group
        // day must be that day's START rather than some instant inside it, and the second group must
        // be strictly later than the first.
        let environment = Calendar.current
        #expect(groups.allSatisfy { group in
            group.sessions.allSatisfy { environment.isDate($0.scheduledAt, inSameDayAs: group.day) }
        })
        #expect(groups.allSatisfy { group in
            group.day == environment.startOfDay(for: group.sessions[0].scheduledAt)
        })
        #expect(groups[0].day < groups[1].day)
    }

    @Test("F07 counts study days, not sessions, in the streak")
    func streakCountsDaysNotSessions() {
        let calendar = makeCalendar()
        let now = date(2026, 10, 15, hour: 22, in: calendar)
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: [
                session(id: "s1", at: date(2026, 10, 15, hour: 18, in: calendar), minutes: 45, status: .completed),
                session(id: "s2", at: date(2026, 10, 15, hour: 19, in: calendar), minutes: 45, status: .completed),
            ]
        )

        let days = ProgressCalculator.activityDays(
            ProgressInput(plan: plan, now: now),
            calendar: calendar
        )
        let streak = ProgressCalculator.streak(days: days, calendar: calendar, now: now)

        // Two sessions on one day add 90 minutes, but advance the streak by ONE day — the rule
        // `ProgressCalculator.streak` already implements, asserted here so a future month-view
        // change cannot quietly break the number F07 shows.
        //
        // FIX 06 (1 Dec 2026): "two completed sessions on one day" is now asserted directly. The
        // old pair of assertions would also have passed for ONE completed session of 90 minutes,
        // which is a different fact about the same total.
        #expect(days.count == 1)
        #expect(days.values.reduce(0) { $0 + $1.items } == 2)
        #expect(days.values.reduce(0) { $0 + $1.minutes } == 90)
        #expect(streak == 1)

        // ADDED 1 Dec 2026. One assertion above does not prove the counter walks DAYS: a
        // per-session counter would also have read 1 here if only one session existed, and this
        // suite's reader cannot see which rule produced the number. Judging the SAME activity two
        // days later separates the two rules decisively — day-based gives 0 (nothing on the 16th or
        // 17th), session-based would still be 2 — and it also pins the "yesterday-tolerant, but not
        // last-week-tolerant" behaviour of `streak` without touching F07's code.
        let later = date(2026, 10, 17, hour: 9, in: calendar)
        let laterDays = ProgressCalculator.activityDays(
            ProgressInput(plan: plan, now: later),
            calendar: calendar
        )
        #expect(ProgressCalculator.streak(days: laterDays, calendar: calendar, now: later) == 0)
    }

    // MARK: - Edge cases added in the 1 Dec 2026 review

    @Test("A selected date in a far month marks nothing in this one")
    func selectedDateFromAnotherMonthMarksNothing() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            selected: date(2026, 12, 15, in: calendar),
            in: calendar
        )

        // December's 15th is nowhere in October's cells, so nothing is selected — and in
        // particular the leading/trailing days must not be mistaken for it.
        #expect(monthGrid.cells.allSatisfy { !$0.isSelected })
    }

    @Test("The DST fall-back month also keeps every day")
    func dstFallBackMonthKeepsEveryDay() {
        // London gains an hour on 25 October 2026 — the mirror of the spring test, and the one that
        // can produce a 25-hour day. A fixed-86 400-second walk would repeat 25 October here.
        let calendar = makeCalendar("Europe/London")
        let monthGrid = grid(month: date(2026, 10, 1, in: calendar), in: calendar)

        #expect(monthGrid.monthCells.count == 31)
        #expect(Set(monthGrid.cells.map(\.date)).count == monthGrid.dayCount)
        #expect(monthGrid.monthCells.last?.date == date(2026, 10, 31, in: calendar))

        // FIX 04 (1 Dec 2026): the same local-date proof the spring test carries, on the 25-hour
        // day. 25 October must appear exactly once, between 24 and 26, and the month must still run
        // 1…31 without a gap.
        for (earlier, later) in zip(monthGrid.cells, monthGrid.cells.dropFirst()) {
            #expect(calendar.dateComponents([.day], from: earlier.date, to: later.date).day == 1)
        }
        #expect(monthGrid.monthCells.map { calendar.component(.day, from: $0.date) } == Array(1...31))
        #expect(monthGrid.monthCells.filter { $0.date == date(2026, 10, 25, in: calendar) }.count == 1)
    }

    @Test("A session a minute past midnight belongs to the new day")
    func sessionAtMidnightBoundaryStaysOnItsDay() {
        let calendar = makeCalendar()
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [
                session(id: "late", at: date(2026, 10, 15, hour: 23, in: calendar)),
                session(id: "early", at: date(2026, 10, 16, hour: 0, in: calendar)),
            ],
            in: calendar
        )

        let fifteenth = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }
        let sixteenth = monthGrid.cells.first { $0.date == date(2026, 10, 16, in: calendar) }

        #expect(fifteenth?.sessionCount == 1)
        #expect(sixteenth?.sessionCount == 1)
    }

    @Test("The same inputs always produce the same grid")
    func identicalInputsProduceIdenticalGrids() {
        let calendar = makeCalendar()
        let start = date(2026, 10, 15, hour: 8, in: calendar)
        let sessions = (0..<5).map { index in
            session(
                id: "s\(index)",
                subject: index.isMultiple(of: 2) ? "Maths" : "Physics",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }
        let exams = [exam("Databases", date(2026, 10, 12, in: calendar))]

        // `Equatable` on the whole value is the point: determinism is a property of the projection,
        // and a value type lets ONE `==` assert it — including that a reversed input array still
        // produces the same ordered cells.
        let first = grid(month: date(2026, 10, 1, in: calendar),
                         sessions: sessions, exams: exams,
                         selected: date(2026, 10, 15, in: calendar),
                         today: date(2026, 10, 15, in: calendar), in: calendar)
        let second = grid(month: date(2026, 10, 1, in: calendar),
                          sessions: Array(sessions.reversed()), exams: exams,
                          selected: date(2026, 10, 15, in: calendar),
                          today: date(2026, 10, 15, in: calendar), in: calendar)

        #expect(first == second)
    }

    @Test("A trailing day carries its own sessions and exams")
    func adjacentMonthCellsCarryTheirOwnIndicators() {
        let calendar = makeCalendar()
        // 1 November is drawn inside October's grid as the last cell (D4). If it holds a session and
        // an exam, the indicators must appear on THAT muted cell — otherwise a student sees a busy
        // day in November with nothing on it in October, then finds it populated after tapping
        // through (D5).
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: [session(id: "s1", at: date(2026, 11, 1, hour: 10, in: calendar))],
            exams: [exam("Physics", date(2026, 11, 1, hour: 9, in: calendar))],
            in: calendar
        )
        let trailing = monthGrid.cells.last

        #expect(trailing?.isInMonth == false)
        #expect(trailing?.sessionCount == 1)
        #expect(trailing?.examCount == 1)
        #expect(trailing?.content == .both)
    }

    @Test("Overflow and two exams are reported together on one day")
    func overflowAndTwoExamsOnOneDay() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 21, in: calendar)
        let start = date(2026, 10, 21, hour: 8, in: calendar)
        let sessions = (0..<4).map { index in
            session(
                id: "s\(index)",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: sessions,
            exams: [exam("Maths", day), exam("Physics", day)],
            in: calendar
        )
        let cell = monthGrid.cells.first { $0.date == day }

        // The two indicators are independent: capping the dots must not touch the exam count, and a
        // second exam must not be swallowed by the `+1` badge.
        #expect(cell?.dotCount == 3)
        #expect(cell?.overflowCount == 1)
        #expect(cell?.examCount == 2)
    }

    @Test("Three sessions of one subject keep three dots and three identifiers")
    func repeatedSubjectIdentifiers() {
        let calendar = makeCalendar()
        let start = date(2026, 10, 15, hour: 16, in: calendar)
        let sessions = (0..<3).map { index in
            session(
                id: "s\(index)",
                subject: "Data Structures",
                at: calendar.date(byAdding: .hour, value: index, to: start) ?? start
            )
        }
        let monthGrid = grid(
            month: date(2026, 10, 1, in: calendar),
            sessions: sessions,
            in: calendar
        )
        let cell = monthGrid.cells.first { $0.date == date(2026, 10, 15, in: calendar) }

        // D2 counts SESSIONS. The colour system is fed one identifier per dot, so the view asks
        // `ColorTokens.Subject.color(for:)` three times with the same key and gets one colour —
        // three dots of that subject, which is the intended reading.
        #expect(cell?.dotCount == 3)
        #expect(cell?.subjectIDs == ["Data Structures", "Data Structures", "Data Structures"])
    }

    @Test("A Sunday-first calendar is normalised to Monday-first")
    func sundayFirstCalendarIsNormalisedToMonday() {
        var sundayFirst = makeCalendar()
        sundayFirst.firstWeekday = 1   // Sunday

        let monthGrid = grid(month: date(2026, 10, 1, in: sundayFirst), in: sundayFirst)

        // Without normalisation this grid would start at 27 September (four leading days) and be
        // laid out Sunday-first, contradicting E7. `StudyPlanCalendar.normalized` makes the grid
        // independent of what the caller remembered to configure.
        #expect(monthGrid.dayCount == 35)
        #expect(monthGrid.cells.first?.date == date(2026, 9, 28, in: sundayFirst))
        #expect(monthGrid.cells[3].date == date(2026, 10, 1, in: sundayFirst))
    }

    // MARK: - Grid integrity (Fix 01, 1 Dec 2026)

    @Test("Every month of three consecutive years forms a whole-week grid")
    func everyMonthFormsAWholeWeekGrid() {
        let calendar = makeCalendar()

        // Thirty-six months across a common year, another common year and a leap year, so that the
        // four-, five- and six-row layouts all occur, February is seen at both 28 and 29 days, and
        // the December→January boundary is crossed twice. Anything that returns a short grid, a
        // repeated date, or a row that is not seven cells wide fails here rather than in front of a
        // student — which is the whole point of `grid` returning `nil` instead of a stub.
        for year in 2026...2028 {
            for month in 1...12 {
                let first = date(year, month, 1, in: calendar)
                guard let monthGrid = StudyPlanMonthGridBuilder.grid(
                    containing: first,
                    today: first,
                    calendar: calendar
                ) else {
                    Issue.record("the grid for \(year)-\(month) came back nil")
                    continue
                }

                // The only three sizes a month can have, and complete seven-day rows.
                #expect([28, 35, 42].contains(monthGrid.dayCount))
                #expect(monthGrid.dayCount % 7 == 0)
                #expect(monthGrid.rowCount == monthGrid.dayCount / 7)
                #expect(monthGrid.rows.count == monthGrid.rowCount)
                #expect(monthGrid.rows.allSatisfy { $0.count == 7 })

                // Complete rows were not achieved by repeating a date.
                #expect(Set(monthGrid.cells.map(\.date)).count == monthGrid.dayCount)

                // And the month's own cells are exactly its own days — no more, no fewer.
                #expect(
                    monthGrid.monthCells.count
                        == (StudyPlanCalendar.daysInMonth(
                            startingAt: monthGrid.monthStart,
                            in: calendar
                        ) ?? -1)
                )
            }
        }
    }

    @Test("The month length is 28 to 31, or nil, and never a silent zero")
    func monthLengthIsExplicit() {
        let calendar = makeCalendar()
        let expected: [(year: Int, month: Int, days: Int)] = [
            (2026, 1, 31),
            (2026, 2, 28),
            (2026, 4, 30),
            (2026, 10, 31),
            (2027, 2, 28),
            (2028, 2, 29),
        ]

        for entry in expected {
            let start = StudyPlanCalendar.monthStart(
                containing: date(entry.year, entry.month, 15, in: calendar),
                in: calendar
            )
            // `daysInMonth` is `Int?` since Fix 01, so "the calendar could not answer" and "the
            // month has no days" are different facts. Comparing against the real number proves the
            // failure value never leaks into a month that resolved fine.
            #expect(StudyPlanCalendar.daysInMonth(startingAt: start, in: calendar) == entry.days)
        }
    }

    // MARK: - Navigation stability (Fix 02 and Fix 04, 1 Dec 2026)

    @Test("The fixtures really observe DST, so the day-length claims are not vacuous")
    func fixturesObserveDaylightSaving() throws {
        let bahrain = makeCalendar("Asia/Bahrain")
        let london = makeCalendar("Europe/London")

        // Bahrain is UTC+3 all year. It is the zone where a fixed-offset bug is invisible — and
        // that is exactly why a second, DST-observing zone is needed for the tests above.
        #expect(bahrain.timeZone.secondsFromGMT(for: date(2026, 1, 15, hour: 12, in: bahrain)) == 10_800)
        #expect(bahrain.timeZone.secondsFromGMT(for: date(2026, 7, 15, hour: 12, in: bahrain)) == 10_800)

        // London is not: 29 March 2026 is a 23-hour local day and 25 October 2026 a 25-hour one.
        // Asserting the DAY LENGTHS, not merely the offsets, is what makes the "consecutive local
        // dates" assertions above non-trivial — they would be trivially true in a zone with no DST.
        let springStart = london.startOfDay(for: date(2026, 3, 29, in: london))
        let springNext = try #require(london.date(byAdding: .day, value: 1, to: springStart))
        #expect(springNext.timeIntervalSince(springStart) == 23 * 3_600)

        let autumnStart = london.startOfDay(for: date(2026, 10, 25, in: london))
        let autumnNext = try #require(london.date(byAdding: .day, value: 1, to: autumnStart))
        #expect(autumnNext.timeIntervalSince(autumnStart) == 25 * 3_600)
    }

    @Test("Twelve steps forward and twelve back return to the same month")
    func monthNavigationIsReversible() {
        let calendar = makeCalendar()
        let january = date(2026, 1, 1, in: calendar)

        // Walk a whole year, recording the month each step lands on.
        var months: [Int] = []
        var cursor = january
        for _ in 0..<12 {
            #expect(calendar.component(.day, from: cursor) == 1)
            #expect(calendar.component(.year, from: cursor) == 2026)
            months.append(calendar.component(.month, from: cursor))
            cursor = StudyPlanCalendar.nextMonth(from: cursor, in: calendar)
        }

        // Every month exactly once, in order: no skipped month, no repeated one.
        #expect(months == Array(1...12))
        #expect(cursor == date(2027, 1, 1, in: calendar))

        // The walk is reversible: twelve steps back return to January 2026 exactly.
        var backward = cursor
        for _ in 0..<12 {
            backward = StudyPlanCalendar.previousMonth(from: backward, in: calendar)
        }
        #expect(backward == january)
    }

    @Test("Month navigation keeps the Gregorian Monday-first contract and the caller's zone")
    func monthNavigationKeepsTheCalendarContract() {
        // A Sunday-first calendar in a zone that is NOT the runner's, so the test also proves the
        // normalisation preserves the caller's time zone instead of substituting the device's.
        var sundayFirst = makeCalendar("Asia/Tokyo")
        sundayFirst.firstWeekday = 1

        let october = StudyPlanCalendar.monthStart(
            containing: date(2026, 10, 15, hour: 23, in: sundayFirst),
            in: sundayFirst
        )
        #expect(october == date(2026, 10, 1, in: sundayFirst))
        #expect(StudyPlanCalendar.nextMonth(from: october, in: sundayFirst)
            == date(2026, 11, 1, in: sundayFirst))
        #expect(StudyPlanCalendar.previousMonth(from: october, in: sundayFirst)
            == date(2026, 9, 1, in: sundayFirst))
        #expect(StudyPlanCalendar.addingMonths(2, to: october, in: sundayFirst)
            == date(2026, 12, 1, in: sundayFirst))
        #expect(StudyPlanCalendar.monthToDisplay(
            selecting: date(2026, 12, 15, in: sundayFirst),
            in: sundayFirst
        ) == date(2026, 12, 1, in: sundayFirst))

        // The contract itself: Gregorian, Monday-first, and the caller's zone and locale kept.
        let resolved = StudyPlanCalendar.normalized(sundayFirst)
        #expect(resolved.identifier == .gregorian)
        #expect(resolved.firstWeekday == StudyPlanCalendar.mondayFirstWeekday)
        #expect(resolved.timeZone.identifier == sundayFirst.timeZone.identifier)
        #expect(resolved.locale == sundayFirst.locale)
    }
}





