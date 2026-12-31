//
//  StudyPlanMonthScreenProjection.swift
//  StudyForge
//
//  G07 - the Phase A grid turned into the cells and the state the screen draws (Phase C).
//
//  SPLIT FROM StudyPlanMonthScreen.swift ON PURPOSE (2 Dec 2026): the values live there, the text
//  lives in StudyPlanMonthScreenFormatting.swift, and the DERIVATION lives here. Nothing here reads
//  a clock: today arrives inside the grid Phase B already built, which is what keeps the projection
//  reproducible in a test.
//

import Foundation

extension StudyPlanMonthScreenBuilder {
    // MARK: Projection

    /// One cell, from Phase A's cell plus that day's sessions.
    static func cellView(
        for cell: StudyPlanMonthCell,
        sessionsOnDay: [StudySession],
        calendar: Calendar,
        emptyDayText: String,
        examMarkerText: String
    ) -> StudyPlanMonthCellView {
        StudyPlanMonthCellView(
            date: cell.date,
            dayNumber: dayNumber(for: cell.date, calendar: calendar),
            isInMonth: cell.isInMonth,
            isToday: cell.isToday,
            isSelected: cell.isSelected,
            // Capped in Phase A; sliced here as well so the view cannot draw a fourth dot by
            // accident from a cell built by hand.
            dotSubjectIDs: Array(cell.subjectIDs.prefix(StudyPlanMonthCell.visibleDotLimit)),
            overflowCount: cell.overflowCount,
            hasExam: cell.hasExam,
            accessibilityLabel: accessibilityLabel(for: cell.date, calendar: calendar),
            accessibilityValue: accessibilityValue(
                sessionTimes: sessionsOnDay.map(\.scheduledAt),
                hasExam: cell.hasExam,
                emptyDayText: emptyDayText,
                examMarkerText: examMarkerText,
                calendar: calendar
            )
        )
    }

    /// The whole screen, from the grid Phase B already built.
    ///
    /// `grid` is passed in rather than rebuilt: Phase B's review (R1) records that a view must read
    /// `monthGrid` **once** and treat `isDisplayedMonthDrawable` as the rare boolean path. This
    /// function therefore never asks the view model anything and never builds a second grid.
    static func screen(
        grid: StudyPlanMonthGrid,
        sessions: [StudySession],
        exams: [CourseExam],
        calendar: Calendar,
        emptyDayText: String,
        examMarkerText: String
    ) -> StudyPlanMonthScreen {
        let resolved = StudyPlanCalendar.normalized(calendar)

        // Grouped once, then looked up per cell — the same reason Phase A groups once: filtering
        // per cell would be O(cells × sessions) and a month has 42 cells.
        let sessionsByDay = Dictionary(grouping: sessions) {
            StudyPlanCalendar.day(of: $0.scheduledAt, in: resolved)
        }

        let rows = grid.rows.map { week in
            week.map { cell in
                cellView(
                    for: cell,
                    sessionsOnDay: sessionsByDay[cell.date] ?? [],
                    calendar: resolved,
                    emptyDayText: emptyDayText,
                    examMarkerText: examMarkerText
                )
            }
        }

        return StudyPlanMonthScreen(
            title: title(for: grid.monthStart, calendar: resolved),
            weekdaySymbols: weekdaySymbols(calendar: resolved),
            rows: rows,
            hasNoContent: sessions.isEmpty && exams.isEmpty
        )
    }

    /// Which state the screen is in — the one place the five states are decided.
    ///
    /// Precedence mirrors the week view's existing `Group` (loading → error → plan → empty) so the
    /// two tabs cannot disagree about what the student is told when a read fails.
    static func availability(
        isLoading: Bool,
        hasError: Bool,
        hasPlan: Bool,
        grid: StudyPlanMonthGrid?
    ) -> StudyPlanMonthAvailability {
        if isLoading { return .loading }
        if hasError { return .failed }
        guard hasPlan else { return .empty }
        // A plan WITHOUT a drawable month is `.unavailable`, never `.empty`: the plan exists.
        return grid == nil ? .unavailable : .ready
    }
}
