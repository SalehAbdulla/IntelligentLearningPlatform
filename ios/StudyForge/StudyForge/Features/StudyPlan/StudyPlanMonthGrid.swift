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
}
