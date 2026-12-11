//
//  SplashTimingsTests.swift
//  StudyForgeTests
//
//  The splash is the only screen standing between a tap and the app, so its motion is a cost paid on
//  every launch. These assertions exist so that "make the intro nicer" cannot quietly become "make
//  the app slower": the budget is a number in the test, not a matter of taste.
//

import Testing
@testable import StudyForge

@Suite("Splash timings")
struct SplashTimingsTests {

    @Test("The introduction finishes inside its budget")
    func entranceFitsTheBudget() {
        #expect(
            SplashTimings.entranceDuration <= SplashTimings.introBudget,
            "the entrance must not exceed the launch budget — a splash that delays the app is a bug"
        )
    }

    @Test("The budget stays short enough to be a splash, not an ident")
    func budgetIsShort() {
        // Under a second: long enough to read the mark settle, short enough that a cold launch does
        // not feel gated. If this number ever needs raising, the animation is the thing to cut.
        #expect(SplashTimings.introBudget <= 1.0)
    }

    @Test("The idle breath is slower than the entrance, so it reads as waiting rather than loading")
    func breathIsSlowerThanTheEntrance() {
        #expect(SplashTimings.breathDuration > SplashTimings.entranceDuration)
    }
}
