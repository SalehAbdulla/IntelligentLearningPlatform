//
//  AvailabilityParts.swift
//  StudyForge
//
//  F06 step 2 — "When can you study?": the four parts of a study day, and the custom window a
//  student can set instead, expressed on the SAME 60-minute grid the weekly availability grid
//  already uses (`WeeklyAvailabilityGrid`: one-hour slots, 06:00–24:00).
//
//  WHY PARTS AND NOT FREE-FORM CELLS
//  --------------------------------
//  A student can answer "evenings" on the first question about their week; tapping eighteen
//  individual cells cannot. The part is therefore ONE choice that applies to every selected day,
//  and the custom window is the escape hatch for a week that does not line up with the four.
//
//  WHY MINUTES, AND NOT A `Date`
//  ----------------------------
//  A window is recurring weekly geometry, not an instant — the same reasoning `TimeSlot` records.
//  Minutes agree with the grid's own units, convert to a `TimeSlot` without a calendar, and let
//  `StudyPlanInput.partStartHour` be derived rather than stored twice.
//
//  NOTHING IS SILENTLY DROPPED
//  ---------------------------
//  `isValid` is the single answer to "does this window fit the grid?". A window that does not fit
//  yields no slots and is reported as invalid by the wizard, which disables Continue — it is never
//  trimmed into a window the student did not choose.
//

import Foundation

/// The four parts of a study day, in the order the wizard offers them.
///
/// The boundaries are the design's own: morning 06:00–12:00, afternoon 12:00–17:00, evening
/// 17:00–21:00, late 21:00–24:00. Evening deliberately begins at 17:00, the hour the planner has
/// always placed a day's first session at, so choosing it reproduces the schedule students saw
/// before this step asked anything.
enum AvailabilityPart: String, CaseIterable, Hashable, Sendable, Codable {
    case morning
    case afternoon
    case evening
    case late

    /// First hour, inclusive, on the 24-hour clock.
    var startHour: Int {
        switch self {
        case .morning: 6
        case .afternoon: 12
        case .evening: 17
        case .late: 21
        }
    }

    /// End hour, exclusive: `late` ends at 24:00 and never runs past it.
    var endHour: Int {
        switch self {
        case .morning: 12
        case .afternoon: 17
        case .evening: 21
        case .late: 24
        }
    }

    /// How many hours the part offers — 6, 5, 4 and 3.
    var hours: Int { endHour - startHour }

    /// The part as a window, so both kinds of choice share one validity rule and one `slots(on:)`.
    var window: AvailabilityWindow { AvailabilityWindow(startHour: startHour, hours: hours) }

    /// The grid cells this part covers on `weekday` (`Calendar` numbering, 1 = Sunday).
    func slots(on weekday: Int) -> [TimeSlot] { window.slots(on: weekday) }
}

/// A start hour and a length, both whole hours.
///
/// `AvailabilityWindow(startHour: 17, hours: 4)` IS the evening part; the custom choice is any
/// other pair the grid allows. One type for both keeps a single validity rule, a single
/// `slots(on:)` and a single range string — there is no second arithmetic to drift.
struct AvailabilityWindow: Hashable, Sendable {

    /// First hour, inclusive, on the 24-hour clock.
    var startHour: Int

    /// Length in hours — at least one, or there is no window at all.
    var hours: Int

    /// End hour, exclusive.
    var endHour: Int { startHour + hours }

    /// Minutes from midnight the window starts at — the unit `TimeSlot` stores.
    var startMinute: Int { startHour * 60 }

    /// Minutes from midnight the window ends at, exclusive.
    var endMinute: Int { endHour * 60 }

    /// Whether the window fits the grid: it starts inside 06:00–24:00, is at least one hour long,
    /// ends no later than 24:00, and sits on whole hours so every hour of it is a legal slot.
    ///
    /// ONE rule, read by the wizard (`canContinue`), by `slots(on:)` below and by the `%d h`
    /// figure on the summary line — so a window can never be valid in one place and trimmed in
    /// another.
    var isValid: Bool {
        let gridStartHour = WeeklyAvailabilityGrid.dayStartMinute / 60
        let gridEndHour = WeeklyAvailabilityGrid.dayEndMinute / 60

        return startHour >= gridStartHour
            && startHour < gridEndHour
            && hours >= 1
            && endHour <= gridEndHour
            && startMinute % WeeklyAvailabilityGrid.slotMinutes == 0
            && (hours * 60) % WeeklyAvailabilityGrid.slotMinutes == 0
    }

    /// The grid cells this window covers on `weekday` (`Calendar` numbering, 1 = Sunday),
    /// ascending.
    ///
    /// An invalid window yields nothing — see the note at the top of the file: the wizard reports
    /// such a window as invalid and refuses to continue, so a choice is never dropped without
    /// being said out loud.
    func slots(on weekday: Int) -> [TimeSlot] {
        guard isValid, (1...7).contains(weekday) else { return [] }
        return (0..<hours).map { offset in
            TimeSlot(
                weekday: weekday,
                startMinute: startMinute + offset * WeeklyAvailabilityGrid.slotMinutes
            )
        }
    }

    // MARK: Picker ranges and display

    /// Every whole hour a window may start at — 06 through 23.
    static var startHours: [Int] {
        let first = WeeklyAvailabilityGrid.dayStartMinute / 60
        let last = WeeklyAvailabilityGrid.dayEndMinute / 60 - 1
        return Array(first...last)
    }

    /// Every whole length a window may have — one hour up to the grid's whole span.
    ///
    /// The list deliberately runs to the grid's maximum rather than stopping at the longest length
    /// that happens to fit from the chosen start: a student who picks 22:00 and 6 hours must SEE
    /// that the two do not fit, not be silently limited to two hours.
    static var durationOptions: [Int] { Array(1...maxHours) }

    /// The grid's span in whole hours — 18 (06:00 to 24:00).
    static var maxHours: Int {
        (WeeklyAvailabilityGrid.dayEndMinute - WeeklyAvailabilityGrid.dayStartMinute)
            / WeeklyAvailabilityGrid.slotMinutes
    }

    /// The most a calendar week can hold (7 × 24).
    ///
    /// The planner accepts any positive `weeklyHours`; this is the ceiling its own week implies,
    /// and the clamp the wizard's derived `weeklyHours` uses. No part or custom window can reach
    /// it (the largest possible is 7 × 6 = 42), so it is a guard rail rather than a rule a student
    /// can ever hit.
    static let maxWeeklyHours = 7 * 24

    /// "17:00" — the 24-hour form the design shows.
    ///
    /// Deliberately not `.shortened`, which renders "5:00 PM" in English and would contradict the
    /// 06:00–24:00 grid printed beside it.
    static func clockText(hour: Int) -> String { String(format: "%02d:00", hour) }

    /// "17:00" for this window's first hour.
    var startText: String { Self.clockText(hour: startHour) }

    /// "21:00" for this window's exclusive end.
    var endText: String { Self.clockText(hour: endHour) }

    /// "17:00 - 21:00" — the window as the wizard prints it, in the design's own separator.
    var rangeText: String { "\(startText) - \(endText)" }
}

/// Weekday order and names for the wizard's day chips.
///
/// DISPLAY ORDER, NOT A SECOND NUMBERING: every value here is a `Calendar` weekday (1 = Sunday …
/// 7 = Saturday), the same numbering `StudyPlanInput.blockedDays` and `TimeSlot.weekday` use. The
/// week merely STARTS on Saturday, as the calendar reads in this region — nothing is renumbered,
/// so there is no conversion table to get wrong.
enum AvailabilityWeek {

    /// Sat, Sun, Mon, Tue, Wed, Thu, Fri — the order the chips are drawn in.
    static let displayOrder = [7, 1, 2, 3, 4, 5, 6]

    /// A date inside the current week carrying `weekday`, so the OS can name it.
    ///
    /// The system's own localisation is used rather than a table of English day names: day names
    /// are exactly the copy a `.strings` file cannot get right for free, and `Date.FormatStyle`
    /// already has them in every language the app ships.
    private static func date(for weekday: Int, calendar: Calendar = .current) -> Date {
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        components.weekday = weekday
        return calendar.date(from: components) ?? Date()
    }

    /// "Sat" — what the chip and the summary show.
    static func abbreviatedName(for weekday: Int) -> String {
        date(for: weekday).formatted(.dateTime.weekday(.abbreviated))
    }

    /// "Saturday" — what VoiceOver says.
    static func wideName(for weekday: Int) -> String {
        date(for: weekday).formatted(.dateTime.weekday(.wide))
    }
}
