//
//  StudyPlanMonthGrid.swift
//  StudyForge
//
//  G07 — the month calendar as DATA, not as a view.
//
//  WHY THIS IS NOT A VIEW MODEL
//  ---------------------------
//  Every number a month grid needs — which cells exist, what day each cell is, how many sessions
//  sit on it, whether it carries an exam, whether it is today, whether it is the one the student
//  picked — is arithmetic. Arithmetic can be asserted; pixels cannot, and on this project only
//  arithmetic can be asserted at all: the author works on Windows, so the simulator is the CI
//  runner's, not hers. Keeping the projection in a plain, non-`@Observable`, non-`MainActor` type
//  means the whole screen's logic is provable by `StudyForgeTests` without a single render.
//
//  That is also why nothing here imports SwiftUI. `StudyPlanMonthView` will draw these cells;
//  it will not decide them.
//
//  WHY A MONTH NEEDS ITS OWN PROJECTION AND `sessionsByDay` IS NOT ENOUGH
//  --------------------------------------------------------------------
//  `StudyPlanViewModel.sessionsByDay` answers "which days have sessions?", which is exactly right
//  for the week list and useless for a calendar: a month grid must draw the days that have
//  NOTHING (most of them), the days that belong to the neighbouring months, and the leap day.
//  It is deliberately left untouched — the week view is working code, and this file adds to the
//  feature rather than re-cutting it.
//
//  DETERMINISM, STATED ONCE
//  ------------------------
//  No `Date()` is read in this file. `today` and `selected` arrive as arguments, the `Calendar` is
//  an argument, and days are compared with `calendar.startOfDay(for:)`. Two runs with the same
//  arguments return the same grid — the same promise `StudyPlanner` makes, for the same reason
//  (`docs/TODO-M3` §3: the planner must be deterministic, and so must anything the tests pin).
//

import Foundation

/// What a single day contains, once the dots are capped.
enum StudyPlanDayContent: Equatable, Sendable {

    /// Sessions, and no exam.
    case sessionsOnly

    /// An exam, and no session — a real state, not an empty one.
    case examsOnly

    /// Both.
    case both

    /// Neither: an ordinary day, or a day the student has not planned.
    ///
    /// Deliberately NOT an error. G07's grid is mostly this state, and E9 requires it to read as
    /// empty rather than as a failure.
    case neither

    /// The one classifier, from the two counts every day summary carries.
    ///
    /// WHY THIS EXISTS — SINGLE SOURCE OF TRUTH (approved decision C3, 1 Dec 2026)
    /// ------------------------------------------------------------------------
    /// A month cell and a day detail both need E9's four-state answer from the same two numbers. The
    /// rule used to be written twice — once on `StudyPlanMonthCell.content`, once on the view model's
    /// `DayDetail.content` — and two copies of a four-way `switch` are two chances to disagree about
    /// whether a day is empty. It lives here once; both call it.
    ///
    /// Both counts are clamped to "greater than zero" and never compared, so a negative or absurd
    /// count cannot produce a fifth state; the four cases are exhaustive over `(Bool, Bool)`.
    static func classify(sessionCount: Int, examCount: Int) -> StudyPlanDayContent {
        switch (sessionCount > 0, examCount > 0) {
        case (true, true): .both
        case (true, false): .sessionsOnly
        case (false, true): .examsOnly
        case (false, false): .neither
        }
    }
}

/// One cell of the month grid.
///
/// Every field is a value, so a test can compare whole cells with `==` rather than probing one
/// property at a time — the same reason `ProgressSnapshot` is built this way.
struct StudyPlanMonthCell: Identifiable, Equatable, Sendable {

    /// The dots a cell may draw before it starts counting instead.
    ///
    /// Three, because the design's cells are 44 pt wide (`841:24` … 44 × 46) and a fourth 5 pt dot
    /// plus its spacing would collide with the numeral. The number is a constant here rather than
    /// a magic value in the view so the cap and the overflow can be asserted together.
    static let visibleDotLimit = 3

    /// The day this cell stands for, at the start of that day in the grid's calendar.
    let date: Date

    /// Whether the day belongs to the month being displayed.
    ///
    /// `false` for the leading days of the previous month and the trailing days of the next, which
    /// the design still draws (`28 29 30` before 1 October, `1 Nov` after 31 October) but mutes.
    let isInMonth: Bool

    /// Whether this cell is the day the app considers "today".
    let isToday: Bool

    /// Whether this cell is the day the student has picked.
    let isSelected: Bool

    /// How many sessions the plan places on this day.
    ///
    /// The DESIGN'S dot count is derived from this and is NOT the same number once the cap
    /// applies — one name per fact, so neither has to be guessed from the other.
    let sessionCount: Int

    /// How many exams fall on this day.
    ///
    /// One marker is drawn however many this is; the count is what tells a two-exam day apart from
    /// a one-exam day without inventing a second shape the design never drew.
    let examCount: Int

    /// The subjects of this day's sessions, in the order the dots are drawn.
    ///
    /// One entry per SESSION, not per subject: two sessions of the same subject are two dots
    /// (D2 counts sessions). Already ordered by the builder, so the view never sorts.
    let subjectIDs: [String]

    var id: Date { date }

    /// The dots this cell draws — at most `visibleDotLimit`.
    var dotCount: Int { Self.visibleDotCount(forSessionCount: sessionCount) }

    /// The sessions the dots cannot show, or `0`. Displayed as `+N`.
    var overflowCount: Int { Self.overflowCount(forSessionCount: sessionCount) }

    /// Whether the day carries at least one exam.
    var hasExam: Bool { examCount > 0 }

    /// What this day contains, for the empty-state rules in E9.
    ///
    /// DELEGATES TO THE ONE CLASSIFIER (approved decision C3, 1 Dec 2026). The rule used to be
    /// written here and again in `StudyPlanViewModel.DayDetail`; it now lives in
    /// `StudyPlanDayContent.classify(sessionCount:examCount:)` so a month cell and a day detail can
    /// never disagree. The semantics are unchanged — this is the same four-way answer for the same
    /// two numbers, which is why the 57 Phase A tests still pin the same expectations.
    var content: StudyPlanDayContent {
        StudyPlanDayContent.classify(sessionCount: sessionCount, examCount: examCount)
    }

    /// The dot count for a day, given how many sessions sit on it.
    ///
    /// A pure function so the cap can be asserted without building a calendar at all:
    /// 0 → 0, 1 → 1, 3 → 3, 4 → 3, 8 → 3.
    static func visibleDotCount(forSessionCount count: Int) -> Int {
        min(max(count, 0), visibleDotLimit)
    }

    /// The `+N` for a day, or `0` when there is nothing hidden.
    ///
    /// A pure function for the same reason: 0…3 → 0, 4 → 1, 8 → 5. Written as
    /// `max(0, count) - visibleDotCount(...)` rather than `max(0, count - visibleDotLimit)` because
    /// the subtraction form overflows for `Int.min`: `Int.min - 3` traps, and a public function that
    /// traps on one input is a bug even if no caller can reach it today (correction, 1 Dec 2026).
    /// Both extremes are now asserted: `Int.min` → 0, `Int.max` → `Int.max - 3`.
    static func overflowCount(forSessionCount count: Int) -> Int {
        max(0, count) - visibleDotCount(forSessionCount: count)
    }
}

/// A month of cells, laid out in weeks.
///
/// `cells` is a flat list and always a whole number of weeks, so a view can hand it to a
/// seven-column grid and be certain the rows line up; `rows` is offered for tests and for any
/// consumer that needs the weeks themselves. Four, five or six rows — the count is NOT fixed,
/// because February 2027 needs four (`Feb 1` is a Monday) and August 2026 needs six (`Aug 1` is a
/// Saturday and the month has 31 days). A fixed five-row grid would silently drop days in the
/// first case and clip them in the second.
struct StudyPlanMonthGrid: Equatable, Sendable {

    /// The first day of the month being displayed, at the start of that day.
    let monthStart: Date

    /// Every cell, oldest first — `rowCount × 7` of them.
    let cells: [StudyPlanMonthCell]

    /// The cells grouped into weeks of seven.
    ///
    /// `rowCount` rows, each with seven cells, for every grid `grid()` builds — the invariant that
    /// makes a seven-column `LazyVGrid` line up without the view having to pad anything. The `min`
    /// is not decoration: a grid assembled by hand may hold a partial final week, and dropping those
    /// cells on the floor would be worse than showing a short row.
    var rows: [[StudyPlanMonthCell]] {
        stride(from: 0, to: cells.count, by: 7).map { start in
            Array(cells[start..<min(start + 7, cells.count)])
        }
    }

    /// The number of week rows the grid occupies — `cells.count / 7` for every grid `grid()` builds.
    ///
    /// Rounded UP (correction, 1 Dec 2026), because integer division is right only while
    /// `cells.count` is an exact multiple of seven. `StudyPlanMonthGridBuilder.grid` now returns
    /// `nil` instead of a short grid, so every grid it produces IS a whole number of weeks and the
    /// two forms agree there.
    ///
    /// The rounding still matters for a grid assembled by hand: `StudyPlanMonthGrid(monthStart:
    /// cells:)` is public, and a caller that passes 34 cells has 5 rows' worth of cells of which the
    /// last is incomplete. `34 / 7` would report **4** and hide the four cells that do not fit;
    /// rounding up reports 5, which is the row count `rows` actually produces.
    var rowCount: Int { (cells.count + 6) / 7 }
    var dayCount: Int { cells.count }

    /// The cells that belong to the displayed month, in order — the 28, 29, 30 or 31 real days.
    ///
    /// This is what a test counts to prove a leap year is not one day short, and it is what the
    /// view counts for a "N days" caption if one is ever added.
    var monthCells: [StudyPlanMonthCell] { cells.filter(\.isInMonth) }
}

/// The calendar the month grid is always computed against.
///
/// WHY IT IS PINNED RATHER THAN `Calendar.current`
/// ----------------------------------------------
/// `Calendar.current` follows the device's region, and in an Arabic region it may be the Islamic
/// calendar — under which "October 2026" is not a month, the design's grid does not exist, and the
/// same stored `Date` would appear under a different month name than the week view shows. E10 asks
/// for the Gregorian calendar explicitly, so this is where that is decided: one place, stated once,
/// instead of five call sites quietly disagreeing.
///
/// The **timeZone** is still the device's, on purpose. Pinning it would be a new time-zone policy,
/// and `Planning`/`Progress` both read the device zone today (`ProgressCalculator` takes a
/// `Calendar` and `StudyPlanner` uses `.current`); changing it here would make the month grid and
/// the streak disagree about which day a session fell on. **Dates stay absolute; only their
/// display is localised.**
enum StudyPlanCalendar {

    /// Monday, in `Calendar`'s one-based weekday numbering (1 = Sunday … 7 = Saturday).
    ///
    /// The design's strip is `Mon … Sun` (`841:13`–`841:19`), and E7 requires that order, so it is
    /// configured rather than assumed to be the locale's.
    static let mondayFirstWeekday = 2

    /// A Gregorian calendar with a Monday-first week, in the given zone.
    ///
    /// - Parameter timeZone: defaults to the device's, as above. A test passes a fixed zone so the
    ///   result does not depend on where CI runs — the runner is not in Bahrain.
    static func make(timeZone: TimeZone = .current) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = mondayFirstWeekday
        return calendar
    }

    /// The start of the day `date` falls on, in `calendar`.
    ///
    /// Every comparison in this file goes through here rather than through a range or an interval:
    /// a DST day is 23 or 25 hours long, so `date ..< date + 86_400` is wrong twice a year, and
    /// `startOfDay` is the calendar's own answer to "which day is this".
    ///
    /// DELIBERATELY NOT NORMALISED (correction, 1 Dec 2026). `startOfDay` returns local midnight
    /// whatever the calendar's identifier or first weekday, so re-running `normalized` here would
    /// change no answer — and this is the one function called inside the per-cell loop in `grid`,
    /// where a repeated normalisation buys nothing. The E10 contract is enforced at the month-level
    /// entry points (`monthStart`, `daysInMonth`, `addingMonths`, `monthToDisplay`, `grid`,
    /// `sessions(on:)`, `exams(on:)`), each of which resolves the calendar once and then hands the
    /// resolved value down to this primitive.
    static func day(of date: Date, in calendar: Calendar) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Whether two instants fall on the same calendar day.
    static func isSameDay(_ first: Date, _ second: Date, in calendar: Calendar) -> Bool {
        day(of: first, in: calendar) == day(of: second, in: calendar)
    }

    /// The first day of the month `date` falls in, at the start of that day.
    static func monthStart(containing date: Date, in calendar: Calendar) -> Date {
        let resolved = StudyPlanCalendar.normalized(calendar)
        let components = resolved.dateComponents([.year, .month], from: date)
        return resolved.date(from: components).map { resolved.startOfDay(for: $0) }
            ?? resolved.startOfDay(for: date)
    }

    /// The number of days in the month that starts at `monthStart` — 28, 29, 30 or 31 — or `nil`
    /// when the calendar cannot answer.
    ///
    /// WHY THIS IS OPTIONAL (correction, 1 Dec 2026)
    /// --------------------------------------------
    /// It used to return `0` on failure, i.e. `range(of:…for:)?.count ?? 0`. Zero is not a month
    /// length, so no caller could tell "this month has no days" from "this calendar could not
    /// compute the month" — and `grid` quietly turned the second into a seven-cell stub that then
    /// had to be caught further down. `nil` names the failure at its source, and the one caller
    /// that matters (`grid`) refuses to build anything from it.
    ///
    /// `nil` is a CALCULATION FAILURE, never an empty month: every month of every Gregorian year has
    /// at least 28 days, so there is no legitimate zero to confuse it with.
    static func daysInMonth(startingAt monthStart: Date, in calendar: Calendar) -> Int? {
        let resolved = StudyPlanCalendar.normalized(calendar)
        return resolved.range(of: .day, in: .month, for: monthStart)?.count
    }

    /// `count` months away from `monthStart`, still at the start of the month.
    ///
    /// Month-and-year arithmetic, not day arithmetic: December 2026 + 1 is January 2027, and
    /// February + 1 is March even when February is 28 days. Adding 30 days — the tempting
    /// shortcut — lands in the wrong month four times a year.
    ///
    /// THE ARITHMETIC USES THE RESOLVED CALENDAR (correction, 1 Dec 2026)
    /// -----------------------------------------------------------------
    /// This used to normalise into `resolved` and then add the month with the CALLER's `calendar`,
    /// so the guard and the arithmetic disagreed: a caller passing a non-Gregorian calendar got a
    /// Gregorian month boundary computed from a non-Gregorian month step. The two are the same for
    /// any Gregorian input — which is why every test passed — and diverge exactly where E10 is
    /// supposed to hold. `resolved` is now used for both halves.
    static func addingMonths(_ count: Int, to monthStart: Date, in calendar: Calendar) -> Date {
        let resolved = StudyPlanCalendar.normalized(calendar)
        guard let moved = resolved.date(byAdding: .month, value: count, to: monthStart) else {
            return monthStart
        }
        return self.monthStart(containing: moved, in: resolved)
    }

    /// The month before `monthStart` (D5's "previous"), and the month after (D5's "next").
    ///
    /// Both delegate to `addingMonths`, which normalises the calendar, so the contract holds here
    /// without a second copy of the guard.
    static func previousMonth(from monthStart: Date, in calendar: Calendar) -> Date {
        addingMonths(-1, to: monthStart, in: calendar)
    }

    static func nextMonth(from monthStart: Date, in calendar: Calendar) -> Date {
        addingMonths(1, to: monthStart, in: calendar)
    }

    /// The calendar a projection must actually use, whatever the caller handed in.
    ///
    /// WHY THIS EXISTS (correction, 1 Dec 2026)
    /// ---------------------------------------
    /// The builders below took a `Calendar` and trusted it. Every test passed a calendar made by
    /// `make(timeZone:)`, so nothing failed — and nothing would have failed in the app either,
    /// until the first caller passed `Calendar.current`. In an Arabic region that may be the
    /// Islamic calendar, whose months are 29 or 30 days and do not line up with the design's grid
    /// at all; and any caller could pass a Sunday-first calendar and quietly invert E7's Monday
    /// strip. E10 is a requirement, not a hope, so it is enforced here rather than remembered by
    /// every future caller.
    ///
    /// WHAT IT PRESERVES — AND WHAT IT DOES NOT
    /// The caller's **timeZone** and **locale** survive untouched: pinning either would be the new
    /// time-zone policy E10 forbids, and `ProgressCalculator` and the planner both read the device
    /// zone today. Only the two fields E10 actually constrains are forced: the identifier
    /// (Gregorian) and the first weekday (Monday).
    static func normalized(_ calendar: Calendar) -> Calendar {
        guard calendar.identifier != .gregorian
            || calendar.firstWeekday != mondayFirstWeekday else { return calendar }
        var normalized = Calendar(identifier: .gregorian)
        normalized.timeZone = calendar.timeZone
        normalized.locale = calendar.locale
        normalized.firstWeekday = mondayFirstWeekday
        return normalized
    }

    /// The month a tapped date belongs to.
    ///
    /// This is D5 in one line: tapping `1 Nov` while October is displayed must move the calendar to
    /// **November**, not stay on October with a stray selected cell. The rule is simply that the
    /// displayed month always follows the selected date, and this is where that is computed.
    static func monthToDisplay(selecting date: Date, in calendar: Calendar) -> Date {
        let resolved = StudyPlanCalendar.normalized(calendar)
        return monthStart(containing: date, in: resolved)
    }
}

/// Builds the month grid, and answers the two questions the day screen asks of the same data.
///
/// Every function is `static` and free of state: the grid is a pure function of
/// `(month, sessions, exams, selected, today, calendar)`, which is what makes it assertable and
/// what keeps a future view unable to "fix up" a number the tests already pinned.
enum StudyPlanMonthGridBuilder {

    /// Sessions in the order the dots are drawn — a total order, so the same plan always paints
    /// the same dots in the same places.
    ///
    /// THREE KEYS, THE LAST OF WHICH CANNOT TIE
    /// - `scheduledAt` ascending: the student's day in chronological order, which is how the week
    ///   list already reads (`StudyPlanViewModel.sessionsByDay`);
    /// - then `subject` ascending: two sessions starting at the same minute (PR #152 records that
    ///   the planner can place two subjects at one start time) need a rule the student can predict;
    /// - then `id` ascending: two sessions of the SAME subject at the same minute still differ by
    ///   id, and without this last key `sorted(by:)` would be free to return either order run to
    ///   run — a flaky test, and dots that swap colour between two identical launches.
    ///
    /// `subject` is compared with `<` on the raw string, NOT a localised comparison: a collation
    /// that depends on the device's language would make the order differ between the English and
    /// Arabic builds of the same plan, and D2 asks for one deterministic order everywhere.
    static func orderedSessions(_ sessions: [StudySession]) -> [StudySession] {
        sessions.sorted { first, second in
            if first.scheduledAt != second.scheduledAt { return first.scheduledAt < second.scheduledAt }
            if first.subject != second.subject { return first.subject < second.subject }
            return first.id < second.id
        }
    }

    /// Exams in the order they are listed on a day.
    ///
    /// Only one key is needed: the wizard refuses a repeated subject, so `subject` is unique on a
    /// plan (`CourseExam`'s own header records that decision) and cannot tie. Sorted anyway, for the
    /// same reason as above — a multi-exam day must not list the same two exams in two orders.
    static func orderedExams(_ exams: [CourseExam]) -> [CourseExam] {
        exams.sorted { first, second in
            if first.subject != second.subject { return first.subject < second.subject }
            // Same subject twice is impossible through the wizard (it de-duplicates on the way in)
            // but NOT impossible in the model — `CourseExam` has no id and de-duplicates nothing,
            // so a hand-written or imported plan could hold two. Falling back to the date keeps the
            // order total for that case instead of leaving two records free to swap places; when
            // both fields are equal the two records ARE equal, so any order yields the same array.
            return first.date < second.date
        }
    }

    /// Every session scheduled on `date` — ALL of them, not the three the dots can show.
    ///
    /// D2 is explicit that the day screen lists everything, so the cap lives in the cell (which is
    /// a summary) and never here (which is the answer).
    static func sessions(
        on date: Date,
        in sessions: [StudySession],
        calendar: Calendar
    ) -> [StudySession] {
        let resolved = StudyPlanCalendar.normalized(calendar)
        let target = StudyPlanCalendar.day(of: date, in: resolved)
        return orderedSessions(
            sessions.filter { StudyPlanCalendar.day(of: $0.scheduledAt, in: resolved) == target }
        )
    }

    /// Every exam falling on `date` — all of them, for the same reason as `sessions(on:)`.
    static func exams(
        on date: Date,
        in exams: [CourseExam],
        calendar: Calendar
    ) -> [CourseExam] {
        let resolved = StudyPlanCalendar.normalized(calendar)
        let target = StudyPlanCalendar.day(of: date, in: resolved)
        return orderedExams(
            exams.filter { StudyPlanCalendar.day(of: $0.date, in: resolved) == target }
        )
    }

    /// The whole month, as cells.
    ///
    /// WHY THE ROW COUNT IS DERIVED AND NOT FIXED
    /// ------------------------------------------
    /// A month occupies 4, 5 or 6 week rows depending on the weekday its first day falls on:
    /// February 2027 starts on a Monday and needs **four** (28 cells, no leading day at all);
    /// October 2026 starts on a Thursday and needs **five** (3 leading + 31 = 34 → 35);
    /// August 2026 starts on a Saturday and needs **six** (5 leading + 31 = 36 → 42).
    /// A hard-coded 5×7 grid would silently lose 31 August in the third case and pad the first,
    /// so the count is computed and rounded up to whole weeks.
    ///
    /// WHY THE CURSOR WALKS ONE DAY AT A TIME
    /// -------------------------------------
    /// `date(byAdding: .day, value: 1, …)` is the CALENDAR's answer to "the next day", so a 23- or
    /// 25-hour DST day advances by one day and not by 86 400 seconds. Adding `index × 86_400` to
    /// the first cell — the obvious loop — drifts by an hour across a DST boundary and, in the
    /// worst case, repeats or skips a date; that is the bug E10 asks to avoid.
    ///
    /// - Parameters:
    ///   - month: any instant inside the month to display; only its year and month are used.
    ///   - sessions: the plan's sessions. Every one of them, not only the visible week.
    ///   - exams: the plan's exam dates (`StudyPlan.input.examDates`).
    ///   - selected: the cell the student has picked, if any.
    ///   - today: the instant the app considers "now" — injected, never read from the clock here.
    ///   - calendar: any calendar; `StudyPlanCalendar.normalized` turns it into the Gregorian,
    ///     Monday-first one E10 requires while keeping the caller's zone and locale. Passing
    ///     `StudyPlanCalendar.make(timeZone:)` simply skips that step.
    /// - Returns: the complete month, or `nil` when the calendar cannot express it — see the
    ///   invariant at the end of this function. Never a partial grid.
    static func grid(
        containing month: Date,
        sessions: [StudySession] = [],
        exams: [CourseExam] = [],
        selected: Date? = nil,
        today: Date,
        calendar: Calendar
    ) -> StudyPlanMonthGrid? {
        // The contract, enforced once rather than trusted: a caller may hand in any calendar, and
        // E10 still holds afterwards. See `StudyPlanCalendar.normalized`.
        let resolved = StudyPlanCalendar.normalized(calendar)

        let monthStart = StudyPlanCalendar.monthStart(containing: month, in: resolved)

        // A month is 28–31 days, and anything else means the calendar could not answer. `daysInMonth`
        // returns `nil` for that case (correction, 1 Dec 2026) instead of 0, so the failure is named
        // here — before any arithmetic can turn a missing month into a plausible-looking stub.
        guard let daysInMonth = StudyPlanCalendar.daysInMonth(startingAt: monthStart, in: resolved),
              (28...31).contains(daysInMonth) else { return nil }

        // How many days of the PREVIOUS month fill the first row. Measured against the resolved
        // calendar's own `firstWeekday` rather than against a literal 2, so the expression stays
        // correct if the pin ever moves — `normalized` has already fixed it to Monday, and nothing
        // below needs to know which weekday that is.
        let weekday = resolved.component(.weekday, from: monthStart)
        let leading = (weekday - resolved.firstWeekday + 7) % 7

        // Round up to whole weeks: 28 → 4 rows, 34 → 35 (5 rows), 36 → 42 (6 rows).
        let cellCount = ((leading + daysInMonth + 6) / 7) * 7

        guard var cursor = resolved.date(byAdding: .day, value: -leading, to: monthStart) else {
            return nil
        }

        // Grouped once, then looked up per cell — not filtered per cell, which would be
        // O(cells × sessions) on a plan that can hold a week of sessions several times over.
        let sessionsByDay = Dictionary(grouping: orderedSessions(sessions)) {
            StudyPlanCalendar.day(of: $0.scheduledAt, in: resolved)
        }
        let examsByDay = Dictionary(grouping: exams) {
            StudyPlanCalendar.day(of: $0.date, in: resolved)
        }

        let todayStart = StudyPlanCalendar.day(of: today, in: resolved)
        let selectedStart = selected.map { StudyPlanCalendar.day(of: $0, in: resolved) }

        var cells: [StudyPlanMonthCell] = []
        cells.reserveCapacity(cellCount)

        for index in 0..<cellCount {
            if index > 0 {
                guard let next = resolved.date(byAdding: .day, value: 1, to: cursor) else {
                    return nil
                }
                cursor = next
            }
            let date = StudyPlanCalendar.day(of: cursor, in: resolved)
            let daySessions = sessionsByDay[date] ?? []

            cells.append(
                StudyPlanMonthCell(
                    date: date,
                    // Inside the month's own span, not merely "after the leading count": the first
                    // day of the month is `leading`, and the last is `leading + daysInMonth - 1`.
                    isInMonth: index >= leading && index < leading + daysInMonth,
                    isToday: date == todayStart,
                    isSelected: selectedStart == date,
                    sessionCount: daySessions.count,
                    examCount: examsByDay[date]?.count ?? 0,
                    subjectIDs: daySessions.map(\.subject)
                )
            )
        }

        // THE INVARIANT, ENFORCED RATHER THAN HOPED FOR (correction, 1 Dec 2026).
        //
        // A month grid is 28, 35 or 42 cells in whole weeks — four, five or six rows. The old code
        // returned whatever the loop had produced, so a calendar that refused to advance handed the
        // caller a truncated month that still looked like a grid. Two checks, because they fail
        // differently: `cells.count == cellCount` says the loop ran to completion, and
        // `[28, 35, 42]` says the result is a shape a month can actually have.
        //
        // `nil` is a CALCULATION FAILURE, not an empty calendar. A month with no sessions and no
        // exams still returns its full 28/35/42 cells, and every one of them classifies as
        // `.neither` (`planWithNoSessions` pins that). Callers must tell the two apart: an empty
        // grid is a month, `nil` is no month at all.
        guard cells.count == cellCount, [28, 35, 42].contains(cells.count) else { return nil }

        return StudyPlanMonthGrid(monthStart: monthStart, cells: cells)
    }
}
