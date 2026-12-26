//
//  StudyCapacityTests.swift
//  StudyForgeTests
//
//  F06 week screen — the requested-vs-schedulable figures the capacity card prints.
//
//  WHY THESE CASES
//  ---------------
//  The card makes exactly two claims a student can act on — "everything fits" and "it does not" —
//  and both are comparisons, so a wrong figure looks as plausible on screen as a right one:
//  "9h of 12h" reads perfectly whether or not 12h was the request. So each case pins the figures
//  themselves, and the two that have a schedule compares them against `StudyPlanner.schedule`'s
//  own output: a second arithmetic that drifts from the scheduler would still look right.
//
//  The empty case is here because it is the one the card must NOT speak about — a plan with
//  nothing to schedule reports 0/0 and `fits == false`, which the view reads as "draw nothing".
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan capacity")
struct StudyCapacityTests {

    /// A pinned instant, so `Calendar.current` decides the weekday rather than the wall clock —
    /// the house rule: never assert on `Date.now` (CONTRIBUTING §7).
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func input(
        subjects: [String] = ["Maths"],
        weeklyHours: Int = 9,
        intensity: StudyIntensity = .light,
        blockedDays: [Int] = [],
        partStartHour: Int? = AvailabilityPart.evening.startHour,
        partHours: Int? = AvailabilityPart.evening.hours
    ) -> StudyPlanInput {
        StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            intensity: intensity,
            blockedDays: blockedDays,
            partStartHour: partStartHour,
            partHours: partHours
        )
    }

    @Test("A week the chosen part of the day can hold fits exactly")
    func everythingFits() {
        // Evening is 17:00-21:00, so four hours a day; at 30-minute sessions one break apart that
        // is six slots a day, 42 in a week. Nine hours is 18 sessions, which fits with room to
        // spare — so the figures must be equal, and both must be what the scheduler actually places.
        let plan = input(weeklyHours: 9)
        let capacity = StudyPlanner.capacity(for: plan, now: now)

        #expect(capacity.requestedMinutes == 9 * 60)
        #expect(capacity.schedulableMinutes == 9 * 60)
        #expect(capacity.fits)

        let sessions = StudyPlanner.schedule(plan, now: now)
        #expect(
            sessions.count * StudyIntensity.light.sessionMinutes == capacity.schedulableMinutes,
            "the card must describe the schedule that gets written, not a parallel arithmetic"
        )
    }

    @Test("A week the chosen part of the day cannot hold reports the shortfall")
    func shortfall() {
        // Every weekday but the one `now` falls on is blocked, so the week has exactly one study
        // day — whichever day that is, in whatever timezone runs the suite.
        let studyDay = Calendar.current.component(.weekday, from: now)
        let blocked = (1...7).filter { $0 != studyDay }

        let plan = input(weeklyHours: 12, blockedDays: blocked)
        let capacity = StudyPlanner.capacity(for: plan, now: now)

        // Twelve hours is 24 sessions; one evening holds 6 once each session is followed by its
        // 10-minute break, so 3 h is all the week can take.
        #expect(capacity.requestedMinutes == 12 * 60)
        #expect(capacity.schedulableMinutes == 3 * 60)
        #expect(!capacity.fits)
        #expect(capacity.schedulableMinutes < capacity.requestedMinutes)

        let sessions = StudyPlanner.schedule(plan, now: now)
        #expect(
            sessions.count * StudyIntensity.light.sessionMinutes == capacity.schedulableMinutes,
            "a shortfall must be the one the scheduler would actually produce"
        )
    }

    @Test("A plan with nothing to schedule reports nothing, and does not claim to fit")
    func emptyPlan() {
        let capacity = StudyPlanner.capacity(for: input(subjects: [], weeklyHours: 0), now: now)

        #expect(capacity.requestedMinutes == 0)
        #expect(capacity.schedulableMinutes == 0)
        #expect(
            !capacity.fits,
            "a request of nothing must not read as 'everything fits' — the card stays hidden"
        )
    }
}
