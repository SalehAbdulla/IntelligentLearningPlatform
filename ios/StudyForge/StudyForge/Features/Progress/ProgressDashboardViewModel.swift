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

    /// The reload pass currently in flight, if any — see `scheduleReload()`.
    private var reloadInFlight: Task<Void, Never>?
    /// Set when a trigger arrives mid-pass, so the running loop takes exactly one more lap.
    private var wantsAnotherPass = false
    /// Bumped by every pass, so a slow pass cannot overwrite the state a newer one already wrote.
    private var loadGeneration = 0

    private let materials: any MaterialStore
    private let decks: any DeckStore
    private let quizzes: any QuizStore
    private let studyPlans: any StudyPlanStore
    private let profile: any ProfileService
    /// Where card-review outcomes come from (v3, restored), or `nil` when nothing is wired.
    ///
    /// OPTIONAL ON PURPOSE. `nil` means this build has no review integration, so the recall figure is
    /// UNAVAILABLE — not zero. A source that exists and throws is a different thing again: a failure,
    /// recorded in `ProgressSourceHealth.reviewEventsUnavailable` and reported.
    private let reviewEventSource: (any ReviewEventSource)?

    /// Where engagement activity comes from (v3, restored), or `nil` when nothing is wired.
    ///
    /// NO PRODUCTION PRODUCER EXISTS YET, so this is `nil` in the app and the engagement figure stays
    /// unavailable. Wiring one is a single composition-root change and is deliberately NOT made here:
    /// inventing engagement activity so a card looks complete is the exact dishonesty the optionals
    /// exist to prevent.
    private let engagementSource: (any EngagementActivitySource)?

    /// F06's archive, READ ONLY — `nil` when no archive is configured for this build.
    ///
    /// Optional rather than required so the dashboard keeps working exactly as it did before this
    /// dependency existed: a build with no archive has no archived evidence to merge, which is a fact
    /// rather than a failure.
    private let archive: (any ArchivedLearningHistoryReading)?

    /// Where EARNED badges are kept (G12), or `nil` when the composition root supplies none.
    ///
    /// The store is what makes a badge durable: `AchievementEvaluator` only answers "does this
    /// snapshot satisfy the rule right now", so without a store a badge vanishes the moment a streak
    /// lapses. `nil` is a valid dependency — a preview or a test needs no disk — and the grid then
    /// falls back to live evaluation, exactly as it did before this dependency existed.
    private let achievementStore: (any AchievementStore)?

    /// Who the awards belong to. `nil` suppresses writing entirely rather than writing against an
    /// empty id, because every stored record is keyed by this value.
    private let userID: String?

    /// Achievements this student already holds, read from the store. A held badge renders as earned
    /// even when the rule no longer passes, which is the point of persisting it.
    private(set) var heldAchievementIDs: Set<String> = []

    /// True when the last attempt to persist a badge THREW. Exposed so a screen can say "could not
    /// save" instead of showing a badge as earned that the store never accepted.
    private(set) var achievementSaveFailed = false

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        reviewEventSource: (any ReviewEventSource)? = nil,
        archive: (any ArchivedLearningHistoryReading)? = nil,
        engagementSource: (any EngagementActivitySource)? = nil,
        achievementStore: (any AchievementStore)? = nil,
        userID: String? = nil
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.profile = profile
        self.reviewEventSource = reviewEventSource
        self.archive = archive
        self.engagementSource = engagementSource
        self.achievementStore = achievementStore
        self.userID = userID
    }

    // MARK: Derived

    var snapshot: ProgressSnapshot? { state.value }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// Which of the figures on this screen are honest, given what actually loaded.
    ///
    /// The dashboard is the only place the source health is KNOWN, because it is the thing that does
    /// the reads, so it is the only place that may report it. `ProgressCalculator.dataQuality(for:)`
    /// is the single decision; this property is that decision made available to the screen. Defaults
    /// to "everything loaded", which is true before the first read and after a clean one.
    private(set) var dataQuality = ProgressDataQuality()

    /// The sentence naming what cannot be trusted, or `nil` when everything can.
    ///
    /// EXPOSED, NOT YET DRAWN. The catalogue has no key for it, and drawing the sentence the model
    /// composes would put uncatalogued English on screen — the one thing `L10n` exists to prevent.
    /// It is exposed so the mounting change is a view edit against an existing value rather than a
    /// new rule, and so the behaviour is assertable without a screen. Blocked on the same owner-side
    /// key patch as the badge grid and the export sheet.
    var unavailableNotice: String? { dataQuality.unavailableNotice }

    /// True only when the stores loaded but there is genuinely nothing to show.
    ///
    /// Gated on every source that can record activity, because "no activity yet" is a claim about the
    /// student and an unread source cannot support it. (A failed read that leaves nothing behind is
    /// reported as an error rather than as an empty week — see `load()` — so this guard is defence in
    /// depth rather than the only line of it.)
    var showsEmpty: Bool {
        guard state.value?.hasData == false else { return false }
        return dataQuality.isActivityComplete
    }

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

    // MARK: G13 export — the entry point and the report's labels

    /// The toolbar control's name, used as its accessibility label.
    ///
    /// "Export" has no catalogue key, and the design's frame (`1159:2`) is titled by its own screen.
    /// `progressTitle` is the screen the report is built from, so the control reads as "Progress" to a
    /// screen-reader user rather than as an unlabelled glyph. The intended key is
    /// `progress.export.title` in the owner's patch.
    var exportTitle: String { L10n.progressTitle.string }

    /// The badge grid's heading and its empty sentence — owner keys, previously blank.
    var achievementsHeading: String { L10n.progressAchievementsTitle.string }
    var achievementsEmpty: String { L10n.progressAchievementsEmpty.string }

    /// The two weak-spot control titles. `ProgressSubjectDetailView` and the radar row hide their
    /// control when the title is empty, so these keys are what make "Add to plan" / "Make quiz" draw.
    var addToPlanTitle: String { L10n.progressSubjectAddToPlan.string }
    var makeQuizTitle: String { L10n.progressSubjectMakeQuiz.string }

    /// The caption above the twelve-week heatmap.
    var heatmapCaption: String { L10n.progressHeatmapCaption.string }

    /// The sentence shown under the badge grid when persisting a badge threw, or `nil` when it did not.
    ///
    /// A failed save is never presented as success: the badge the student sees is the LIVE evaluation,
    /// which is true, and this line says it is not yet durable. It is cleared on the next successful
    /// save (`refreshAchievements` sets the flag back to false), so a transient failure does not leave a
    /// permanent warning on the screen.
    var achievementSaveNotice: String? {
        achievementSaveFailed ? L10n.progressAchievementsSaveFailed.string : nil
    }

    /// The nine labels the export document and its PDF are built from.
    ///
    /// WHY THESE ARE BUILT HERE AND NOT IN THE VIEW: `ProgressExportLabels` is a value the builder
    /// consumes, so the view stays a layout and the words stay in one place. Every string below is an
    /// EXISTING approved key that is true of its slot — none is invented, and none is a placeholder.
    /// Four of them are the intended owner keys (`progress.export.*`) and swap in one line each when
    /// that patch lands; until then the report reads correctly, which is better than a feature nobody
    /// can open.
    var exportLabels: ProgressExportLabels {
        ProgressExportLabels(
            // The four PRECISE keys, not the borrowed dashboard words the report used to print:
            // it headed a 30-day range "This week" and its active-day count "Streak".
            title: L10n.progressExportTitle.string,
            period: L10n.progressExportPeriod.string,
            minutes: L10n.progressHoursThisWeek.string,
            activeDays: L10n.progressExportActiveDays.string,
            sessionsCompleted: L10n.progressExportSessions.string,
            mastery: L10n.progressMastery.string,
            streak: L10n.progressStreak.string,
            quizzes: L10n.progressQuizzesTaken.string,
            cards: L10n.progressCardsMastered.string,
            unavailable: L10n.homeUnavailable.string
        )
    }

    // MARK: Unavailable figures (nil is not zero)

    /// What a figure reads when the source behind it could not be read.
    ///
    /// COMES FROM THE CATALOGUE, like every other string on this screen — `home.unavailable` is an
    /// existing approved key that says exactly this ("Not available"), reused rather than invented so
    /// no English literal enters the view and no owner-lane catalogue edit is needed. When the owner
    /// adds `progress.unavailable`, this one line changes and nothing else does.
    var unavailableValue: String { L10n.homeUnavailable.string }

    /// The four headline figures, each rendered from its optional.
    ///
    /// `nil` means "could not be read" and prints the catalogue's unavailable label; a real `0` still
    /// prints zero. The view therefore cannot accidentally show a confident zero it does not have.
    func masteryValue(_ percent: Int?) -> String {
        guard let percent else { return unavailableValue }
        return L10n.progressMasteryValue.string(percent)
    }

    /// The mastery tile's value, with the THIRD state the other figures do not have.
    ///
    /// `nil` already means "a source could not be read" and prints `unavailableValue`; a percentage
    /// means the blend measured something. Between them sits the loaded-but-empty store:
    /// `ProgressCalculator` must return a real `0` for it (that is what `genuinelyEmpty.masteryPercent
    /// == 0` pins in the F07 harness), yet "0 %" with "0 of 0" beneath it states a measurement the
    /// student never produced. The evidence decides it, and the evidence is already here: with no
    /// cards and no quiz responses the blend is zero by construction.
    ///
    /// Separate from `masteryValue(_:)` rather than replacing it: that one is asserted directly
    /// (`masteryValue(80)`), and a snapshot is what this state actually needs to read.
    func masteryValue(for snapshot: ProgressSnapshot) -> String {
        guard let percent = snapshot.masteryPercent else { return unavailableValue }
        guard percent == 0, snapshot.cardsTotal == 0, snapshot.quizzesTaken == 0 else {
            return L10n.progressMasteryValue.string(percent)
        }
        return L10n.progressNoDataYet.string
    }

    // MARK: Plan adherence (F06's sessions, counted by F06's own rule)

    /// The section heading — a new key, because the section states three OUTCOMES and no existing
    /// string ("Sessions completed", "Status") says that.
    var sessionsHeading: String { L10n.progressSessionsHeading.string }

    /// The three labels are F06's status keys verbatim, so a session the week view marks "Missed" is
    /// counted under the same word here instead of a second vocabulary invented for this screen.
    var completedTitle: String { L10n.planStatusCompleted.string }
    var missedTitle: String { L10n.planStatusMissed.string }
    var skippedTitle: String { L10n.planStatusSkipped.string }

    func completedValue(_ adherence: PlanAdherence?) -> String { sessionCount(adherence?.completed) }

    func missedValue(_ adherence: PlanAdherence?) -> String { sessionCount(adherence?.missed) }

    func skippedValue(_ adherence: PlanAdherence?) -> String { sessionCount(adherence?.skipped) }

    /// A bare count, or the catalogue's unavailable label when the plan could not be read.
    ///
    /// `nil` adherence means the plan store failed (P41), so this is `nil` — never `0` — for an
    /// unreadable plan, exactly as the headline figures behave. The integer is interpolated rather
    /// than formatted through a key, the same way `PlanCompareView.aiText` renders an allowance:
    /// a bare number carries no English, so there is nothing to translate.
    private func sessionCount(_ value: Int?) -> String {
        guard let value else { return unavailableValue }
        return "\(value)"
    }

    func streakValue(_ days: Int?) -> String {
        guard let days else { return unavailableValue }
        return L10n.progressStreakValue.string(days)
    }

    func hoursValue(_ hours: Int?) -> String {
        guard let hours else { return unavailableValue }
        return L10n.progressHoursValue.string(hours)
    }

    /// Whole hours, rounded — a dashboard states "5 h", not "4 h 37 m". `nil` stays `nil`.
    func hours(fromMinutes minutes: Int?) -> Int? {
        guard let minutes else { return nil }
        return Int((Double(minutes) / 60).rounded())
    }

    func cardsValue(_ mastered: Int?, _ total: Int?) -> String? {
        // "0 of 0" is the same non-statement the tile refuses: with no cards there is nothing to
        // report, so the caption is withheld rather than printed as two zeroes.
        guard let mastered, let total, total > 0 else { return nil }
        return L10n.progressCardsValue.string(mastered, total)
    }

    func goalCaption(_ progress: ProgressSnapshot) -> String {
        guard let goal = progress.weeklyGoalHours,
              let hours = hours(fromMinutes: progress.minutesThisWeek) else { return "" }
        return L10n.progressGoalCaption.string(hours, goal)
    }

    // MARK: Actions

    /// The store this dashboard reads, exposed **only** so a change notification can be scoped to it.
    ///
    /// IDENTITY, AND THROUGH THE DECORATOR (corrected 3 December 2026). This used to return
    /// `studyPlans as AnyObject` — the object the dashboard holds. `AppContainer` wires
    /// `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`, and the notification is posted by
    /// the INNER store, so the comparison was false for every production write: the dashboard never
    /// refreshed and the "stale dashboard" defect this screen was fixed for survived in the app while
    /// passing in tests, whose stores are never wrapped. `StudyPlanChangeScope` resolves the identity
    /// the poster actually used.
    var storeIdentity: AnyObject { StudyPlanChangeScope.identity(of: studyPlans) }

    /// Whether `notification` is a write from this dashboard's store.
    func acceptsStoreChange(_ notification: Notification) -> Bool {
        StudyPlanChangeScope.accepts(notification, from: studyPlans)
    }

    /// Reacts to one announcement from another surface — F06 completing a session, a re-plan, a
    /// hand-added block — by re-reading quietly.
    ///
    /// Goes through `scheduleReload()`, so the initial `.task`, pull-to-refresh, the foreground
    /// re-read and this trigger cannot stack into overlapping passes: a burst of writes costs one read.
    ///
    /// - Returns: `true` when this call scheduled work, so a test can tell "ignored another account's
    ///   store" from "reloaded".
    @discardableResult
    func handleStoreChange(_ notification: Notification) -> Bool {
        guard acceptsStoreChange(notification) else { return false }
        scheduleReload()
        return true
    }

    /// Reload on demand — pull-to-refresh, and after a write in another feature.
    ///
    /// The dashboard used to load once and never again, so completing a session in F06 left the
    /// numbers stale until the app was relaunched. `load()` is idempotent and cheap (five local
    /// reads), so re-entry is the trigger rather than a new event bus.
    func reload() async {
        scheduleReload()
        // Wait for the pass that is now running — including one that was already in flight — so a
        // pull-to-refresh spinner reflects the work rather than dismissing over it.
        await reloadInFlight?.value
    }

    /// Ask for a reload without waiting for it. Every trigger goes through here — the initial `.task`,
    /// pull-to-refresh, returning to the foreground, and a store-change notification — so the four
    /// cannot stack into overlapping passes.
    ///
    /// A request that arrives mid-pass does not start a second pass: it sets a flag and the running
    /// loop takes one more lap. Two writes in one second therefore cost two reads, not four.
    func scheduleReload() {
        guard reloadInFlight == nil else {
            wantsAnotherPass = true
            return
        }
        reloadInFlight = Task { [weak self] in
            guard let self else { return }
            await self.drainReloadRequests()
        }
    }

    private func drainReloadRequests() async {
        repeat {
            wantsAnotherPass = false
            await load()
        } while wantsAnotherPass
        // Cleared last, so a trigger that lands during the final pass still finds a live loop.
        reloadInFlight = nil
    }

    func load() async {
        // Every pass takes a generation. A pass that finishes after a newer one started is discarded
        // rather than allowed to overwrite fresher numbers with older ones.
        loadGeneration += 1
        let generation = loadGeneration
        state = .loading

        // ONE FAILED SOURCE USED TO FAIL THE WHOLE SCREEN. The four reads were an `async let` group
        // inside a single `do/catch`, so an unreadable deck hid a perfectly good study history, and a
        // plan that could not be read reported nothing at all instead of reporting THAT. Each read is
        // now captured on its own: the sources that did load still produce their figures, and
        // `sourceHealth` carries the ones that did not, so the screen can say which figures are
        // missing instead of presenting a broken read as an empty week.
        //
        // The plan is read first because its failure is the one worth naming — it is the only source
        // that carries completed study minutes — so it is also the error reported when nothing loads.
        var health = ProgressSourceHealth()
        var planList: [StudyPlan] = []
        var quizList: [Quiz] = []
        var deckList: [Deck] = []
        var materialList: [Material] = []
        var firstFailure: (any Error)?

        do { planList = try await studyPlans.all() }
        catch { health.planLoadIncomplete = true; firstFailure = error }

        do { quizList = try await quizzes.all() }
        catch { health.quizzesUnavailable = true; firstFailure = firstFailure ?? error }

        do { deckList = try await decks.all() }
        catch { health.flashcardsUnavailable = true; firstFailure = firstFailure ?? error }

        do { materialList = try await materials.all() }
        catch { health.materialsUnavailable = true; firstFailure = firstFailure ?? error }

        // F06'S ARCHIVE, READ AND MERGED — never written. A deletion that lost its evidence is exactly
        // the week this dashboard would otherwise report as empty, so an unread archive makes the
        // activity totals UNKNOWN rather than smaller. No archive configured is not a failure: there
        // is simply nothing to merge.
        var archivedSessions: [ArchivedStudyRecord] = []
        if let archive {
            do { archivedSessions = try await archive.orphanedStudyRecords() }
            catch { health.archiveUnavailable = true; firstFailure = firstFailure ?? error }
        }

        // REVIEWS, READ INDEPENDENTLY (v3, restored). This replaces the base's `async let` inside the
        // one big `do`, where a throwing review source failed the entire dashboard and a nil source was
        // silently indistinguishable from an empty history. Now:
        //   · a source that throws sets `reviewEventsUnavailable` and is reported, but the figures from
        //     the other sources are still drawn, because a readable study history is still true;
        //   · a source that answers with `[]` yields a REAL zero-valued `ReviewPerformance`;
        //   · no source at all leaves `reviewEvents` `nil`, so the figure stays unavailable — never 0.
        var reviewEvents: [ReviewEvent]?
        if let reviewEventSource {
            do { reviewEvents = try await reviewEventSource.reviewEvents() }
            catch { health.reviewEventsUnavailable = true; firstFailure = firstFailure ?? error }
        }

        // ENGAGEMENT, THE SAME CONTRACT (v3, restored). No production producer exists yet, so this is
        // `nil` in the app and the figure is unavailable rather than a healthy zero — which is the
        // honest state for a capability nothing has been wired to record. `AppContainer` is where a
        // real source would be supplied; this merge deliberately does not invent one.
        var engagement: [EngagementActivity]?
        if let engagementSource {
            do { engagement = try await engagementSource.engagementActivities() }
            catch { health.engagementUnavailable = true; firstFailure = firstFailure ?? error }
        }

        // The goal comes from the profile, which may not be readable — a dashboard should still
        // render without it, so the goal bar is simply omitted rather than the screen failing.
        let stored = try? await profile.fetchProfile()

        // WHICH plan matters once a re-plan exists. `plans.first` was the store's own order, which
        // is a coin toss after a re-plan; `activePlan` is deterministic and stated in one sentence.
        let input = ProgressInput(
            materials: materialList,
            decks: deckList,
            quizzes: quizList,
            plan: ProgressCalculator.activePlan(planList),
            archivedSessions: archivedSessions,
            weeklyGoalHours: stored?.weeklyStudyGoalHours,
            sourceHealth: health,
            now: .now,
            reviewEvents: reviewEvents,
            engagement: engagement
        )
        let snapshot = ProgressCalculator.snapshot(input)
        let quality = ProgressCalculator.dataQuality(for: input)

        guard generation == loadGeneration else { return }

        // A FAILED READ IS NEVER PRESENTED AS AN EMPTY WEEK. Two different situations share the
        // "nothing to show" shape: a student who genuinely has no activity, with every source read
        // cleanly, and a screen whose sources failed and left nothing behind. Only the first may show
        // the empty state; the second reports the failure, which the error state and its retry already
        // do. When figures DID survive, they are drawn — the screen is partly true, and `dataQuality`
        // records which parts are not.
        if let firstFailure, snapshot.hasData == false {
            state = .failed(AppError.from(firstFailure))
            dataQuality = quality
            return
        }

        state = .loaded(snapshot)
        dataQuality = quality
        await refreshAchievements(snapshot)
    }

    /// Persist any NEWLY earned badges, then take the store's authoritative held set.
    ///
    /// NO AWARDING LOGIC LIVES HERE. `AchievementAwarder.refresh` owns it: one write path, exercised by
    /// the Windows harness (`tools/tests/f07`), idempotent and account-scoped.
    ///
    /// AND IT THROWS, DELIBERATELY. A `try?` would present a badge as earned that was never stored, so
    /// a failed save leaves `heldAchievementIDs` untouched and raises `achievementSaveFailed`. The grid
    /// still draws the live evaluation — which is true — it simply is not yet durable.
    private func refreshAchievements(_ snapshot: ProgressSnapshot) async {
        guard let achievementStore, let userID else { return }
        do {
            let held = try await AchievementAwarder.refresh(
                store: achievementStore,
                rules: achievementRules,
                snapshot: snapshot,
                userID: userID,
                now: .now
            )
            heldAchievementIDs = Set(held.map(\.id))
            achievementSaveFailed = false
        } catch {
            achievementSaveFailed = true
        }
    }

    // MARK: F07 additions (G12 badges, G13 export)

    /// The production badge set — **activated 4 December 2026**.
    ///
    /// This defaulted to `[]` until the six thresholds were approved, so the grid shipped deliberately
    /// blank rather than putting an invented number in front of a student. Those six numbers now exist and
    /// are recorded with their approval in `AchievementCatalogue`; this default is the whole activation.
    /// `setAchievementRules(_:)` still overrides it, which is exactly what the boundary tests do.
    private(set) var achievementRules: [Achievement] = AchievementCatalogue.approved

    func setAchievementRules(_ rules: [Achievement]) {
        achievementRules = rules
    }

    /// Evaluated badges for the current snapshot, in the order the rules were given.
    ///
    /// A badge the STORE says this student holds is presented as earned even when the rule no longer
    /// passes — "they earned it, and a configuration or streak change must not take it away" (see
    /// `AchievementAwarder.newAwards`). With no store this is exactly the live evaluation it was.
    var achievements: [AchievementState] {
        guard let snapshot else { return [] }
        return AchievementEvaluator.evaluate(achievementRules, snapshot: snapshot)
            .map { state in
                guard heldAchievementIDs.contains(state.achievement.id) else { return state }
                // A held badge is presented as earned. `current` may be `nil` when the metric is
                // currently unassessed (a lapsed streak, a plan with no subjects), so the threshold is
                // the floor: the badge was earned once, and the grid must not re-lock it.
                return AchievementState(
                    achievement: state.achievement,
                    current: state.current.map { max($0, state.achievement.threshold) }
                        ?? state.achievement.threshold
                )
            }
    }

    var earnedAchievements: [AchievementState] {
        achievements.filter(\.isEarned)
    }

    /// The export document for a range, with the caller's localised labels. `nil` until the dashboard
    /// has loaded, so the share action cannot offer an empty report.
    func exportDocument(
        range: ProgressExportRange,
        options: ProgressExportOptions = ProgressExportOptions(),
        labels: ProgressExportLabels,
        calendar: Calendar = .current,
        now: Date = .now
    ) -> ProgressExportDocument? {
        guard let snapshot else { return nil }
        return ProgressExportBuilder.build(
            snapshot: snapshot,
            range: range,
            options: options,
            labels: labels,
            calendar: calendar,
            now: now
        )
    }
}