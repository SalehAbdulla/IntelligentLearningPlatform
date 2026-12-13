//
//  StudyPlanTimeBlockTests.swift
//  StudyForgeTests
//
//  F06 Task 03 (G02, part two) — the weekly availability time-block DATA MODEL: one-hour
//  slots on a 06:00–24:00 grid, canonicalised on the way into `StudyPlanInput` exactly the
//  way `blockedDays` is. No capacity maths, no warnings and no UI live here — later steps.
//
//  House rules (CONTRIBUTING): deterministic inputs only, no clock reads (the model is plain
//  integer calendar arithmetic), stable expectations, every assertion explainable aloud.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Weekly time blocks (F06 Task 03, part two)")
struct StudyPlanTimeBlockTests {

    /// Only the planner-equality test needs a clock; it is pinned, never `Date.now`.
    private let pinnedNow = Date(timeIntervalSince1970: 1_773_000_000)

    private func input(
        timeBlocks: [TimeSlot] = [],
        blockedDays: [Int] = [],
        weeklyHours: Int = 12
    ) -> StudyPlanInput {
        StudyPlanInput(
            subjects: ["Maths"],
            weeklyHours: weeklyHours,
            intensity: .balanced,
            blockedDays: blockedDays,
            timeBlocks: timeBlocks
        )
    }

    private func block(_ weekday: Int, _ startMinute: Int) -> TimeSlot {
        TimeSlot(weekday: weekday, startMinute: startMinute)
    }

    /// One session reduced to the fields the scheduler actually decides — everything except
    /// the generated `id`. `StudySession` mints a fresh UUID on every schedule, so two
    /// independently built schedules can never be `==` as whole sessions even when they say
    /// exactly the same thing (the same reason `StudyPlannerTests` compares maps of these
    /// fields rather than whole sessions).
    private struct SessionShape: Equatable {
        let subject: String
        let estimatedMinutes: Int
        let scheduledAt: Date
        let status: StudySessionStatus
        let startedAt: Date?
    }

    /// The ordered sequence of `SessionShape`s a schedule makes — its meaning, identity-free.
    private func shape(_ sessions: [StudySession]) -> [SessionShape] {
        sessions.map {
            SessionShape(
                subject: $0.subject,
                estimatedMinutes: $0.estimatedMinutes,
                scheduledAt: $0.scheduledAt,
                status: $0.status,
                startedAt: $0.startedAt
            )
        }
    }

    // MARK: The grid's geometry

    @Test("A valid slot survives canonicalisation unchanged")
    func validSlotIsKept() {
        let kept = input(timeBlocks: [block(3, 6 * 60)]).timeBlocks

        #expect(kept == [block(3, 6 * 60)])
        #expect(kept.first?.durationMinutes == WeeklyAvailabilityGrid.slotMinutes)
    }

    @Test("The first allowed slot starts at 06:00 and a day offers 18 slots")
    func firstAllowedSlotIsSixAm() {
        #expect(WeeklyAvailabilityGrid.dayStartMinute == 6 * 60)
        #expect(WeeklyAvailabilityGrid.slotsPerDay == 18)
        #expect(input(timeBlocks: [block(1, WeeklyAvailabilityGrid.dayStartMinute)]).timeBlocks.count == 1)
    }

    @Test("The last allowed slot starts at 23:00 and ends at 24:00")
    func lastAllowedSlotEndsAtMidnight() {
        let lastStart = WeeklyAvailabilityGrid.dayEndMinute - WeeklyAvailabilityGrid.slotMinutes

        #expect(lastStart == 23 * 60, "the final slot starts at 23:00")
        #expect(lastStart + WeeklyAvailabilityGrid.slotMinutes == WeeklyAvailabilityGrid.dayEndMinute)
        #expect(input(timeBlocks: [block(7, lastStart)]).timeBlocks == [block(7, lastStart)])
    }

    @Test("A weekday outside 1...7 is dropped, never stored")
    func invalidWeekdayIsDropped() {
        let kept = input(timeBlocks: [block(0, 360), block(8, 420), block(-2, 480), block(4, 540)]).timeBlocks

        #expect(kept == [block(4, 540)], "only the in-range weekday survives")
    }

    @Test("Starts outside the 06:00–24:00 window are dropped")
    func timesOutsideWindowAreDropped() {
        // 300 = 05:00 (too early); 1440 = 24:00 (nothing may START at the exclusive end);
        // 1400 would run past 24:00. 360 is the legal control.
        let kept = input(timeBlocks: [block(2, 300), block(2, 1440), block(2, 1400), block(2, 360)]).timeBlocks

        #expect(kept == [block(2, 360)])
    }

    @Test("Start times that are not on a slot boundary are dropped")
    func misalignedStartsAreDropped() {
        let kept = input(timeBlocks: [block(1, 390), block(1, 450), block(1, 420)]).timeBlocks

        #expect(kept == [block(1, 420)], "half-past the grid is not a slot")
    }

    // MARK: Canonical form

    @Test("Duplicate slots collapse to one")
    func duplicatesCollapse() {
        let kept = input(timeBlocks: [block(5, 720), block(5, 720), block(5, 720)]).timeBlocks

        #expect(kept == [block(5, 720)])
    }

    @Test("Ordering is stable: weekday first, then start minute, whatever the input order")
    func orderingIsStable() {
        let shuffled = [block(7, 1380), block(1, 360), block(1, 1380), block(1, 420)]

        #expect(
            input(timeBlocks: shuffled).timeBlocks
                == [block(1, 360), block(1, 420), block(1, 1380), block(7, 1380)]
        )
    }

    @Test("Several non-contiguous slots on one day are all kept")
    func multipleNonContiguousSlotsPerDay() {
        let kept = input(timeBlocks: [block(6, 360), block(6, 600), block(6, 480)]).timeBlocks

        #expect(kept == [block(6, 360), block(6, 480), block(6, 600)], "gaps are legal; order still canonical")
    }

    // MARK: Wire format and the fields that came before

    @Test("timeBlocks survive an encode/decode round trip")
    func codableRoundTrip() throws {
        let original = input(
            timeBlocks: [block(1, 360), block(4, 1380)],
            blockedDays: [3, 6],
            weeklyHours: 12
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyPlanInput.self, from: data)

        #expect(decoded == original, "the grid is exactly what was written")
        #expect(decoded.blockedDays == [3, 6], "the new field does not disturb the old ones")
        #expect(decoded.weeklyHours == 12)
    }

    @Test("A plan written before time blocks existed still decodes")
    func legacyPlanWithoutTimeBlocksStillDecodes() throws {
        // Exactly the shape this app wrote before the grid: no `timeBlocks` key anywhere,
        // but `blockedDays` already present — the two generations must not collide.
        let legacy = """
        {
          "id" : "p2",
          "input" : {
            "subjects" : ["Maths"],
            "weeklyHours" : 12,
            "deadline" : 4000000000,
            "intensity" : "balanced",
            "blockedDays" : [2]
          },
          "sessions" : [],
          "createdAt" : 1000000,
          "updatedAt" : 1000000
        }
        """

        let decoded = try JSONDecoder().decode(StudyPlan.self, from: Data(legacy.utf8))

        #expect(decoded.input.timeBlocks.isEmpty, "a missing key means 'nothing selected'")
        #expect(decoded.input.blockedDays == [2], "existing fields decode exactly as before")
        #expect(decoded.input.weeklyHours == 12)
    }

    @Test("Adding timeBlocks changes neither blockedDays, weeklyHours nor the planner's output")
    func existingBehaviourIsUntouched() {
        let plain = input(blockedDays: [5], weeklyHours: 8)
        let withBlocks = input(
            timeBlocks: [block(1, 360), block(2, 420)],
            blockedDays: [5],
            weeklyHours: 8
        )

        #expect(withBlocks.blockedDays == plain.blockedDays, "blockedDays is not reinterpreted")
        #expect(withBlocks.weeklyHours == plain.weeklyHours, "weeklyHours stays the requested duration")

        // The planner does not read the new field yet, so the schedule it produces is the
        // schedule it produced before this field existed — proven, not assumed. Every
        // scheduler-relevant field is compared in order; only the generated `id` is excluded,
        // because a fresh UUID per session makes whole-session equality impossible by design.
        let scheduled = StudyPlanner.schedule(withBlocks, now: pinnedNow)
        let baseline = StudyPlanner.schedule(plain, now: pinnedNow)

        #expect(scheduled.count == baseline.count, "the same number of sessions")
        #expect(
            shape(scheduled) == shape(baseline),
            "every scheduling field matches; only the generated id is excluded"
        )
    }

    // MARK: - Availability primitives (F06-A / F06-D / F06-E, 2 Dec 2026)
    //
    // These tests cover the PURE primitives added above this suite's original subject: interval
    // arithmetic, selection state, availability totals, placement candidates and collision detection.
    // None of them changes how a plan is generated — the planner is untouched — so every assertion here
    // is about arithmetic a view or a later, decision-approved step will consume.

    private func slot(_ weekday: Int, hour: Int) -> TimeSlot {
        TimeSlot(weekday: weekday, startMinute: hour * 60)
    }

    /// A Gregorian, Monday-first calendar in a fixed zone, so a session lands on a predictable weekday.
    ///
    /// Built here rather than reused from another feature: `StudyPlanCalendar` belongs to the month
    /// view (a different branch), and a test must not depend on code this branch does not have.
    private func fixedCalendar() -> Calendar {
        _ = TimeZone.knownTimeZoneIdentifiers
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        return calendar
    }

    /// A session at `hour:minute` on the Monday of a fixed week.
    private func session(
        id: String,
        subject: String = "Maths",
        weekday: Int,
        hour: Int,
        minute: Int = 0,
        minutes: Int = 45,
        weekOffset: Int = 0,
        in calendar: Calendar
    ) -> StudySession {
        // 2026-10-05 is a Monday; `weekday` is 1 = Sunday … 7 = Saturday, so Monday is +0.
        let monday = calendar.date(from: DateComponents(year: 2026, month: 10, day: 5))!
        let day = calendar.date(byAdding: .day, value: weekday - 2 + 7 * weekOffset, to: monday)!
        let at = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        return StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: at,
            status: .pending
        )
    }

    @Test("A grid cell becomes the interval it occupies")
    func cellBecomesItsInterval() {
        let interval = StudyInterval(slot(3, hour: 18))
        #expect(interval?.weekday == 3)
        #expect(interval?.startMinute == 18 * 60)
        #expect(interval?.endMinute == 19 * 60)
        #expect(interval?.durationMinutes == 60)
    }

    @Test("An interval refuses a weekday outside 1...7")
    func intervalRefusesBadWeekday() {
        #expect(StudyInterval(weekday: 0, startMinute: 360, endMinute: 420) == nil)
        #expect(StudyInterval(weekday: 8, startMinute: 360, endMinute: 420) == nil)
    }

    @Test("An interval refuses an empty or reversed span")
    func intervalRefusesEmptySpan() {
        #expect(StudyInterval(weekday: 2, startMinute: 600, endMinute: 600) == nil)
        #expect(StudyInterval(weekday: 2, startMinute: 660, endMinute: 600) == nil)
        // The window itself ends at 24:00 and cannot be exceeded.
        #expect(StudyInterval(weekday: 2, startMinute: 1380, endMinute: 1500) == nil)
    }

    @Test("Adjacent intervals do not overlap")
    func adjacentIntervalsDoNotOverlap() {
        let first = StudyInterval(weekday: 2, startMinute: 1080, endMinute: 1140)!
        let second = StudyInterval(weekday: 2, startMinute: 1140, endMinute: 1200)!

        #expect(first.overlaps(second) == false)
        #expect(first.isAdjacent(to: second))
    }

    @Test("Overlap is symmetric and only within one day")
    func overlapIsSymmetricAndSameDay() {
        let first = StudyInterval(weekday: 2, startMinute: 1080, endMinute: 1140)!
        let overlapping = StudyInterval(weekday: 2, startMinute: 1110, endMinute: 1170)!
        let otherDay = StudyInterval(weekday: 3, startMinute: 1110, endMinute: 1170)!

        #expect(first.overlaps(overlapping))
        #expect(overlapping.overlaps(first))
        #expect(first.overlaps(otherDay) == false)
    }

    @Test("Adjacent selected hours merge into one run")
    func adjacentHoursMerge() {
        let runs = StudyInterval.mergedRuns([
            StudyInterval(slot(2, hour: 18))!,
            StudyInterval(slot(2, hour: 19))!,
        ])

        #expect(runs.count == 1)
        #expect(runs.first?.startMinute == 18 * 60)
        #expect(runs.first?.endMinute == 20 * 60)
    }

    @Test("An unselected hour between two blocks keeps them apart")
    func gapKeepsTwoRuns() {
        let runs = StudyInterval.mergedRuns([
            StudyInterval(slot(2, hour: 18))!,
            StudyInterval(slot(2, hour: 20))!,
        ])

        #expect(runs.count == 2, "19:00 was not selected, so nothing spans it")
    }

    @Test("Tapping a cell selects it and tapping again clears it")
    func toggleRoundTrip() {
        var selection = TimeBlockSelection()
        let cell = slot(2, hour: 18)

        selection.toggle(cell)
        #expect(selection.contains(cell))
        #expect(selection.count == 1)

        selection.toggle(cell)
        #expect(selection.contains(cell) == false)
        #expect(selection.isEmpty)
    }

    @Test("Selecting the same cell twice is still one hour")
    func selectionIsIdempotent() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))
        selection.select(slot(2, hour: 18))

        #expect(selection.count == 1)
        #expect(AvailabilityMinutes.rawMinutes(selection.canonicalSlots) == 60)
    }

    @Test("A cell the grid does not offer is never selected")
    func unselectableCellsAreDropped() {
        var selection = TimeBlockSelection()
        selection.select(TimeSlot(weekday: 0, startMinute: 18 * 60))       // no such weekday
        selection.select(TimeSlot(weekday: 2, startMinute: 5 * 60))        // before 06:00
        selection.select(TimeSlot(weekday: 2, startMinute: 18 * 60 + 30))  // not on an hour
        selection.select(TimeSlot(weekday: 2, startMinute: 24 * 60))       // ends past 24:00

        #expect(selection.isEmpty)
        // The same cells handed to `init(slots:)` are dropped too, so there is one filter, not two.
        #expect(TimeBlockSelection(slots: selection.canonicalSlots).isEmpty)
    }

    @Test("The selection reads back in canonical order")
    func selectionIsCanonical() {
        var selection = TimeBlockSelection()
        selection.select(slot(5, hour: 21))
        selection.select(slot(2, hour: 6))
        selection.select(slot(2, hour: 20))

        let order = selection.canonicalSlots.map { "\($0.weekday)@\($0.startMinute / 60)" }
        #expect(order == ["2@6", "2@20", "5@21"])
    }

    @Test("The proposed bands cover the grid window exactly once")
    func proposedBandsCoverTheWindow() {
        let bands = TimeBlockSelection.proposedBands

        #expect(bands.count == 6)
        #expect(bands.first?.startHour == WeeklyAvailabilityGrid.dayStartMinute / 60)
        #expect(bands.last?.endHour == WeeklyAvailabilityGrid.dayEndMinute / 60)
        #expect(bands.reduce(0) { $0 + $1.slotsPerDay } == WeeklyAvailabilityGrid.slotsPerDay,
                "six bands of three hours is the grid's eighteen slots")
        // Contiguous: each band starts where the previous one ended.
        for (earlier, later) in zip(bands, bands.dropFirst()) {
            #expect(earlier.endHour == later.startHour)
        }
    }

    @Test("A band offers three hourly cells and selecting them is three hours")
    func bandIsThreeHours() {
        let band = TimeBlockSelection.proposedBands[4]   // 18:00–21:00
        let cells = band.slots(on: 2)

        #expect(cells.count == 3)
        #expect(cells.map(\.startMinute) == [18 * 60, 19 * 60, 20 * 60])

        var selection = TimeBlockSelection()
        cells.forEach { selection.select($0) }
        #expect(AvailabilityMinutes.rawMinutes(selection.canonicalSlots) == 180)
        #expect(selection.hasSelection(in: band))
    }

    @Test("Raw availability counts every selected hour")
    func rawAvailabilityCountsEverything() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))
        selection.select(slot(2, hour: 19))
        selection.select(slot(4, hour: 7))

        #expect(AvailabilityMinutes.rawMinutes(selection.canonicalSlots) == 180)
    }

    @Test("Availability on a weekday set never subtracts a day twice")
    func availabilityWithoutDaysIsNotDoubleCounted() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))   // Monday
        selection.select(slot(2, hour: 19))   // Monday
        selection.select(slot(4, hour: 7))    // Wednesday

        let slots = selection.canonicalSlots

        // The caller supplies the usable days, so passing a day twice (a `Set` cannot) or listing both
        // Mondays cannot double-count: this is a membership test per cell, not a subtraction.
        #expect(AvailabilityMinutes.minutes(slots, on: [2, 4]) == 180)
        #expect(AvailabilityMinutes.minutes(slots, on: [2]) == 120)
        #expect(AvailabilityMinutes.minutes(slots, on: []) == 0)
    }

    @Test("An empty selection has no availability")
    func emptySelectionHasNoAvailability() {
        let selection = TimeBlockSelection()

        #expect(selection.isEmpty)
        #expect(AvailabilityMinutes.rawMinutes(selection.canonicalSlots) == 0)
        #expect(AvailabilityMinutes.rawMinutesByWeekday(selection.canonicalSlots).isEmpty)
    }

    @Test("Totals group by weekday")
    func totalsGroupByWeekday() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))
        selection.select(slot(4, hour: 6))
        selection.select(slot(4, hour: 7))

        let totals = AvailabilityMinutes.rawMinutesByWeekday(selection.canonicalSlots)

        #expect(totals[2] == 60)
        #expect(totals[4] == 120)
    }

    @Test("A contiguous run offers a start for every session that fits")
    func contiguousRunOffersStarts() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))
        selection.select(slot(2, hour: 19))

        let starts = BlockPlacement.candidateStarts(
            on: 2, in: selection.canonicalSlots, sessionMinutes: 45
        )

        // A packed run of 120 minutes holds 18:00–18:45 and 18:45–19:30. A third would end at 20:15,
        // past the run — so the stride offers exactly two starts, and `capacity` agrees.
        #expect(starts == [18 * 60, 18 * 60 + 45])
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 45) == 2)
    }

    @Test("A session longer than any run offers no start")
    func sessionLongerThanRunOffersNothing() {
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18)])   // one hour

        #expect(BlockPlacement.candidateStarts(on: 2, in: selection.canonicalSlots, sessionMinutes: 90).isEmpty)
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 90) == 0)
    }

    @Test("A gap breaks the run so nothing spans it")
    func gapPreventsSpanning() {
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18), slot(2, hour: 20)])

        // Two separate one-hour runs: a 90-minute session fits in neither.
        #expect(BlockPlacement.runs(on: 2, in: selection.canonicalSlots).count == 2)
        #expect(BlockPlacement.candidateStarts(on: 2, in: selection.canonicalSlots, sessionMinutes: 90).isEmpty)
    }

    @Test("Placement candidates are deterministic")
    func placementIsDeterministic() {
        var selection = TimeBlockSelection()
        selection.select(slot(2, hour: 18))
        selection.select(slot(2, hour: 19))
        selection.select(slot(4, hour: 6))

        let first = BlockPlacement.candidateStartsByWeekday(in: selection.canonicalSlots, sessionMinutes: 45)
        let second = BlockPlacement.candidateStartsByWeekday(in: selection.canonicalSlots, sessionMinutes: 45)

        #expect(first == second)
        #expect(first[2]?.count == 2, "a packed 120-minute run holds two 45-minute starts")
        #expect(first[4]?.count == 1)
    }

    @Test("Sessions that start at the same minute share a start")
    func sharedStartsAreDetected() {
        let calendar = fixedCalendar()
        let sessions = [
            session(id: "a", subject: "Maths", weekday: 2, hour: 18, in: calendar),
            session(id: "b", subject: "Physics", weekday: 2, hour: 18, in: calendar),
        ]

        let pairs = SessionCollisions.sharedStartPairs(sessions, calendar: calendar)
        #expect(pairs.count == 1)
        #expect(pairs.first?.first == "a")
        #expect(pairs.first?.second == "b")
        #expect(SessionCollisions.hasExpressibleOverlap(sessions, calendar: calendar))
    }

    @Test("Adjacent sessions do not collide")
    func adjacentSessionsDoNotCollide() {
        let calendar = fixedCalendar()
        let sessions = [
            session(id: "a", weekday: 2, hour: 18, minutes: 45, in: calendar),   // ends 18:45
            session(id: "b", weekday: 2, hour: 18, minute: 45, minutes: 45, in: calendar),
        ]

        #expect(SessionCollisions.overlappingPairs(sessions, calendar: calendar).isEmpty)
        #expect(SessionCollisions.sharedStartPairs(sessions, calendar: calendar).isEmpty)
    }

    @Test("An overnight session is reported rather than merged into one day")
    func overnightSessionIsReported() {
        let calendar = fixedCalendar()
        let sessions = [
            session(id: "late", weekday: 2, hour: 23, minute: 30, minutes: 60, in: calendar),
            session(id: "sameStart", weekday: 2, hour: 23, minute: 30, minutes: 30, in: calendar),
        ]

        // The overnight one cannot be expressed as a single-day interval, so it is named, not guessed:
        // whether it is allowed at all is J-13, which is unconfirmed.
        #expect(SessionCollisions.overnight(sessions, calendar: calendar) == ["late"])
        #expect(SessionCollisions.spans(sessions, calendar: calendar).first?.isOvernight == true)
        #expect(SessionCollisions.spans(sessions, calendar: calendar).first?.interval == nil)
    }

    // MARK: - Targeted verification (2 Dec 2026)
    //
    // Four concerns raised at Gate 6, each pinned by a test that fails without the correction:
    // (1) calendar-day awareness, (2) overnight completeness, (3) per-hour selection and 126 cells,
    // (4) raw availability versus packed capacity.

    @Test("Sessions on the same weekday in different weeks do not collide")
    func differentWeeksDoNotCollide() {
        let calendar = fixedCalendar()
        let weekApart = [
            session(id: "first", weekday: 2, hour: 18, in: calendar),
            session(id: "second", weekday: 2, hour: 18, in: calendar, weekOffset: 1),
        ]

        // Same weekday, same minute, SEVEN DAYS APART: a weekday-only comparison calls this a
        // collision, which is the defect this correction removes.
        #expect(SessionCollisions.overlappingPairs(weekApart, calendar: calendar).isEmpty)
        #expect(SessionCollisions.sharedStartPairs(weekApart, calendar: calendar).isEmpty)
        #expect(SessionCollisions.report(weekApart, calendar: calendar).isCollisionFree)
    }

    @Test("Sessions on the same day at the same minute still collide")
    func sameDayStillCollides() {
        let calendar = fixedCalendar()
        let sessions = [
            session(id: "a", weekday: 3, hour: 9, in: calendar),
            session(id: "b", weekday: 3, hour: 9, in: calendar),
        ]

        let report = SessionCollisions.report(sessions, calendar: calendar)
        #expect(report.overlappingPairs.count == 1)
        #expect(report.isComplete)
        #expect(report.isCollisionFree == false)
    }

    @Test("An overnight session leaves the collision answer incomplete")
    func overnightMakesTheAnswerIncomplete() {
        let calendar = fixedCalendar()
        let sessions = [
            session(id: "late", weekday: 2, hour: 23, minute: 30, minutes: 60, in: calendar),
            session(id: "ordinary", weekday: 3, hour: 0, minute: 0, minutes: 30, in: calendar),
        ]

        let report = SessionCollisions.report(sessions, calendar: calendar)

        // The overlap between these two is real but not expressible on one day, so the answer must say
        // so rather than return an empty list that reads as "no collisions" (J-13 is unconfirmed).
        #expect(report.isComplete == false)
        #expect(report.overnightSessionIDs == ["late"])
        #expect(report.isCollisionFree == false, "an incomplete analysis never claims to be free")
        #expect(report.unresolvedCount == 1)
    }

    @Test("The grid offers 126 hourly cells, three per band per day")
    func gridOffersOneHundredTwentySixCells() {
        let bands = TimeBlockSelection.proposedBands
        let perWeek = bands.reduce(0) { $0 + $1.slotsPerDay * 7 }

        #expect(AvailabilityMinutes.totalCellCount == 126)
        #expect(perWeek == 126)
        #expect(bands.allSatisfy { $0.slotsPerDay == 3 })
    }

    @Test("Hours inside one band are independently selectable")
    func hoursWithinABandAreIndependent() {
        let band = TimeBlockSelection.proposedBands[4]          // 18:00–21:00
        let cells = band.slots(on: 2)
        var selection = TimeBlockSelection()

        selection.select(cells[1])                              // middle hour only

        #expect(selection.count == 1)
        #expect(selection.contains(cells[0]) == false)
        #expect(selection.contains(cells[1]))
        #expect(selection.contains(cells[2]) == false)

        selection.toggle(cells[1])
        #expect(selection.isEmpty, "the same tap clears exactly that hour")
    }

    @Test("Fragmented availability has less capacity than its total")
    func fragmentationReducesCapacity() {
        // Two separate one-hour blocks: 120 raw minutes, and nowhere for a 90-minute session.
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18), slot(2, hour: 20)])

        #expect(AvailabilityMinutes.rawMinutes(selection.canonicalSlots) == 120)
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 90) == 0,
                "raw minutes are not capacity")
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 60) == 2)
    }

    @Test("A session that exactly fills a run is placed once")
    func exactFitIsPlacedOnce() {
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18), slot(2, hour: 19)])

        #expect(BlockPlacement.candidateStarts(on: 2, in: selection.canonicalSlots, sessionMinutes: 120)
                == [18 * 60])
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 120) == 1)
    }

    @Test("One minute longer than the run is refused")
    func oneMinuteTooLongIsRefused() {
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18), slot(2, hour: 19)])

        #expect(BlockPlacement.candidateStarts(on: 2, in: selection.canonicalSlots, sessionMinutes: 121).isEmpty)
        #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: 121) == 0)
    }

    @Test("An invalid duration yields no candidates and no capacity")
    func invalidDurationIsRejected() {
        let selection = TimeBlockSelection(slots: [slot(2, hour: 18)])

        for invalid in [0, -1, Int.min] {
            #expect(BlockPlacement.candidateStarts(on: 2, in: selection.canonicalSlots, sessionMinutes: invalid).isEmpty)
            #expect(BlockPlacement.capacity(on: 2, in: selection.canonicalSlots, sessionMinutes: invalid) == 0)
        }
        // A weekday the selection does not cover is not an error either.
        #expect(BlockPlacement.candidateStarts(on: 5, in: selection.canonicalSlots, sessionMinutes: 30).isEmpty)
    }

    @Test("A session keeps its wall-clock minute across a spring-forward day")
    func wallClockMinuteSurvivesDST() {
        // Europe/London springs forward on 29 March 2026: 01:00 GMT becomes 02:00 BST, so the local hour
        // 01:00–02:00 never happens. A session at 10:00 local is NINE hours of elapsed time after
        // midnight, but ten o'clock on the wall — and the wall is what a weekly grid means.
        //
        // This test fails against the first implementation, which measured `dateComponents([.minute],
        // from:to:)` and therefore filed 10:00 as 09:00 on this one day a year.
        _ = TimeZone.knownTimeZoneIdentifiers
        guard let london = TimeZone(identifier: "Europe/London") else {
            Issue.record("Europe/London did not resolve on this platform")
            return
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = london
        calendar.firstWeekday = 2

        let instant = calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 10))!
        let session = StudySession(
            id: "dst",
            subject: "Maths",
            estimatedMinutes: 60,
            scheduledAt: instant,
            status: .pending
        )

        let span = SessionCollisions.spans([session], calendar: calendar).first
        #expect(span?.startMinute == 10 * 60, "wall clock, not elapsed minutes since midnight")
        #expect(span?.endMinute == 11 * 60)
        #expect(span?.isOvernight == false)
    }
}






