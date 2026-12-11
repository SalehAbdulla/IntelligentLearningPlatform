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

    /// F06's archive, READ ONLY — `nil` when no archive is configured for this build.
    ///
    /// Optional rather than required so the dashboard keeps working exactly as it did before this
    /// dependency existed: a build with no archive has no archived evidence to merge, which is a fact
    /// rather than a failure.
    private let archive: (any ArchivedLearningHistoryReading)?

    /// Where earned badges are persisted, and whose they are — both `nil` by default.
    ///
    /// BADGES WERE EVALUATED AND NEVER SAVED (fixed 10 December 2026). The evaluator drew them, and
    /// `AchievementAwarder.refresh` writes them — but nothing called it, so "earned on 3 Dec" was
    /// recomputed on every launch and the instant was lost. The two things it needs are a durable
    /// store and a verified uid; the store is F07's, the uid is the one piece this feature cannot
    /// supply for itself (blocker §19.2 #5), so it arrives as a parameter instead of being guessed
    /// from a profile that does not carry it.
    ///
    /// Both default to `nil`, which is exactly the behaviour that shipped: a badge is drawn from the
    /// snapshot and nothing is written. That is also what makes this seam safe to add before the
    /// identity decision lands.
    private let achievementStore: (any AchievementStore)?
    private let userID: String?

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        archive: (any ArchivedLearningHistoryReading)? = nil,
        // The wording for "nothing has been assessed yet". Defaulted so every existing call site keeps
        // compiling and the behaviour is visible rather than accidental: an em dash is a placeholder,
        // not a sentence, and the composition replaces it with the approved key when it exists.
        notAssessedValue: String = "—",
        // The award path's two dependencies. Both `nil` ⇒ badges are drawn, nothing is written.
        achievementStore: (any AchievementStore)? = nil,
        userID: String? = nil
    ) {
        self.materials = materials
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.profile = profile
        self.archive = archive
        self.notAssessedValue = notAssessedValue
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
            cards: L10n.progressCardsMastered.string,
            unavailable: L10n.homeUnavailable.string,
            // The PDF carries the same three-way outcome as the screen: a measured figure, the
            // not-assessed wording, or "unavailable". Supplying the placeholder rather than leaving it
            // empty keeps the document consistent with what the student just read on screen.
            notAssessed: notAssessedValue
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

    /// What the mastery figure reads when NOTHING HAS BEEN ASSESSED yet.
    ///
    /// THE THIRD OUTCOME, added 10 December 2026. "Not available" is wrong here — nothing failed to
    /// load; the student simply has no quiz answers or card reviews to measure yet — and `0 %` is worse,
    /// because it states a score nobody measured. Sessions completed, minutes studied and a full plan
    /// are attendance, and attendance never becomes mastery.
    ///
    /// A TYPOGRAPHIC placeholder by default rather than a sentence: the catalogue has no approved key
    /// for this yet (`progress.notAssessed` is the owner's to add, because `L10n` is the owner's lane),
    /// and `L10nTests` fails a catalogue key with no `L10n` case, so this screen cannot add one itself.
    /// The composition supplies the approved wording through the initialiser the day it lands, with no
    /// change to this file's logic and none to the view.
    let notAssessedValue: String

    /// The four headline figures, each rendered from its optional.
    ///
    /// `nil` means "could not be read" and prints the catalogue's unavailable label; a real `0` still
    /// prints zero. The view therefore cannot accidentally show a confident zero it does not have.
    ///
    /// MASTERY TAKES THE EVIDENCE, NOT THE NUMBER (10 December 2026). Passing `masteryPercent` alone
    /// made the screen unable to tell a measured zero from an absent measurement, so a student who had
    /// only attended sessions was shown "0 %" mastery. The three-way value below is that distinction.
    func masteryValue(_ evidence: MasteryEvidence) -> String {
        switch evidence {
        case .assessed(let percent): return L10n.progressMasteryValue.string(percent)
        case .notAssessed: return notAssessedValue
        case .unavailable: return unavailableValue
        }
    }

    /// A plain percentage, for figures that are known whenever the row is drawn.
    ///
    /// Used for ADHERENCE (a subject's completed/planned sessions) and for per-topic mastery, which are
    /// not the headline blend and carry no third state. Kept separate from `masteryValue` on purpose:
    /// routing a subject's session ratio through the mastery formatter is how the two ideas get
    /// confused again.
    func percentValue(_ percent: Int) -> String {
        L10n.progressMasteryValue.string(percent)
    }

    /// A percentage that may be missing, rendered as the catalogue's unavailable label when it is.
    ///
    /// KEPT, AND NOT ROUTED THROUGH THE EVIDENCE FORM (10 December 2026). Callers that hold a plain
    /// `Int?` — `ProgressDashboardViewModelTests` asserts `masteryValue(80)`, and any future row that
    /// has no third state — still get the old behaviour: a number, or "Not available". It cannot say
    /// "not assessed", which is exactly why the headline figure uses `masteryValue(_: MasteryEvidence)`
    /// instead: a nullable percent cannot distinguish an absent measurement from an unread source.
    func masteryValue(_ percent: Int?) -> String {
        guard let percent else { return unavailableValue }
        return percentValue(percent)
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
        guard let mastered, let total else { return nil }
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
            now: .now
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

        // AFTER the figures are published, never before: a slow or failing store must not delay or
        // break the dashboard. See `awardIfPossible`.
        await awardIfPossible(snapshot)
    }

    /// Persists newly earned badges, when a durable store and a verified identity are both available.
    ///
    /// WHY IT IS NOT AN ERROR PATH: a badge that could not be saved is not a figure the student asked
    /// for, and the next load retries idempotently — `store.award` refuses an id already held, so a
    /// retry can never move an earned instant. Swallowing the failure keeps a storage fault from
    /// replacing a working dashboard with an error screen, which is the trade §18 already made for the
    /// profile read.
    private func awardIfPossible(_ snapshot: ProgressSnapshot) async {
        guard let achievementStore, let userID else { return }
        storedAchievements = (try? await AchievementAwarder.refresh(
            store: achievementStore,
            rules: achievementRules,
            snapshot: snapshot,
            userID: userID,
            now: .now
        )) ?? []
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

    /// What this student HOLDS, as persisted — empty until a store and an identity are supplied.
    ///
    /// NOT the same list as `earnedAchievements`: that one is derived from the snapshot in front of you
    /// and changes the moment a streak lapses, while this one is what the store was told and keeps the
    /// instant each badge was actually earned. The grid keys "earned" off the snapshot and "earned on"
    /// off this, which is the distinction `AchievementRow` already draws.
    private(set) var storedAchievements: [EarnedAchievement] = []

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