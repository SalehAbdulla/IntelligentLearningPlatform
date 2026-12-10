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
    private let reviewEventSource: (any ReviewEventSource)?

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        reviewEventSource: (any ReviewEventSource)? = nil
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.profile = profile
        self.reviewEventSource = reviewEventSource
    }

    // MARK: Derived

    var snapshot: ProgressSnapshot? { state.value }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// True only when the stores loaded but there is genuinely nothing to show.
    var showsEmpty: Bool { state.value?.hasData == false }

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
            title: L10n.progressTitle.string,
            period: L10n.progressWeeklyHeading.string,
            minutes: L10n.progressHoursThisWeek.string,
            activeDays: L10n.progressStreak.string,
            sessionsCompleted: L10n.planStatusCompleted.string,
            mastery: L10n.progressMastery.string,
            streak: L10n.progressStreak.string,
            quizzes: L10n.progressQuizzesTaken.string,
            cards: L10n.progressCardsMastered.string
        )
    }

    func masteryValue(_ percent: Int) -> String { L10n.progressMasteryValue.string(percent) }
    func streakValue(_ days: Int) -> String { L10n.progressStreakValue.string(days) }
    func hoursValue(_ hours: Int) -> String { L10n.progressHoursValue.string(hours) }

    /// Whole hours, rounded — a dashboard states "5 h", not "4 h 37 m".
    func hours(fromMinutes minutes: Int) -> Int { Int((Double(minutes) / 60).rounded()) }

    func goalCaption(_ progress: ProgressSnapshot) -> String {
        guard let goal = progress.weeklyGoalHours else { return "" }
        return L10n.progressGoalCaption.string(hours(fromMinutes: progress.minutesThisWeek), goal)
    }

    func cardsValue(_ mastered: Int, _ total: Int) -> String {
        L10n.progressCardsValue.string(mastered, total)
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
        do {
            async let materials = materials.all()
            async let decks = decks.all()
            async let quizzes = quizzes.all()
            async let plans = studyPlans.all()
            async let reviews = reviewEventSource?.reviewEvents() ?? []

            // The goal comes from the profile, which may not be readable — a dashboard should still
            // render without it, so the goal bar is simply omitted rather than the screen failing.
            let stored = try? await profile.fetchProfile()

            // WHICH plan matters once a re-plan exists. `plans.first` was the store's own order, which
            // is a coin toss after a re-plan; `activePlan` is deterministic and stated in one sentence.
            let plan = ProgressCalculator.activePlan(try await plans)

            let snapshot = ProgressCalculator.snapshot(
                ProgressInput(
                    materials: try await materials,
                    decks: try await decks,
                    quizzes: try await quizzes,
                    plan: plan,
                    weeklyGoalHours: stored?.weeklyStudyGoalHours,
                    now: .now,
                    reviewEvents: try await reviews
                )
            )
            guard generation == loadGeneration else { return }
            state = .loaded(snapshot)
        } catch {
            guard generation == loadGeneration else { return }
            state = .failed(AppError.from(error))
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
    var achievements: [AchievementState] {
        guard let snapshot else { return [] }
        return AchievementEvaluator.evaluate(achievementRules, snapshot: snapshot)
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