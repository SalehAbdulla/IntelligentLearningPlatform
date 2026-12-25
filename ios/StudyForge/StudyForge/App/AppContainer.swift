//
//  AppContainer.swift
//  StudyForge
//
//  Lightweight dependency injection. No singletons: every dependency is constructed
//  here and passed down, so nothing is reachable from a view.
//  Convention: docs/04-TECH-ARCHITECTURE-COST.md §8
//

import Foundation
import Synchronization

/// The build environment. Secrets are injected per-environment via xcconfig,
/// never committed (see .gitignore).
enum AppEnvironment: String, Sendable, CaseIterable {
    case dev
    case staging
    case prod

    /// The environment this build runs as.
    ///
    /// Debug builds are Development, which is what permits the local-emulator Firebase
    /// configuration. A Release build is Production and therefore REQUIRES a real
    /// `GoogleService-Info.plist`, `FirebaseBootstrap` stops the app at launch rather
    /// than let a release build run against a fake project.
    static var current: AppEnvironment {
        #if DEBUG
        .dev
        #else
        .prod
        #endif
    }

    var displayName: String {
        switch self {
        case .dev: "Development"
        case .staging: "Staging"
        case .prod: "Production"
        }
    }
}

/// Where a signed-in student is in the profile wizard, as far as the SERVER knows.
///
/// Modelled on `hasResolvedAuth` for the same reason: the app must be able to tell "we have
/// not asked yet" apart from "they have no profile". Collapsing the two is what makes an app
/// flash the wrong screen at launch, here, either the wizard at a student who finished it
/// months ago, or the home screen at one who has never seen it.
enum ProfileStatus: Sendable, Equatable {

    /// Not asked yet, a fresh container, or a user has just signed out.
    case unknown

    /// A read is in flight.
    case loading

    /// The account has no COMPLETE profile: the wizard should run.
    case incomplete

    /// The profile is complete: the student belongs on their home screen.
    case complete

    /// The read failed.
    ///
    /// Deliberately distinct from `.incomplete`, because the two call for opposite behaviour:
    /// a failed read must NOT send a student into a wizard that will try to write over a
    /// profile the app could not read. `RootView` treats this like `.complete` and lets the
    /// student through, being unable to confirm the profile must not lock anybody out of
    /// their own account.
    case failed

    /// True once an answer exists, including a failed one. The gate waits only while this is
    /// false.
    var isResolved: Bool { self == .complete || self == .incomplete || self == .failed }
}

/// Root dependency container.
///
/// Services are added here as they are built (AuthService, AIRouter, PaymentGateway, …).
/// Each must be protocol-backed so it can be replaced with a mock in tests and previews.
@MainActor
@Observable
final class AppContainer {

    let environment: AppEnvironment

    /// Which Firebase configuration the app started with. Shown in diagnostics, so
    /// "why can't I see my data?" has a one-line answer.
    let firebaseSource: FirebaseConfigurationSource

    /// Authentication. Protocol-backed, so screens can be previewed and tested with
    /// `MockAuthService` and no Firebase project at all.
    let auth: any AuthService

    /// Remembers whether the user has finished onboarding (A02–A04). Protocol-backed so a
    /// test can put it in a known state, and so `UserDefaults.standard` is never touched
    /// from the view layer.
    let onboarding: any OnboardingStore

    /// Profile writes for the signed-in student (B01). Protocol-backed for the same reason
    /// as `auth`: the wizard is previewable and testable with no Firebase project.
    let profile: any ProfileService

    /// Where the profile wizard's academic step gets its quick-picks (F01, and C01/F02's seam).
    ///
    /// The ONLY place the catalogue's source is chosen. Screens take an `AcademicCatalogue` value
    /// and never ask where it came from, which is what makes replacing the seeded store with F02's
    /// real one a change here rather than an edit at every call site. It has to be a store and not
    /// a plain constant: the real source can never be a client value, because `courses/{courseId}`
    /// is readable only by an enrolled student and the wizard runs before enrolment exists.
    let courseCatalogue: any CourseCatalogueStore

    /// The student's materials (F02). LOCAL-FIRST, and the store owns where they live (D24): the
    /// app never uploads a source file, because the model that reads it runs here too.
    /// Protocol-backed so a screen can be previewed and tested with `InMemoryMaterialStore` and
    /// touch no disk at all.
    let materials: any MaterialStore

    /// The media host that stores a material's SOURCE FILE (F02).
    ///
    /// Local-first is unchanged for the record and for the extracted text, `materials` still
    /// owns both. This service exists for the one thing D24 accepted it could not do: let an
    /// imported file reach a second device and the other members of a shared folder. Firebase
    /// Storage stays closed to this project (D24, `OR_BACR2_59`), so the bytes go to a media
    /// host over HTTPS instead, see `MediaStorageService`. Protocol-backed so a preview and a
    /// test upload into `InMemoryMediaStorageService` and touch no network.
    let media: any MediaStorageService

    /// The student's saved AI summaries (F03). LOCAL-FIRST, like `materials`, and owned by the
    /// same "no source file leaves the device" decision, a summary is derived from text that
    /// already lives here. Protocol-backed so a screen can be previewed and tested with
    /// `InMemorySummaryStore`.
    let summaries: any SummaryStore

    /// The three-tier AI router (F03). One place decides which engine runs a task, so no screen
    /// ever hard-codes an engine. Constructed here like every other service, so a preview or a
    /// test can swap in a router whose engines are all mocks.
    let ai: AIRouter

    /// The student's flashcard decks (F04). LOCAL-FIRST, like `materials` and `summaries`, so a
    /// review session works offline. Protocol-backed so screens can be previewed and tested with
    /// `InMemoryDeckStore`.
    let decks: any DeckStore

    /// The student's quizzes (F05). LOCAL-FIRST, like the other AI artefacts, so a quiz can be
    /// taken offline. Protocol-backed so screens can be previewed and tested with
    /// `InMemoryQuizStore`.
    let quizzes: any QuizStore

    /// The student's study plans (F06). LOCAL-FIRST, like the other derived artefacts, so the plan
    /// is viewable offline. Protocol-backed so screens can be previewed and tested with
    /// `InMemoryStudyPlanStore`.
    let studyPlans: any StudyPlanStore

    /// The student's shared study folders (F08). LOCAL-FIRST, like the other derived artefacts, so a
    /// folder is usable before a Firebase project is configured. Protocol-backed so screens can be
    /// previewed and tested with `InMemoryFolderStore`.
    let folders: any FolderStore

    /// The student's bookmark collections (F10). LOCAL-FIRST, like the other derived artefacts, so a
    /// collection is usable with no connection at all, which is the offline-first story I18 tells.
    /// Protocol-backed so screens can be previewed and tested with `InMemoryBookmarkStore`.
    let bookmarks: any BookmarkStore

    /// The student's group revision spaces (F09). LOCAL-FIRST, so the board, chat and live quiz are
    /// demonstrable before a realtime backend exists; the protocol is the seam that backend swaps in
    /// behind. Protocol-backed so screens can be previewed and tested with `InMemoryGroupStore`.
    let groups: any GroupStore

    /// The student's notification inbox and their notification choices (F14). LOCAL-FIRST, like the
    /// other derived stores, so the inbox renders with no project configured. Protocol-backed so
    /// screens can be previewed and tested with `InMemoryNotificationStore`.
    let notifications: any NotificationStore

    /// F14-g — staff-authored announcements (a user, a group, a role or everyone). Written by a
    /// tutor/admin composer on Profile and folded into each recipient's own inbox on load.
    let staffAnnouncements: any StaffAnnouncementStore

    /// The system permission prompt, behind a protocol (F14, M02). Protocol-backed so the primer is
    /// previewable and testable without a real prompt appearing.
    let notificationAuthorizer: any NotificationAuthorizer

    /// Posts a notification to the system (F14). Protocol-backed so the "send a test reminder" action
    /// is testable without a real banner, and so previews never fire one.
    let notificationScheduler: any NotificationScheduler

    /// The dated study-session reminders (F14/F06). The same seam
    /// `ReminderSyncingStudyPlanStore` writes through and the "scheduled reminders" screen reads, so
    /// the screen shows the system's own pending list rather than a second copy of it.
    let studyReminders: any StudyReminderScheduler

    /// A notification tapped from OUTSIDE the view tree and waiting for a root to show it (F14).
    ///
    /// One instance per launch. `ForegroundNotificationPresenter` writes to it from the notification
    /// centre's delegate — a place that holds no views — and the roots read it. Shared through the
    /// container rather than being a singleton so a preview or a test can hold its own.
    let notificationRoute: NotificationRoute

    /// F14-b — the ONE unread count every bell reads (Home, tutor Studio, admin, the inbox).
    ///
    /// Shared through the container so the bell and the inbox cannot disagree: whichever screen
    /// marks a row read refreshes this model and every other bell redraws from it.
    @MainActor let notificationBadge: NotificationBadgeModel

    /// F14-c / F06-N4 — the lifecycle hook that re-reconciles reminders when permission, the
    /// preferences or the scene change, with no plan write (docs/24 §4.2).
    ///
    /// M3's `ReminderReconciliationCoordinator` was handed over with the three calls prepared and
    /// not applied, because the hook points live in F14 / app-lifecycle files. This is the ONE
    /// instance those calls share; it lives on the container so the authorizer, the Preferences
    /// screen and the scene observer all reach the same coordinator.
    @MainActor let reminderReconciler: ReminderReconciliationCoordinator

    /// Can forget the signed-in account's on-device copies (F01's sign-out choice). `nil` when this
    /// build has nothing local per account — a Firestore library, a preview — so the sign-out
    /// dialogue does not offer to remove what was never there.
    let offlineCopies: (any OfflineCopyClearing)?

    /// C08's cover images. `nil` in previews and tests, which then show the type icon.
    let materialCovers: (any MaterialCoverStore)?

    /// F02-c — the last page read in each material, so the reader reopens where the student left
    /// it. Protocol-backed so previews/tests never touch `UserDefaults`.
    let readingPosition: any ReadingPositionStoring

    /// The student's recent search queries (M05). Small and local, behind a protocol so the
    /// recent-searches rule is testable without touching the real `UserDefaults`.
    let recentSearches: any RecentSearchStore

    /// F02-e — where the library's search text, sort and filter are kept between launches. One
    /// shared store so the student Library tab, the Home library and the saved-collection list
    /// all restore the same view. Protocol-backed so previews/tests never touch `UserDefaults`.
    let libraryBrowseState: any LibraryBrowseStateStoring

    /// The platform's AI settings and the admin audit trail (F12, K07/K08). LOCAL-FIRST, so the admin
    /// panel is demonstrable before a backend serves `aiConfig`. Protocol-backed so screens can be
    /// previewed and tested with `InMemoryAIConfigurationStore`.
    let aiConfigurations: any AIConfigurationStore

    /// The platform directory (F12, K01–K03). A LOCAL STAND-IN for the cohort-wide `users` query: on
    /// device it starts empty and only a backend can fill it, which is why the roster screens are
    /// honest rather than invented. Protocol-backed so previews can seed `PlatformUser.samples`.
    let adminDirectory: any AdminDirectoryStore

    /// The moderation queue (F12, K04/K05). LOCAL-FIRST, like the other admin stores, so the queue is
    /// demonstrable before a backend serves `reports`. Protocol-backed so screens can be previewed and
    /// tested with `InMemoryModerationStore`.
    let moderation: any ModerationStore

    /// The platform taxonomy (F12, K06). LOCAL-FIRST, like the other admin stores, so the subjects and
    /// tags are curatable before a backend exists. Protocol-backed so screens can be previewed and
    /// tested with `InMemoryTaxonomyStore`.
    let taxonomy: any TaxonomyStore

    /// Sent and scheduled announcements (F12, K09). LOCAL-FIRST, like the other admin stores, so the
    /// composer and its recent list work before a backend exists. Protocol-backed so screens can be
    /// previewed and tested with `InMemoryBroadcastStore`.
    let broadcasts: any BroadcastStore

    /// The account's entitlement and payment receipts (F13). LOCAL-FIRST, like the other
    /// derived stores, so the paywall and the manage screen are demonstrable before a Tap
    /// account and a Blaze plan exist (docs/09 D22). Protocol-backed so screens can be
    /// previewed and tested with `InMemorySubscriptionStore`.
    let subscriptions: any SubscriptionStore

    /// Whoever takes the money (F13). Protocol-backed so `SimulatedTapGateway` serves the
    /// demo and the tests while `TapPaymentsGateway` / `StoreKitGateway` remain the swap-in
    /// seam that docs/04 §6's App-Store-compliance argument depends on.
    let payments: any PaymentGateway

    /// The tutor studio's courses, roster, review queue and announcements (F11). LOCAL-FIRST,
    /// like the other derived stores, so the studio is demonstrable before a Firebase project and
    /// a tutor role claim exist (docs/09 D22). Protocol-backed so screens can be previewed and
    /// tested with `InMemoryCourseStore`.
    let courses: any CourseStore

    /// The student's coach conversations and their answer ratings (F15). LOCAL-FIRST, like the
    /// other derived stores, so the companion is demonstrable before a Firebase project exists.
    let coach: any CoachStore

    /// The on-device retrieval index (F15). The vectors never leave the device, see
    /// `LocalRetrievalService` for why that is a privacy decision rather than a storage one.
    let retrieval: any RetrievalService

    /// The adaptive study-path planner (F15, M3's layer).
    let coachPlanner: any CoachPlanningService

    #if DEBUG
    /// Demo data for design review (DEBUG only). Holds no data — the seeder writes through the
    /// stores above, and this only says what is seeded and bumps a token screens re-read on.
    let demo: DemoDataCenter
    #endif

    /// Retrieval plus grounded answering (F15). Built here so the router and the library it reads
    /// through are the same ones every other feature uses.
    let coachService: CoachService

    /// The signed-in user, or `nil` before authentication completes.
    /// Drives `RootView`'s routing.
    var session: UserSession?

    /// True once auth has answered for the first time. Distinguishes "not signed in"
    /// from "we don't know yet", the difference between a correct launch and a
    /// sign-in screen that flashes and disappears.
    var hasResolvedAuth: Bool

    /// Where the signed-in student is in the profile wizard, according to the server.
    /// Drives `RootView`'s choice between the wizard and the home screen.
    ///
    /// Settable so a preview or a test can put the app in a known state, exactly as
    /// `hasResolvedAuth` is, and because the DEBUG launch arguments need to.
    var profileStatus: ProfileStatus = .unknown

    /// The academic step's quick-picks, resolved once at launch.
    ///
    /// A plain value rather than a `LoadState`, deliberately. The source is a local list today, so
    /// a spinner would be theatre, and a screen that waited on it could not draw before it arrived
    /// even though the form is answerable without it. `AcademicCatalogue.empty` is the honest
    /// pre-answer state, and it keeps the year control usable, which is the one thing a student
    /// cannot type around.
    private(set) var catalogue: AcademicCatalogue = .empty

    /// The document the last `resolveProfile()` read, kept for the wizard.
    ///
    /// Two things need it and neither can ask for it again without a second round trip: the
    /// wizard opens at the first step this profile has NOT answered, and the confirmation
    /// screen summarises the steps it HAS.
    private(set) var storedProfile: StoredProfile?

    /// The student's saved format preference, for the AI generators.
    ///
    /// The answer B02 writes (`users/{uid}.learningStyle`) was, until this, never read back
    /// anywhere: every generator took its `learningStyle` parameter default (`.visual`), so
    /// the choice a student made on B02 changed nothing in what the AI produced. This is the
    /// one read that closes that loop — it falls back to `.visual` only when the profile has
    /// not been read or has no answer.
    var learningStyle: LearningStyle { storedProfile?.learningStyle ?? .visual }

    /// The student's saved target grade (B03), for the AI prompts — `nil` when unanswered,
    /// in which case the prompt adds no ambition line at all. This was the one wizard answer
    /// nothing read: `TargetGrade.ambition` documented "later features should read this"
    /// and no feature did.
    var targetGrade: TargetGrade? { storedProfile?.targetGrade }

    /// The auth-state observation task.
    ///
    /// Held behind a `Mutex` and marked `nonisolated` so `deinit`, which is not
    /// main-actor isolated, can cancel it. A plain `@MainActor var` cannot be touched
    /// from `deinit` under strict concurrency.
    private nonisolated let authObservation = Mutex<Task<Void, Never>?>(nil)

    init(
        environment: AppEnvironment,
        firebaseSource: FirebaseConfigurationSource,
        auth: any AuthService,
        profile: any ProfileService,
        courseCatalogue: any CourseCatalogueStore = SeededCourseCatalogueStore(),
        // Defaulted so a container built for a preview or a test needs no disk: see `materials`.
        materials: any MaterialStore = InMemoryMaterialStore(),
        media: any MediaStorageService = InMemoryMediaStorageService(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        // Tier 1 is the real Gemini engine, not the mock: the demo runs in the Simulator, where
        // tier 0 cannot run, so a mock here would make every summary, card and quiz stand-in
        // content. `GeminiCloudProvider` reports unavailable until a key is configured, and the
        // router then falls through with a NAMED reason instead of failing at the tap.
        ai: AIRouter = AIRouter(
            providers: [.onDevice: OnDeviceProvider(), .firebaseAI: GeminiCloudProvider()],
            governor: AICostGovernor()
        ),
        decks: any DeckStore = InMemoryDeckStore(),
        quizzes: any QuizStore = InMemoryQuizStore(),
        studyPlans: any StudyPlanStore = InMemoryStudyPlanStore(),
        folders: any FolderStore = InMemoryFolderStore(),
        bookmarks: any BookmarkStore = InMemoryBookmarkStore(),
        groups: any GroupStore = InMemoryGroupStore(),
        notifications: any NotificationStore = InMemoryNotificationStore(),
        staffAnnouncements: any StaffAnnouncementStore = InMemoryStaffAnnouncementStore(),
        notificationAuthorizer: any NotificationAuthorizer = InMemoryNotificationAuthorizer(),
        notificationScheduler: any NotificationScheduler = InMemoryNotificationScheduler(),
        studyReminders: any StudyReminderScheduler = InMemoryStudyReminderScheduler(),
        notificationRoute: NotificationRoute? = nil,
        notificationBadge: NotificationBadgeModel? = nil,
        reminderReconciler: ReminderReconciliationCoordinator? = nil,
        offlineCopies: (any OfflineCopyClearing)? = nil,
        materialCovers: (any MaterialCoverStore)? = nil,
        readingPosition: any ReadingPositionStoring = InMemoryReadingPositionStore(),
        recentSearches: any RecentSearchStore = InMemoryRecentSearchStore(),
        libraryBrowseState: any LibraryBrowseStateStoring = InMemoryLibraryBrowseStateStore(),
        aiConfigurations: any AIConfigurationStore = InMemoryAIConfigurationStore(),
        adminDirectory: any AdminDirectoryStore = InMemoryAdminDirectoryStore(),
        moderation: any ModerationStore = InMemoryModerationStore(),
        taxonomy: any TaxonomyStore = InMemoryTaxonomyStore(),
        broadcasts: any BroadcastStore = InMemoryBroadcastStore(),
        // Defaulted so a preview or a test gets an in-memory entitlement store and a
        // simulated gateway, no disk, no network, no Firebase project.
        subscriptions: any SubscriptionStore = InMemorySubscriptionStore(),
        payments: (any PaymentGateway)? = nil,
        courses: any CourseStore = InMemoryCourseStore(),
        coach: any CoachStore = InMemoryCoachStore(),
        retrieval: any RetrievalService = LocalRetrievalService(),
        coachPlanner: any CoachPlanningService = LocalCoachPlanner(),
        coachService: CoachService? = nil,
        onboarding: any OnboardingStore = UserDefaultsOnboardingStore()
    ) {
        self.environment = environment
        self.firebaseSource = firebaseSource
        self.auth = auth
        self.profile = profile
        self.courseCatalogue = courseCatalogue
        self.materials = materials
        self.media = media
        self.summaries = summaries
        self.ai = ai
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.folders = folders
        self.bookmarks = bookmarks
        self.groups = groups
        self.notifications = notifications
        self.staffAnnouncements = staffAnnouncements
        self.notificationAuthorizer = notificationAuthorizer
        self.notificationScheduler = notificationScheduler
        self.studyReminders = studyReminders
        self.notificationRoute = notificationRoute ?? NotificationRoute()
        self.notificationBadge = notificationBadge ?? NotificationBadgeModel(store: notifications)
        self.reminderReconciler = reminderReconciler
            ?? ReminderReconciliationCoordinator(reconciler: NoopReminderReconciler())
        self.offlineCopies = offlineCopies
        self.materialCovers = materialCovers
        self.readingPosition = readingPosition
        self.recentSearches = recentSearches
        self.libraryBrowseState = libraryBrowseState
        self.aiConfigurations = aiConfigurations
        self.adminDirectory = adminDirectory
        self.moderation = moderation
        self.taxonomy = taxonomy
        self.broadcasts = broadcasts
        self.subscriptions = subscriptions
        // Development stays on the deterministic simulator, so the demo and CI never depend on
        // a deployed function or a Tap account. Staging uses Tap; production uses StoreKit (a
        // real App Store release must). See `defaultGateway`.
        self.payments = payments ?? Self.defaultGateway(environment: environment, store: subscriptions)
        self.courses = courses
        self.coach = coach
        self.retrieval = retrieval
        self.coachPlanner = coachPlanner
        // Built from the router and library above rather than injected, so a preview or a test that
        // swaps either one gets a coach that follows it.
        self.coachService = coachService
            ?? CoachService(retrieval: retrieval, router: ai, materials: materials)
        #if DEBUG
        self.demo = DemoDataCenter()
        #endif
        self.onboarding = onboarding
        self.hasResolvedAuth = false
        self.session = auth.currentSession()
    }

    /// Pushes the stored admin AI configuration into the live router and governor.
    ///
    /// Called at launch and again whenever the admin saves, so the settings are never only on disk.
    func applyAIConfiguration() async {
        guard let configuration = try? await aiConfigurations.configuration() else { return }
        ai.policy = configuration.policy
        ai.governor.limitOverride = configuration.dailyQuotaOverride
    }

    /// Asks the catalogue store what the wizard's pickers should offer.
    ///
    /// Called once at launch, like `applyAIConfiguration`. A failure leaves `AcademicCatalogue.empty`
    /// in place rather than surfacing an error: the catalogue is suggestions, both text pickers
    /// accept typed input, and `empty` keeps the year control answerable, so there is nothing here
    /// worth interrupting a student about. F02's real source is the first thing that could change
    /// that, and it is a change inside this one function.
    func loadCatalogue() async {
        catalogue = (try? await courseCatalogue.catalogue()) ?? .empty
    }

    /// Begins observing authentication state.
    ///
    /// Called once from the app's launch, not from an initialiser, so that a container
    /// built for a preview or a test does not silently start a background subscription.
    func start() {
        guard authObservation.withLock({ $0 == nil }) else { return }

        // The admin's AI settings are applied once at launch, so the FIRST generation of the session
        // already obeys the policy the panel last saved (F12, K07) rather than only the next one.
        Task { await applyAIConfiguration() }

        // The wizard's quick-picks, resolved once for the same reason: the academic step should
        // render with them already in hand rather than asking while the student is looking at it.
        Task { await loadCatalogue() }

        #if DEBUG
        // F14-g — a DEBUG build's directory (`FileAdminDirectoryStore`) starts empty, so the staff
        // composer's audience picker read "Students 0 people / Tutors 0 people" and the user search
        // found nobody. Seed it once when it is empty so the roster has the seeded accounts.
        Task { await seedDirectoryIfEmpty() }
        #endif

        let task = Task { [weak self] in
            guard let stream = self?.auth.stateChanges() else { return }
            for await state in stream {
                guard let self else { return }
                self.session = state.session
                if state.isResolved { self.hasResolvedAuth = true }
                // Re-checked on every auth event, not just the first: a sign-out has to
                // clear the answer, and signing in as somebody else has to re-ask.
                await self.refreshProfileStatus(for: state.session)
                #if DEBUG
                // `-demoProfile busy` seeds that profile the first time a student session lands,
                // so screenshots and CI can put the app in a known state without tapping.
                await self.applyRequestedDemoProfileOnce()
                #endif
            }
        }
        authObservation.withLock { $0 = task }
    }

    #if DEBUG
    /// Set once the `-demoProfile` launch argument has been applied, so repeated auth events do
    /// not re-seed (seeding is idempotent anyway, but there is no reason to do the work twice).
    private var didApplyRequestedDemoProfile = false

    /// Applies `-demoProfile <name>` once a student session exists. Developer tool; `#if DEBUG`.
    private func applyRequestedDemoProfileOnce() async {
        guard !didApplyRequestedDemoProfile,
              let profile = Self.requestedDemoProfile()
        else { return }
        didApplyRequestedDemoProfile = true
        await demo.seed(profile, in: self)
    }

    /// F14-g — seeds the DEV build's directory once, when it is empty, with the seeded demo
    /// accounts + a handful of students. So the staff composer's audience picker shows counts and
    /// the user search has rows (a live directory starts empty and reads "0 people" otherwise).
    /// Only ever adds the `seed_…` ids; a directory that already has anything is left alone.
    private func seedDirectoryIfEmpty() async {
        guard let existing = try? await adminDirectory.users(), existing.isEmpty else { return }
        for account in DemoStaffFixtures.seededDirectoryAccounts() {
            try? await adminDirectory.save(account)
        }
    }
    #endif

    /// Asks the server whether the signed-in student has a profile, and records the answer.
    ///
    /// Called when a verified session appears and again when the student leaves the wizard's
    /// confirmation screen, so the next launch knows without being told. A call while a read
    /// is already in flight is ignored, so the two callers cannot produce two reads of the
    /// same document.
    func resolveProfile() async {
        guard profileStatus != .loading else { return }

        profileStatus = .loading
        do {
            let stored = try await profile.fetchProfile()
            storedProfile = stored
            profileStatus = (stored?.isComplete == true) ? .complete : .incomplete
        } catch {
            // "We could not ask" is an answer, not a reason to wait forever. The gate
            // deliberately does not block on it, see `ProfileStatus.failed`.
            storedProfile = nil
            profileStatus = .failed
        }
    }

    /// Keeps `profileStatus` honest as the session changes.
    ///
    /// The reset to `.unknown` when there is no verified user is load-bearing: leaving the
    /// previous answer in place would let the next person to sign in on this device launch
    /// straight past the wizard on the strength of somebody else's profile.
    private func refreshProfileStatus(for session: UserSession?) async {
        guard let session, session.isEmailVerified else {
            profileStatus = .unknown
            // The document goes with it: the next person to sign in must not inherit the
            // previous student's answers as the starting point of their wizard.
            storedProfile = nil
            return
        }
        await resolveProfile()
    }

    deinit {
        // Cancelled explicitly: without this, a container created and discarded, as
        // previews and tests do, would leave a task awaiting a stream forever.
        authObservation.withLock { $0?.cancel() }
    }
}

// MARK: - Convenience factories

extension AppContainer {

    /// The container the app launches with.
    ///
    /// Configures Firebase and selects the real auth service, except in a unit-test
    /// host, where Firebase is not configured at all and the mock is used instead. That
    /// keeps tests fast and hermetic: they assert on protocols and mocks, never on a
    /// live project or a running emulator.
    static func live(environment: AppEnvironment) -> AppContainer {
        let source = FirebaseBootstrap.configure(environment: environment)
        let auth: any AuthService = source == .skippedForTests
            ? MockAuthService(latency: .zero)
            : FirebaseAuthService()
        // Same rule as auth: with no project configured there is nothing to write to, so
        // the mock keeps the app runnable rather than failing at the first save.
        let profile: any ProfileService = source == .skippedForTests
            ? MockProfileService(latency: .zero)
            : FirebaseProfileService()

        // THE LIBRARY, AND WHY THIS IS NO LONGER FILE-ONLY
        // ------------------------------------------------
        // D24 kept materials on the device because there was nowhere else to put them. D29 added the
        // cloud copy of the SOURCE FILE, and D34 makes the RECORD live in `materials/{id}`, so a
        // material is now visible on a second device and to the tutor screens that cite it.
        //
        // The file store does not go away: with no real project configured - the emulator, or a test
        // host - there is no Firestore to write to, and the file store is the honest fallback that
        // keeps the app runnable. `-seedLibrary` still wins, because a seeded demo must not depend on
        // whatever is in the database today.
        //
        // The ordering matters: seed hatch first (DEBUG only), then the real project, then the file
        // store. A shipping build can never be seeded, and can never fall back to a file silently
        // while claiming to be a Firestore build.
        let materials: any MaterialStore = {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-seedLibrary") {
                return InMemoryMaterialStore(seededWith: Material.samples)
            }
            #endif
            if source == .realProject {
                return FirestoreMaterialStore(auth: auth)
            }
            // Per-account shelves. The uid is read at each call rather than captured here, because
            // this store is built before anyone has signed in and outlives the first sign-out — a
            // captured value would be `nil` forever, or worse, permanently the first student's.
            return FileMaterialStore(ownerId: { auth.currentSession()?.id })
        }()

        // `-seedDemo` opens the app in the state the DEMO starts in: a verified student whose
        // profile is FINISHED, so the gate does not send them to the wizard, with a library that
        // is already populated. The run sheet's step 1 is *"sign in as a student → dashboard with
        // real seeded data"*, and without this the only way to reach that state is to complete the
        // wizard and import a PDF by hand on every fresh simulator, which is also why the app is
        // normally left signed in before a demo rather than signed into.
        //
        // Same kind of hatch as the two below, and DEBUG-only for the same reason: it FABRICATES
        // a session and a profile, and a shipping build must never do that.
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-seedDemo") {
            // `-seedRole student|tutor|admin` chooses WHICH role the demo fabricates.
            //
            // Without it, every role demo is a student demo, and the two role-specific shells
            // (`RoleShellView`) can only be seen by signing in against the live project as a
            // seeded account. This environment has no tap automation, so a screenshot of the
            // tutor or admin shell would otherwise be unreachable — the same reason
            // `-onboardingPage` and `-profileSetupStep` exist. It only chooses which session is
            // fabricated; it cannot escalate a real account, and it is compiled out of Release.
            let requestedRole = ProcessInfo.processInfo.arguments
                .firstIndex(of: "-seedRole")
                .flatMap { flag -> AppRole? in
                    let value = flag + 1
                    let arguments = ProcessInfo.processInfo.arguments
                    guard value < arguments.endIndex else { return nil }
                    return AppRole(rawValue: arguments[value].lowercased())
                } ?? .student

            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(
                    initialState: .signedIn(.demo(role: requestedRole)),
                    latency: .zero
                ),
                profile: MockProfileService(latency: .zero, seededProfile: .preview),
                materials: InMemoryMaterialStore(seededWith: Material.samples),
                // B05's hero card needs a plan with sessions TODAY, or it renders its empty
                // state and a screenshot of the home proves nothing about the card.
                studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
                // The inbox opened on "Nothing new": the seed container passed no store, so
                // the notifications collection started EMPTY and the reminder planner folds
                // nothing once today's demo sessions are in the past. Seed the same three
                // notifications the Busy demo profile uses (study reminder, quiz due,
                // achievement), dated relative to now so they land under Today.
                notifications: InMemoryNotificationStore(seededWith: DemoFixtures.busyNotifications(now: .now)),
                // F14-g — share the on-disk staff announcement feed with the tutor/admin demo
                // and the live build, so a message one sends reaches this student's inbox.
                staffAnnouncements: FileStaffAnnouncementStore()
            )
        }
        #endif

        #if DEBUG
        // `-seedProfileSetup` opens B01 (the profile wizard's academic step).
        //
        // B01 is arguably the hardest screen in F01 to reach by hand: it sits BEHIND a
        // verified account, so getting there honestly means creating an account against a
        // live project and then opening a real verification email. It also seeds a
        // VERIFIED session, which is what `.preview` is for, hence a separate flag from
        // `-seedUnverifiedSession`, whose whole point is the unverified state.
        //
        // Both use the mock service, so nothing is written to any project, and both are
        // compiled out of Release: a shipping build must never fabricate a session for a
        // screen that writes to `users/{uid}`.
        if ProcessInfo.processInfo.arguments.contains("-seedProfileSetup") {
            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
                profile: MockProfileService(latency: .zero)
            )
        }

        // `-seedUnverifiedSession` opens the app directly on A06.
        //
        // A06 is otherwise the hardest screen in F01 to look at: reaching it honestly means
        // completing sign-up against a live project and then finding a real verification
        // email. This is the same kind of escape hatch as `-onboardingPage`, and it is
        // compiled out of Release for the same reason, it FABRICATES a session, and a
        // shipping build must never do that.
        //
        // It swaps in the mock rather than mutating a Firebase session, so no account is
        // created and nothing is written to the project.
        if ProcessInfo.processInfo.arguments.contains("-seedUnverifiedSession") {
            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(
                    initialState: .signedIn(unverifiedPreviewSession),
                    latency: .zero
                ),
                profile: MockProfileService(latency: .zero)
            )
        }
        // `-previewSignedOut` opens the app on the signed-out branch: log in, or whichever screen
        // `-authRoute signup|forgot` names.
        //
        // WHY A HATCH FOR THIS AT ALL
        // Reaching A05/A07/A08 by hand means signing OUT of a working account first, which throws
        // away the session the next demo needs. This makes the signed-out branch a launch argument
        // instead of a destructive sequence, and like every other hatch it is DEBUG-only and cannot
        // authenticate anybody: it swaps in the MOCK service, so no Firebase session is created or
        // destroyed.
        if ProcessInfo.processInfo.arguments.contains("-previewSignedOut") {
            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(initialState: .signedOut, latency: .zero),
                profile: MockProfileService(latency: .zero),
                onboarding: InMemoryOnboardingStore(hasCompletedOnboarding: true)
            )
        }

        // `-previewOnboarding` opens the pager, together with `-onboardingPage N` for the slide.
        // Separate from the flag above because "signed out" and "onboarding not yet seen" are two
        // different states, and only the second shows A02-A04.
        if ProcessInfo.processInfo.arguments.contains("-previewOnboarding") {
            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(initialState: .signedOut, latency: .zero),
                profile: MockProfileService(latency: .zero),
                onboarding: InMemoryOnboardingStore(hasCompletedOnboarding: false)
            )
        }
        #endif

        // F06 session reminders: the production plan store is wrapped so every persisted
        // change reconciles dated reminders; the F14 graph below is shared with the
        // wrapper (one store/authorizer instance each, no duplicate services).
        let sharedNotificationStore: any NotificationStore = {
            // The inbox and the choices are cloud data; the SCHEDULING of a local notification is not,
            // and stays on the device (`SystemNotificationScheduler`). The rules for `notifications`
            // were deployed on 2 Dec, which is what makes this selection safe (docs/23 §3.8).
            if source == .realProject {
                return FirestoreNotificationStore(auth: auth)
            }
            return FileNotificationStore()
        }()
        let sharedNotificationAuthorizer = SystemNotificationAuthorizer()
        // Summaries follow materials: the seed hatch first (a demo must not depend on the database),
        // then the real project, then the file store. This is the store the sign-up screen's "only
        // summaries sync" promise depends on (docs/23 §3.2).
        let summaries: any SummaryStore = {
            if source == .realProject {
                return FirestoreSummaryStore(auth: auth)
            }
            return FileSummaryStore()
        }()

        // Decks are a document + a subcollection (docs/05 §3), so they follow the same selection rule:
        // real project → Firestore, otherwise the file store that keeps the app runnable offline.
        let decks: any DeckStore = {
            if source == .realProject {
                return FirestoreDeckStore(auth: auth)
            }
            return FileDeckStore()
        }()

        // Quizzes span three collections (quiz, questions subcollection, immutable quizAttempts), so
        // the store does more than read one document. Same selection rule as the rest.
        let quizzes: any QuizStore = {
            if source == .realProject {
                return FirestoreQuizStore(auth: auth)
            }
            return FileQuizStore()
        }()

        // Storage and reminders are decided separately, on purpose. Storage swaps to Firestore when a
        // real project is configured; `ReminderSyncingStudyPlanStore` (M3's decorator, docs/26 §5)
        // stays OUTSIDE either way, because it writes to its inner store first and only then reconciles
        // reminders — and reminder logic must not depend on where the plan is stored.
        let planStorage: any StudyPlanStore = {
            if source == .realProject {
                return FirestoreStudyPlanStore(auth: auth)
            }
            return FileStudyPlanStore()
        }()

        // Folders and groups are the two SHARED collections: the read permission is a membership
        // subcollection, and the list query is `memberUids arrayContains uid`, not `ownerUid == uid`.
        let folders: any FolderStore = {
            if source == .realProject {
                return FirestoreFolderStore(auth: auth)
            }
            return FileFolderStore()
        }()

        // A group chat is append-only, because the rules give every message exactly one author. Joining
        // by invite code needs a server-side lookup, and the store says so rather than letting a client
        // query return nothing for every real invitee.
        let groups: any GroupStore = {
            if source == .realProject {
                return FirestoreGroupStore(auth: auth)
            }
            return FileGroupStore()
        }()

        // One instance for both directions: the plan store schedules through it, and the
        // "scheduled reminders" screen lists what is pending in the same centre.
        let studyReminderScheduler = SystemStudyReminderScheduler()

        // Covers live beside the library, and are per account for the same reason it is: a second
        // student on this device must not see the first one's pages.
        let materialCovers = FileMaterialCoverStore(ownerId: { auth.currentSession()?.id })

        // F14-c / F06-N4: one coordinator over the SAME plan store the app writes through, so the
        // three lifecycle hooks (permission change, preferences change, scene active) and the
        // container's reminder screen all reconcile through it.
        let studyPlans: any StudyPlanStore = ReminderSyncingStudyPlanStore(
            inner: planStorage,
            notifications: sharedNotificationStore,
            authorizer: sharedNotificationAuthorizer,
            reminderScheduler: studyReminderScheduler
        )
        let reminderReconciler = ReminderReconciliationCoordinator(
            reconciler: studyPlans as? any ReminderReconciling ?? NoopReminderReconciler()
        )

        return AppContainer(
            environment: environment,
            firebaseSource: source,
            auth: auth,
            profile: profile,
            materials: materials,
            media: CloudinaryMediaStorageService(),
            summaries: summaries,
            decks: decks,
            quizzes: quizzes,
            studyPlans: studyPlans,
            folders: folders,
            bookmarks: FirestoreBookmarkStore(auth: auth),
            groups: groups,
            notifications: sharedNotificationStore,
            // F14-g — staff announcements are a shared, audience-addressed feed on device; each
            // recipient's inbox folds in the ones addressed to them (see StaffAnnouncement).
            staffAnnouncements: FileStaffAnnouncementStore(),
            notificationAuthorizer: sharedNotificationAuthorizer,
            notificationScheduler: SystemNotificationScheduler(),
            studyReminders: studyReminderScheduler,
            reminderReconciler: reminderReconciler,
            // The local library, when it is the file-backed one: it is the only store that keeps
            // anything per account to remove. The covers are a second store with the same job, so
            // "remove my copies" has to clear both — a library-only clear would leave the pages.
            offlineCopies: CompositeOfflineClearing(clearers: [
                materials as? any OfflineCopyClearing,
                materialCovers
            ].compactMap { $0 }),
            materialCovers: materialCovers,
            readingPosition: UserDefaultsReadingPositionStore(),
            recentSearches: UserDefaultsRecentSearchStore(),
            libraryBrowseState: UserDefaultsLibraryBrowseStateStore(),
            aiConfigurations: FileAIConfigurationStore(),
            adminDirectory: FileAdminDirectoryStore(),
            moderation: FileModerationStore(),
            taxonomy: FileTaxonomyStore(),
            broadcasts: FileBroadcastStore(),
            // Real builds persist the entitlement on device. The gateway stays the simulated
            // one until a Tap account exists; swapping it is the one-line change `payments:`
            // exists for.
            subscriptions: FileSubscriptionStore(),
            courses: FileCourseStore(),
            coach: FileCoachStore()
        )
    }

    /// The gateway a build uses when none was injected.
    ///
    /// `.dev` (every Debug build, so the Simulator and CI) uses the deterministic simulator:
    /// there is no deployed function and no Tap account yet, and the paywall must still demo.
    /// `.staging` uses the real Tap Company flow (createCharge -> Tap hosted page -> webhook).
    /// `.prod` uses StoreKit, because a real App Store release must (Apple Guideline 3.1.1).
    private static func defaultGateway(
        environment: AppEnvironment,
        store: any SubscriptionStore
    ) -> any PaymentGateway {
        switch environment {
        case .dev:
            return SimulatedTapGateway(store: store)
        case .staging:
            return TapPaymentsGateway(
                caller: FirebaseChargeCaller(),
                store: FirestoreSubscriptionStore(),
                launcher: SystemURLLauncher()
            )
        case .prod:
            return StoreKitGateway(store: LiveStoreKitStore(), entitlements: store)
        }
    }

    #if DEBUG
    /// A signed-in session whose email is NOT verified, the state A06 exists to render.
    ///
    /// Uses `example.test` rather than a real domain so a screenshot of this screen cannot
    /// be mistaken for a real student's address.
    static let unverifiedPreviewSession = UserSession(
        id: "uid_unverified_preview",
        displayName: "New Student",
        role: .student,
        plan: .free,
        groupIds: [],
        email: "new.student@example.test",
        isEmailVerified: false
    )
    #endif

    /// A container backed entirely by mocks, for previews and for tests that need a
    /// session but no backend.
    ///
    /// This is the ONLY way a preview should obtain a container. Reaching for
    /// `FirebaseAuthService()` inside a `#Preview` would make previews depend on a
    /// Firebase project, precisely the coupling the protocol exists to prevent.
    ///
    /// - Parameter hasCompletedOnboarding: defaults to `true`, so a preview of a
    ///   post-onboarding screen does not suddenly show the pager. Pass `false` to preview
    ///   the onboarding flow itself.
    /// - Parameter studyPlans: a seeded plan store. Defaults to empty, which is the honest
    ///   "no plan yet" state — pass one to preview B05's hero WITH today's sessions.
    /// - Parameter materials: a seeded library, for the same reason.
    static func previewing(
        session: UserSession? = .preview,
        hasCompletedOnboarding: Bool = true,
        profileStatus: ProfileStatus = .complete,
        studyPlans: (any StudyPlanStore)? = nil,
        materials: (any MaterialStore)? = nil,
        summaries: (any SummaryStore)? = nil,
        decks: (any DeckStore)? = nil,
        quizzes: (any QuizStore)? = nil,
        notifications: (any NotificationStore)? = nil,
        staffAnnouncements: (any StaffAnnouncementStore)? = nil,
        groups: (any GroupStore)? = nil,
        coach: (any CoachStore)? = nil,
        courses: (any CourseStore)? = nil,
        adminDirectory: (any AdminDirectoryStore)? = nil,
        moderation: (any ModerationStore)? = nil,
        ai: AIRouter? = nil
    ) -> AppContainer {
        let auth = MockAuthService(
            initialState: session.map { AuthState.signedIn($0) } ?? .signedOut,
            latency: .zero
        )
        // No latency and no failure: a preview should show its final state, not a spinner it
        // has to be waited out.
        let profile = MockProfileService(latency: .zero)
        // The gate reads the profile service, so a preview that claims `.complete` must have a
        // document behind it. Otherwise the preview would render one screen while the gate
        // logic saw another, a preview that lies about the state it is demonstrating.
        if profileStatus == .complete { profile.seed(.preview) }

        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: auth,
            profile: profile,
            materials: materials ?? InMemoryMaterialStore(),
            summaries: summaries ?? InMemorySummaryStore(),
            ai: ai ?? AIRouter(providers: [.onDevice: OnDeviceProvider(), .firebaseAI: GeminiCloudProvider()],
                               governor: AICostGovernor()),
            decks: decks ?? InMemoryDeckStore(),
            quizzes: quizzes ?? InMemoryQuizStore(),
            studyPlans: studyPlans ?? InMemoryStudyPlanStore(),
            groups: groups ?? InMemoryGroupStore(),
            notifications: notifications ?? InMemoryNotificationStore(),
            staffAnnouncements: staffAnnouncements ?? InMemoryStaffAnnouncementStore(),
            adminDirectory: adminDirectory ?? InMemoryAdminDirectoryStore(),
            moderation: moderation ?? InMemoryModerationStore(),
            courses: courses ?? InMemoryCourseStore(),
            coach: coach ?? InMemoryCoachStore(),
            // In-memory, never UserDefaults: a preview must not mutate the developer's
            // real onboarding flag.
            onboarding: InMemoryOnboardingStore(hasCompletedOnboarding: hasCompletedOnboarding)
        )
        // Set directly rather than by calling `start()`: a preview should render its
        // resolved state immediately, not flash a loading state first.
        container.hasResolvedAuth = true
        container.profileStatus = profileStatus
        // The document goes with the status: a preview of a screen that READS the profile,
        // B07's editor, would otherwise open empty while the gate claimed it was complete.
        if profileStatus == .complete { container.storedProfile = .preview }
        return container
    }

    #if DEBUG
    /// An in-memory container seeded with a DemoFixtures profile — the "Use demo data (offline)"
    /// launch argument the design-review brief asks for.
    ///
    /// It exists because a real Firebase project's security rules refuse the seeded documents, so
    /// the only place the full profiles can be seen on a device whose build carries a
    /// `GoogleService-Info.plist` is in memory. Same fixtures as the seeder and the previews.
    static func demoOffline(_ profile: DemoProfile) -> AppContainer {
        let fixtures = DemoFixtures.set(for: profile)
        let container = previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: fixtures.plan.map { [$0] } ?? []),
            materials: InMemoryMaterialStore(seededWith: fixtures.materials),
            decks: InMemoryDeckStore(seededWith: fixtures.decks),
            quizzes: InMemoryQuizStore(seededWith: fixtures.quizzes),
            notifications: InMemoryNotificationStore(seededWith: fixtures.notifications),
            groups: InMemoryGroupStore(seededWith: fixtures.groups),
            coach: InMemoryCoachStore(threads: fixtures.threads)
        )
        return container
    }

    /// Parses `-demoProfile <name>` from this process's launch arguments, or `nil`.
    static func requestedDemoProfile() -> DemoProfile? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-demoProfile"),
              arguments.index(after: flag) < arguments.endIndex,
              let profile = DemoProfile(rawValue: arguments[arguments.index(after: flag)])
        else { return nil }
        return profile
    }

    /// An in-memory container built from a staff demo profile: a tutor's or admin's signed-in
    /// session and the seeded stores their dashboard reads.
    ///
    /// Offline only, for the same reason the student profiles are: admin aggregates and the tutor's
    /// review queue cannot be seeded into a real Firebase project (the rules refuse the docs), and
    /// a mixture of real and fake numbers would be the most misleading dashboard of all.
    static func demoOfflineStaff(
        _ profile: DemoStaffProfile,
        now: Date = .now,
        staffAnnouncements: (any StaffAnnouncementStore)? = nil
    ) -> AppContainer {
        let set = DemoStaffFixtures.set(for: profile, now: now)
        let session = UserSession.demo(role: profile.role)
        let governor = AICostGovernor()
        governor.seed(usedToday: set.aiUsedToday)
        if let override = set.aiLimitOverride { governor.limitOverride = override }
        return previewing(
            session: session,
            materials: InMemoryMaterialStore(seededWith: DemoStaffFixtures.usageMaterials(set.libraryCount)),
            summaries: InMemorySummaryStore(seededWith: DemoStaffFixtures.usageSummaries(set.summaryCount)),
            decks: InMemoryDeckStore(seededWith: DemoStaffFixtures.usageDecks(set.flashcardCount)),
            quizzes: InMemoryQuizStore(seededWith: DemoStaffFixtures.usageQuizzes(set.quizCount)),
            // F14 — a tutor/admin's own inbox is seeded so opening the bell shows real rows, not
            // "Nothing new". Staff get their work (reviews to do, reports to moderate, a digest).
            notifications: InMemoryNotificationStore(
                seededWith: DemoStaffFixtures.staffNotifications(for: profile.role, now: now)
            ),
            // F14-g — the staff announcement feed is the on-disk one, the same the live build and
            // the student `-seedDemo` use, so a send from the tutor/admin demo is visible to the
            // student demo launch (and the other way round).
            staffAnnouncements: staffAnnouncements ?? FileStaffAnnouncementStore(),
            groups: InMemoryGroupStore(seededWith: DemoStaffFixtures.usageGroups(set.groupCount)),
            courses: InMemoryCourseStore(courses: set.courses,
                                         enrollments: set.enrollments,
                                         reviewItems: set.reviewItems),
            adminDirectory: InMemoryAdminDirectoryStore(seededWith: set.accounts),
            moderation: InMemoryModerationStore(seededWith: set.reports),
            ai: AIRouter(providers: [.onDevice: OnDeviceProvider(), .firebaseAI: GeminiCloudProvider()],
                         governor: governor)
        )
    }

    /// Parses `-demoStaffProfile <name>` (tutorBusy, adminEdge, …) from the launch arguments.
    static func requestedDemoStaffProfile() -> DemoStaffProfile? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-demoStaffProfile"),
              arguments.index(after: flag) < arguments.endIndex,
              let profile = DemoStaffProfile(rawValue: arguments[arguments.index(after: flag)])
        else { return nil }
        return profile
    }
    #endif
}

