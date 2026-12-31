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
        profile: any ProfileService = MockProfileService(latency: .zero),
        summaries: (any SummaryStore)? = nil,
        coach: (any CoachStore)? = nil
    ) -> ProgressDashboardViewModel {
        ProgressDashboardViewModel(
            materials: materials, decks: decks, quizzes: quizzes,
            studyPlans: studyPlans, profile: profile,
            summaries: summaries, coach: coach
        )
    }

    /// A card carrying only the SM-2 history the Active recall row reads.
    private func card(reps: Int, lapses: Int) -> Flashcard {
        Flashcard(
            front: "f", back: "b",
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            sr: SpacedRepetitionState(reps: reps, lapses: lapses)
        )
    }

    private func summary(_ title: String) -> Summary {
        Summary(
            title: title,
            length: .standard,
            style: .bullets,
            language: .english,
            tldr: "t",
            keyPoints: ["k"],
            glossary: [],
            provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high),
            tier: .onDevice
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

        #expect(viewModel.tabStudyToolsTitle == L10n.progressTabStudyTools.string)
        #expect(viewModel.quizzesHeading == L10n.quizTitle.string, "the quiz feature's own word")
        #expect(viewModel.studyTakenLabel == L10n.progressStudyTaken.string)
        #expect(viewModel.studyAccuracyLabel == L10n.progressStudyAccuracy.string)
        #expect(viewModel.toolFlashcardsLabel == L10n.progressToolFlashcards.string)
        #expect(viewModel.toolSpacedRepetitionLabel == L10n.progressToolSpacedRepetition.string)

        // The two sentences the no-data states now use, one per place they appear.
        #expect(viewModel.quizzesEmptyTitle == L10n.progressNoQuizzes.string)
        #expect(viewModel.quizTopicsEmptyTitle == L10n.progressQuizTopicsEmpty.string)
        #expect(L10n.progressCardsMasteredValue.string(1, 2) == "1 of 2 mastered",
                "the flashcards row's own formatter, used instead of progress.cardsValue")
    }

    @Test("With no quizzes at all the card says so once, and the tiles never render")
    func noQuizzesIsOneSentence() async {
        let viewModel = model()
        await viewModel.load()

        // The view draws the tiles only when this is true, so the four "Not available" values below
        // can never be shown together — the card states "No quizzes yet" instead.
        #expect(viewModel.hasQuizAttempts == false)
        #expect(viewModel.quizzesEmptyTitle == "No quizzes yet")

        let withAttempts = model(quizzes: InMemoryQuizStore(seededWith: [
            makeQuiz(attempts: [QuizAttempt(responses: [
                QuizResponse(questionId: "a", selectedOptionIndex: 0, isCorrect: true),
            ])])
        ]))
        await withAttempts.load()
        #expect(withAttempts.hasQuizAttempts)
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
        // swapped here would still be a real defect on the screen. The PLANNED time is part of that
        // sentence — the key ends "· %@ planned" — and this fixture's 180 minutes is the catalogue's
        // "3h" shape, so the whole line is stated here rather than only its first four counts.
        #expect(
            model().subjectBreakdown(subject)
                == "4 done, 1 skipped, 2 missed, 3 upcoming · 3h planned"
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

    // MARK: The four counted Study tools rows

    @Test("Study tools counts come from the stores, never from a stored total")
    func toolCountsFromStores() async {
        let coach = InMemoryCoachStore(threads: [
            CoachThread(title: "Derivatives", messages: [
                .question("What is a derivative?"),
                CoachMessage(role: .coach, text: "A rate of change.", isGrounded: true),
                .question("And an integral?"),
            ]),
            CoachThread(title: "Limits", messages: [.question("What is a limit?")]),
        ])

        let viewModel = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture 1", source: .text, text: "body"),
                Material(title: "Lecture 2", source: .text, text: "body"),
                Material(title: "Lecture 3", source: .text, text: "body"),
            ]),
            summaries: InMemorySummaryStore(seededWith: [summary("One"), summary("Two")]),
            coach: coach
        )
        await viewModel.loadToolCounts()

        #expect(viewModel.toolCounts?.summariesSaved == 2)
        // Three student turns. The coach's one answer is an answer, not a question, so counting
        // every message would overstate the figure.
        #expect(viewModel.toolCounts?.coachQuestions == 3)
        #expect(viewModel.toolCounts?.materials == 3)

        #expect(viewModel.summariesSavedValue == L10n.progressSummariesSavedValue.string(2))
        #expect(viewModel.companionQuestionsValue == L10n.progressCompanionAskedValue.string(3))
        #expect(viewModel.materialsHeldValue == L10n.progressMaterialsValue.string(3))
    }

    @Test("A zero count reads None yet, never a printed 0")
    func zeroCountsReadNoneYet() async {
        let viewModel = model()
        await viewModel.load()
        await viewModel.loadToolCounts()

        let noneYet = L10n.progressToolNoneYet.string
        #expect(viewModel.activeRecallValue == noneYet)
        #expect(viewModel.summariesSavedValue == noneYet)
        #expect(viewModel.companionQuestionsValue == noneYet)
        #expect(viewModel.materialsHeldValue == noneYet)
        // Nothing to explain, so the Active recall row stays one clean line.
        #expect(viewModel.activeRecallDetail == nil)
    }

    @Test("Active recall reports cards remembered and times forgotten")
    func activeRecallNumbers() async {
        let decks = InMemoryDeckStore(seededWith: [
            Deck(title: "D", cards: [
                card(reps: 2, lapses: 0),
                card(reps: 1, lapses: 4),
                // Never reviewed, so not recalled.
                card(reps: 0, lapses: 0),
            ])
        ])
        let viewModel = model(decks: decks)
        await viewModel.load()

        #expect(viewModel.snapshot?.cardsRecalled == 2)
        #expect(viewModel.activeRecallValue == L10n.progressRecallValue.string(2))
        #expect(viewModel.activeRecallDetail == L10n.progressRecallForgotten.string(4))
    }

    @Test("Reviewed cards that were never forgotten say so in words, not as a 0")
    func activeRecallNeverForgotten() async {
        let decks = InMemoryDeckStore(seededWith: [
            Deck(title: "D", cards: [card(reps: 3, lapses: 0)])
        ])
        let viewModel = model(decks: decks)
        await viewModel.load()

        #expect(viewModel.activeRecallValue == L10n.progressRecallValue.string(1))
        #expect(viewModel.activeRecallDetail == L10n.progressRecallNeverForgotten.string)
    }

    @Test("An unread count is absent rather than None yet, so no absence is invented")
    func unreadCountsStayEmpty() async {
        let viewModel = model()
        await viewModel.load()

        // `loadToolCounts()` has not run: the rows hold no value, which is not the same claim as
        // "the student has none".
        #expect(viewModel.toolCounts == nil)
        #expect(viewModel.summariesSavedValue == nil)
        #expect(viewModel.companionQuestionsValue == nil)
        #expect(viewModel.materialsHeldValue == nil)
    }

    // MARK: Singular counts

    @Test("One material reads 1 item, not 1 items")
    func oneMaterialIsSingular() async {
        let viewModel = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture 1", source: .text, text: "body"),
            ])
        )
        await viewModel.loadToolCounts()

        #expect(viewModel.toolCounts?.materials == 1)
        #expect(viewModel.materialsHeldValue == L10n.progressMaterialsValueOne.string)
        #expect(viewModel.materialsHeldValue == "1 item")

        // Two is a count again, and takes the plural key it always did.
        let two = model(
            materials: InMemoryMaterialStore(seededWith: [
                Material(title: "Lecture 1", source: .text, text: "body"),
                Material(title: "Lecture 2", source: .text, text: "body"),
            ])
        )
        await two.loadToolCounts()
        #expect(two.materialsHeldValue == L10n.progressMaterialsValue.string(2))
        #expect(two.materialsHeldValue == "2 items")
    }

    @Test("A deck forgotten once reads 1 time, not 1 times")
    func oneLapseIsSingular() {
        let viewModel = model()

        #expect(viewModel.forgottenLine(1) == L10n.progressForgottenCountOne.string)
        #expect(viewModel.forgottenLine(1) == "Forgotten 1 time")
        #expect(viewModel.forgottenLine(4) == L10n.progressForgottenCount.string(4))
        #expect(viewModel.forgottenLine(0) == L10n.progressForgottenCount.string(0))
    }

    // MARK: This week's activity (the chart)

    /// A snapshot whose one completed session sits on `now`, so it lands in the current week whatever
    /// day the suite runs on. The same fixture the goal-copy tests use.
    private func weekSnapshot(minutes: Int) -> ProgressSnapshot {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        return ProgressCalculator.snapshot(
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
                now: now
            )
        )
    }

    @Test("The activity card has a title, and says No activity yet instead of an empty plot")
    func activityChartStates() {
        let viewModel = model()

        #expect(viewModel.activityChartTitle == L10n.progressWeeklyHeading.string)
        #expect(viewModel.noWeeklyActivityTitle == L10n.progressWeekNoActivity.string)

        #expect(viewModel.hasWeeklyActivity(weekSnapshot(minutes: 45)))
        #expect(viewModel.hasWeeklyActivity(weekSnapshot(minutes: 0)) == false)
    }

    @Test("The chart reads as one sentence naming each day and the week's total")
    func activityChartAccessibilityLabel() {
        let viewModel = model()
        let snapshot = weekSnapshot(minutes: 45)
        let label = viewModel.weeklyActivityAccessibilityLabel(snapshot)

        // The frame comes from the catalogue, the weekdays from the system formatter and the durations
        // from the one duration formatter the screen uses — so nothing here can drift from the marks.
        #expect(label.hasPrefix("This week's activity:"))
        #expect(label.contains(viewModel.studyTime(45)), "the day that was studied")
        #expect(label.contains(viewModel.studyTime(0)), "the days that were not")
        #expect(label.contains(snapshot.weeklyActivity.first?.day.formatted(.dateTime.weekday(.wide)) ?? "\u{0}"))
        #expect(label.hasSuffix(viewModel.studyTime(snapshot.minutesThisWeek) + "."))
    }

    // MARK: My work: the counted cards, the filter and the two breakdown lists

    /// A quiz with four questions in one topic, and one attempt answering three of them correctly.
    private func quizAttemptingFour() -> Quiz {
        let questions = (0..<4).map { index in
            QuizQuestion(
                id: "q\(index)", stem: "s", options: ["a", "b", "c", "d"], correctOptionIndex: 0,
                explanation: "e", topic: "keys",
                provenance: AIProvenance(materialId: "m", pageNumbers: [], confidence: .high)
            )
        }
        let attempt = QuizAttempt(responses: [
            QuizResponse(questionId: "q0", selectedOptionIndex: 0, isCorrect: true),
            QuizResponse(questionId: "q1", selectedOptionIndex: 0, isCorrect: true),
            QuizResponse(questionId: "q2", selectedOptionIndex: 0, isCorrect: true),
            QuizResponse(questionId: "q3", selectedOptionIndex: 1, isCorrect: false),
        ])
        return Quiz(title: "Q", questionType: .mixed, questions: questions, attempts: [attempt])
    }

    @Test("The three cards count the contributions by kind")
    func workCountsByKind() async {
        let viewModel = model(
            decks: InMemoryDeckStore(seededWith: [Deck(title: "D", cards: [])]),
            quizzes: InMemoryQuizStore(seededWith: [quizAttemptingFour()]),
            summaries: InMemorySummaryStore(seededWith: [summary("One"), summary("Two")])
        )
        await viewModel.loadContributions()

        #expect(viewModel.contributionCount(.summary) == 2)
        #expect(viewModel.contributionCount(.deck) == 1)
        #expect(viewModel.contributionCount(.quizAttempt) == 1)

        // The cards count the SAME list the rows come from: a card cannot promise a row that is
        // not in the list below it.
        #expect(
            viewModel.contributionCount(.summary)
                == (viewModel.contributions ?? []).filter { $0.kind == .summary }.count
        )
    }

    @Test("Tapping a kind filters the list, and tapping it again shows everything")
    func workFilterToggles() async {
        let viewModel = model(
            decks: InMemoryDeckStore(seededWith: [Deck(title: "D", cards: [])]),
            summaries: InMemorySummaryStore(seededWith: [summary("One")])
        )
        await viewModel.loadContributions()

        #expect(viewModel.contributionFilter == nil)
        #expect(viewModel.visibleContributionMonths == viewModel.contributionMonths)

        viewModel.toggleContributionFilter(.deck)
        #expect(viewModel.contributionFilter == .deck)
        let kinds = viewModel.visibleContributionMonths
            .flatMap { $0.courses.flatMap(\.items) }
            .map(\.kind)
        #expect(kinds == [.deck], "only the deck's row survives the filter")

        viewModel.toggleContributionFilter(.deck)
        #expect(viewModel.contributionFilter == nil, "tapping the same card clears the filter")
        #expect(viewModel.visibleContributionMonths == viewModel.contributionMonths)
    }

    @Test("A filter with nothing in it asks for a sentence, not an empty list")
    func workFilterEmpty() async {
        let viewModel = model(summaries: InMemorySummaryStore(seededWith: [summary("One")]))
        await viewModel.loadContributions()

        viewModel.toggleContributionFilter(.quizAttempt)

        #expect(viewModel.contributionCount(.quizAttempt) == 0)
        #expect(viewModel.visibleContributionMonths.isEmpty)
        #expect(viewModel.showsContributionFilterEmpty)
        #expect(viewModel.contributionFilterEmptyTitle == L10n.progressMyWorkFilterEmpty.string)

        viewModel.toggleContributionFilter(.quizAttempt)
        #expect(viewModel.showsContributionFilterEmpty == false, "no filter, so no empty-filter sentence")
    }

    @Test("A quiz row carries its own correct and total and reads 3 of 4 correct")
    func quizRowCarriesItsCounts() async throws {
        let viewModel = model(quizzes: InMemoryQuizStore(seededWith: [quizAttemptingFour()]))
        await viewModel.loadContributions()

        let row = try #require(viewModel.quizTopicRows.first)
        #expect(row.topic == "keys")
        #expect(row.correct == 3)
        #expect(row.total == 4)
        #expect(row.line == "3 of 4 correct")
        #expect(row.line == L10n.progressQuizCorrectOfTotal.string(3, 4))
        #expect(row.fraction == 0.75, "the bar is drawn from the same two figures as the sentence")
    }

    @Test("A forgotten row carries its count, and only a positive count is a failure")
    func forgottenRowCounts() async {
        let decks = InMemoryDeckStore(seededWith: [
            Deck(title: "Lapses", cards: [card(reps: 1, lapses: 3)]),
            Deck(title: "Clean", cards: [card(reps: 2, lapses: 0)]),
        ])
        let viewModel = model(decks: decks)
        await viewModel.loadContributions()

        let lapsed = viewModel.deckForgottenRows.first { $0.title == "Lapses" }
        #expect(lapsed?.count == 3)
        #expect(lapsed?.isForgotten == true)
        #expect(lapsed?.line == "Forgotten 3 times")
        #expect(lapsed?.line == L10n.progressForgottenCount.string(3))

        // A clean deck is NOT on the list at all: the panel now reports only decks that actually
        // lost a card, so "nothing forgotten" is one sentence rather than a column of zeroes.
        #expect(viewModel.deckForgottenRows.contains { $0.title == "Clean" } == false)
        #expect(viewModel.deckForgottenRows.count == 1)
        #expect(viewModel.forgottenLine(2) == "Forgotten 2 times")
    }

    @Test("The My work copy and each kind's name come from the catalogue")
    func workCopyIsLocalised() {
        let viewModel = model()

        #expect(viewModel.contributionsTitle == L10n.progressGridMyWork.string)
        #expect(viewModel.contributionsTitle == "My work")
        #expect(viewModel.workSubtitle == L10n.progressMyWorkSubtitle.string)
        #expect(viewModel.contributionFilterEmptyTitle == L10n.progressMyWorkFilterEmpty.string)
        #expect(viewModel.contributionTypeName(.summary) == L10n.progressWorkSummaries.string)
        #expect(viewModel.contributionTypeName(.deck) == L10n.progressWorkDecks.string)
        #expect(viewModel.contributionTypeName(.quizAttempt) == L10n.progressWorkQuizAttempts.string)

        let item = Contribution(
            id: "x",
            kind: .deck,
            title: "T",
            course: ContributionLog.noCourse,
            date: Date(timeIntervalSince1970: 1_800_000_000)
        )
        #expect(
            viewModel.contributionMetaText(item)
                == "\(L10n.progressWorkDecks.string) \u{00B7} \(viewModel.contributionDateText(item))"
        )

        // The two lists under the panel were renamed; their keys carry the new names.
        #expect(viewModel.quizTopicsTitle == "Quiz results by topic")
        #expect(viewModel.deckForgottenTitle == "Forgotten cards by deck")
        // And an empty list says so in words rather than printing nothing.
        #expect(viewModel.noDeckForgottenTitle == "None forgotten")
    }
}