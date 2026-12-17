//
//  AvailabilityPartsTests.swift
//  StudyForgeTests
//
//  F06 step 2 ("When can you study?") — the four parts of the day and the custom window, all
//  expressed on the same 60-minute grid the weekly availability grid uses.
//
//  House rules (CONTRIBUTING): deterministic inputs only, no clock reads. Every expectation here
//  is whole-hour integer arithmetic, so it holds in any time zone at any time of day.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Availability parts (F06 step 2)")
struct AvailabilityPartsTests {

    private func startMinutes(of slots: [TimeSlot]) -> [Int] { slots.map(\.startMinute) }

    // MARK: The four parts

    @Test("Each part covers its own hours: 6, 5, 4 and 3")
    func partSlotCounts() {
        #expect(AvailabilityPart.allCases.map(\.hours) == [6, 5, 4, 3])
        #expect(AvailabilityPart.allCases.map(\.startHour) == [6, 12, 17, 21])
        #expect(AvailabilityPart.allCases.map(\.endHour) == [12, 17, 21, 24])

        for part in AvailabilityPart.allCases {
            #expect(part.slots(on: 3).count == part.hours, "\(part.rawValue) offers one slot per hour")
        }
    }

    @Test("A part's slots start exactly on its own hours")
    func partStartMinutesAreExact() {
        #expect(startMinutes(of: AvailabilityPart.morning.slots(on: 1)) == [360, 420, 480, 540, 600, 660])
        #expect(startMinutes(of: AvailabilityPart.afternoon.slots(on: 1)) == [720, 780, 840, 900, 960])
        #expect(startMinutes(of: AvailabilityPart.evening.slots(on: 1)) == [1020, 1080, 1140, 1200])
        #expect(startMinutes(of: AvailabilityPart.late.slots(on: 1)) == [1260, 1320, 1380])
    }

    @Test("No part ever reaches outside 06:00–24:00")
    func partsStayInsideTheGrid() {
        for weekday in 1...7 {
            for part in AvailabilityPart.allCases {
                for slot in part.slots(on: weekday) {
                    #expect(slot.startMinute >= WeeklyAvailabilityGrid.dayStartMinute)
                    #expect(
                        slot.startMinute + slot.durationMinutes
                            <= WeeklyAvailabilityGrid.dayEndMinute,
                        "\(part.rawValue) at \(slot.startMinute) runs past midnight"
                    )
                    #expect(slot.weekday == weekday)
                }
            }
        }
    }

    @Test("Only a real Calendar weekday receives slots")
    func weekdayIsRangeGuarded() {
        #expect(AvailabilityPart.morning.slots(on: 0).isEmpty)
        #expect(AvailabilityPart.morning.slots(on: 8).isEmpty)
        #expect(AvailabilityPart.morning.slots(on: 7).count == 6)
    }

    // MARK: The input's canonical form keeps them

    @Test("A part's slots survive StudyPlanInput's canonical form unchanged")
    func slotsSurviveCanonicalisation() {
        let blocks = AvailabilityWeek.displayOrder.flatMap { AvailabilityPart.evening.slots(on: $0) }
        let input = StudyPlanInput(
            subjects: ["Maths"],
            weeklyHours: 8,
            intensity: .balanced,
            timeBlocks: blocks
        )

        #expect(input.timeBlocks.count == blocks.count, "nothing is dropped")
        #expect(Set(input.timeBlocks) == Set(blocks), "and nothing is altered")
    }

    // MARK: The custom window

    @Test("A custom window is valid only when it fits the grid")
    func customWindowValidity() {
        #expect(AvailabilityWindow(startHour: 9, hours: 3).isValid)
        #expect(AvailabilityWindow(startHour: 6, hours: 18).isValid, "06:00 to 24:00 is the whole grid")
        #expect(AvailabilityWindow(startHour: 23, hours: 1).isValid, "the last legal hour, one hour long")
        #expect(AvailabilityWindow(startHour: 22, hours: 3).isValid == false, "it would end at 01:00")
        #expect(AvailabilityWindow(startHour: 5, hours: 2).isValid == false, "it starts before the grid")
        #expect(AvailabilityWindow(startHour: 24, hours: 1).isValid == false, "24:00 is not a start")
        #expect(AvailabilityWindow(startHour: 9, hours: 0).isValid == false, "no hours is no window")
    }

    @Test("A valid custom window yields exactly its hours, ascending")
    func customWindowSlots() {
        #expect(startMinutes(of: AvailabilityWindow(startHour: 9, hours: 3).slots(on: 5)) == [540, 600, 660])
    }

    @Test("A custom window that does not fit yields nothing rather than a trimmed window")
    func invalidCustomWindowYieldsNothing() {
        #expect(AvailabilityWindow(startHour: 22, hours: 3).slots(on: 5).isEmpty)
        #expect(AvailabilityWindow(startHour: 5, hours: 2).slots(on: 5).isEmpty)
    }

    @Test("The pickers offer every whole hour and length the grid can hold")
    func pickerRanges() {
        #expect(AvailabilityWindow.startHours.first == 6)
        #expect(AvailabilityWindow.startHours.last == 23)
        #expect(AvailabilityWindow.startHours.count == 18)

        #expect(AvailabilityWindow.durationOptions.first == 1)
        #expect(AvailabilityWindow.durationOptions.last == 18)
        #expect(AvailabilityWindow.durationOptions.contains(6), "a six-hour choice can still be invalid")
    }

    @Test("Times are printed in the design's 24-hour form")
    func timeText() {
        #expect(AvailabilityWindow.clockText(hour: 6) == "06:00")
        #expect(AvailabilityWindow.clockText(hour: 17) == "17:00")
        #expect(AvailabilityPart.evening.window.rangeText == "17:00 - 21:00")
        #expect(AvailabilityPart.late.window.rangeText == "21:00 - 24:00")
    }

    // MARK: Chip order

    @Test("The week is drawn Saturday first without a second numbering")
    func displayOrder() {
        #expect(AvailabilityWeek.displayOrder == [7, 1, 2, 3, 4, 5, 6])
        #expect(Set(AvailabilityWeek.displayOrder) == Set(1...7), "the same seven Calendar weekdays")
    }

    @Test("Day names come from the OS, not from a table in the code")
    func dayNamesAreNonEmpty() {
        for weekday in 1...7 {
            #expect(!AvailabilityWeek.abbreviatedName(for: weekday).isEmpty)
            #expect(!AvailabilityWeek.wideName(for: weekday).isEmpty)
        }
    }

    // MARK: The window's width on the input

    @Test("partHours is kept only for a width the grid can hold")
    func partHoursCanonicalForm() {
        func kept(_ hours: Int?) -> Int? {
            StudyPlanInput(
                subjects: ["Maths"],
                weeklyHours: 8,
                intensity: .balanced,
                partStartHour: 6,
                partHours: hours
            ).partHours
        }

        #expect(kept(1) == 1, "one hour is the narrowest window")
        #expect(kept(18) == 18, "eighteen hours is the whole grid")
        #expect(kept(0) == nil, "there is no zero-hour window")
        #expect(kept(19) == nil, "the grid is not longer than 18 hours")
        #expect(kept(nil) == nil, "no window passes through as no window")
    }

    @Test("partHours survives a round trip, and a plan without it decodes to no window")
    func partHoursWireFormat() throws {
        let input = StudyPlanInput(
            subjects: ["Maths"],
            weeklyHours: 8,
            intensity: .balanced,
            partStartHour: 17,
            partHours: 4
        )
        let decoded = try JSONDecoder().decode(StudyPlanInput.self, from: JSONEncoder().encode(input))
        #expect(decoded.partHours == 4)
        #expect(decoded.partStartHour == 17)

        // The shape this app wrote before the field existed: no part keys at all.
        let legacy = """
        { "subjects": ["Maths"], "weeklyHours": 8, "intensity": "balanced" }
        """
        let old = try JSONDecoder().decode(StudyPlanInput.self, from: Data(legacy.utf8))
        #expect(old.partHours == nil)
        #expect(old.partStartHour == nil)
    }
}
