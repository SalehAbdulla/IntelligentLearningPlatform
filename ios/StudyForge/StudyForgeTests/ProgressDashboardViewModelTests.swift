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

    private func completedSessionPlan(minutes: Int = 45) -> StudyPlan {
        StudyPlan(
            id: "plan-1",
            input: StudyPlanInput(subjects: ["CS201"], weeklyHours: 10, intensity: .balanced),
            sessions: [
                StudySession(
                    id: "session-1",
                    subject: "CS201",
                    estimatedMinutes: minutes,
                    scheduledAt: .now,
                    status: .completed
                )
            ]
        )
    }

    @Test("An import alone does NOT leave the empty state — an upload is not study (P02-B11)")
    func oneMaterialIsNotData() async {
        let viewModel = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture", source: .text, text: "body")
            ])
        )
        await viewModel.load()

        // Corrected 7 December 2026. This test used to assert the opposite — that importing a PDF
        // left the empty state with `itemsCompleted == 1` — which congratulated a student for a file
        // they had not studied. It now pins the rule that replaced it, from the dashboard's side.
        #expect(viewModel.showsEmpty)
        #expect(viewModel.snapshot?.itemsCompleted == 0)
        #expect(viewModel.snapshot?.minutesThisWeek == 0)
    }

    @Test("A completed session IS enough to leave the empty state")
    func completedSessionIsData() async {
        let viewModel = model(
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 45)])
        )
        await viewModel.load()

        #expect(viewModel.showsEmpty == false)
        #expect(viewModel.snapshot?.itemsCompleted == 1)
        #expect(viewModel.snapshot?.minutesThisWeek == 45)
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

    /// A deck with real SM-2 history — one reviewed card, which is activity in its own right.
    private func reviewedDeck() -> Deck {
        var card = Flashcard(
            front: "q", back: "a",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high)
        )
        card.sr.reps = 1
        return Deck(title: "Reviewed", cards: [card])
    }

    @Test("One unreadable store degrades only the figures that depend on it")
    func partialFailureDegradesOnlyItsFigures() async {
        let decks = InMemoryDeckStore()
        await decks.forceFailure(.storageFailed)
        // A completed session survives the deck failure, so there IS something true to draw.
        let viewModel = model(
            decks: decks,
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 45)])
        )

        await viewModel.load()

        // The failure is still REPORTED — but per figure, not by throwing the whole screen away.
        // Before 7 December 2026 an unreadable deck failed the dashboard outright, which hid a study
        // history that was sitting there perfectly readable.
        #expect(viewModel.error == nil)
        #expect(viewModel.snapshot?.minutesThisWeek == 45)           // still shown
        #expect(viewModel.dataQuality.isCardMasteryAvailable == false)
        #expect(viewModel.dataQuality.isMasteryAvailable == false)   // the blend needs the cards
        #expect(viewModel.dataQuality.isTopicMasteryAvailable)       // quizzes loaded
        #expect(viewModel.dataQuality.isAdherenceAvailable)          // the plan loaded
        #expect(viewModel.dataQuality.isComplete == false)
        #expect(viewModel.unavailableNotice?.contains("card mastery") == true)
    }

    @Test("An unreadable plan hides study time, the streak and emptiness — never mastery")
    func planFailureHidesOnlyThePlanFigures() async {
        let plans = InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 90)])
        await plans.forceFailure(.storageFailed)
        // A reviewed deck survives the plan failure, so the screen still has honest figures.
        let viewModel = model(
            decks: InMemoryDeckStore(seededWith: [reviewedDeck()]),
            studyPlans: plans
        )

        await viewModel.load()

        #expect(viewModel.error == nil)
        #expect(viewModel.dataQuality.isActivityAvailable == false)
        #expect(viewModel.dataQuality.isStudyTimeAvailable == false)
        #expect(viewModel.dataQuality.isStreakAvailable == false)
        #expect(viewModel.dataQuality.isMasteryAvailable)   // untouched by a plan failure
        #expect(viewModel.dataQuality.isCardMasteryAvailable)
        #expect(viewModel.dataQuality.isComplete == false)
        // "No activity yet" is a claim about the student, and a failed read cannot support it.
        #expect(viewModel.showsEmpty == false)
        #expect(viewModel.unavailableNotice?.contains("study time") == true)
    }

    @Test("A failed read that leaves nothing behind is an error, never an empty week")
    func failedReadIsNotAnEmptyWeek() async {
        // The plan is the only source that could have carried activity, and it could not be read.
        // Reporting "no activity yet" here would be a statement the app is in no position to make.
        let plans = InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 90)])
        await plans.forceFailure(.storageFailed)
        let viewModel = model(studyPlans: plans)

        await viewModel.load()

        #expect(viewModel.error == AppError.server(reference: "study-plan-store-failed"))
        #expect(viewModel.showsEmpty == false)
        // The availability facts survive even in the error state, so a screen may still explain it.
        #expect(viewModel.dataQuality.isStudyTimeAvailable == false)
        #expect(viewModel.dataQuality.isMasteryAvailable)
    }

    @Test("Every source failing is an error, not an empty week")
    func totalFailureIsAnError() async {
        let materials = InMemoryMaterialStore()
        let decks = InMemoryDeckStore()
        let quizzes = InMemoryQuizStore()
        let plans = InMemoryStudyPlanStore()
        await materials.forceFailure(.storageFailed)
        await decks.forceFailure(.storageFailed)
        await quizzes.forceFailure(.storageFailed)
        await plans.forceFailure(.storageFailed)
        let viewModel = model(materials: materials, decks: decks, quizzes: quizzes, studyPlans: plans)

        await viewModel.load()

        // Nothing true can be said, so this stays the error state it has always been — and the plan's
        // failure is the one reported, because the plan is what carries the completed minutes.
        #expect(viewModel.error == AppError.server(reference: "study-plan-store-failed"))
        #expect(viewModel.showsEmpty == false)   // never "no activity yet" over a failed read
        #expect(viewModel.dataQuality.isComplete == false)
    }

    /// A reader standing in for F06's archive: evidence for plans that no longer exist.
    private struct ArchiveStub: ArchivedLearningHistoryReading {
        var records: [ArchivedStudyRecord] = []
        var failure: (any Error)?

        func orphanedStudyRecords() async throws -> [ArchivedStudyRecord] {
            if let failure { throw failure }
            return records
        }
    }

    @Test("Archived evidence reaches the dashboard; an unread archive reports itself")
    func archiveIsReadNeverWritten() async {
        let archive = ArchiveStub(records: [
            ArchivedStudyRecord(
                accountID: "acct-1", planID: "deleted-plan", sessionID: "s1", subject: "CS201",
                outcome: .completed, scheduledAt: Date(), completedAt: Date(),
                estimatedMinutes: 90, measuredMinutes: 60
            )
        ])
        let wired = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 30)]),
            profile: MockProfileService(latency: .zero),
            archive: archive
        )
        await wired.load()
        #expect(wired.snapshot?.itemsCompleted == 2)   // the live session and the archived one
        #expect(wired.dataQuality.isActivityComplete)

        // A reader that throws makes the activity totals unknown — not smaller.
        let broken = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 30)]),
            profile: MockProfileService(latency: .zero),
            archive: ArchiveStub(failure: AppError.server(reference: "archive-failed"))
        )
        await broken.load()
        #expect(broken.dataQuality.isActivityAvailable == false)
        #expect(broken.snapshot?.minutesThisWeek == nil)
    }

    @Test("A clean load trusts every figure and says nothing")
    func completeLoadIsTrusted() async {
        let viewModel = model(
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan()])
        )
        await viewModel.load()

        #expect(viewModel.dataQuality.isComplete)
        #expect(viewModel.dataQuality.isActivityAvailable)
        #expect(viewModel.unavailableNotice == nil)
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
}