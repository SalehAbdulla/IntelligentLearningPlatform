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

    // MARK: The restored v3 sources, on the PRODUCTION path

    /// A review source that can be told to answer, to answer with nothing, or to fail.
    private struct ReviewStub: ReviewEventSource {
        var events: [ReviewEvent] = []
        var failure: (any Error)?

        func reviewEvents() async throws -> [ReviewEvent] {
            if let failure { throw failure }
            return events
        }
    }

    /// The same seam for engagement — the one with NO production producer yet.
    private struct EngagementStub: EngagementActivitySource {
        var activities: [EngagementActivity] = []
        var failure: (any Error)?

        func engagementActivities() async throws -> [EngagementActivity] {
            if let failure { throw failure }
            return activities
        }
    }

    @Test("A failed review source is unavailable — never a zero review count")
    func failedReviewSourceIsNotZero() async {
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 45)]),
            profile: MockProfileService(latency: .zero),
            reviewEventSource: ReviewStub(failure: AppError.server(reference: "review-failed"))
        )
        await viewModel.load()

        #expect(viewModel.snapshot?.reviewPerformance == nil, "unknown, not zero")
        #expect(viewModel.snapshot?.reviewPerformance != ReviewPerformance(), "and not an empty total")
        #expect(viewModel.snapshot?.mastery.reviewPerformance == nil, "the evidence agrees")
        #expect(viewModel.dataQuality.isReviewPerformanceAvailable == false)
        #expect(viewModel.unavailableNotice?.contains("review") == true, "and it is named")
    }

    @Test("A healthy review source with no history reports a real zero, not nil")
    func emptyReviewSourceIsARealZero() async {
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan()]),
            profile: MockProfileService(latency: .zero),
            reviewEventSource: ReviewStub(events: [])
        )
        await viewModel.load()

        #expect(viewModel.snapshot?.reviewPerformance == ReviewPerformance(), "read, and empty")
        #expect(viewModel.snapshot?.reviewPerformance != nil, "so it is NOT unavailable")
        #expect(viewModel.dataQuality.isReviewPerformanceAvailable)
    }

    @Test("Engagement activity alone leaves the empty state — through the real view model")
    func engagementOnlyHasData() async {
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(),
            profile: MockProfileService(latency: .zero),
            engagementSource: EngagementStub(activities: [.groupRevision])
        )
        await viewModel.load()

        #expect(viewModel.snapshot?.hasData == true)
        #expect(viewModel.showsEmpty == false, "one group revision is something to show")
        #expect(viewModel.snapshot?.itemsCompleted == 0, "a real zero — every other source loaded")
        #expect(
            viewModel.snapshot?.engagement
                == ProgressEngagement(summaryReviews: 0, groupRevisions: 1, educationalChats: 0)
        )
    }

    @Test("An unavailable engagement source stays unavailable — never a healthy zero")
    func unavailableEngagementStaysUnavailable() async {
        // (a) A source exists and throws.
        let broken = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 30)]),
            profile: MockProfileService(latency: .zero),
            engagementSource: EngagementStub(failure: AppError.server(reference: "engagement-failed"))
        )
        await broken.load()
        #expect(broken.error == nil, "the readable session still reaches the screen")
        #expect(broken.snapshot?.engagement == nil, "unknown …")
        #expect(broken.snapshot?.engagement != ProgressEngagement(), "… not zero")
        #expect(broken.dataQuality.isEngagementAvailable == false)

        // (b) No source is configured at all — the state the app is actually in today. The figure is
        // unavailable, but this is NOT a failure, so it must not gate the empty state or the notice.
        let unwired = model(
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 30)])
        )
        await unwired.load()
        #expect(unwired.snapshot?.engagement == nil)
        #expect(unwired.dataQuality.isEngagementAvailable, "not configured is not 'failed'")
        #expect(unwired.unavailableNotice == nil)
    }

    @Test("A review-source failure does not discard the figures other sources produced")
    func reviewFailureKeepsOtherFigures() async {
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan(minutes: 45)]),
            profile: MockProfileService(latency: .zero),
            reviewEventSource: ReviewStub(failure: AppError.server(reference: "review-failed"))
        )
        await viewModel.load()

        #expect(viewModel.error == nil, "a review failure alone must not throw the screen away")
        #expect(viewModel.snapshot?.minutesThisWeek == 45)
        #expect(viewModel.snapshot?.itemsCompleted == 1)
        #expect(viewModel.dataQuality.isStudyTimeAvailable)
        #expect(viewModel.dataQuality.isReviewPerformanceAvailable == false)
        #expect(viewModel.showsEmpty == false)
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

    // MARK: Achievement persistence failures (G12)

    /// A store that can be told to start failing — the partial failure a `try?` used to hide.
    private actor FlakyAchievementStore: AchievementStore {
        private var records: [EarnedAchievement]
        private var failing: Bool

        init(records: [EarnedAchievement] = [], failing: Bool = false) {
            self.records = records
            self.failing = failing
        }

        func setFailing(_ value: Bool) { failing = value }

        private func refusal() -> AppError { .server(reference: "achievement-store-failed") }

        func earned(for userID: String) async throws -> [EarnedAchievement] {
            if failing { throw refusal() }
            return records.filter { $0.userID == userID }
        }

        func award(_ achievement: EarnedAchievement) async throws -> Bool {
            if failing { throw refusal() }
            guard !records.contains(where: {
                $0.id == achievement.id && $0.userID == achievement.userID
            }) else { return false }
            records.append(achievement)
            return true
        }

        func delete(id: String, userID: String) async throws {
            if failing { throw refusal() }
            records.removeAll { $0.id == id && $0.userID == userID }
        }
    }

    private func sessionRule() -> Achievement {
        Achievement(id: "one-session", titleKey: "t", detailKey: "d", metric: .sessionsCompleted, threshold: 1)
    }

    @Test("A failed badge save is surfaced and nothing is claimed as stored")
    func failedAchievementSaveIsSurfaced() async {
        let store = FlakyAchievementStore(failing: true)
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan()]),
            profile: MockProfileService(latency: .zero),
            achievementStore: store,
            userID: "student"
        )
        viewModel.setAchievementRules([sessionRule()])
        await viewModel.load()

        #expect(viewModel.snapshot != nil, "the dashboard still loads")
        #expect(viewModel.achievementSaveFailed, "and reports that the save failed")
        #expect(viewModel.achievementSaveNotice == L10n.progressAchievementsSaveFailed.string,
                "in the catalogue's own words, never as success")
        #expect(viewModel.heldAchievementIDs.isEmpty, "and claims nothing as stored")
    }

    @Test("A failed save keeps what was already earned, and a later success clears the warning")
    func failedSaveKeepsHeldBadgesAndRecovers() async {
        let stored = EarnedAchievement(id: "one-session", userID: "student", earnedAt: .now, value: 1)
        let store = FlakyAchievementStore(records: [stored])
        let viewModel = ProgressDashboardViewModel(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(seededWith: [completedSessionPlan()]),
            profile: MockProfileService(latency: .zero),
            achievementStore: store,
            userID: "student"
        )
        viewModel.setAchievementRules([sessionRule()])

        await viewModel.load()
        #expect(viewModel.heldAchievementIDs == ["one-session"], "the stored badge is read back")
        #expect(viewModel.achievementSaveNotice == nil, "with nothing to warn about")

        await store.setFailing(true)
        await viewModel.load()
        #expect(viewModel.achievementSaveFailed, "a failing store is reported")
        #expect(viewModel.heldAchievementIDs == ["one-session"],
                "and what was already earned is not discarded")

        await store.setFailing(false)
        await viewModel.load()
        #expect(!viewModel.achievementSaveFailed, "the warning clears on the next successful save")
        #expect(viewModel.achievementSaveNotice == nil)
    }
}