//
//  StudyPlanMonthScreen.swift
//  StudyForge
//
//  G07 — the month screen as VALUES, not as a view. Phase C of F06-N5.
//
//  WHY A SCREEN MODEL AND NOT MORE VIEW CODE
//  ----------------------------------------
//  Everything this screen shows is either arithmetic (Phase A) or text derived from a formatter.
//  Neither can be asserted inside a SwiftUI body on this project: the author builds on Windows and
//  the simulator belongs to the CI runner, so a fact that exists only inside `body` is a fact nobody
//  can prove. Phase B made the same call for the grid (`StudyPlanMonthGrid.swift` header); this file
//  extends it one layer up — the view draws these values and decides nothing.
//
//  WHAT THIS FILE DELIBERATELY DOES NOT DO
//  ---------------------------------------
//  - **No new localisation keys.** Every string is either a formatter's output or an existing `L10n`
//    key passed in by the caller. `L10n.swift` and the `.stringsdict` are outside M3's lane on this
//    base, so inventing copy would be an out-of-lane change; the ideal copy ("N sessions") is
//    recorded as deferred in the handover instead.
//  - **No navigation state.** Approved decision C2: the view navigates from the tap. This file has
//    no "open" flag and no pending intent — it produces data.
//  - **No colour.** A cell names its `dotSubjectIDs`; the view maps them with
//    `ColorTokens.Subject.color(for:)`, so the design system keeps one source for colour.
//
//  DESIGN PROVENANCE, STATED ONCE
//  -----------------------------
//  `DARK-65d-StudyPlan_Calendar_Month_Tasbeeh_202305409` (`841:2`) draws the title `841:10`
//  ("October 2026"), the week-toggle pill `841:11`/`841:12`, the Mon–Sun strip `841:13`–`841:19` and
//  the day cells `841:24`… . It draws **no dots and no exam marker**: those are specified by
//  `docs/03` G07 ("session-density dots, deadline markers, tap day → day detail") and are therefore
//  implemented from the specification, in tokens, and recorded as a design gap rather than presented
//  as a Figma-faithful drawing.
//

import Foundation

/// Which of the screen's five states applies — Phase B's B3 plus the three the week view already
/// has (loading, error, no plan), so the screen never guesses from a `nil` grid.
enum StudyPlanMonthAvailability: Equatable, Sendable {

    /// A plan read is in flight.
    case loading

    /// The read failed; the existing `SFErrorBanner` and its retry are the correct surface.
    case failed

    /// No plan exists yet. G07's empty state is the wizard call-to-action, exactly as G06's is.
    case empty

    /// A plan exists and the calendar refused the month (Phase A returns `nil` rather than a short
    /// grid). Distinct from `.empty`: telling a student with a plan that they have none is a lie.
    case unavailable

    /// Draw the grid.
    case ready
}

/// One rendered day cell.
///
/// Equatable so a test compares whole cells — the same reason `StudyPlanMonthCell` is built that way.
struct StudyPlanMonthCellView: Identifiable, Equatable, Sendable {

    /// The day, at the start of that day in the screen's calendar.
    let date: Date

    /// The numeral to draw, already formatted in the calendar's locale (`1` … `31`, native digits in
    /// Arabic). Formatting lives here rather than in the view so no hand-written numeral — and
    /// therefore no non-localised one — is possible.
    let dayNumber: String

    /// Whether the day belongs to the displayed month (leading/trailing days are drawn muted).
    let isInMonth: Bool

    let isToday: Bool
    let isSelected: Bool

    /// The subjects whose dots are drawn — at most `StudyPlanMonthCell.visibleDotLimit` entries, in
    /// Phase A's deterministic order. Empty for a day with no sessions.
    let dotSubjectIDs: [String]

    /// Sessions the dots cannot show, for the `+N` badge; `0` when nothing is hidden.
    let overflowCount: Int

    /// Whether the exam marker is drawn.
    let hasExam: Bool

    /// What VoiceOver reads first: the full date, formatted.
    let accessibilityLabel: String

    /// What VoiceOver reads second: the day's contents.
    ///
    /// IT IS NOT THE DOT COUNT. Dots and colour carry nothing for a screen reader, so the value is
    /// the day's session start **times** (locale-formatted, joined with `ListFormatter`) plus the
    /// exam marker word when the day carries an exam — the same information, delivered as text. An
    /// empty day reads the existing "No sessions scheduled" copy rather than silence, because
    /// silence is indistinguishable from "this cell is not a control".
    let accessibilityValue: String

    var id: Date { date }

    /// Days outside the displayed month are drawn muted — `StudyPlanMonthCell.isInMonth`'s only
    /// visual consequence, named once so the view does not re-derive it.
    var isDimmed: Bool { !isInMonth }
}

/// The whole month screen as one value.
struct StudyPlanMonthScreen: Equatable, Sendable {

    /// "October 2026", in the calendar's locale — `841:10`. Deliberately a formatter's output and
    /// not twelve `L10n` keys (Phase B, R3).
    let title: String

    /// Seven weekday headings, Monday first — `841:13`–`841:19` (E7).
    let weekdaySymbols: [String]

    /// The cells in weeks of seven, ready for a `LazyVGrid` with seven columns (B2).
    let rows: [[StudyPlanMonthCellView]]

    /// Whether the displayed month holds no session and no exam at all.
    ///
    /// A month of empty days is a legitimate state (E9), not an error — but it is worth saying once
    /// at the top of the screen instead of leaving the student to infer it from 31 identical cells.
    /// The view decides how to say it; this is the fact.
    let hasNoContent: Bool

    /// Every cell in drawing order, for tests and for any consumer that does not need the weeks.
    var cells: [StudyPlanMonthCellView] { rows.flatMap { $0 } }
}

/// Builds the month screen's values from Phase A's grid and the plan.
///
/// Every function is `static` and free of state: the screen is a pure function of
/// `(grid, sessions, exams, calendar, copy)`, which is what makes it assertable on Windows.
enum StudyPlanMonthScreenBuilder {

    /// The strip is seven days wide, always (E7).
    static let weekdayCount = 7

    // The behaviour lives in two extensions, split so each can be reviewed — and committed — on its
    // own (2 Dec 2026):
    //   · `StudyPlanMonthScreenFormatting.swift` — every string this screen shows.
    //   · `StudyPlanMonthScreenProjection.swift` — Phase A's grid turned into cells and states.
}


