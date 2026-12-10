//
//  StudyPlanStartOptionsTests.swift
//  StudyForgeTests
//
//  F06 S05 — the start-time control offers QUARTER HOURS, not whole hours (approved 10 Dec 2026).
//
//  WHY THIS EXISTS: the sheet's option list stepped by `WeeklyAvailabilityGrid.slotMinutes` (60), so a
//  student who wanted 06:15 could not ask for it, even though the grid, the planner and the drag snap
//  all work in 15-minute increments. The rule is arithmetic, so it is asserted here rather than trusted
//  from a rendered picker.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan start options (F06 S05)")
struct StudyPlanStartOptionsTests {

    @Test("every offered start is a quarter hour inside the grid")
    func startsAreQuarterHours() {
        let options = ManualSessionForm.startMinuteOptions

        #expect(!options.isEmpty)
        #expect(options.first == WeeklyAvailabilityGrid.dayStartMinute)
        #expect(options.allSatisfy {
            ($0 - WeeklyAvailabilityGrid.dayStartMinute) % SessionDurationRule.incrementMinutes == 0
        })
    }

    @Test("the list reaches the last quarter hour that can hold the shortest session")
    func reachesTheLastQuarterHour() {
        let options = ManualSessionForm.startMinuteOptions
        let shortest = SessionDurationRule.minimumMinutes

        #expect(options.last! + shortest <= WeeklyAvailabilityGrid.dayEndMinute)
        #expect(options.contains(6 * 60 + 15), "06:15 is offerable")
        #expect(!options.contains(6 * 60 + 7), "06:07 is not a quarter hour and is never offered")
    }

    @Test("the list is exactly 72 options ending at 23:45, 15 minutes apart")
    func exactCountLastStartAndSpacing() {
        let options = ManualSessionForm.startMinuteOptions

        // 06:00 … 23:45 inclusive, every quarter hour: (23:45 − 06:00) / 15 + 1 = 72.
        #expect(options.count == 72)
        #expect(options.first == 6 * 60)
        #expect(options.last == 23 * 60 + 45, "the final offerable start is 23:45, not 23:00")
        // CONSECUTIVE spacing, not merely "all multiples of 15": the list must have no gaps.
        #expect(zip(options, options.dropFirst()).allSatisfy {
            $1 - $0 == SessionDurationRule.incrementMinutes
        })
    }

    @Test("the increment is the same one the duration control and the drag snap use")
    func sharesOneIncrement() {
        #expect(SessionDurationRule.incrementMinutes == 15)
        #expect(ManualSessionForm.durationOptions.allSatisfy {
            SessionDurationRule.isAllowed($0)
        })
    }
}
