//
//  ProgressDashboardViewModelTests.swift
//  StudyForgeTests
//
//  Tests for the dashboard's assembly: every store read into one snapshot.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress dashboard (F07)")
@MainActor
struct ProgressDashboardViewModelTests {

    private func model(
        materials: any MaterialStore = InMemoryMaterialStore(),
        decks: any DeckStore = InMemoryDeckStore(),
        quizzes: any QuizStore = InMemoryQuizStore(),
        studyPlans: any StudyPlanStore = InMemoryStudyPlanStore(),
        profile: any ProfileService = MockProfileService(latency: .zero)
    ) -> ProgressDashboardViewModel {
        ProgressDashboardViewModel(
            materials: materials, decks: decks, quizzes: quizzes,
            studyPlans: studyPlans, profile: profile
        )
    }

    @Test("Nothing anywhere shows the empty state, not a failure")
    func emptyStores() async {
        let viewModel = model()
        await viewModel.load()
        #expect(viewModel.showsEmpty)
        #expect(viewModel.error == nil)
    }

    @Test("A material alone is enough to leave the empty state")
    func oneMaterialIsData() async {
        let viewModel = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture", source: .text, text: "body")
            ])
        )
        await viewModel.load()
        #expect(viewModel.showsEmpty == false)
        #expect(viewModel.snapshot?.itemsCompleted == 1)
    }

    @Test("The weekly goal is read from the profile")
    func goalFromProfile() async {
        let profile = MockProfileService(latency: .zero)
        profile.seed(.preview)
        let viewModel = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture", source: .text, text: "body")
            ]),
            profile: profile
        )
        await viewModel.load()
        #expect(viewModel.snapshot?.weeklyGoalHours == StoredProfile.preview.weeklyStudyGoalHours)
    }

    @Test("A store failure is reported rather than swallowed")
    func failureIsReported() async {
        let decks = InMemoryDeckStore()
        await decks.forceFailure(.storageFailed)
        let viewModel = model(decks: decks)

        await viewModel.load()

        #expect(viewModel.error == AppError.server(reference: "deck-store-failed"))
    }

    @Test("Whole hours, rounded — a dashboard says 5 h, not 4 h 37 m")
    func hoursAreRounded() {
        let viewModel = model()
        #expect(viewModel.hours(fromMinutes: 0) == 0)
        #expect(viewModel.hours(fromMinutes: 59) == 1)
        #expect(viewModel.hours(fromMinutes: 90) == 2)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = model()

        #expect(viewModel.title == L10n.progressTitle.string)
        #expect(viewModel.emptyTitle == L10n.progressEmptyTitle.string)
        #expect(viewModel.masteryLabel == L10n.progressMastery.string)
        #expect(viewModel.streakLabel == L10n.progressStreak.string)
        #expect(viewModel.weeklyHeading == L10n.progressWeeklyHeading.string)
        #expect(viewModel.radarTitle == L10n.progressRadarTitle.string)
        #expect(viewModel.weakTopicsHeading == L10n.progressWeakTopicsHeading.string)
        #expect(viewModel.masteryValue(80) == L10n.progressMasteryValue.string(80))
    }

    // MARK: - Plan card (the ring)

    private func makePlan(_ sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
            sessions: sessions
        )
    }

    private func makeSession(_ status: StudySessionStatus, at date: Date) -> StudySession {
        StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: date, status: status)
    }

    @Test("No plan shows a dash, never zero percent")
    func noPlanShowsDash() async {
        let viewModel = model()
        await viewModel.load()

        #expect(viewModel.hasPlanData == false)
        #expect(viewModel.planPercentText == "—")
        #expect(viewModel.planPercentText != "0%", "a missing plan is not a completed zero")
    }

    /// The empty branch renders the plan card even with no activity, so this exact trio — empty
    /// screen, no plan, em dash — is what a brand-new account sees. It is not covered as a whole
    /// elsewhere: `noPlanShowsDash` uses the same fixture but never asserts `showsEmpty`.
    @Test("An empty screen still reaches the card, and the card still refuses zero")
    func emptyScreenStillShowsTheCard() async {
        let viewModel = model()
        await viewModel.load()

        #expect(viewModel.showsEmpty, "no activity and no plan")
        #expect(viewModel.hasPlanData == false)
        #expect(viewModel.planPercentText == "—")
    }

    @Test("Seven done of twenty-two reads 32 percent, with the four counts")
    func planCardCounts() async {
        let past = Date().addingTimeInterval(-60 * 60 * 24)
        let future = Date().addingTimeInterval(60 * 60 * 24)

        let studyPlan = makePlan(
            Array(repeating: makeSession(.completed, at: past), count: 7) +
            Array(repeating: makeSession(.skipped, at: past), count: 2) +
            Array(repeating: makeSession(.pending, at: past), count: 4) +
            Array(repeating: makeSession(.pending, at: future), count: 9)
        )

        let viewModel = model(studyPlans: InMemoryStudyPlanStore(seededWith: [studyPlan]))
        await viewModel.load()

        #expect(viewModel.hasPlanData)
        #expect(viewModel.planPercentText == "32%", "7 / 22 rounds to 32")
        #expect(viewModel.planDoneCount == 7)
        #expect(viewModel.planSkippedCount == 2)
        #expect(viewModel.planMissedCount == 4)
        #expect(viewModel.planUpcomingCount == 9)
        #expect(viewModel.planRingCaption == L10n.progressPlanDoneRing.string(32))
    }

    @Test("A plan with nothing done is still plan data, even while the screen is otherwise empty")
    func planDataIsDistinctFromShowsEmpty() async {
        let studyPlan = makePlan([makeSession(.pending, at: Date().addingTimeInterval(60 * 60 * 24))])
        let viewModel = model(studyPlans: InMemoryStudyPlanStore(seededWith: [studyPlan]))
        await viewModel.load()

        #expect(viewModel.showsEmpty, "no activity has happened yet")
        #expect(viewModel.hasPlanData, "but there is a plan to describe")

        // A true zero is allowed: the plan exists and none of it is done. The ban is on showing 0%
        // when there is NO plan, which is the case `noPlanShowsDash` covers.
        #expect(viewModel.planPercentText == "0%")
    }
}