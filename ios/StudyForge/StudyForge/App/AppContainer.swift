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

    /// The demo-data switchboard (DEBUG): seeds or clears the in-memory demo profile the
    /// developer tools offer. Owned by the container so the Home card and the tool sheet read
    /// one state rather than each holding their own.
    let demo: DemoDataCenter

    /// The local copies that belong to the signed-in account, or `nil` in a preview/test where
    /// there is nothing on disk to clear. `SignOutCoordinator` calls it when the student chooses
    /// "log out and remove offline copies".
    let offlineCopies: (any OfflineCopyClearing)?

    /// The reminder scheduler the Profile screen lists upcoming reminders from (F14).
    let studyReminders: any StudyReminderScheduler

    /// The per-material cover images the library card and Recently deleted render (F02).
    let materialCovers: (any MaterialCoverStore)?

    /// F02-c — the last page read in each material, so the reader reopens where the student left it.
    let readingPosition: any ReadingPositionStoring

    /// F02-e — where the library's search text, sort and filter are kept between launches.
    let libraryBrowseState: any LibraryBrowseStateStoring

    /// F14 — the one pending notification route, shared by the bell and the inbox.
    let notificationRoute: NotificationRoute

    /// F14-g — the staff announcements (a tutor/admin can send one to a user, group, role or
    /// everyone) and the record of what was sent.
    let staffAnnouncements: any StaffAnnouncementStore

    /// F14 — the bell's unread count, read from the store and written to the app badge.
    @MainActor let notificationBadge: NotificationBadgeModel

    /// The user's chosen appearance (light / dark / follow the system). Observed by `RootView`,
    /// which applies it as the app's colour scheme; set from Settings › Appearance.
    @MainActor let appearance: AppearanceModel

    /// F14 × F09 — which group chat is on screen. `GroupChatView` sets it on appear and clears it
    /// on disappear; `ChatNotificationCenter` reads it so a message arriving in the chat the
    /// student is reading does not notify.
    @MainActor let chatPresence: ChatPresence

    /// F14 × F09 — turns new group-chat messages into inbox rows + banners, silently for the chat
    /// on screen. The container owns it so its poll outlives any one screen.
    @MainActor let chatNotifications: ChatNotificationCenter

    /// F14-c / F06-N4 — the lifecycle hook that re-reconciles reminders when permission, the
    /// preferences or the scene change, with no plan write (docs/24 §4.2).
    ///
    /// M3's `ReminderReconciliationCoordinator` was handed over with the three calls prepared and
    /// not applied, because the hook points live in F14 / app-lifecycle files. This is the ONE
    /// instance those calls share; it lives on the container so the authorizer, the Preferences
    /// screen and the scene observer all reach the same coordinator.
    @MainActor let reminderReconciler: ReminderReconciliationCoordinator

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

    /// Where the plan finds the study activity that can record a session as Done on its own (F06 5a).
    /// LOCAL-FIRST like the stores it reads, and defaulted to "nothing recorded", so previews and
    /// tests keep behaving exactly as before.
    let studyActivity: any StudyActivitySource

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

    /// The system permission prompt, behind a protocol (F14, M02). Protocol-backed so the primer is
    /// previewable and testable without a real prompt appearing.
    let notificationAuthorizer: any NotificationAuthorizer

    /// Posts a notification to the system (F14). Protocol-backed so the "send a test reminder" action
    /// is testable without a real banner, and so previews never fire one.
    let notificationScheduler: any NotificationScheduler

    /// The student's recent search queries (M05). Small and local, behind a protocol so the
    /// recent-searches rule is testable without touching the real `UserDefaults`.
    let recentSearches: any RecentSearchStore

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

    /// Every recorded payment (F12, K01), for the admin payment monitor.
    ///
    /// A LOCAL STAND-IN for the cohort-wide `payments` read that `firestore.rules` already grants an
    /// admin: on device it is the real collection, so the monitor shows real charges. Protocol-backed so
    /// a screen can be previewed and tested with `InMemoryAdminPaymentMonitorStore`.
    let adminPayments: any AdminPaymentMonitorStore

    /// Administrator-assisted account recovery requests (F12, K02). Local-first, like the other admin
    /// stores, so the console is demonstrable without a backend. Protocol-backed so a screen can be
    /// previewed and tested with `InMemoryAccountRecoveryStore`.
    let adminRecovery: any AccountRecoveryStore

    /// The platform's recorded system health (F12, K03): the nightly job's last run. Reads the real
    /// `aiConfig/rollupStatus` document the deployed function writes.
    let systemHealth: any SystemHealthStore

    /// The admin area's own error log (F12, K03). Local-first, and deliberately named for what it
    /// covers rather than pretending to be app-wide crash reporting.
    let systemErrors: any SystemErrorLogStore

    /// Security events the admin area can genuinely detect (F12, K04). Local-first; the coverage limit
    /// is stated on the screen rather than implied.
    let securityEvents: any SecurityEventLogStore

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

    /// The account's store credit: an append-only ledger of credits and debits (F13).
    ///
    /// LOCAL-FIRST like `subscriptions`, and separate from it because credit outlives any one
    /// plan: a student who cancels now keeps a balance to spend later, and a balance inside the
    /// entitlement record would vanish with the subscription it was attached to.
    let wallet: any WalletStore

    /// The cards the student has saved for a SIMULATED payment (F13).
    ///
    /// LOCAL-FIRST for the same reason as `subscriptions`: `payments` and `subscriptions` are
    /// Cloud-Function-write-only in `backend/firestore.rules`, so the on-device copy is what makes
    /// the screen demonstrable before a project and a Tap account exist. Protocol-backed so a
    /// preview or a test injects `InMemorySavedCardStore` and touches no disk — and so the store
    /// that keeps a card can never be the one that keeps a pan: `SavedCard` has no field for one.
    let savedCards: any SavedCardStore

    /// Where the star rule gets its items (F13).
    ///
    /// The app's implementation returns NOTHING: there is no aggregate of ratings behind it yet, and
    /// a provider that invented items would put fake stars on a real screen. Protocol-backed so a
    /// preview or a test injects its own items and nothing else can.
    let rewardItems: any RewardItemProviding

    /// Where a published quiz and its ratings are recorded (F16 → F13).
    ///
    /// The SAME instance `rewardItems` reads through. `FileRewardRatingStore` caches its file in
    /// memory, so a second instance would answer from a stale cache: the group quiz flow would record
    /// a rating that the stars card could not see until relaunch.
    let rewardRatings: any RewardRatingStore

    /// The simulated reward coupons a star tier issues (F13).
    ///
    /// LOCAL-FIRST like `savedCards`, and stored the same way: one uid-scoped JSON file on device,
    /// behind a protocol so previews and tests use `InMemoryRewardCouponStore` and touch no disk.
    let rewardCoupons: any RewardCouponStore

    /// Whoever takes the money (F13). Protocol-backed so `SimulatedTapGateway` serves the
    /// demo and the tests while `TapPaymentsGateway` / `StoreKitGateway` remain the swap-in
    /// seam that docs/04 §6's App-Store-compliance argument depends on.
    let payments: any PaymentGateway

    /// The tutor studio's courses, roster, review queue and announcements (F11). LOCAL-FIRST,
    /// like the other derived stores, so the studio is demonstrable before a Firebase project and
    /// a tutor role claim exist (docs/09 D22). Protocol-backed so screens can be previewed and
    /// tested with `InMemoryCourseStore`.
    let courses: any CourseStore

    /// Where the course roster's "Add student" picker finds real student accounts (F11).
    ///
    /// Defaulted to the directory that offers nobody, so a preview, a test or a build with no
    /// cohort source cannot invent classmates; the live container uses the Firestore one when a
    /// Firebase source is configured. See `StudentDirectory`.
    let studentDirectory: any StudentDirectory

    /// The student's coach conversations and their answer ratings (F15). LOCAL-FIRST, like the
    /// other derived stores, so the companion is demonstrable before a Firebase project exists.
    let coach: any CoachStore
    /// Cloud copy of the device-only files. `nil` in tests and previews.
    let cloudBackup: CloudBackup?

    /// The on-device retrieval index (F15). The vectors never leave the device, see
    /// `LocalRetrievalService` for why that is a privacy decision rather than a storage one.
    let retrieval: any RetrievalService

    /// Whether the companion's answers are written online or on this device (Settings).
    let coachSettings: CoachSettings

    /// The adaptive study-path planner (F15, M3's layer).
    let coachPlanner: any CoachPlanningService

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

    /// The student's saved format preference, for the AI generators (B02).
    ///
    /// Falls back to `.visual` only when the profile has not been read or has no answer.
    var learningStyle: LearningStyle { storedProfile?.learningStyle ?? .visual }

    /// The student's saved target grade (B03), for the AI prompts — `nil` when unanswered,
    /// in which case the prompt adds no ambition line at all.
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
        offlineCopies: (any OfflineCopyClearing)? = nil,
        studyReminders: any StudyReminderScheduler = InMemoryStudyReminderScheduler(),
        materialCovers: (any MaterialCoverStore)? = nil,
        readingPosition: any ReadingPositionStoring = InMemoryReadingPositionStore(),
        libraryBrowseState: any LibraryBrowseStateStoring = InMemoryLibraryBrowseStateStore(),
        notificationRoute: NotificationRoute? = nil,
        notificationBadge: NotificationBadgeModel? = nil,
        appearance: AppearanceModel? = nil,
        chatPresence: ChatPresence? = nil,
        chatNotifications: ChatNotificationCenter? = nil,
        reminderReconciler: ReminderReconciliationCoordinator? = nil,
        staffAnnouncements: any StaffAnnouncementStore = InMemoryStaffAnnouncementStore(),
        media: any MediaStorageService = InMemoryMediaStorageService(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        // Tier 1 is the real Gemini engine, not the mock: the demo runs in the Simulator, where
        // tier 0 cannot run, so a mock here would make every summary, card and quiz stand-in
        // content. `GeminiCloudProvider` reports unavailable until a key is configured, and the
        // router then falls through with a NAMED reason instead of failing at the tap.
        //
        // The governor is built over `FileAIUsageStore` and NOT the in-memory default, because the
        // real app is the one place the month's count has to survive being killed: relaunching must
        // not hand the account a fresh monthly allowance.
        ai: AIRouter = AIRouter(
            providers: [.onDevice: OnDeviceProvider(), .firebaseAI: GeminiCloudProvider()],
            governor: AICostGovernor(usageStore: FileAIUsageStore())
        ),
        decks: any DeckStore = InMemoryDeckStore(),
        quizzes: any QuizStore = InMemoryQuizStore(),
        studyPlans: any StudyPlanStore = InMemoryStudyPlanStore(),
        // F06 5a — the seam that answers "did the student study in this window?". Defaulted to
        // "nothing recorded" so every existing test and preview is unchanged.
        studyActivity: any StudyActivitySource = NoStudyActivitySource(),
        folders: any FolderStore = InMemoryFolderStore(),
        bookmarks: any BookmarkStore = InMemoryBookmarkStore(),
        groups: any GroupStore = InMemoryGroupStore(),
        notifications: any NotificationStore = InMemoryNotificationStore(),
        notificationAuthorizer: any NotificationAuthorizer = InMemoryNotificationAuthorizer(),
        notificationScheduler: any NotificationScheduler = InMemoryNotificationScheduler(),
        recentSearches: any RecentSearchStore = InMemoryRecentSearchStore(),
        aiConfigurations: any AIConfigurationStore = InMemoryAIConfigurationStore(),
        adminDirectory: any AdminDirectoryStore = InMemoryAdminDirectoryStore(),
        moderation: any ModerationStore = InMemoryModerationStore(),
        adminPayments: any AdminPaymentMonitorStore = InMemoryAdminPaymentMonitorStore(),
        adminRecovery: any AccountRecoveryStore = InMemoryAccountRecoveryStore(),
        systemHealth: any SystemHealthStore = InMemorySystemHealthStore(),
        systemErrors: any SystemErrorLogStore = InMemorySystemErrorLogStore(),
        securityEvents: any SecurityEventLogStore = InMemorySecurityEventLogStore(),
        taxonomy: any TaxonomyStore = InMemoryTaxonomyStore(),
        broadcasts: any BroadcastStore = InMemoryBroadcastStore(),
        // Defaulted so a preview or a test gets an in-memory entitlement store and a
        // simulated gateway, no disk, no network, no Firebase project.
        subscriptions: any SubscriptionStore = InMemorySubscriptionStore(),
        // Defaulted like `subscriptions`: a preview or a test gets an in-memory ledger, no disk.
        wallet: any WalletStore = InMemoryWalletStore(),
        // Defaulted like `subscriptions` above: a preview or a test gets in-memory cards, no disk.
        savedCards: any SavedCardStore = InMemorySavedCardStore(),
        // Defaulted for the same reason, and deliberately EMPTY: no star data is shipped, so a real
        // build shows the rewards screen at zero stars rather than inventing items to fill it.
        rewardItems: any RewardItemProviding = EmptyRewardItemProvider(),
        // The store behind `rewardItems`, defaulted in memory so a preview or a test writes nowhere.
        rewardRatings: any RewardRatingStore = InMemoryRewardRatingStore(),
        rewardCoupons: any RewardCouponStore = InMemoryRewardCouponStore(),
        payments: (any PaymentGateway)? = nil,
        courses: any CourseStore = InMemoryCourseStore(),
        studentDirectory: any StudentDirectory = UnavailableStudentDirectory(),
        coach: any CoachStore = InMemoryCoachStore(),
        retrieval: any RetrievalService = LocalRetrievalService(),
        coachSettings: CoachSettings? = nil,
        coachPlanner: any CoachPlanningService = LocalCoachPlanner(),
        coachService: CoachService? = nil,
        onboarding: any OnboardingStore = UserDefaultsOnboardingStore(),
        cloudBackup: CloudBackup? = nil
    ) {
        self.cloudBackup = cloudBackup
        self.environment = environment
        self.firebaseSource = firebaseSource
        self.auth = auth
        self.profile = profile
        self.courseCatalogue = courseCatalogue
        self.materials = materials
        self.media = media
        self.demo = DemoDataCenter()
        self.offlineCopies = offlineCopies
        self.studyReminders = studyReminders
        self.materialCovers = materialCovers
        self.readingPosition = readingPosition
        self.libraryBrowseState = libraryBrowseState
        self.notificationRoute = notificationRoute ?? NotificationRoute()
        let resolvedBadgeModel = notificationBadge ?? NotificationBadgeModel(store: notifications)
        self.notificationBadge = resolvedBadgeModel
        self.appearance = appearance ?? AppearanceModel()
        self.reminderReconciler = reminderReconciler
            ?? ReminderReconciliationCoordinator(reconciler: NoopReminderReconciler())
        self.staffAnnouncements = staffAnnouncements
        self.summaries = summaries
        self.ai = ai
        self.decks = decks
        self.quizzes = quizzes
        self.studyPlans = studyPlans
        self.studyActivity = studyActivity
        self.folders = folders
        self.bookmarks = bookmarks
        self.groups = groups
        self.notifications = notifications
        self.notificationAuthorizer = notificationAuthorizer
        self.notificationScheduler = notificationScheduler
        self.recentSearches = recentSearches
        self.aiConfigurations = aiConfigurations
        self.adminDirectory = adminDirectory
        self.moderation = moderation
        self.adminPayments = adminPayments
        self.adminRecovery = adminRecovery
        self.systemHealth = systemHealth
        self.systemErrors = systemErrors
        self.securityEvents = securityEvents
        self.taxonomy = taxonomy
        self.broadcasts = broadcasts
        self.subscriptions = subscriptions
        self.wallet = wallet
        self.savedCards = savedCards
        self.rewardItems = rewardItems
        self.rewardRatings = rewardRatings
        self.rewardCoupons = rewardCoupons
        // Development stays on the deterministic simulator, so the demo and CI never depend on
        // a deployed function or a Tap account. Staging uses Tap; production uses StoreKit (a
        // real App Store release must). See `defaultGateway`.
        self.payments = payments ?? Self.defaultGateway(
            environment: environment,
            store: subscriptions,
            wallet: wallet
        )
        self.courses = courses
        self.studentDirectory = studentDirectory
        self.coach = coach
        self.retrieval = retrieval
        let coachSettings = coachSettings ?? CoachSettings()
        self.coachSettings = coachSettings
        self.coachPlanner = coachPlanner
        // Built from the router and library above rather than injected, so a preview or a test that
        // swaps either one gets a coach that follows it.
        self.coachService = coachService
            ?? CoachService(retrieval: retrieval, router: ai, materials: materials, settings: coachSettings)
        self.onboarding = onboarding
        self.hasResolvedAuth = false
        self.session = auth.currentSession()
        // F14 × F09 — after `self.session`, so the centre's `viewerName` closure can read the
        // signed-in name (the "my own message" rule) and the presence it consults is the same
        // instance `GroupChatView` writes to.
        let resolvedPresence = chatPresence ?? ChatPresence()
        self.chatPresence = resolvedPresence
        // `viewerName` reads the AUTH service's current session rather than `self.session`, so the
        // closure captures nothing of `self`: Swift refuses to capture `self` in an initializer
        // expression before every stored property is set. The auth session is the same source
        // `self.session` is seeded from, so the two cannot disagree.
        self.chatNotifications = chatNotifications ?? ChatNotificationCenter(
            groups: groups,
            notifications: notifications,
            scheduler: notificationScheduler,
            presence: resolvedPresence,
            badge: resolvedBadgeModel,
            viewerName: { auth.currentSession()?.displayName ?? "" }
        )
        // The ceiling follows the account from the first frame, not the `.free` default — and so
        // does the month's count, read from disk, so a relaunch continues the allowance rather than
        // restoring it.
        Task { await self.ai.governor.adopt(uid: self.session?.id, plan: self.session?.plan ?? .free) }
    }

    /// Pushes the stored admin AI configuration into the live router and governor.
    ///
    /// Called at launch and again whenever the admin saves, so the settings are never only on disk.
    func applyAIConfiguration() async {
        guard let configuration = try? await aiConfigurations.configuration() else { return }
        ai.policy = configuration.policy
        ai.governor.limitOverride = configuration.monthlyQuotaOverride
    }

    /// Re-reads the account's plan and applies it to the session and the AI ceiling.
    ///
    /// `UserSession.plan` comes from the ID token, and the provider refreshes that token on its own
    /// schedule — not when a purchase completes — so a student who has just paid is still `free` in
    /// the claims. The entitlement record is the source of truth, so it decides here; the claim is
    /// only the fallback for an account with nothing stored or with a lapsed record. The read is
    /// awaited, so the plan is applied only while the SAME uid is still signed in.
    func refreshPlan() async {
        guard let claims = auth.currentSession(), session?.id == claims.id else { return }
        let stored = try? await subscriptions.subscription(for: claims.id)
        let plan = (stored?.isPremium == true ? stored?.plan : nil) ?? claims.plan
        guard let current = session, current.id == claims.id else { return }
        session = current.withPlan(plan)
        ai.governor.apply(plan: plan)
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

        // F14 × F09 — the chat-notification poll. Started here, not in a screen, so a message in a
        // group chat reaches the student wherever they are in the app (and, with the banner, while
        // the app is open on another tab).
        chatNotifications.start()

        if let cloudBackup { Task { await cloudBackup.run() } }

        let task = Task { [weak self] in
            guard let stream = self?.auth.stateChanges() else { return }
            for await state in stream {
                guard let self else { return }
                // Read the account's files back before any screen is built on them.
                if let uid = state.session?.id { await self.cloudBackup?.restore(uid: uid) }
                self.session = state.session
                // A different account, or a refreshed claim, moves the ceiling with the session —
                // and the counter moves to THAT account's stored row, so switching accounts on one
                // device neither inherits the previous student's spent allowance nor shares it.
                await self.ai.governor.adopt(uid: state.session?.id,
                                             plan: state.session?.plan ?? .free)
                if state.isResolved { self.hasResolvedAuth = true }
                // Re-checked on every auth event, not just the first: a sign-out has to
                // clear the answer, and signing in as somebody else has to re-ask.
                await self.refreshProfileStatus(for: state.session)
                // LAST, so launch does not wait for the subscription read: the claim's plan is
                // already applied above, and this only refines it from the entitlement record. A
                // no-op when nobody is signed in.
                await self.refreshPlan()
            }
        }
        authObservation.withLock { $0 = task }
    }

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

// MARK: - Session plan

/// The same account with a different plan.
///
/// `UserSession.plan` is immutable on purpose — a screen must not be able to give itself an
/// entitlement — but the plan a session carries comes from the ID-token claim, and the provider
/// refreshes that token on its own schedule rather than when a purchase completes. This is how a
/// resolved entitlement replaces the claim without rebuilding the session by hand, and it lives
/// here rather than on `UserSession` because `AppContainer.refreshPlan()` is its only caller.
private extension UserSession {

    func withPlan(_ plan: SubscriptionPlan) -> UserSession {
        UserSession(
            id: id,
            displayName: displayName,
            role: role,
            plan: plan,
            groupIds: groupIds,
            email: email,
            isEmailVerified: isEmailVerified
        )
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

        // The library is local either way, there is no project to configure for it, because
        // D24 keeps materials on the device. `-seedLibrary` fills it with sample materials so the
        // screen can be shown without importing anything by hand (DEBUG only, like the other
        // hatches: a shipping build must never fabricate content).
        //
        // `-seedStudyData` includes the same library, because a plan and a deck are only meaningful
        // beside the material they were "generated" from.
        let materials: any MaterialStore = {
            #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-seedLibrary") || arguments.contains("-seedStudyData") {
                return InMemoryMaterialStore(seededWith: Material.samples)
            }
            #endif
            return FileMaterialStore()
        }()

        // `-seedStudyData`: a plan, a deck and a quiz, so F06 and F07 have something to show
        // without the wizard, a generation call and three quiz sittings.
        //
        // Built HERE, above the `-seedDemo` branch below, because that branch returns early:
        // when it was built further down, `-seedDemo -seedStudyData` silently discarded the seed
        // and fell back to empty in-memory stores. One closure returning a tuple, mirroring the
        // `materials` hatch above, and left nil in Release — `StudyDataSeed` is compiled out
        // there, so the three stores keep their existing defaults.
        let seeded: (decks: (any DeckStore)?, quizzes: (any QuizStore)?, plans: (any StudyPlanStore)?) = {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-seedStudyData") {
                // One instant for all three fixtures, so a session that is "2 days ago" and a card
                // that is "2 days overdue" cannot disagree by the microseconds between two `Date()`.
                let seededAt = Date()
                return (
                    InMemoryDeckStore(seededWith: [StudyDataSeed.deck(now: seededAt)]),
                    InMemoryQuizStore(seededWith: [StudyDataSeed.quiz(now: seededAt)]),
                    InMemoryStudyPlanStore(seededWith: [StudyDataSeed.plan(now: seededAt)])
                )
            }
            #endif
            return (nil, nil, nil)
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
            return AppContainer(
                environment: environment,
                firebaseSource: source,
                auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
                profile: MockProfileService(latency: .zero, seededProfile: .preview),
                materials: InMemoryMaterialStore(seededWith: Material.samples),
                decks: seeded.decks ?? InMemoryDeckStore(),
                quizzes: seeded.quizzes ?? InMemoryQuizStore(),
                studyPlans: seeded.plans ?? InMemoryStudyPlanStore()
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
        #endif

        // F06 session reminders: the production plan store is wrapped so every persisted
        // change reconciles dated reminders; the F14 graph below is shared with the
        // wrapper (one store/authorizer instance each, no duplicate services).
        let sharedNotificationStore = FileNotificationStore()
        let sharedNotificationAuthorizer = SystemNotificationAuthorizer()
        // F06 5a — the stores the activity adapter READS. Hoisted so the adapter and the container
        // share ONE instance each: two FileQuizStore()s would cache independently and could answer
        // differently about the same file.
        //
        // F03 × F11/F16/F17: the summary store is where the two sides meet. F03 saves summaries to
        // Firestore in a configured build; the integration branch hoisted the store so the adapter
        // and the container read the SAME instance. Both hold — the choice is made once, here, and
        // handed to both readers, so a saved summary cannot exist in one and not the other.
        let sharedSummaries: any SummaryStore = source == .skippedForTests
            ? FileSummaryStore()
            : FirestoreSummaryStore(auth: auth)
        // F04: a configured project keeps decks in Firestore, behind the same single instance the
        // activity adapter and the container share.
        let sharedDecks: any DeckStore = source == .skippedForTests
            ? FileDeckStore()
            : FirestoreDeckStore(auth: auth)
        // F05: a configured project keeps quizzes in Firestore.
        let sharedQuizzes: any QuizStore = source == .skippedForTests
            ? FileQuizStore()
            : FirestoreQuizStore(auth: auth)
        let sharedCoach = FileCoachStore()
        // The published quizzes and their ratings: ONE instance, because the store caches its file and
        // the stars card must read what the group quiz flow has just written.
        let sharedRewardRatings = FileRewardRatingStore()
        let sharedActivity: any StudyActivitySource = StoreStudyActivitySource(
            quizzes: sharedQuizzes,
            coach: sharedCoach,
            summaries: sharedSummaries,
            decks: sharedDecks
        )
        // F06: with a configured project, plans are also copied to Firestore.
        let livePlans: any StudyPlanStore = source == .skippedForTests
            ? FileStudyPlanStore()
            : CloudStudyPlanStore(local: FileStudyPlanStore(), auth: auth)
        // F14-c / F06-N4: the one plan store the container and the reminder reconciler share, so
        // the three lifecycle hooks (permission change, preferences change, scene active) and the
        // container's reminder screen all reconcile through it.
        let sharedPlans: any StudyPlanStore = seeded.plans ?? ReminderSyncingStudyPlanStore(
            inner: livePlans,
            notifications: sharedNotificationStore,
            authorizer: sharedNotificationAuthorizer,
            reminderScheduler: SystemStudyReminderScheduler()
        )
        let reminderReconciler = ReminderReconciliationCoordinator(
            reconciler: sharedPlans as? any ReminderReconciling ?? NoopReminderReconciler()
        )
        // F14-b: the app-icon badge mirrors the SAME unread count the bell draws, and it lives
        // here rather than in the inbox because the inbox was the only place that ever wrote to
        // the icon — so a student who never opened the inbox had a bell saying "3" and an icon
        // with no badge. `SystemAppBadge` is the one conformance that touches the icon; a preview
        // or test still gets `NoAppBadge` by default (see the initialiser).
        let notificationBadge = NotificationBadgeModel(
            store: sharedNotificationStore,
            badge: SystemAppBadge()
        )
        return AppContainer(
            environment: environment,
            firebaseSource: source,
            auth: auth,
            profile: profile,
            materials: materials,
            notificationBadge: notificationBadge,
            reminderReconciler: reminderReconciler,
            media: CloudinaryMediaStorageService(),
            summaries: sharedSummaries,
            decks: seeded.decks ?? sharedDecks,
            quizzes: seeded.quizzes ?? sharedQuizzes,
            studyPlans: sharedPlans,
            // The adapter above and the container now read the same four instances.
            studyActivity: sharedActivity,
            folders: FileFolderStore(),
            bookmarks: BookmarkDebugSeed.store() ?? FirestoreBookmarkStore(auth: auth),
            groups: source == .skippedForTests
                ? FileGroupStore()
                : MirroredGroupStore(local: FileGroupStore(), auth: auth),
            notifications: sharedNotificationStore,
            notificationAuthorizer: sharedNotificationAuthorizer,
            notificationScheduler: SystemNotificationScheduler(),
            recentSearches: UserDefaultsRecentSearchStore(),
            aiConfigurations: Self.seededAdminAIConfigurations(),
            adminDirectory: Self.seededAdminDirectory(),
            // F12: reports now come from the real `reports` collection (admin read/update per rules).
            moderation: Self.seededAdminModeration(),
            // F12: and the payment monitor reads the real `payments` collection (admin read per rules).
            adminPayments: FirestoreAdminPaymentMonitorStore(),
            adminRecovery: FileAccountRecoveryStore(),
            systemHealth: FirestoreSystemHealthStore(),
            systemErrors: FileSystemErrorLogStore(),
            securityEvents: FileSecurityEventLogStore(),
            taxonomy: Self.seededAdminTaxonomy(),
            broadcasts: FileBroadcastStore(),
            // Real builds persist the entitlement on device. The gateway stays the simulated
            // one until a Tap account exists; swapping it is the one-line change `payments:`
            // exists for.
            subscriptions: FileSubscriptionStore(),
            // Store credit persists too: a balance that vanished on relaunch would be money the
            // student had already been promised.
            wallet: FileWalletStore(),
            // Saved cards persist on device too. Only the brand, the last four digits, the expiry
            // and the holder's name ever reach this file — see `SavedCard`.
            savedCards: FileSavedCardStore(),
            // Where the star rule gets its items. Debug and Release both fall back to the EMPTY
            // provider when the account has published nothing: a sample balance on a real screen
            // would be an invented number, so `SampleRewardItemProvider` is never wired in here.
            rewardItems: Self.defaultRewardItems(store: sharedRewardRatings),
            // The same instance the provider above reads: the group quiz flow records a rating here,
            // and the stars card must see it without a relaunch.
            rewardRatings: sharedRewardRatings,
            // Reward coupons persist beside them, one uid-scoped file. The star ITEMS stay empty in
            // every build: there is no aggregate of ratings to read, and inventing one would be fake
            // data, so `EmptyRewardItemProvider` is the real implementation rather than a stub.
            rewardCoupons: FileRewardCouponStore(),
            // F11 on top of F13: a configured project keeps courses in Firestore, and the tests get
            // the in-memory store rather than a network call.
            courses: source == .skippedForTests
                ? InMemoryCourseStore()
                : FirestoreCourseStore(),
            // The cohort directory the roster's "Add student" picker searches. Same rule as the
            // course store: a configured project reads the real `users` collection, and the test
            // host gets the directory that offers nobody rather than a network call.
            studentDirectory: source == .skippedForTests
                ? UnavailableStudentDirectory()
                : FirestoreStudentDirectory(auth: auth),
            // ONE instance, shared with the activity adapter above — two FileCoachStore()s would
            // cache independently and could answer differently about the same file.
            coach: sharedCoach,
            // The companion's chunks and vectors, saved on this device and nowhere else.
            retrieval: LocalRetrievalService(directory: VectorIndexStore.defaultDirectory),
            coachSettings: CoachSettings(defaults: .standard),
            cloudBackup: source == .skippedForTests ? nil : CloudBackup(auth: auth)
        )
    }

    /// Where the star rule gets its items.
    ///
    /// The ratings this device recorded, and NOTHING when the account has published nothing — in
    /// Debug exactly as in Release. A star balance is a claim about other people's opinions, so a
    /// build that filled an empty account with sample stars put a fake number on a real screen and
    /// let it be spent on a real (simulated) discount. `SampleRewardItemProvider` still exists for
    /// previews and for a test that wants a populated list; it is simply never wired into the app.
    static func defaultRewardItems(store: any RewardRatingStore) -> any RewardItemProviding {
        StoredRewardItemProvider(store: store, fallback: EmptyRewardItemProvider())
    }

    /// The gateway a build uses when none was injected.
    ///
    /// `.dev` (every Debug build, so the Simulator and CI) uses the deterministic simulator:
    /// there is no deployed function and no Tap account yet, and the paywall must still demo.
    /// `.staging` uses the real Tap Company flow (createCharge -> Tap hosted page -> webhook).
    /// `.prod` uses StoreKit, because a real App Store release must (Apple Guideline 3.1.1).
    private static func defaultGateway(
        environment: AppEnvironment,
        store: any SubscriptionStore,
        wallet: any WalletStore
    ) -> any PaymentGateway {
        switch environment {
        case .dev:
            // The simulated gateway writes the wallet rows itself, exactly as the webhook would:
            // that is what makes "a declined payment changes nothing" true of the ledger too.
            return SimulatedTapGateway(store: store, wallet: wallet)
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
        groups: (any GroupStore)? = nil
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
            decks: decks ?? InMemoryDeckStore(),
            quizzes: quizzes ?? InMemoryQuizStore(),
            studyPlans: studyPlans ?? InMemoryStudyPlanStore(),
            groups: groups ?? InMemoryGroupStore(),
            notifications: notifications ?? InMemoryNotificationStore(),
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
}


// MARK: - Debug-only admin seeding

extension AppContainer {

    /// The four admin stores, or the production store when `-seedAdmin` was not passed.
    ///
    /// WHY THE CONDITIONAL IS INSIDE THE HELPERS
    /// ----------------------------------------
    /// The four call sites in `live` are unconditional, so these helpers must exist in BOTH configurations
    /// for Release to compile. Putting `#if DEBUG` around the seed INSIDE each one — rather than around the
    /// call sites — keeps the production path a plain `return` at the bottom and adds no conditional to
    /// `live` at all. `AdminDebugSeed` itself stays fully debug-only, so Release has no sample fixtures and
    /// no way to reach them: the `if let` simply does not exist there.
    ///
    /// The early `return`s mean a Debug run WITHOUT the flag behaves exactly as it did before this hook
    /// existed, which is what keeps the seed opt-in per launch rather than a change to the app's default.

    static func seededAdminAIConfigurations() -> any AIConfigurationStore {
        #if DEBUG
        if let seed = AdminDebugSeed.current() {
            return InMemoryAIConfigurationStore(auditLog: seed.audit)
        }
        #endif
        return FileAIConfigurationStore()
    }

    static func seededAdminDirectory() -> any AdminDirectoryStore {
        #if DEBUG
        if let seed = AdminDebugSeed.current() {
            return InMemoryAdminDirectoryStore(seededWith: seed.users)
        }
        #endif
        return FileAdminDirectoryStore()
    }

    static func seededAdminModeration() -> any ModerationStore {
        #if DEBUG
        if let seed = AdminDebugSeed.current() {
            return InMemoryModerationStore(seededWith: seed.reports)
        }
        #endif
        return FirestoreModerationStore()
    }

    static func seededAdminTaxonomy() -> any TaxonomyStore {
        #if DEBUG
        if let seed = AdminDebugSeed.current() {
            return InMemoryTaxonomyStore(seededWith: seed.taxonomy)
        }
        #endif
        return FileTaxonomyStore()
    }
}

