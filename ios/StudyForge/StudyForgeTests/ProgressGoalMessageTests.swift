//
//  ProgressGoalMessageTests.swift
//  StudyForgeTests
//
//  Tests for the goal section's copy: the encouraging line under the caption, and the secondary
//  note for a plan that schedules fewer hours a week than the goal the student chose.
//
//  The rule these pin down is a product one, not a formatting one: the student sets the goal, the
//  app never changes or polices it, so every line here reports and encourages and none of them
//  issues an instruction.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress goal message (F07)")
@MainActor
struct ProgressGoalMessageTests {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    /// The dashboard with its clock pinned. Only the stores the goal copy reads are seeded — the
    /// goal section never looks at materials, decks or quizzes.
    private func model(
        studyPlans: any StudyPlanStore = InMemoryStudyPlanStore(),
        profile: any ProfileService = MockProfileService(latency: .zero)
    ) -> ProgressDashboardViewModel {
        let now = self.now
        return ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: studyPlans,
            profile: profile,
            clock: { now }
        )
    }

    private func plan(weeklyHours: Int) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: weeklyHours, intensity: .balanced),
            sessions: []
        )
    }

    /// A snapshot built the way the dashboard builds one. `minutes` of completed work sits on TODAY,
    /// so it lands in the current week whatever day the suite happens to run on.
    private func snapshot(goal: Int?, minutes: Int) -> ProgressSnapshot {
        ProgressCalculator.snapshot(
            ProgressInput(
                plan: StudyPlan(
                    input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
                    sessions: minutes > 0
                        ? [StudySession(
                            subject: "Maths",
                            estimatedMinutes: minutes,
                            scheduledAt: now,
                            status: .completed
                        )]
                        : []
                ),
                weeklyGoalHours: goal,
                now: now
            )
        )
    }

    // MARK: The goal caption

    @Test("A goal of ONE hour is written in the singular, and every other count in the plural")
    func goalCaptionAgreesWithItsNoun() {
        let viewModel = model()

        // The bug this pins: "%@ of %d hours" printed "45m of 1 hours".
        #expect(viewModel.goalCaption(snapshot(goal: 1, minutes: 45)) == "45m of 1 hour")
        #expect(viewModel.goalCaption(snapshot(goal: 2, minutes: 45)) == "45m of 2 hours")
        #expect(viewModel.goalCaption(snapshot(goal: 8, minutes: 0)) == "0m of 8 hours")

        // Both keys carry the same studied-time figure, so the two readings differ only in the noun.
        #expect(viewModel.goalCaption(snapshot(goal: 1, minutes: 0)) == "0m of 1 hour")
    }

    // MARK: The encouraging line

    @Test("A week with nothing studied invites one short session instead of reporting a failure")
    func nothingStudiedYet() {
        let viewModel = model()
        #expect(
            viewModel.goalMessage(snapshot(goal: 5, minutes: 0))
                == "Start with one short session. You set the pace."
        )
    }

    @Test("Some time on the clock, goal not reached: the line names what is left")
    func someTimeNotReached() {
        let viewModel = model()
        // 45 of 300 minutes done, so 255 (4h 15m) are left — worded by the dashboard's own duration
        // formatter, the same one the hero's "this week" figure uses, so the two cannot disagree.
        #expect(
            viewModel.goalMessage(snapshot(goal: 5, minutes: 45))
                == "Good progress. \(viewModel.studyTime(255)) left to reach your goal."
        )
    }

    @Test("Reaching or passing the goal congratulates and asks for nothing more")
    func reachedOrPassed() {
        let viewModel = model()
        let reached = "You reached your goal. Well done!"
        #expect(viewModel.goalMessage(snapshot(goal: 1, minutes: 60)) == reached)   // exactly met
        #expect(viewModel.goalMessage(snapshot(goal: 1, minutes: 120)) == reached)  // passed
    }

    // MARK: The plan line

    @Test("A plan that schedules less than the goal is mentioned once, as a fact")
    func planSchedulesLessThanGoal() async throws {
        let profile = MockProfileService(latency: .zero)
        profile.seed(StoredProfile(weeklyStudyGoalHours: 8))

        let viewModel = model(
            studyPlans: InMemoryStudyPlanStore(seededWith: [plan(weeklyHours: 4)]),
            profile: profile
        )
        await viewModel.load()

        let snapshot = try #require(viewModel.snapshot)
        #expect(viewModel.planWeeklyHours == 4)
        #expect(viewModel.goalPlanNote(snapshot) == "Your plan has 4 h a week. Your goal is 8 h.")
    }

    @Test("The plan line stays silent with no plan, a plan of 0 hours, or a plan that meets the goal")
    func planLineIsSilent() async throws {
        // No goal at all: the goal section does not render, so nothing new is said.
        #expect(model().goalMessage(snapshot(goal: nil, minutes: 45)) == nil)
        // No plan at all.
        #expect(model().goalPlanNote(snapshot(goal: 8, minutes: 45)) == nil)

        for hours in [0, 8, 12] {
            let profile = MockProfileService(latency: .zero)
            profile.seed(StoredProfile(weeklyStudyGoalHours: 8))
            let viewModel = model(
                studyPlans: InMemoryStudyPlanStore(seededWith: [plan(weeklyHours: hours)]),
                profile: profile
            )
            await viewModel.load()

            let snapshot = try #require(viewModel.snapshot)
            #expect(
                viewModel.goalPlanNote(snapshot) == nil,
                "\(hours) h a week against an 8 h goal must not produce a note"
            )
        }
    }
}
