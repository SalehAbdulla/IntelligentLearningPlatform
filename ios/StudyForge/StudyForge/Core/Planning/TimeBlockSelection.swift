//
//  TimeBlockSelection.swift
//  StudyForge
//
//  F06 Task 03 part two (F06-A) — what the student has tapped on the availability grid.
//
//  WHAT THIS IS, AND WHAT IT DELIBERATELY IS NOT
//  --------------------------------------------
//  It is SELECTION STATE: a set of grid cells with toggle semantics, the canonical order the model
//  already promises, and the six visual bands the design draws. It is NOT a validator and NOT a
//  scheduler: it does not decide whether a student may continue (that is **J-1**, unconfirmed, so it is
//  not encoded here) and it never computes capacity (that is **J-2/J-12**, also unconfirmed).
//
//  WHY BANDS ARE PRESENTATION AND HOURLY SLOTS ARE THE MODEL
//  -------------------------------------------------------
//  Frame `85:2015` draws six named bands (`Morning … Late`), but the merged model — and F06-A's
//  approved text — stores **7 × 18 hourly slots** (06:00–24:00). Both are true at once: a band is a
//  label over three consecutive hours, so a tapped band cell is three `TimeSlot`s. The band boundaries
//  are therefore INJECTED (`Band`), defaulting to the proposed 06–09 … 21–24 mapping (decision
//  **D-A1**, unconfirmed). If the owner moves a boundary, no stored data and no arithmetic changes —
//  only the labels move. The six band WORDS are deferred copy (they need `L10n` keys).
//

import Foundation

/// The grid's selection: a set of one-hour cells, with the design's band grouping on top.
struct TimeBlockSelection: Equatable, Sendable {

    /// A visual band: consecutive hours drawn as one labelled row of seven cells.
    ///
    /// `id` is the band's index in the list it belongs to, so two bands can never collide in a
    /// `ForEach`. The hours are stored as hours rather than minutes because that is how the design and
    /// the proposed boundaries state them.
    struct Band: Identifiable, Equatable, Hashable, Sendable {

        let id: Int
        let startHour: Int
        let endHour: Int

        /// Fails rather than describing a band the grid cannot draw: the hours must lie inside 0...24,
        /// must ascend, and must land on boundaries the 60-minute grid offers.
        init?(id: Int, startHour: Int, endHour: Int) {
            guard (0...24).contains(startHour),
                  (0...24).contains(endHour),
                  startHour < endHour,
                  (endHour - startHour) * 60 % WeeklyAvailabilityGrid.slotMinutes == 0
            else { return nil }
            self.id = id
            self.startHour = startHour
            self.endHour = endHour
        }

        var startMinute: Int { startHour * 60 }
        var endMinute: Int { endHour * 60 }

        /// How many hourly cells this band holds on each day — three for every proposed band.
        var slotsPerDay: Int { (endMinute - startMinute) / WeeklyAvailabilityGrid.slotMinutes }

        /// The cells this band draws on `weekday`, ascending.
        ///
        /// Built from the grid's own configuration, so a band can never offer a cell the grid does not
        /// have; a band outside the 06:00–24:00 window simply yields none.
        func slots(on weekday: Int) -> [TimeSlot] {
            guard (1...7).contains(weekday) else { return [] }
            var slots: [TimeSlot] = []
            var minute = startMinute
            while minute + WeeklyAvailabilityGrid.slotMinutes <= endMinute {
                let slot = TimeSlot(weekday: weekday, startMinute: minute)
                if WeeklyAvailabilityGrid.isSelectable(slot) { slots.append(slot) }
                minute += WeeklyAvailabilityGrid.slotMinutes
            }
            return slots
        }
    }

    /// The six bands the design draws, with the hours decision **D-A1** proposes.
    ///
    /// PROPOSED, NOT APPROVED. 06–09, 09–12, 12–15, 15–18, 18–21, 21–24 covers the grid's whole window
    /// in equal thirds, which is what makes one band equal to three selectable cells. If the owner
    /// answers D-A1 differently, only this array changes.
    static let proposedBands: [Band] = [
        Band(id: 0, startHour: 6, endHour: 9),
        Band(id: 1, startHour: 9, endHour: 12),
        Band(id: 2, startHour: 12, endHour: 15),
        Band(id: 3, startHour: 15, endHour: 18),
        Band(id: 4, startHour: 18, endHour: 21),
        Band(id: 5, startHour: 21, endHour: 24),
    ].compactMap { $0 }

    /// The tapped cells. A `Set` is what membership wants; every read goes through `canonicalSlots`,
    /// so iteration order never leaks into stored data or a test expectation.
    private var selected: Set<TimeSlot>

    init(slots: [TimeSlot] = []) {
        self.selected = Set(slots.filter { WeeklyAvailabilityGrid.isSelectable($0) })
    }

    /// The selection in the model's own order — weekday first, then start minute.
    ///
    /// The same order `StudyPlanInput.canonicalTimeBlocks` produces, so what a test asserts, what the
    /// view draws and what is persisted are one sequence rather than three that happen to agree.
    var canonicalSlots: [TimeSlot] {
        selected.sorted {
            $0.weekday != $1.weekday ? $0.weekday < $1.weekday : $0.startMinute < $1.startMinute
        }
    }

    var count: Int { selected.count }
    var isEmpty: Bool { selected.isEmpty }

    func contains(_ slot: TimeSlot) -> Bool { selected.contains(slot) }

    /// Adds the cell. Idempotent: tapping twice is not two hours.
    mutating func select(_ slot: TimeSlot) {
        guard WeeklyAvailabilityGrid.isSelectable(slot) else { return }
        selected.insert(slot)
    }

    mutating func deselect(_ slot: TimeSlot) { selected.remove(slot) }

    /// The grid's only gesture. One function rather than three call sites, so "what a tap does" has a
    /// single answer.
    mutating func toggle(_ slot: TimeSlot) {
        if selected.contains(slot) { selected.remove(slot) } else { select(slot) }
    }

    mutating func removeAll() { selected.removeAll() }

    /// The selected cells on weekdays the student has **not** blocked, in canonical order.
    ///
    /// WHY THIS EXISTS AS ONE FUNCTION
    /// -------------------------------
    /// "Blocked days are excluded exactly once" is a rule, and a rule repeated in the wizard, the
    /// capacity maths and the planner is three rules that will eventually disagree. This is the ONE
    /// place a blocked weekday is removed from the selection, and it removes it by **membership**
    /// (`Set<Int>`), never by subtraction — so a weekday listed twice cannot be excluded twice, and
    /// no arithmetic here can double-count.
    ///
    /// The raw selection is deliberately left untouched: a day is blocked *temporarily*, and the
    /// student's taps must still be there when the block is lifted (P01-B5 — "slots survive the
    /// block and return when it is lifted"). So this returns a **projection**, never a mutation.
    ///
    /// - Parameter blockedWeekdays: `Calendar` weekday numbers (1 = Sunday … 7 = Saturday), the same
    ///   convention as `StudyPlanInput.blockedDays`.
    func slots(excluding blockedWeekdays: Set<Int>) -> [TimeSlot] {
        AvailabilityMinutes.effectiveSlots(canonicalSlots, excluding: blockedWeekdays)
    }

    /// The cells of one band on one day, each with whether it is selected.
    ///
    /// A view asks this instead of intersecting sets itself: the band's cells are the grid's, and the
    /// answer is the selection's.
    func cells(in band: Band, on weekday: Int) -> [(slot: TimeSlot, isSelected: Bool)] {
        band.slots(on: weekday).map { ($0, selected.contains($0)) }
    }

    /// Whether any cell in `band` is selected, on any day — what a "partly chosen" band marker needs.
    func hasSelection(in band: Band) -> Bool {
        (1...7).contains { weekday in
            band.slots(on: weekday).contains { selected.contains($0) }
        }
    }
}

extension WeeklyAvailabilityGrid {

    /// Whether the grid itself offers this cell.
    ///
    /// MIRRORS `StudyPlanInput.canonicalTimeBlocks`, which is `private` and lives in a file this change
    /// does not own. The predicate is four conditions and is asserted directly by the suite, so the two
    /// cannot drift silently: if one changes, the test that pins `TimeBlockSelection(slots:)` dropping
    /// exactly the same cells fails.
    ///
    /// - Returns: `true` for a weekday 1...7, a start inside the 06:00–24:00 window, and a start on an
    ///   hour boundary, with the whole cell inside the window.
    static func isSelectable(_ slot: TimeSlot) -> Bool {
        (1...7).contains(slot.weekday)
            && slot.startMinute >= dayStartMinute
            && slot.startMinute + slotMinutes <= dayEndMinute
            && (slot.startMinute - dayStartMinute) % slotMinutes == 0
    }
}
