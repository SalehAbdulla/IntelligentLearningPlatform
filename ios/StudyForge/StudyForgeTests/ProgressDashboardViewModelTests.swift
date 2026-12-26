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

    /// This test used to assert WHOLE-HOUR ROUNDING ("59 minutes reads 1 h"). That rule was removed
    /// on purpose — `StudyDuration` records why a duration must not be rounded — so the fact worth
    /// pinning now is the one that replaced it: every duration the dashboard prints comes from the
    /// one formatter, and it states the measured minutes. The wording itself is pinned in
    /// `StudyDurationTests`; here it is reached THROUGH the view model, so a second, ad-hoc duration
    /// string cannot grow in the dashboard beside the formatter.
    @Test("Every duration the dashboard prints comes from the one formatter, to the minute")
    func durationsComeFromOneFormatter() {
        let viewModel = model()

        #expect(viewModel.studyTime(0) == "0m")
        #expect(viewModel.studyTime(59) == "59m")
        #expect(viewModel.studyTime(90) == "1h 30m")
        #expect(viewModel.studyTime(180) == "3h")
        #expect(viewModel.studyTime(90) == StudyDuration.text(fromMinutes: 90))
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

    @Test("The study tools copy comes from the catalogue too")
    func studyToolsCopyIsLocalised() {
        let viewModel = model()

        #expect(viewModel.tabPlanTitle == L10n.progressTabPlan.string)
        #expect(viewModel.tabStudyToolsTitle == L10n.progressTabStudyTools.string)
        #expect(viewModel.quizzesHeading == L10n.quizTitle.string, "the quiz feature's own word")
        #expect(viewModel.studyTakenLabel == L10n.progressStudyTaken.string)
        #expect(viewModel.studyAccuracyLabel == L10n.progressStudyAccuracy.string)
        #expect(viewModel.toolFlashcardsLabel == L10n.progressToolFlashcards.string)
        #expect(viewModel.toolSpacedRepetitionLabel == L10n.progressToolSpacedRepetition.string)
        #expect(viewModel.toolActiveRecallLabel == L10n.progressToolActiveRecall.string)
        #expect(viewModel.toolSummariesLabel == L10n.progressToolSummaries.string)
        #expect(L10n.progressCardsMasteredValue.string(1, 2) == "1 of 2 mastered",
                "the flashcards row's own formatter, used instead of progress.cardsValue")
    }

    // MARK: - Study tools tiles

    private func makeQuiz(attempts: [QuizAttempt]) -> Quiz {
        Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [
                QuizQuestion(
                    id: "a", stem: "s", options: ["a", "b", "c", "d"], correctOptionIndex: 0,
                    explanation: "e", topic: "keys",
                    provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high)
                )
            ],
            attempts: attempts
        )
    }

    @Test("The quiz tiles count attempts and report pooled accuracy")
    func studyToolsQuizTiles() async {
        // One attempt, two responses, one right: pooled accuracy is 50%, and one attempt is one
        // "taken" — the count is of attempts, not of quizzes.
        let quiz = makeQuiz(attempts: [
            QuizAttempt(responses: [
                QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true),
                QuizResponse(questionId: "a", selectedOptionIndex: 1, isCorrect: false),
            ])
        ])

        let viewModel = model(quizzes: InMemoryQuizStore(seededWith: [quiz]))
        await viewModel.load()

        #expect(viewModel.studyTakenValue == "1")
        #expect(viewModel.studyAccuracyValue == "50%")
        #expect(viewModel.studyAccuracyValue == L10n.progressMasteryValue.string(50))
    }

    @Test("With no quizzes at all both tiles say Not available, not zero and zero percent")
    func studyToolsQuizTilesEmpty() async {
        // "0 taken, 0% accuracy" reads as a poor result rather than an empty history — and accuracy
        // is 0 for zero responses only because `quizStatistics.accuracy` divides by max(1, ...).
        // Both tiles state the absence instead, the same way the plan ring does for a missing plan.
        let viewModel = model()
        await viewModel.load()

        #expect(viewModel.studyTakenValue == L10n.progressNotAvailable.string)
        #expect(viewModel.studyAccuracyValue == L10n.progressNotAvailable.string)
        #expect(viewModel.studyTakenValue != "0")
        #expect(viewModel.studyAccuracyValue != "0%")
    }

    @Test("The flashcards row shows mastered of total, and is unavailable with no decks")
    func studyToolsFlashcardsRow() async {
        let card = Flashcard(
            front: "f", back: "b",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: 60, dueAt: Date(), reps: 3)
        )
        let young = Flashcard(
            front: "f2", back: "b2",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: 3, dueAt: Date(), reps: 1)
        )

        let withDecks = model(decks: InMemoryDeckStore(seededWith: [
            Deck(title: "D", cards: [card, young])
        ]))
        await withDecks.load()
        #expect(withDecks.flashcardsValue == L10n.progressCardsMasteredValue.string(1, 2),
                "1 of 2 mastered, from its own key")

        let withoutDecks = model()
        await withoutDecks.load()
        #expect(withoutDecks.flashcardsValue == nil, "no cards means Not available, not 0 of 0")
    }

    @Test("The mastery tile's caption names what the ratio counts")
    func cardsCaptionNamesCards() {
        let viewModel = model()

        // "3 of 10 cards", not a bare "3 of 10": the caption sits under a percentage, and a ratio
        // with no noun reads as a second percentage.
        #expect(viewModel.cardsValue(3, 10) == "3 of 10 cards")
    }

    @Test("The spaced repetition row counts due cards, shows a real zero, and is unavailable with no decks")
    func studyToolsSpacedRepetitionRow() async {
        let overdue = Flashcard(
            front: "f", back: "b",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: 6, dueAt: Date().addingTimeInterval(-60 * 60), reps: 2)
        )
        let alsoOverdue = Flashcard(
            front: "f2", back: "b2",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: 0, dueAt: Date().addingTimeInterval(-60), reps: 0)
        )
        let scheduledAhead = Flashcard(
            front: "f3", back: "b3",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(interval: 30, dueAt: Date().addingTimeInterval(60 * 60 * 24), reps: 3)
        )

        // Two cards are at or past their due date; one is scheduled for tomorrow.
        let withDue = model(decks: InMemoryDeckStore(seededWith: [
            Deck(title: "D", cards: [overdue, alsoOverdue, scheduledAhead])
        ]))
        await withDue.load()
        #expect(withDue.spacedRepetitionValue == L10n.progressCardsDueValue.string(2))
        #expect(withDue.spacedRepetitionValue == "2 due")

        // Cards exist and none are due: a genuine "0 due", not "Not available".
        let noneDue = model(decks: InMemoryDeckStore(seededWith: [
            Deck(title: "D", cards: [scheduledAhead])
        ]))
        await noneDue.load()
        #expect(noneDue.spacedRepetitionValue == L10n.progressCardsDueValue.string(0))
        #expect(noneDue.spacedRepetitionValue == "0 due")

        // No decks at all: the row says Not available, like the Flashcards row beside it.
        let withoutDecks = model()
        await withoutDecks.load()
        #expect(withoutDecks.spacedRepetitionValue == nil)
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

    // MARK: Subject split, quiz scores and the due schedule

    @Test("The subject row states the four counts as one sentence")
    func subjectBreakdownCopy() {
        let subject = SubjectProgress(
            subject: "Maths",
            completedSessions: 4,
            totalSessions: 10,
            minutesStudied: 180,
            skippedSessions: 1,
            missedSessions: 2,
            upcomingSessions: 3
        )

        // Asserted literally because this IS the sentence the design specifies, and a placeholder
        // swapped here would still be a real defect on the screen. The studied time is part of that
        // sentence — the key ends "· %@ studied" — and this fixture's 180 minutes is the catalogue's
        // "3h" shape, so the whole line is stated here rather than only its first four counts.
        #expect(
            model().subjectBreakdown(subject)
                == "4 done, 1 skipped, 2 missed, 3 upcoming · 3h studied"
        )
    }

    @Test("A subject with no sessions says so instead of printing 0 percent")
    func subjectWithoutSessionsSpeaks() {
        let databases = SubjectProgress(
            subject: "Databases",
            completedSessions: 0,
            totalSessions: 0,
            minutesStudied: 0,
            skippedSessions: 0,
            missedSessions: 0,
            upcomingSessions: 0
        )
        let viewModel = model()

        #expect(databases.hasSessions == false, "the plan never gave this subject a session")
        #expect(viewModel.subjectPercentText(databases) == nil, "never a 0% for a subject with no plan")
        #expect(viewModel.subjectBreakdown(databases) == nil, "nothing to break down")
        #expect(viewModel.noSessionsTitle == "No sessions yet")
        #expect(viewModel.noSessionsTitle == L10n.progressNoSessions.string)
        // The row is ONE element whose sentence names the subject, so VoiceOver does not read the
        // name and the note as two unrelated fragments.
        #expect(viewModel.subjectAccessibilityLabel(databases) == "Databases, no sessions yet",
                "sounds like: Databases, no sessions yet")
    }

    @Test("One planned session still reads 0 percent and a breakdown: it is tracked, not empty")
    func subjectWithSessionsKeepsZeroPercent() {
        let maths = SubjectProgress(
            subject: "Maths",
            completedSessions: 0,
            totalSessions: 1,
            minutesStudied: 0,
            skippedSessions: 0,
            missedSessions: 0,
            upcomingSessions: 1
        )
        let viewModel = model()

        #expect(maths.hasSessions, "there IS a session, so the row is a real 0%")
        #expect(viewModel.subjectPercentText(maths) == "0%", "a real zero about a real plan")
        #expect(
            viewModel.subjectBreakdown(maths)?.hasPrefix("0 done, 0 skipped, 0 missed, 1 upcoming") == true,
            "the row still explains itself"
        )
        #expect(viewModel.subjectAccessibilityLabel(maths) == nil,
                "a tracked row's own children already read correctly together")
    }

    @Test("No quiz attempts reads 'Not available' for the best score and the last three")
    func noAttemptsIsNotAvailable() async {
        let viewModel = model()
        await viewModel.load()

        // Absence, not "0%": the same rule the Taken and Accuracy tiles already follow.
        #expect(viewModel.studyBestValue == viewModel.notAvailableTitle)
        #expect(viewModel.studyRecentValue == viewModel.notAvailableTitle)
    }

    @Test("One attempt makes the best score and the recent list real numbers")
    func bestAndRecentFromAnAttempt() async {
        let responses = (0..<10).map { index in
            QuizResponse(questionId: "q\(index)", selectedOptionIndex: 0, isCorrect: index < 8)
        }
        let quiz = Quiz(
            title: "Q",
            questionType: .mixed,
            questions: [],
            attempts: [QuizAttempt(responses: responses)]
        )
        let viewModel = model(quizzes: InMemoryQuizStore(seededWith: [quiz]))
        await viewModel.load()

        #expect(viewModel.studyBestValue == L10n.progressMasteryValue.string(80))
        #expect(viewModel.studyRecentValue == L10n.progressMasteryValue.string(80))
    }

    @Test("With no cards the spaced-repetition breakdown is absent, so the row stays one line")
    func spacedBreakdownNeedsCards() async {
        let viewModel = model()
        await viewModel.load()

        #expect(viewModel.spacedRepetitionValue == nil)
        #expect(viewModel.spacedRepetitionBreakdown == nil)
    }
}