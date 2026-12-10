//
//  StudyPlanMonthScreenFormatting.swift
//  StudyForge
//
//  G07 — every STRING the month screen shows, in one place (Phase C).
//
//  SPLIT FROM `StudyPlanMonthScreen.swift` ON PURPOSE (2 Dec 2026). This file owns TEXT; that file
//  owns the values, and `StudyPlanMonthScreenProjection.swift` owns the derivation from Phase A. Each
//  is its own commit, so a reviewer can read "which words appear on screen" without reading the
//  arithmetic that decides the cells — and vice versa.
//
//  It is an `extension` rather than a separate type because there is exactly one builder: splitting
//  the behaviour across types would let two of them disagree about the same screen.
//

import Foundation

extension StudyPlanMonthScreenBuilder {
    // MARK: Formatting

    /// The `Date.FormatStyle` every date on this screen is formatted with.
    ///
    /// Pinned to the screen's **own** calendar (Gregorian, Monday-first, device zone and locale —
    /// Phase A's `StudyPlanCalendar.normalized`) so the month name, the numerals and the day number
    /// always describe the day the grid computed (E10). Reading `.current` here would reintroduce
    /// exactly the drift Phase A removed: in an Arabic region the device calendar can be Islamic, and
    /// "October 2026" would then label a month that is not the one drawn.
    static func style(for calendar: Calendar) -> Date.FormatStyle {
        Date.FormatStyle(
            locale: calendar.locale ?? .current,
            calendar: calendar,
            timeZone: calendar.timeZone
        )
    }

    /// The month heading — `841:10`. `month(.wide).year()` in the locale's own order.
    static func title(for month: Date, calendar: Calendar) -> String {
        month.formatted(style(for: calendar).month(.wide).year())
    }

    /// Seven weekday headings, **Monday first**, in the calendar's locale.
    ///
    /// WHY ROTATION AND NOT SEVEN KEYS: `Calendar.shortWeekdaySymbols` is already localised and
    /// already index-0-is-Sunday, so the only thing missing is E7's Monday start — one rotation.
    /// Seven hand-written names would have to be kept in step with the calendar forever and would
    /// still be wrong for a locale that abbreviates differently.
    ///
    /// WHY THE SYMBOLS COME FROM THE CALENDAR, NOT FROM DATES: building seven dates and formatting
    /// each would make the strip depend on which week the year happens to start in. The array is the
    /// calendar's own answer to "what is a weekday called here".
    static func weekdaySymbols(calendar: Calendar) -> [String] {
        let resolved = StudyPlanCalendar.normalized(calendar)
        let symbols = resolved.shortWeekdaySymbols
        // A calendar that cannot name its weekdays must not silently produce a six-column strip.
        guard symbols.count == weekdayCount else { return [] }
        let firstIndex = (resolved.firstWeekday - 1) % weekdayCount
        return (0..<weekdayCount).map { symbols[(firstIndex + $0) % weekdayCount] }
    }

    /// The day numeral, in the calendar's locale and calendar system.
    static func dayNumber(for date: Date, calendar: Calendar) -> String {
        date.formatted(style(for: calendar).day())
    }

    /// The full date a screen reader should hear for a cell.
    static func accessibilityLabel(for date: Date, calendar: Calendar) -> String {
        date.formatted(style(for: calendar).weekday(.wide).day().month(.wide).year())
    }

    /// A day's contents as text, for VoiceOver.
    ///
    /// - Parameters:
    ///   - sessionTimes: the day's session start instants, already in Phase A's order.
    ///   - hasExam: whether the day carries an exam marker.
    ///   - emptyDayText: the caller's existing "No sessions scheduled" copy (`L10n.planNoSessions`),
    ///     passed in rather than looked up here so this file owns no copy.
    ///   - examMarkerText: the caller's existing exam label (`L10n.planExamDateLabel`).
    static func accessibilityValue(
        sessionTimes: [Date],
        hasExam: Bool,
        emptyDayText: String,
        examMarkerText: String,
        calendar: Calendar
    ) -> String {
        var parts = sessionTimes.map { $0.formatted(style(for: calendar).hour().minute()) }
        if hasExam { parts.append(examMarkerText) }
        guard !parts.isEmpty else { return emptyDayText }
        // SEPARATOR, STATED RATHER THAN HIDDEN. A locale-aware list join (`ListFormatStyle`) is the
        // ideal, and the join rule is itself translated copy — so it belongs with the deferred
        // localisation batch, not with a half-measure here. Until then this uses a literal ", ",
        // which follows the existing house pattern for joining two localised fragments
        // (`StudyPlanView:127` joins duration and time with "·").
        return parts.joined(separator: ", ")
    }

}
