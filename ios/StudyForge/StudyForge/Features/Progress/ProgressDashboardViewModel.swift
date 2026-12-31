//
//  ProgressDashboardViewModel.swift
//  StudyForge
//
//  Presentation logic for F07 — gathers what the student already has from every store, then hands it
//  to `ProgressCalculator` and shows the result.
//
//  WHY IT READS EVERY STORE
//  ------------------------
//  There is no aggregation job yet (see `ProgressSnapshot`), so the dashboard IS the aggregation:
//  it assembles the inputs the calculator needs. The five reads are local and small, and running
//  them together means the screen's loading state is one round trip rather than five.
//

import Foundation

@MainActor
@Observable
final class ProgressDashboardViewModel {

    private(set) var state: LoadState<ProgressSnapshot> = .idle

    /// The hours a week the current plan schedules, or `nil` when the student has no plan.
    ///
    /// Read in `load()` alongside the snapshot, and used for exactly one thing: the secondary note
    /// comparing the plan's hours with the goal the student chose.
    private(set) var planWeeklyHours: Int?

    private let materials: any MaterialStore
    private let decks: any DeckStore
    private let quizzes: any QuizStore
    private let studyPlans: any StudyPlanStore
    private let profile: any ProfileService

    /// The ONE clock the Progress screen reads.
    ///
    /// Injected rather than read inline so the snapshot, the export report and the "next session"
    /// rows all describe the same moment, and so a test can pin that moment. This is the only place
    /// in F07 that asks the device what time it is.
    private let clock: () -> Date

    /// The calendar every date on this screen is computed with — again, one value, injected.
    let calendar: Calendar

    private let summaries: (any SummaryStore)?

    /// The coach conversations, when the caller holds the store.
    ///
    /// Optional for the same reason `summaries` is: every existing caller keeps compiling, and a
    /// caller that does not pass it gets a Study companion row reading "None yet" rather than an
    /// invented figure.
    private let coach: (any CoachStore)?

    /// The Study tools card's store-backed counts — summaries saved, questions asked, materials
    /// held.
    ///
    /// `nil` until `loadToolCounts()` has read the stores, which is a different fact from three
    /// zeros: "not read yet" leaves the row's value slot empty, while a zero is a real answer the
    /// row states as "None yet".
    ///
    /// The deck-derived figures are deliberately NOT here: Active recall travels in the snapshot
    /// (`cardsRecalled` / `cardLapses`), so it is read in the same calculator pass as the rest of
    /// the dashboard's card numbers and cannot disagree with them.
    private(set) var toolCounts: StudyToolCounts?

    /// "Your contributions", grouped by month then course. Derived on load; never stored.
    private(set) var contributionMonths: [ContributionMonthGroup] = []

    /// Every contribution, newest first — the flat list behind `contributionMonths`, and the one the
    /// export report prints.
    ///
    /// `nil` until `loadContributions()` has read the stores, which is a different fact from an empty
    /// list: "not read yet" leaves the report's section out, while an empty list is a real answer the
    /// report states in words. Handing the report `[]` before the load has run would be a claim about
    /// stores nobody opened.
    private(set) var contributions: [Contribution]?

    /// Which kind "My work" is filtered to, or `nil` for every kind.
    ///
    /// Presentation state, but it decides WHICH derived rows are drawn, so it lives beside the
    /// derivation: the counts, the filtered months and the sentence for an empty filter then cannot
    /// disagree about what the student tapped.
    private(set) var contributionFilter: Contribution.Kind?

    /// Correct and wrong per quiz topic, from the attempt each quiz last recorded.
    private(set) var quizTopicRows: [QuizTopicRow] = []

    /// "Forgotten N times" per deck, from the cards' SM-2 lapse counts — the only failure figure the
    /// stored data supports, because no per-card correct/wrong is recorded.
    private(set) var deckForgottenRows: [DeckForgottenRow] = []

    struct QuizTopicRow: Identifiable, Equatable {
        let id: String
        let quizTitle: String
        let topic: String
        /// Answered correctly, and asked, for this topic in the attempt the row describes.
        ///
        /// Carried as numbers and not only as the finished sentence, so the row's green/red bar is
        /// drawn from the same two figures the sentence prints rather than from a re-derived share.
        let correct: Int
        let total: Int
        let line: String

        /// The share answered correctly, for the bar. Guarded so a topic with no questions in the
        /// attempt cannot divide by zero.
        var fraction: Double {
            total > 0 ? Double(correct) / Double(total) : 0
        }
    }

    struct DeckForgottenRow: Identifiable, Equatable {
        let id: String
        let title: String
        /// SM-2 lapses summed across the deck's cards. Zero is a real answer: nothing was forgotten.
        let count: Int
        let line: String

        /// Whether the row states a failure. Only a positive count turns the line red — a deck that
        /// has never lost a card is not a warning, so its zero stays in the secondary ink.
        var isForgotten: Bool { count > 0 }
    }

    /// The three counts the Study tools card cannot get from the snapshot, because they come from
    /// stores read with `async` rather than from the calculator's pure inputs.
    struct StudyToolCounts: Equatable {
        /// Summaries currently in `SummaryStore`.
        var summariesSaved = 0
        /// Questions the student asked — student turns across every coach thread.
        var coachQuestions = 0
        /// Items in `MaterialStore`.
        var materials = 0
    }

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        summaries: (any SummaryStore)? = nil,
        coach: (any CoachStore)? = nil,
        clock: @escaping () -> Date = { Date() },
        calendar: Calendar = .current
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.profile = profile
        self.summaries = summaries
        self.coach = coach
        self.clock = clock
        self.calendar = calendar
    }

    /// Now, from the injected clock. Used by the export report, which must print the same period the
    /// snapshot was built for.
    var currentDate: Date { clock() }

    // MARK: Derived

    var snapshot: ProgressSnapshot? { state.value }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// True only when the stores loaded but there is genuinely nothing to show.
    var showsEmpty: Bool { state.value?.hasData == false }

    // MARK: Contributions

    /// Loads "Your contributions" alongside the snapshot.
    ///
    /// Separate from `load()` on purpose: the list is independent of the metrics, so a summary store
    /// that cannot be read leaves the dashboard's numbers intact rather than blanking the screen.
    /// Nothing is persisted — every row is an artefact that already exists (see `ContributionLog`).
    func loadContributions() async {
        let summaryList = (try? await summaries?.all()) ?? []
        let deckList = (try? await decks.all()) ?? []
        let quizList = (try? await quizzes.all()) ?? []
        let materialList = (try? await materials.all()) ?? []

        let created = ContributionLog.all(
            summaries: summaryList,
            decks: deckList,
            quizzes: quizList,
            materials: materialList
        )

        // Kept flat as well as grouped: the screen wants the months, the export report wants one row
        // per artefact, and both come from this ONE derivation so the two cannot disagree.
        contributions = created
        contributionMonths = ContributionLog.byMonth(created, calendar: calendar)

        // The two per-artefact breakdowns. Both come straight from the stores — no stored totals.
        quizTopicRows = quizList.flatMap { quiz in
            ContributionLog.topicScores(for: quiz).map { score in
                QuizTopicRow(
                    id: "\(quiz.id):\(score.topic)",
                    quizTitle: quiz.title,
                    topic: score.topic,
                    correct: score.correct,
                    total: score.total,
                    line: topicLine(score)
                )
            }
        }

        deckForgottenRows = deckList.compactMap { deck -> DeckForgottenRow? in
            let forgotten = ContributionLog.forgottenCount(deck)
            // Only a deck that actually LOST a card belongs on this list. A clean deck's zero is an
            // answer the row already gave by not being there; listing every deck with a "0" made a
            // list of what went wrong read mostly as a list of what did not.
            guard forgotten > 0 else { return nil }
            return DeckForgottenRow(
                id: deck.id,
                title: deck.title,
                count: forgotten,
                line: forgottenLine(forgotten)
            )
        }
    }

    var hasContributions: Bool { !contributionMonths.isEmpty }
    /// "My work" — the section's own name, the one the dashboard grid's button already wears, so the
    /// screen and the button that opens it cannot drift apart. The export report keeps its own
    /// "Your contributions" heading (`progress.contributions`), which names the printed section.
    var contributionsTitle: String { L10n.progressGridMyWork.string }
    var contributionsEmptyTitle: String { L10n.progressContributionsEmpty.string }

    /// The one line under the title that says what the cards do.
    var workSubtitle: String { L10n.progressMyWorkSubtitle.string }
    /// What the list says when the selected kind has nothing in it.
    var contributionFilterEmptyTitle: String { L10n.progressMyWorkFilterEmpty.string }

    // MARK: The My work filter

    /// Tapping the selected card again returns the list to every kind.
    func toggleContributionFilter(_ kind: Contribution.Kind) {
        contributionFilter = contributionFilter == kind ? nil : kind
    }

    /// How many artefacts of each kind the student has made — the three cards' figures.
    ///
    /// Counted from the SAME flat list the rows come from, so a card can never promise rows the list
    /// below it does not hold, and no second tally can drift from the first.
    func contributionCount(_ kind: Contribution.Kind) -> Int {
        (contributions ?? []).filter { $0.kind == kind }.count
    }

    /// The months the screen draws: every month, or only those holding the selected kind.
    ///
    /// Re-derived through the same `ContributionLog.byMonth` the unfiltered list uses, so filtering
    /// changes which rows appear and nothing about their order.
    var visibleContributionMonths: [ContributionMonthGroup] {
        guard let contributionFilter else { return contributionMonths }
        return ContributionLog.byMonth(
            (contributions ?? []).filter { $0.kind == contributionFilter },
            calendar: calendar
        )
    }

    /// True when a filter is on and that kind holds nothing — the state that needs a sentence rather
    /// than a panel with only its cards in it.
    var showsContributionFilterEmpty: Bool {
        contributionFilter != nil && visibleContributionMonths.isEmpty
    }

    /// The three kinds' names, as both the cards and the rows print them.
    func contributionTypeName(_ kind: Contribution.Kind) -> String {
        switch kind {
        case .summary:     L10n.progressWorkSummaries.string
        case .deck:        L10n.progressWorkDecks.string
        case .quizAttempt: L10n.progressWorkQuizAttempts.string
        }
    }

    /// A row's second line: "<type> · <date>".
    func contributionMetaText(_ item: Contribution) -> String {
        "\(contributionTypeName(item.kind)) · \(contributionDateText(item))"
    }

    /// A month's heading, in the screen's own locale.
    func monthTitle(_ month: Date) -> String {
        month.formatted(.dateTime.month(.wide).year())
    }

    /// One contribution's second line: when it was made.
    func contributionDateText(_ item: Contribution) -> String {
        item.date.formatted(date: .abbreviated, time: .omitted)
    }

    /// "Forgotten 4 times" for a deck — the failure count the stored SM-2 state supports.
    /// "Forgotten 4 times" for a deck — the failure count the stored SM-2 state supports.
    ///
    /// A count of exactly one takes the singular key: "Forgotten 1 times" is the kind of sentence that
    /// makes a screen look unfinished.
    func forgottenLine(_ count: Int) -> String {
        count == 1
            ? L10n.progressForgottenCountOne.string
            : L10n.progressForgottenCount.string(count)
    }

    /// "3 of 4 correct" for one quiz topic.
    func topicLine(_ score: QuizTopicScore) -> String {
        L10n.progressQuizCorrectOfTotal.string(score.correct, score.total)
    }

    var quizTopicsTitle: String { L10n.progressQuizTopics.string }
    var deckForgottenTitle: String { L10n.progressDeckForgotten.string }

    /// "None forgotten" — what the list says when no deck has lost a card.
    ///
    /// The same sentence the Active recall row uses: both report the same absence, and a second
    /// string saying it a second way would be a second place for it to drift.
    var noDeckForgottenTitle: String { L10n.progressRecallNeverForgotten.string }

    /// True when there is a plan with sessions in it, whether or not the student has any activity.
    ///
    /// Deliberately NOT the inverse of `showsEmpty`. A student can own a plan full of upcoming
    /// sessions and have no activity yet, and the plan card must be able to say something true
    /// about that case instead of borrowing the empty screen's sentence.
    var hasPlanData: Bool { state.value?.planCompletion != nil }

    // MARK: Plan card

    /// The ring's centre: the percentage, or an em dash when there is no plan to be a percentage of.
    ///
    /// NEVER "0%". A student with no plan has not completed 0% of anything — they have nothing to
    /// complete — and a zero would read as a verdict on their work rather than on the data we hold.
    ///
    /// The number itself is formatted with the catalogue's generic `%d%%` (`progress.masteryValue`),
    /// because `progress.planDoneRing` carries the words "of plan done" and so cannot produce a bare
    /// "32%". No eleventh key was invented for it.
    var planPercentText: String {
        guard let completion = snapshot?.planCompletion else { return "—" }
        return L10n.progressMasteryValue.string(completion.percent)
    }

    /// The card's heading when there is a plan: "32% of plan done".
    var planRingCaption: String {
        guard let completion = snapshot?.planCompletion else { return noPlanDataTitle }
        return L10n.progressPlanDoneRing.string(completion.percent)
    }

    var planDoneCount: Int { snapshot?.planCompletion?.done ?? 0 }
    var planSkippedCount: Int { snapshot?.planCompletion?.skipped ?? 0 }
    var planMissedCount: Int { snapshot?.planCompletion?.missed ?? 0 }
    var planUpcomingCount: Int { snapshot?.planCompletion?.upcoming ?? 0 }

    /// The ring as one spoken sentence, so VoiceOver does not announce five separate fragments.
    ///
    /// Composed from the localised parts rather than stored as an eleventh key, the same way the
    /// weekly bars build their label — a baked sentence would fix English word order into the
    /// catalogue. Capitalisation follows the row labels ("Done"), not the sample in the brief.
    var planAccessibilityLabel: String {
        guard let completion = snapshot?.planCompletion else { return notAvailableTitle }
        return [
            L10n.progressPlanDoneRing.string(completion.percent),
            "\(completion.done) \(planDoneLabel)",
            "\(completion.skipped) \(planSkippedLabel)",
            "\(completion.missed) \(planMissedLabel)",
            "\(completion.upcoming) \(planUpcomingLabel)",
        ].joined(separator: ", ")
    }

    // MARK: Subject rows

    /// "No sessions yet" — what a subject row prints in place of its bar and its percentage.
    var noSessionsTitle: String { L10n.progressNoSessions.string }

    /// The percentage a subject row prints, or `nil` when the plan gave that subject no sessions.
    ///
    /// `nil` RATHER THAN "0%", and the distinction is the whole point of the board's empty row: a
    /// subject with sessions and none done IS 0% (a real answer about a real plan), while a subject
    /// the planner never scheduled has no percentage at all — printing `0%` would claim it was
    /// planned and neglected. The caller prints `noSessionsTitle` in the `nil` case.
    func subjectPercentText(_ subject: SubjectProgress) -> String? {
        guard subject.hasSessions else { return nil }
        return L10n.progressMasteryValue.string(subject.percent)
    }

    /// "4 done, 1 skipped, 2 missed, 3 upcoming · 1h 30m studied" — or `nil` with no sessions.
    ///
    /// The four counts come from `SubjectProgress`, which buckets them with the same function the
    /// plan ring uses — so a subject's row and the ring above it cannot describe the same session
    /// two different ways. Composed through one key with four placeholders rather than four
    /// concatenated fragments, so a translator controls the punctuation and the word order.
    ///
    /// `nil` when the subject has no sessions: there is nothing to break down, and a line of four
    /// zeroes then a studied time would be four statements about sessions that do not exist.
    func subjectBreakdown(_ subject: SubjectProgress) -> String? {
        guard subject.hasSessions else { return nil }
        return L10n.progressSubjectBreakdown.string(
            subject.doneSessions,
            subject.skippedSessions,
            subject.missedSessions,
            subject.upcomingSessions,
            studyTime(subject.minutesStudied)
        )
    }

    /// The one sentence an empty subject row speaks — "<subject>, no sessions yet" — or `nil` for a
    /// row whose own children already read correctly together.
    ///
    /// Only the empty row needs a composed sentence: it has no percentage and no bar for a screen
    /// reader to walk through, so without this VoiceOver would announce the subject name and then
    /// the note as two unrelated fragments.
    ///
    /// The note is lowercased INSIDE the sentence only, and only its first letter: after a subject
    /// name the clause reads "no sessions yet", while the row's own visible label keeps the capital
    /// it needs to stand alone as a title.
    func subjectAccessibilityLabel(_ subject: SubjectProgress) -> String? {
        guard !subject.hasSessions else { return nil }
        var clause = noSessionsTitle
        if let first = clause.first {
            clause = String(first).lowercased() + String(clause.dropFirst())
        }
        return "\(subject.subject), \(clause)"
    }

    // MARK: Study tools

    var tabStudyToolsTitle: String { L10n.progressTabStudyTools.string }

    /// The quizzes card's heading — the quiz feature's own word, reused so the two screens agree.
    var quizzesHeading: String { L10n.quizTitle.string }
    var studyTakenLabel: String { L10n.progressStudyTaken.string }
    var studyAccuracyLabel: String { L10n.progressStudyAccuracy.string }

    /// The one sentence the quizzes card shows instead of three "Not available" tiles.
    var quizzesEmptyTitle: String { L10n.progressNoQuizzes.string }

    /// Whether the student has taken a quiz at all. Gates both the tiles and the empty sentence.
    ///
    /// Exposed rather than kept private so the card can choose ONE statement for the whole group —
    /// three separate "no data" tiles say the same thing three times.
    var hasQuizAttempts: Bool { (snapshot?.quizzesTaken ?? 0) > 0 }

    /// Attempts taken, or "Not available" until there is at least one.
    ///
    /// A zero would be a measurement of nothing: "0" beside "0%" reads as a poor result rather than
    /// an empty history, so both tiles state the absence plainly instead. That is the same rule the
    /// plan ring follows for a missing plan.
    var studyTakenValue: String {
        guard hasQuizAttempts, let taken = snapshot?.quizzesTaken else { return notAvailableTitle }
        return taken.formatted()
    }

    /// Pooled accuracy across every answered question, not the mean of per-attempt marks — see
    /// `ProgressCalculator.quizStatistics`. Stated here so the tile's label cannot over-claim.
    var studyAccuracyValue: String {
        guard hasQuizAttempts else { return notAvailableTitle }
        return L10n.progressMasteryValue.string(snapshot?.averageQuizScore ?? 0)
    }

    var studyBestLabel: String { L10n.progressStudyBest.string }
    var studyRecentLabel: String { L10n.progressStudyRecent.string }

    /// The best single attempt, or "Not available" when the student has taken no quiz.
    ///
    /// A first attempt scoring 0% reports "0%" — that IS a real best, unlike the no-attempts case,
    /// which reports absence.
    var studyBestValue: String {
        guard let best = snapshot?.quizBestScore else { return notAvailableTitle }
        return L10n.progressMasteryValue.string(best)
    }

    /// The last three attempt scores, newest first, e.g. "80%, 60%, 90%".
    ///
    /// At most three because `ProgressCalculator.quizStatistics` caps it there, so the "Last 3"
    /// label beside it is a statement about the data rather than a promise the view keeps.
    var studyRecentValue: String {
        guard let scores = snapshot?.recentQuizScores, !scores.isEmpty else { return notAvailableTitle }
        return scores.map { L10n.progressMasteryValue.string($0) }.joined(separator: ", ")
    }

    var toolFlashcardsLabel: String { L10n.progressToolFlashcards.string }
    var toolSpacedRepetitionLabel: String { L10n.progressToolSpacedRepetition.string }

    /// "7 of 12 mastered", or `nil` when the student has no cards — the row then reads
    /// "Not available" rather than a grinding "0 of 0".
    var flashcardsValue: String? {
        guard let snapshot, snapshot.cardsTotal > 0 else { return nil }
        return L10n.progressCardsMasteredValue.string(snapshot.cardsMastered, snapshot.cardsTotal)
    }

    /// "7 due", or `nil` when the student has no cards at all — the row then reads "Not available",
    /// exactly as the Flashcards row beside it does.
    ///
    /// A genuine "0 due" IS shown when cards exist and none are due: that is a real answer about a
    /// real deck, and it is the same number Home's due badge reports.
    var spacedRepetitionValue: String? {
        guard let snapshot, snapshot.cardsTotal > 0 else { return nil }
        return L10n.progressCardsDueValue.string(snapshot.cardsDue)
    }

    /// The schedule behind the due count: "2 overdue, 1 today, 5 in the next 7 days".
    ///
    /// `nil` with no cards, so the row falls back to the same "Not available" the value does. The
    /// three counts are disjoint — overdue and today add up to the "N due" figure above them, and
    /// "the next 7 days" starts tomorrow — so the line reads as a plan rather than as restatement.
    var spacedRepetitionBreakdown: String? {
        guard let snapshot, snapshot.cardsTotal > 0 else { return nil }
        return L10n.progressSpacedBreakdown.string(
            snapshot.cardsOverdue,
            snapshot.cardsDueToday,
            snapshot.cardsDueNext7Days
        )
    }

    // The four counted rows below Flashcards and Spaced repetition.

    var toolActiveRecallLabel: String { L10n.progressToolActiveRecall.string }
    var toolAISummariesLabel: String { L10n.progressToolAISummaries.string }
    var toolCompanionLabel: String { L10n.progressToolCompanion.string }
    var toolMaterialsLabel: String { L10n.progressToolMaterials.string }

    /// "None yet" — what any of the four rows says in place of a 0.
    ///
    /// A zero beside a label on this screen reads as a verdict on the student's work rather than
    /// as an empty history, which is the same rule the plan ring and the quiz tiles already follow.
    var noneYetTitle: String { L10n.progressToolNoneYet.string }

    /// "12 recalled", or "None yet" when no card has ever been reviewed.
    ///
    /// `nil` only while the snapshot itself is unloaded, so the row's value slot stays empty
    /// instead of claiming an absence nobody has measured.
    var activeRecallValue: String? {
        guard let snapshot else { return nil }
        guard snapshot.cardsRecalled > 0 else { return noneYetTitle }
        return L10n.progressRecallValue.string(snapshot.cardsRecalled)
    }

    /// "3 forgotten", or "None forgotten" when every reviewed card has come back cleanly.
    ///
    /// Stated in words rather than as "0 forgotten": the row reports lapse history, and a printed
    /// zero would be the one place on this card that measures nothing. `nil` with no recall
    /// history at all, so the row stays a single clean line.
    var activeRecallDetail: String? {
        guard let snapshot, snapshot.cardsRecalled > 0 else { return nil }
        return snapshot.cardLapses > 0
            ? L10n.progressRecallForgotten.string(snapshot.cardLapses)
            : L10n.progressRecallNeverForgotten.string
    }

    /// "5 saved" — summaries currently in `SummaryStore`, or "None yet".
    var summariesSavedValue: String? {
        guard let counts = toolCounts else { return nil }
        guard counts.summariesSaved > 0 else { return noneYetTitle }
        return L10n.progressSummariesSavedValue.string(counts.summariesSaved)
    }

    /// "9 asked" — the student's own turns across every coach thread, or "None yet".
    var companionQuestionsValue: String? {
        guard let counts = toolCounts else { return nil }
        guard counts.coachQuestions > 0 else { return noneYetTitle }
        return L10n.progressCompanionAskedValue.string(counts.coachQuestions)
    }

    /// "14 items" — what is in `MaterialStore`, or "None yet".
    ///
    /// One material reads "1 item": the `%d items` key cannot agree with its noun, so a count of
    /// exactly one takes the singular reading. This was the "1 items" the screen used to print.
    var materialsHeldValue: String? {
        guard let counts = toolCounts else { return nil }
        guard counts.materials > 0 else { return noneYetTitle }
        guard counts.materials != 1 else { return L10n.progressMaterialsValueOne.string }
        return L10n.progressMaterialsValue.string(counts.materials)
    }

    // MARK: This week's activity (the chart)

    /// The chart card's heading — the same words the Activity screen's bars carry, so the two views of
    /// the same week cannot call it two different things.
    var activityChartTitle: String { L10n.progressWeeklyHeading.string }

    /// What the card says instead of a line when the week holds nothing.
    ///
    /// "No activity yet" rather than an empty plot: an axis with no data under it looks like a failed
    /// load, and there is a real sentence for this state.
    var noWeeklyActivityTitle: String { L10n.progressWeekNoActivity.string }

    /// Whether any of the seven days has minutes on it.
    func hasWeeklyActivity(_ progress: ProgressSnapshot) -> Bool {
        progress.weeklyActivity.contains { $0.minutes > 0 }
    }

    /// The whole plot as ONE sentence for VoiceOver: "This week's activity: Monday 25m, Tuesday 0m, ….
    /// Total 3h 5m."
    ///
    /// Composed rather than stored because it is a list: every part is already localised — the weekday
    /// by the system formatter, the durations by `studyTime`, the frame by one catalogue key — so no
    /// English word order is baked into the catalogue, and the minutes it reads are the ones the marks
    /// are drawn from.
    func weeklyActivityAccessibilityLabel(_ progress: ProgressSnapshot) -> String {
        let days = progress.weeklyActivity.map { day in
            "\(day.day.formatted(.dateTime.weekday(.wide))) \(studyTime(day.minutes))"
        }
        return L10n.progressChartSummary.string(
            days.joined(separator: ", "),
            studyTime(progress.minutesThisWeek)
        )
    }

    // MARK: The tool cards

    // Flashcards, Spaced repetition and Active recall already have their second lines — the mastery,
    // due and lapse strings above. These four are the ones no other key provided.

    var toolFlashcardsNote: String { L10n.progressToolNoteFlashcards.string }
    var toolSummariesNote: String { L10n.progressToolNoteSummaries.string }
    var toolCompanionNote: String { L10n.progressToolNoteCompanion.string }
    var toolMaterialsNote: String { L10n.progressToolNoteMaterials.string }

    // MARK: Copy

    var title: String { L10n.progressTitle.string }
    var emptyTitle: String { L10n.progressEmptyTitle.string }
    var emptyBody: String { L10n.progressEmptyBody.string }
    var masteryLabel: String { L10n.progressMastery.string }
    var streakLabel: String { L10n.progressStreak.string }
    var hoursLabel: String { L10n.progressHoursThisWeek.string }
    var weeklyHeading: String { L10n.progressWeeklyHeading.string }
    var goalHeading: String { L10n.progressGoalHeading.string }
    var subjectsHeading: String { L10n.progressSubjectsHeading.string }
    var noSubjectsTitle: String { L10n.progressNoSubjects.string }
    var radarTitle: String { L10n.progressRadarTitle.string }
    var radarEmptyTitle: String { L10n.progressRadarEmpty.string }
    var weakTopicsHeading: String { L10n.progressWeakTopicsHeading.string }
    var noWeakTopicsTitle: String { L10n.progressNoWeakTopics.string }
    var quizzesTakenLabel: String { L10n.progressQuizzesTaken.string }
    var cardsMasteredLabel: String { L10n.progressCardsMastered.string }

    // The plan card's own copy, so the view never spells a sentence inline.
    var planDoneLabel: String { L10n.progressPlanDone.string }
    var planSkippedLabel: String { L10n.progressPlanSkipped.string }
    var planMissedLabel: String { L10n.progressPlanMissed.string }
    var planUpcomingLabel: String { L10n.progressPlanUpcoming.string }
    var adherenceNote: String { L10n.progressAdherenceNote.string }
    var noPlanDataTitle: String { L10n.progressNoPlanData.string }
    var noPlanBody: String { L10n.progressNoPlanBody.string }
    var notAvailableTitle: String { L10n.progressNotAvailable.string }
    var openStudyPlanTitle: String { L10n.progressOpenStudyPlan.string }

    /// What the quiz-topics list says before the student has sat a quiz.
    var quizTopicsEmptyTitle: String { L10n.progressQuizTopicsEmpty.string }

    func masteryValue(_ percent: Int) -> String { L10n.progressMasteryValue.string(percent) }
    func streakValue(_ days: Int) -> String { L10n.progressStreakValue.string(days) }

    /// "0m", "45m", "2h", "1h 30m" — every study duration the dashboard prints.
    ///
    /// One function for all of them: the hero's "this week" figure, the weekly-goal caption and the
    /// per-subject time, so the three cannot disagree about how a duration is worded.
    func studyTime(_ minutes: Int) -> String { StudyDuration.text(fromMinutes: minutes) }

    /// "45m of 5 hours" — the studied time against the goal the student chose.
    ///
    /// A goal of exactly ONE hour takes the singular key: English cannot say "1 hours", and the
    /// count form has no way to agree with its noun. Both keys carry the same `%@` (the
    /// pre-formatted studied time), so the two readings differ only in that one word.
    func goalCaption(_ progress: ProgressSnapshot) -> String {
        guard let goal = progress.weeklyGoalHours else { return "" }
        let studied = studyTime(progress.minutesThisWeek)
        guard goal != 1 else { return L10n.progressGoalCaptionOne.string(studied) }
        return L10n.progressGoalCaption.string(studied, goal)
    }

    /// The encouraging line under the goal caption, or `nil` when no goal is set.
    ///
    /// The student chose this goal; the app never restates it as an instruction. So a week with
    /// nothing studied yet is not a failure to report — it gets "you set the pace", which is the
    /// only thing that is both true and encouraging at that point. With time on the clock the line
    /// names what is left, in the same words the hero's figure uses, and once the goal is met it
    /// stops asking for anything at all.
    func goalMessage(_ progress: ProgressSnapshot) -> String? {
        guard let goal = progress.weeklyGoalHours else { return nil }
        guard progress.minutesThisWeek > 0 else { return L10n.progressGoalMessageStart.string }
        let remaining = goal * 60 - progress.minutesThisWeek
        guard remaining > 0 else { return L10n.progressGoalMessageReached.string }
        return L10n.progressGoalMessageProgress.string(studyTime(remaining))
    }

    /// The secondary note for a plan that schedules fewer hours a week than the goal — or `nil`.
    ///
    /// Secondary on purpose: plain secondary text, no button and no warning colour. The goal is the
    /// student's own, and a plan that asks for less than it is a fact worth mentioning, not a fault
    /// to correct. Silent when there is no plan, when the plan schedules nothing, and when it meets
    /// or exceeds the goal.
    func goalPlanNote(_ progress: ProgressSnapshot) -> String? {
        guard let goal = progress.weeklyGoalHours,
              let planHours = planWeeklyHours,
              planHours > 0,
              planHours < goal
        else { return nil }
        return L10n.progressGoalPlanNote.string(planHours, goal)
    }

    func cardsValue(_ mastered: Int, _ total: Int) -> String {
        L10n.progressCardsValue.string(mastered, total)
    }

    // MARK: Actions

    func load() async {
        state = .loading
        do {
            async let materials = materials.all()
            async let decks = decks.all()
            async let quizzes = quizzes.all()
            async let storedPlans = studyPlans.all()

            // The goal comes from the profile, which may not be readable — a dashboard should still
            // render without it, so the goal bar is simply omitted rather than the screen failing.
            let stored = try? await profile.fetchProfile()

            // ONE read of the plan history: the newest plan is the current one, and everything it
            // replaced travels with it. Reading only `plans.first` was the bug — a re-plan erased
            // every session the student had already done under the older plans.
            let plans = try await storedPlans

            // Kept so the goal section can compare the plan's own weekly hours with the goal the
            // student chose. Not part of the snapshot: the snapshot is what was STUDIED, the plan's
            // hours are what was SCHEDULED, and the two only meet in one sentence.
            planWeeklyHours = plans.first?.input.weeklyHours

            let snapshot = ProgressCalculator.snapshot(
                ProgressInput(
                    materials: try await materials,
                    decks: try await decks,
                    quizzes: try await quizzes,
                    plan: plans.first,
                    pastPlans: Array(plans.dropFirst()),
                    weeklyGoalHours: stored?.weeklyStudyGoalHours,
                    now: clock()
                )
            )
            state = .loaded(snapshot)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Reads the three stores the Study tools card counts from.
    ///
    /// Kept out of `load()` for the same reason `loadContributions()` is: a store that cannot be
    /// read must not blank the dashboard's metrics, and these are three independent local reads
    /// whose failure has a defined answer — nothing counted. `try?` rather than `catch` is the
    /// decision, not an oversight: a summary store that will not open means zero summaries are
    /// KNOWN, and the row then says "None yet" instead of failing the whole screen.
    func loadToolCounts() async {
        let summaryList = (try? await summaries?.all()) ?? []
        let threadList = (try? await coach?.threads()) ?? []
        let materialList = (try? await materials.all()) ?? []

        toolCounts = StudyToolCounts(
            summariesSaved: summaryList.count,
            // Only the STUDENT's turns are questions asked. Counting every message would fold the
            // coach's own answers in and roughly double the figure.
            coachQuestions: threadList.reduce(0) { total, thread in
                total + thread.messages.filter { $0.role == .student }.count
            },
            materials: materialList.count
        )
    }
}