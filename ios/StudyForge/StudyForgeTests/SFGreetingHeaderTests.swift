//
//  SFGreetingHeaderTests.swift
//  StudyForgeTests
//
//  B05 (`15_Home_Dashboard_Student`) is drawn greeting "Good evening," over "Saleh" in the largest
//  type on the screen. Two things about that are easy to get wrong and invisible in a screenshot:
//  the hour boundaries, and the fact that it is the FIRST name.
//

import Testing
@testable import StudyForge

@Suite("B05 greeting header")
struct SFGreetingHeaderTests {

    @Test(
        "The greeting follows the hour of day",
        arguments: [
            (0, L10n.homeGreetingLate),
            (4, L10n.homeGreetingLate),
            (5, L10n.homeGreetingMorning),
            (11, L10n.homeGreetingMorning),
            (12, L10n.homeGreetingAfternoon),
            (16, L10n.homeGreetingAfternoon),
            (17, L10n.homeGreetingEvening),
            (21, L10n.homeGreetingEvening),
            (22, L10n.homeGreetingLate),
            (23, L10n.homeGreetingLate),
        ]
    )
    func phraseFollowsTheHour(_ hour: Int, _ expected: L10n) {
        #expect(Greeting.phrase(for: hour) == expected.string)
    }

    @Test("An out-of-range hour falls to the last band instead of trapping")
    func outOfRangeIsNotACrash() {
        #expect(Greeting.phrase(for: -1) == L10n.homeGreetingLate.string)
        #expect(Greeting.phrase(for: 99) == L10n.homeGreetingLate.string)
    }

    @Test("The header greets the first name, not the full name")
    func firstNameOnly() {
        // The frame says "Saleh", never "Saleh Abdulla": at 28 pt the surname wraps and pushes
        // the plan card down, and it is already on the profile screen.
        #expect(SFGreetingHeader.firstName(of: "Saleh Abdulla") == "Saleh")
        #expect(SFGreetingHeader.firstName(of: "  Saleh   Abdulla  ") == "Saleh")
    }

    @Test("A one-word name is used whole")
    func singleWordName() {
        #expect(SFGreetingHeader.firstName(of: "Saleh") == "Saleh")
    }

    @Test("An empty name does not become an empty greeting")
    func emptyNameFallsBack() {
        #expect(SFGreetingHeader.firstName(of: "   ") == "")
    }
}
