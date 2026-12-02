//
//  StudyPlanMonthRefresh.swift
//  StudyForge
//
//  G07 — when the month screen must re-read its projection. Phase D of F06-N5.
//
//  THE PROBLEM THIS EXISTS FOR (Phase B review B-R02, 1 Dec 2026)
//  --------------------------------------------------------------
//  `StudyPlanViewModel.monthGrid` is a computed property that reads `now()`. That makes it *correct
//  every time it is read*, and it deliberately does **not** make the screen redraw when the date
//  changes: `@Observable` tracks stored properties, and a closure read inside a computed property
//  registers no observation on the passage of time. So two things must be supplied by the view
//  layer, and both are decided here rather than in a `body`:
//
//    1. **midnight** — at 00:00 "today" moves, and a screen left open would still highlight
//       yesterday until something else invalidated it;
//    2. **returning from the background** — the device may have crossed a day boundary, changed time
//       zone, or simply been away long enough that the plan was edited elsewhere.
//
//  WHY A COUNTER AND NOT A BOOLEAN
//  -------------------------------
//  The view must re-read `monthGrid` when, and only when, one of those events happens. A `Bool`
//  would need resetting and would miss two events in a row; a monotonically increasing `generation`
//  is read inside `body`, so any change re-evaluates it, and no reset is possible to forget.
//
//  THIS IS NOT F06-N4. N4 reconciles *reminders* against permission, quiet hours and scene phase, and
//  it is gated on M1's hook points (handover §F06-N4). Nothing here touches the reminder scheduler,
//  asks for permission, or writes: it decides when a read-only projection is re-read.
//
//  DETERMINISM: `now` is injected, exactly as `StudyPlanViewModel` does. A test pins the instant and
//  proves the midnight boundary instead of reading the machine clock (CONTRIBUTING §7).
//

import Foundation
// `@Observable` is the Observation macro. Apple's Foundation re-exports it, which is why the other
// view models here import Foundation alone; naming it explicitly keeps this file honest about what it
// uses and keeps the decision testable with the plain Swift toolchain.
import Observation

/// Something that happened which *may* require the screen to re-read.
enum StudyPlanMonthRefreshTrigger: Equatable, Sendable {

    /// `NSCalendarDayChanged` — the system's own midnight notification.
    case calendarDayChanged

    /// The scene became active again (`scenePhase` → `.active`).
    case sceneActivated

    /// The device's time zone changed, which moves every day boundary.
    case timeZoneChanged
}

/// Why a re-read happened, when one is needed. Returned for tests and for the screen's own logging.
enum StudyPlanMonthRefreshReason: Equatable, Sendable {
    case dayChanged
    case sceneActivated
    case timeZoneChanged
}

/// Decides when the month screen re-reads, and provides the counter that makes it redraw.
@MainActor
@Observable
final class StudyPlanMonthRefreshController {

    /// The day the screen last drew, at the start of that day.
    ///
    /// Exposed because it is the fact the decision is made against, and because a test asserts the
    /// screen's "today" marker follows it.
    private(set) var renderedDay: Date

    /// Bumped on every accepted refresh. A view reads this inside `body`, so a bump re-evaluates the
    /// body and therefore re-reads `monthGrid`.
    private(set) var generation: Int = 0

    private let calendar: Calendar
    private let now: () -> Date

    init(
        calendar: Calendar = StudyPlanCalendar.make(),
        now: @escaping () -> Date = { .now }
    ) {
        let resolved = StudyPlanCalendar.normalized(calendar)
        self.calendar = resolved
        self.now = now
        self.renderedDay = StudyPlanCalendar.day(of: now(), in: resolved)
    }

    /// Handles one trigger and reports whether a re-read is needed.
    ///
    /// - Returns: the reason a re-read is required, or `nil` when nothing changed.
    ///
    /// THE RULES, AND WHY EACH IS NOT SIMPLY "ALWAYS":
    /// - **Day changed** → refresh, and report `.dayChanged` **even when it arrives together with a
    ///   scene activation**, because the moved "today" marker is the more important fact.
    /// - **Scene activated, same day** → still refresh (`.sceneActivated`). The student may have been
    ///   away for a while and the plan may have been edited on another screen; a re-read is cheap and
    ///   a stale screen is not.
    /// - **Time zone changed** → refresh and re-base `renderedDay`, because the same instant may now
    ///   fall on a different calendar day.
    @discardableResult
    func handle(_ trigger: StudyPlanMonthRefreshTrigger) -> StudyPlanMonthRefreshReason? {
        let today = StudyPlanCalendar.day(of: now(), in: calendar)
        let dayMoved = today != renderedDay

        let reason: StudyPlanMonthRefreshReason?
        switch trigger {
        case .calendarDayChanged:
            reason = dayMoved ? .dayChanged : nil
        case .sceneActivated:
            // A day change that happens while the app is backgrounded is delivered by this trigger
            // on most devices, not by `NSCalendarDayChanged` — so it is checked here too.
            reason = dayMoved ? .dayChanged : .sceneActivated
        case .timeZoneChanged:
            reason = .timeZoneChanged
        }

        guard let reason else { return nil }
        renderedDay = today
        generation &+= 1
        return reason
    }
}
