//
//  StudyPlanMonthScreenTests.swift
//  StudyForgeTests
//
//  Tests for F06's G07 Phase C: the month SCREEN as values — the title, the weekday strip, the cells,
//  their spoken text, and the five-state decision.
//
//  WHAT THIS FILE IS AND IS NOT
//  ----------------------------
//  Phase A proved the arithmetic (`StudyPlanMonthGridTests`) and Phase B proved the view model's
//  month state (`StudyPlanMonthViewModelTests`). Neither is repeated here. This suite asks the
//  question Phase C introduces: does the screen DERIVE its strings and flags from that grid in a way
//  a test can hold, instead of inventing them inside a `body`?
//
//  WHY EVERY TEST PASSES ITS OWN CALENDAR
//  --------------------------------------
//  CI runs in a process whose `Calendar.current` is the image's region and whose `Locale.current` may
//  be any language, so every expectation is computed against an explicit zone and locale rather than
//  against the machine (CONTRIBUTING §7: never assert on the environment).
//
//  WHAT IS STILL NOT PROVEN
//  -----------------------
//  Nothing here renders. Layout, RTL mirroring, Dynamic Type and the actual VoiceOver announcement
//  stay **Not Run** — they need a simulator, and the author builds on Windows.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan month screen (F06 · G07 Phase C)")
struct StudyPlanMonthScreenTests {

    // MARK: - Fixtures

    /// A Gregorian, Monday-first calendar in a fixed zone and an English locale.
    ///
    /// The locale is pinned as well as the zone because the title and the weekday strip are formatter
    /// output: an assertion on "October 2026" is only meaningful if the formatter's language is fixed.
    private func makeCalendar(
        _ zone: String = "Asia/Bahrain",
        locale: String = "en_US"
    ) -> Calendar {
        _ = TimeZone.knownTimeZoneIdentifiers
        var calendar = StudyPlanCalendar.make(
            timeZone: TimeZone(identifier: zone) ?? TimeZone(secondsFromGMT: 0)!
        )
        calendar.locale = Locale(identifier: locale)
        return calendar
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
        on day: Date,
        hour: Int = 17,
        in calendar: Calendar
    ) -> StudySession {
        let at = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        return StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: 45,
            scheduledAt: at,
            status: .pending
        )
    }

    private let emptyCopy = "No sessions scheduled"
    private let examCopy = "Exam date"

    /// The screen for October 2026, with whatever the caller gives it.
    private func screen(
        sessions: [StudySession] = [],
        exams: [CourseExam] = [],
        selected: Date? = nil,
        today: Date,
        calendar: Calendar
    ) -> StudyPlanMonthScreen {
        let grid = StudyPlanMonthGridBuilder.grid(
            containing: date(2026, 10, 15, hour: 12, in: calendar),
            sessions: sessions,
            exams: exams,
            selected: selected,
            today: today,
            calendar: calendar
        )
        #expect(grid != nil, "Phase A must be able to build October 2026")
        return StudyPlanMonthScreenBuilder.screen(
            grid: grid!,
            sessions: sessions,
            exams: exams,
            calendar: calendar,
            emptyDayText: emptyCopy,
            examMarkerText: examCopy
        )
    }

    // MARK: - Title and strip

    @Test("the title is the localised month and year, not a hand-written name")
    func titleIsTheLocalisedMonth() {
        let calendar = makeCalendar()
        let title = StudyPlanMonthScreenBuilder.title(
            for: date(2026, 10, 15, in: calendar),
            calendar: calendar
        )
        #expect(title == "October 2026")
    }

    @Test("the title follows the locale, so Arabic is not an English name")
    func titleFollowsTheLocale() {
        let english = makeCalendar(locale: "en_US")
        let arabic = makeCalendar(locale: "ar_BH")
        let instant = date(2026, 10, 15, in: english)

        let englishTitle = StudyPlanMonthScreenBuilder.title(for: instant, calendar: english)
        let arabicTitle = StudyPlanMonthScreenBuilder.title(for: instant, calendar: arabic)

        #expect(englishTitle != arabicTitle, "the same instant must not read the same in both locales")
        #expect(!arabicTitle.contains("October"))
    }

    // MARK: - Regression: the FIXED locale a bare calendar carries (4 Dec 2026)

    /// REPRODUCES "2026 M12", the string the segmented control used to show.
    ///
    /// `Calendar(identifier:)` — what `StudyPlanCalendar.make()` builds — carries the fixed (POSIX)
    /// locale, and a fixed locale has no month names of its own: CLDR root answers `M01`…`M12` in the
    /// order `y MMMM`. `style(for:)` used to pass that locale straight to the formatter, so the app
    /// named December "M12" while every test here passed, because `makeCalendar()` always pins a real
    /// locale on the calendar. This test is the app's own calendar: none set.
    @Test("a calendar with no real locale still names the month in the user's locale, not root's M12")
    func titleIgnoresTheCalendarsFixedLocale() {
        var bare = Calendar(identifier: .gregorian)
        bare.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 0)!
        bare.firstWeekday = StudyPlanCalendar.mondayFirstWeekday
        let instant = date(2026, 12, 15, in: bare)

        let title = StudyPlanMonthScreenBuilder.title(for: instant, calendar: bare)

        // Both references are computed on THIS machine, so the assertion holds in any region (§7): what
        // is being asserted is that the calendar's fixed locale is not what spells the month.
        let asTheUserSeesIt = instant.formatted(
            Date.FormatStyle(
                locale: Locale.autoupdatingCurrent,
                calendar: bare,
                timeZone: bare.timeZone
            ).month(.wide).year()
        )

        #expect(title == asTheUserSeesIt)
        #expect(!title.contains("M12"), "root's \"M12\" is the defect itself")
        #expect(!StudyPlanMonthScreenBuilder.displayLocale(for: bare).identifier.isEmpty)

        // The week strip's own "Dec 7" label and both of its chevrons go through the same resolved locale.
        #expect(
            StudyPlanMonthScreenBuilder.shortDay(for: instant, calendar: bare)
                == instant.formatted(
                    Date.FormatStyle(
                        locale: Locale.autoupdatingCurrent,
                        calendar: bare,
                        timeZone: bare.timeZone
                    ).month(.abbreviated).day()
                )
        )
    }

    @Test("a real locale on the calendar still wins, so pinning one keeps its meaning")
    func displayLocaleKeepsARealLocale() {
        let arabic = makeCalendar(locale: "ar_BH")
        #expect(StudyPlanMonthScreenBuilder.displayLocale(for: arabic) == Locale(identifier: "ar_BH"))
    }

    @Test("the strip is seven days and starts on Monday (E7)")
    func stripStartsOnMonday() {
        let calendar = makeCalendar()
        let symbols = StudyPlanMonthScreenBuilder.weekdaySymbols(calendar: calendar)

        #expect(symbols.count == 7)
        // Compared against the calendar's own table rather than literals, so the assertion holds in
        // any locale and still proves the Monday rotation.
        #expect(symbols.first == calendar.shortWeekdaySymbols[1])
    }

    @Test("the strip does not depend on when it is read")
    func stripIsStable() {
        let calendar = makeCalendar()
        let first = StudyPlanMonthScreenBuilder.weekdaySymbols(calendar: calendar)
        let second = StudyPlanMonthScreenBuilder.weekdaySymbols(calendar: calendar)
        #expect(first == second)
    }

    // MARK: - Cells

    @Test("every cell of a month is drawn once, in week order")
    func everyCellIsDrawnOnce() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)

        #expect(month.cells.count == 35)
        #expect(Set(month.cells.map(\.date)).count == 35, "no cell may repeat a day")
        #expect(month.rows.count == 5)
        #expect(month.rows.allSatisfy { $0.count == 7 }, "each row is a full week")
    }

    @Test("the numeral is formatted, not assembled from a date component")
    func dayNumberIsFormatted() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)
        let first = month.cells.first { $0.date == date(2026, 10, 1, in: calendar) }

        #expect(first?.dayNumber == "1")
        #expect(first?.isInMonth == true)
    }

    @Test("leading days belong to the previous month and are dimmed")
    func leadingDaysAreDimmed() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)

        // 1 October 2026 is a Thursday, so the strip opens with Mon 28, Tue 29, Wed 30 September —
        // the same three days the design draws before the 1.
        let leading = month.cells.prefix(3)
        #expect(leading.map(\.isInMonth) == [false, false, false])
        #expect(leading.allSatisfy { $0.isDimmed })
        #expect(month.cells[3].isInMonth)
        #expect(month.cells[3].date == date(2026, 10, 1, in: calendar))
    }

    @Test("dots are capped at three and the rest are counted")
    func dotsAreCapped() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 6, in: calendar)
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let sessions = (0..<5).map {
            session(id: "s\($0)", on: day, hour: 8 + $0, in: calendar)
        }

        let month = screen(sessions: sessions, today: today, calendar: calendar)
        let cell = month.cells.first { $0.date == day }

        #expect(cell?.dotSubjectIDs.count == StudyPlanMonthCell.visibleDotLimit)
        #expect(cell?.overflowCount == 2, "five sessions hide two behind the cap")
    }

    @Test("today and the retained selection are different facts")
    func todayAndSelectionAreDistinct() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let selected = date(2026, 10, 8, hour: 9, in: calendar)

        // C1: the month opens with today highlighted and NOTHING selected, so a cell can be today
        // without being selected — the two flags are independent.
        let month = screen(today: today, calendar: calendar)
        let todayCell = month.cells.first { $0.date == date(2026, 10, 6, in: calendar) }
        #expect(todayCell?.isToday == true)
        #expect(todayCell?.isSelected == false)

        let withSelection = screen(selected: selected, today: today, calendar: calendar)
        #expect(withSelection.cells.first { $0.date == date(2026, 10, 8, in: calendar) }?.isSelected == true)
        #expect(withSelection.cells.first { $0.date == date(2026, 10, 6, in: calendar) }?.isSelected == false)
    }

    @Test("an exam day carries the marker and a session day does not")
    func examMarkerIsPerDay() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let exam = CourseExam(subject: "Chemistry", date: date(2026, 10, 20, hour: 9, in: calendar))
        let sessions = [session(id: "s1", on: today, hour: 10, in: calendar)]

        let month = screen(sessions: sessions, exams: [exam], today: today, calendar: calendar)

        #expect(month.cells.first { $0.date == date(2026, 10, 20, in: calendar) }?.hasExam == true)
        #expect(month.cells.first { $0.date == today }?.hasExam == false)
    }

    // MARK: - Accessibility

    @Test("a cell is announced as its full date")
    func cellLabelIsTheFullDate() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)
        let cell = month.cells.first { $0.date == date(2026, 10, 1, in: calendar) }

        #expect(cell?.accessibilityLabel.contains("October") == true)
        #expect(cell?.accessibilityLabel.contains("2026") == true)
        #expect(cell?.accessibilityLabel.contains("Thursday") == true)
    }

    @Test("an empty day says so rather than falling silent (E9)")
    func emptyDayIsSpoken() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)
        let cell = month.cells.first { $0.date == date(2026, 10, 2, in: calendar) }

        #expect(cell?.accessibilityValue == emptyCopy)
    }

    @Test("a busy day is announced by its times, not by its dot count")
    func busyDayIsSpokenByTimes() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 1, in: calendar)
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let sessions = [
            session(id: "s1", subject: "Maths", on: day, hour: 9, in: calendar),
            session(id: "s2", subject: "Physics", on: day, hour: 17, in: calendar),
        ]

        let month = screen(sessions: sessions, today: today, calendar: calendar)
        let value = month.cells.first { $0.date == day }?.accessibilityValue ?? ""

        #expect(value.contains("9:00"))
        #expect(value.contains("5:00"))
        #expect(value != emptyCopy)
    }

    @Test("an exam day names the exam in its spoken value")
    func examDayIsSpoken() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let exam = CourseExam(subject: "Chemistry", date: date(2026, 10, 20, hour: 9, in: calendar))
        let month = screen(exams: [exam], today: today, calendar: calendar)
        let value = month.cells.first { $0.date == date(2026, 10, 20, in: calendar) }?.accessibilityValue ?? ""

        #expect(value.contains(examCopy))
    }

    // MARK: - State

    @Test("a month with no plan is not the same as a month that cannot be drawn")
    func availabilitySeparatesEmptyFromUnavailable() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let grid = StudyPlanMonthGridBuilder.grid(
            containing: date(2026, 10, 15, in: calendar),
            today: today,
            calendar: calendar
        )

        #expect(StudyPlanMonthScreenBuilder.availability(
            isLoading: false, hasError: false, hasPlan: false, grid: nil) == .empty)
        #expect(StudyPlanMonthScreenBuilder.availability(
            isLoading: false, hasError: false, hasPlan: true, grid: nil) == .unavailable)
        #expect(StudyPlanMonthScreenBuilder.availability(
            isLoading: false, hasError: false, hasPlan: true, grid: grid) == .ready)
    }

    @Test("loading and a failed read outrank the plan")
    func availabilityPrecedence() {
        #expect(StudyPlanMonthScreenBuilder.availability(
            isLoading: true, hasError: true, hasPlan: true, grid: nil) == .loading)
        #expect(StudyPlanMonthScreenBuilder.availability(
            isLoading: false, hasError: true, hasPlan: true, grid: nil) == .failed)
    }

    @Test("a month with no sessions and no exams is flagged, not treated as an error")
    func emptyMonthIsFlagged() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let month = screen(today: today, calendar: calendar)

        #expect(month.hasNoContent)
        #expect(month.cells.count == 35, "an empty month still draws every day")
    }

    @Test("a month with one session is not flagged as empty")
    func monthWithContentIsNotFlagged() {
        let calendar = makeCalendar()
        let today = date(2026, 10, 6, hour: 9, in: calendar)
        let sessions = [session(id: "s1", on: today, hour: 10, in: calendar)]
        let month = screen(sessions: sessions, today: today, calendar: calendar)

        #expect(month.hasNoContent == false)
    }
}


