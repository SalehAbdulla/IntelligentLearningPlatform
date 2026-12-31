//
//  SignedInHomeView.swift
//  StudyForge
//
//  F07 / B05, `15_Home_Dashboard_Student`: where an authenticated user lands.
//
//  WHAT THIS SCREEN IS
//  -------------------
//  Top to bottom, every block one small component:
//    · Header        greeting + bell, then the 7-day streak in a quiet card (`SFHomeHeader`).
//    · Today         the hero: next-session pager, all-done, nothing-scheduled, no-plan
//                    (`SFTodayCard`) — each empty state says only what is true.
//    · Create        a titled, snapping row of action cards: Upload · Summarise · Quizzes.
//    · Organise      a titled, snapping row: Study plan · Courses · Shared · Search ·
//                    Collections · Study groups · Study · Calendar.
//    · Due now       the merged cards/quizzes row (`SFDueNowRow`).
//    · Continue studying  the recent-materials carousel (hidden when empty).
//    · Development   DEBUG only, collapsed, at the very bottom.
//
//  Every number is read from stores the app already keeps (the streak from `ProgressCalculator`
//  through the dashboard's view model, today's sessions from the plan store, the due count from
//  the deck store), so nothing is faked: an element whose source has no data stays hidden rather
//  than showing an invented value.
//

import SwiftUI

struct SignedInHomeView: View {

    let container: AppContainer

    /// B05's data: today's plan, the streak and the due-cards count (F07).
    @State private var homeViewModel: StudentHomeViewModel

    /// Unread notifications for the bell's badge — read from the ONE shared model (F14-b), so the
    /// bell cannot disagree with the inbox after a row is marked read there.
    private var unreadNotifications: Int? { container.notificationBadge.unread }

    /// One route for the Home's pushed destinations. One binding rather than many `isPresented`
    /// flags so two controls can never fight over the same destination — the action cards and the
    /// "Due now" row open the same screens.
    @State private var route: HomeRoute?

    /// The recent materials the "Continue studying" carousel shows (loaded in `.task` from the
    /// container's own store; the section is hidden when empty).
    @State private var recentMaterials: [Material] = []

    /// DEBUG only: the token the `.task` below watches: `demo.reloadToken` in DEBUG, a constant
    /// otherwise.
    #if DEBUG
    private var demoReloadToken: Int { container.demo.reloadToken }
    #endif

    /// Preview-only: opens the screen scrolled to the bottom, so a preview can show the scrolled
    /// state (the top fade over the clock, the bar over content). Never set by the app.
    var previewScrolled: Bool = false

    init(container: AppContainer, previewScrolled: Bool = false) {
        self.container = container
        self.previewScrolled = previewScrolled
        _homeViewModel = State(initialValue: StudentHomeViewModel(
            store: container.studyPlans,
            materials: container.materials,
            decks: container.decks,
            quizzes: container.quizzes,
            profile: container.profile
        ))
    }

    private var session: UserSession? { container.session }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Staggered appear animation for the Home sections: `revealed` flips on appear and each
    /// section fades and lifts by a small offset. Reduce Motion skips it.
    @State private var revealed = false

    private func staggered<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        content()
            .opacity(reduceMotion || revealed ? 1 : 0)
            .offset(y: reduceMotion || revealed ? 0 : 12)
            .animation(
                Motion.respecting(Motion.smooth.delay(Double(index) * 0.06), reduceMotion: reduceMotion),
                value: revealed
            )
    }


    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let session {
                        staggered(0) {
                            SFHomeHeader(
                                displayName: session.displayName,
                                weeklyActivity: homeViewModel.weeklyActivity,
                                streakDays: homeViewModel.streakDays,
                                streakLabel: homeViewModel.streakLabel,
                                streakValue: { homeViewModel.streakValue($0) },
                                notificationsDestination: { AnyView(notificationsDestination) },
                                unreadNotifications: unreadNotifications
                            )
                        }
                    }

                    staggered(1) { todayCard }

                    staggered(2) { createSection }

                    staggered(3) { organiseSection }

                    staggered(4) { reviewSection }

                    if homeViewModel.hasLoaded {
                        staggered(5) { dueNowSection }
                    }

                    if showsContinueStudying {
                        staggered(6) { continueStudying }
                    }

                    #if DEBUG
                    staggered(7) { developmentCard }
                    #endif
                }
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, Spacing.s3)
                .padding(.bottom, Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            // DEBUG: seeding or clearing demo data bumps `demo.reloadToken`, which re-runs this
            // `.task` so the screen re-reads without the Development card needing a handle on the
            // view model. In a release build there is no demo center to watch.
            .task(id: demoReloadToken) {
                await homeViewModel.load()
                await container.notificationBadge.refresh()
                recentMaterials = (try? await container.materials.all()) ?? []
                revealed = true
            }
            .background(ColorTokens.surface)
            // Preview-only: the scrolled state (see `previewScrolled`). Nothing in the app sets it.
            .defaultScrollAnchor(previewScrolled ? .bottom : .top)
            // NO NAVIGATION BAR ON HOME: the tab bar already names the screen, and the bell moved
            // into the greeting row. Pushed screens are unaffected — each brings its own bar.
            .toolbar(.hidden, for: .navigationBar)
            // F14: this is the Home tab's consumer of a notification route.
            .notificationDestinations(
                route: container.notificationRoute,
                container: container,
                tab: .home
            )
            // The one Home route: every action card and the "Due now" row push these.
            .navigationDestination(item: $route) { route in
                destination(for: route)
            }
        }
    }


    // MARK: Today

    /// Today's hero (`SFTodayCard`) — the next-session pager or one of the three empty states.
    @State private var heroSession: StudySession?

    private var todayCard: some View {
        SFTodayCard(
            sessions: homeViewModel.todaySessions,
            hasLoaded: homeViewModel.hasLoaded,
            hasPlan: homeViewModel.plan != nil,
            error: homeViewModel.planError,
            progress: homeViewModel.todayProgress,
            detail: { session in
                "\(homeViewModel.planDuration(session.estimatedMinutes)) · \(session.scheduledAt.formatted(date: .omitted, time: .shortened))"
            },
            onStart: { session in heroSession = session },
            onRetry: { Task { await homeViewModel.load() } },
            openPlan: { AnyView(StudyPlanView(store: container.studyPlans)) },
            planEmptyTitle: homeViewModel.planEmptyTitle,
            planEmptyBody: homeViewModel.planEmptyBody,
            previewStartPage: heroPreviewStartPage
        )
        .sheet(item: $heroSession) { session in
            StudySessionDetailView(
                viewModel: homeViewModel.sessionDetailModel,
                sessionId: session.id
            )
        }
    }

    /// DEBUG only: `-heroPage <n>` opens the hero on that page, so a screenshot can capture page 2
    /// without a swipe. Never set by the app; Release always starts on page 1.
    private var heroPreviewStartPage: Int {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-heroPage"),
           arguments.index(after: flag) < arguments.endIndex,
           let page = Int(arguments[arguments.index(after: flag)]) {
            return page
        }
        #endif
        return 0
    }

    // MARK: Create (titled, snapping action-card row)

    private var createSection: some View {
        SFHomeCategoryRow(title: L10n.homeCreateHeading.string, items: HomeAction.create) { action in
            AnyView(homeActionCard(action))
        }
    }

    // MARK: Organise (titled, snapping action-card row)

    private var organiseSection: some View {
        SFHomeCategoryRow(title: L10n.homeOrganiseHeading.string, items: HomeAction.organise) { action in
            AnyView(homeActionCard(action))
        }
    }

    // MARK: Review (titled, snapping action-card row)

    private var reviewSection: some View {
        SFHomeCategoryRow(title: L10n.homeGroupReview.string, items: HomeAction.review) { action in
            AnyView(homeActionCard(action))
        }
    }

    private func homeActionCard(_ action: HomeAction) -> some View {
        SFHomeActionCard(
            systemImage: action.systemImage,
            tint: action.tint,
            title: action.title,
            subtitle: action.subtitle,
            action: { perform(action) }
        )
    }

    private func perform(_ action: HomeAction) {
        route = action.route
    }

    // MARK: Due now

    private var dueNowSection: some View {
        SFDueNowRow(
            cards: SFDueNowRow.Segment(
                id: "cards",
                systemImage: "rectangle.stack",
                count: homeViewModel.dueCards,
                label: homeViewModel.cardsDueLabel,
                emptyTitle: L10n.homeCardsDueEmptyTitle.string,
                emptyBody: L10n.homeCardsDueEmptyBody.string
            ),
            quizzes: SFDueNowRow.Segment(
                id: "quizzes",
                systemImage: "checklist",
                count: homeViewModel.quizCount,
                label: homeViewModel.quizzesLabel,
                emptyTitle: L10n.homeQuizzesEmptyTitle.string,
                emptyBody: L10n.homeQuizzesEmptyBody.string
            ),
            cardsAction: { route = .decks },
            quizzesAction: { route = .quizzes }
        )
    }


    // MARK: Continue studying

    /// Shown only when there is at least one recent material AND the hero is not itself a
    /// horizontal pager — so a student with work waiting today is not given a second, competing
    /// carousel.
    private var showsContinueStudying: Bool {
        !recentMaterials.isEmpty && !isHeroPaged
    }

    private var isHeroPaged: Bool {
        homeViewModel.hasLoaded && homeViewModel.nextSession != nil
    }

    private var continueStudying: some View {
        SFContinueStudyingCarousel(
            materials: recentMaterials,
            materialDestination: { material in
                AnyView(MaterialDetailView(container: container, material: material))
            },
            seeAllDestination: { AnyView(libraryDestination) }
        )
    }

    // MARK: Destinations

    private var notificationsDestination: some View {
        NotificationsInboxView(container: container)
    }

    private var libraryDestination: some View {
        MaterialLibraryView(
            store: container.materials,
            media: container.media,
            summaryStore: container.summaries,
            deckStore: container.decks,
            router: container.ai,
            learningStyle: container.learningStyle,
            targetGrade: container.targetGrade,
            bookmarkStore: container.bookmarks,
            folderStore: container.folders,
            groupStore: container.groups,
            quizStore: container.quizzes,
            recentSearches: container.recentSearches,
            coursesDestination: { AnyView(CoursesListView(container: container)) },
            materialDestination: { AnyView(MaterialDetailView(container: container, material: $0)) },
            generateDestination: { AnyView(MaterialActionsSheet(container: container, material: $0)) },
            covers: container.materialCovers,
            browseState: container.libraryBrowseState,
            ownerName: session?.displayName ?? ""
        )
    }

    @ViewBuilder
    private func destination(for route: HomeRoute) -> some View {
        switch route {
        case .decks:
            DeckListView(
                materialStore: container.materials,
                deckStore: container.decks,
                router: container.ai
            )
        case .quizzes:
            QuizListView(
                materialStore: container.materials,
                quizStore: container.quizzes,
                router: container.ai
            )
        case .plan:
            StudyPlanView(store: container.studyPlans)
        case .library:
            libraryDestination
        case .search:
            GlobalSearchView(
                materials: container.materials,
                summaries: container.summaries,
                decks: container.decks,
                quizzes: container.quizzes,
                folders: container.folders,
                bookmarks: container.bookmarks,
                recents: container.recentSearches
            )
        case .courses:
            CoursesListView(container: container)
        case .folders:
            FolderListView(
                store: container.folders,
                materials: container.materials,
                ownerName: container.session?.displayName ?? ""
            )
        case .collections:
            CollectionListView(
                store: container.bookmarks,
                materials: container.materials,
                media: container.media,
                summaries: container.summaries,
                decks: container.decks,
                quizzes: container.quizzes,
                router: container.ai
            )
        case .groups:
            GroupListView(
                store: container.groups,
                materials: container.materials,
                quizzes: container.quizzes,
                me: container.session?.displayName ?? ""
            )
        case .recall:
            // Home is signed in, so the session is here; the binding exists so the settings file
            // can never be keyed on an empty id if that ever stops being true.
            if let userID = container.session?.id {
                RecallSpaceView(
                    deckStore: container.decks,
                    settingsStore: FileRecallSettingsStore(userID: userID)
                )
            }
        case .calendar:
            CalendarView(planStore: container.studyPlans)
        }
    }

    /// The destinations Home pushes: the deck list, the quiz list, the plan, the library, and the
    /// six that used to be buried in the Library's "…" menu — search, courses, folders,
    /// collections, groups and the calendar — plus the recall space, which is the decks' own
    /// screen rather than a library tool.
    private enum HomeRoute: Hashable {
        case decks
        case quizzes
        case plan
        case library
        case search
        case courses
        case folders
        case collections
        case groups
        case recall
        case calendar
    }


    // MARK: The actions, grouped by category

    /// Every action on Home, one value per card. The two static arrays below are the screen's
    /// whole map of places: `Create` for making something new, `Organise` for finding and
    /// arranging what exists. Keeping them here (rather than eleven inline `Chip(...)` calls) is
    /// what makes "is any action missing?" a one-line question.
    private enum HomeAction: String, CaseIterable, Identifiable {
        // Create
        case upload
        case summarise
        case quizzes
        // Organise
        case plan
        case courses
        case folders
        case search
        case collections
        case groups
        case calendar
        // Review
        case decks
        case recall

        var id: String { rawValue }

        /// The Create row, in order.
        static let create: [HomeAction] = [.upload, .summarise, .quizzes]

        /// The Organise row, in order.
        static let organise: [HomeAction] = [.plan, .courses, .folders, .search, .collections, .groups, .calendar]

        /// The Review row, in order — the two review spaces that were quick actions on main.
        static let review: [HomeAction] = [.decks, .recall]

        var title: String {
            switch self {
            case .upload: L10n.onboardingStepUploadTitle.string
            case .summarise: L10n.librarySummarise.string
            case .quizzes: L10n.quizTitle.string
            case .plan: L10n.planTitle.string
            case .courses: L10n.libraryCoursesTitle.string
            case .folders: L10n.folderTitle.string
            case .search: L10n.searchTitle.string
            case .collections: L10n.homeQuickActionBookmarks.string
            case .groups: L10n.homeQuickActionGroups.string
            case .calendar: L10n.calendarTitle.string
            case .decks: L10n.deckTitle.string
            case .recall: L10n.homeQuickActionSpacedRepetition.string
            }
        }

        /// One short line saying what the action does — shown under the title on the card and
        /// read as the card's VoiceOver value.
        var subtitle: String {
            switch self {
            case .upload: L10n.homeActionUploadDetail.string
            case .summarise: L10n.homeActionSummariseDetail.string
            case .quizzes: L10n.homeActionQuizzesDetail.string
            case .plan: L10n.homeActionPlanDetail.string
            case .courses: L10n.homeActionCoursesDetail.string
            case .folders: L10n.homeActionFoldersDetail.string
            case .search: L10n.homeActionSearchDetail.string
            case .collections: L10n.homeActionCollectionsDetail.string
            case .groups: L10n.homeActionGroupsDetail.string
            case .recall: L10n.homeActionRecallDetail.string
            case .calendar: L10n.homeActionCalendarDetail.string
            case .decks: L10n.homeActionRecallDetail.string
            }
        }

        var systemImage: String {
            switch self {
            case .upload: "square.and.arrow.up"
            case .summarise: "doc.text"
            case .quizzes: "checklist"
            case .plan: "calendar"
            case .courses: "books.vertical"
            case .folders: "folder"
            case .search: "magnifyingglass"
            case .collections: "bookmark"
            case .groups: "person.3"
            case .recall: "brain.head.profile"
            case .calendar: "calendar.day.timeline.left"
            case .decks: "rectangle.on.rectangle"
            }
        }

        /// The chip tint, from the shared `ColorTokens.Tool` palette so a tool's colour matches
        /// the Study-tools grids.
        var tint: Color {
            switch self {
            case .upload, .summarise: ColorTokens.Tool.summaries
            case .quizzes: ColorTokens.Tool.quizzes
            case .plan, .calendar: ColorTokens.Tool.spacedRepetition
            case .courses, .folders: ColorTokens.primary
            case .search: ColorTokens.secondary
            case .collections: ColorTokens.warning
            case .groups: ColorTokens.Tool.companion
            case .recall: ColorTokens.Tool.activeRecall
            case .decks: ColorTokens.Tool.flashcards
            }
        }

        var route: HomeRoute {
            switch self {
            case .upload, .summarise: .library
            case .quizzes: .quizzes
            case .plan: .plan
            case .courses: .courses
            case .folders: .folders
            case .search: .search
            case .collections: .collections
            case .groups: .groups
            case .recall: .recall
            case .calendar: .calendar
            case .decks: .decks
            }
        }
    }

    // MARK: Development surfaces (DEBUG only)

    #if DEBUG
    /// The shared development disclosure (Firebase source, gallery, AI spike, demo profiles).
    /// Its strings are developer tools and are deliberately not localised.
    private var developmentCard: some View {
        SFDevelopmentCard(container: container)
    }
    #endif
}


// MARK: - Previews

/// Four recent materials for the previews below.
private let homePreviewMaterials: [Material] = [
    Material(title: "Data Structures: Trees", source: .pdf, text: "Trees, heaps and hashing.",
             pageCount: 12, tags: ["trees"], createdAt: .now.addingTimeInterval(-1_800)),
    Material(title: "Chemistry: lecture notes", source: .image, text: "Rate equations and equilibria.",
             pageCount: 22, tags: ["chemistry"], createdAt: .now.addingTimeInterval(-3_600)),
    Material(title: "Data Structures: week 3 scan", courseId: "c_104", source: .scan,
             text: "Trees, heaps and hashing.", pageCount: 8, tags: ["data-structures"],
             createdAt: .now.addingTimeInterval(-7_200)),
    Material(title: "Big-O cheat sheet", source: .link,
             text: "https://example.test/big-o", tags: ["complexity"],
             createdAt: .now.addingTimeInterval(-10_800)),
]

#Preview("Home: no plan + no materials") {
    // New student: the compact no-plan hero, the Create and Organise rows, the Due now row in
    // its "All clear" state, and NO Continue studying section (nothing to show → hidden).
    SignedInHomeView(container: .previewing())
}

#Preview("Home at rest (no plan + 4 materials)") {
    SignedInHomeView(
        container: .previewing(
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
}

#Preview("Home: Busy (DemoFixtures)") {
    let fixtures = DemoFixtures.busy(now: .now)
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: fixtures.plan.map { [$0] } ?? []),
            materials: InMemoryMaterialStore(seededWith: fixtures.materials),
            decks: InMemoryDeckStore(seededWith: fixtures.decks),
            quizzes: InMemoryQuizStore(seededWith: fixtures.quizzes)
        )
    )
}

#Preview("Home: plan 3 sessions + 4 materials") {
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
}

#Preview("Home: scrolled to the end") {
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        ),
        previewScrolled: true
    )
}

#Preview("Home: plan with nothing scheduled today") {
    // A plan exists, but no session falls on today — the Distinguish empty state is "No sessions
    // scheduled", NOT "all done".
    let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    let plan = StudyPlan(
        input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
        sessions: [
            StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: tomorrow),
        ]
    )
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [plan]))
    )
}

#Preview("Home: all done today") {
    // Today's sessions are all completed — the hero says "All done for today".
    let plan = StudyPlan(
        input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
        sessions: [
            StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: .now, status: .completed),
        ]
    )
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [plan]))
    )
}

#Preview("Home: AX3") {
    let plan = StudyPlan(
        input: StudyPlanInput(subjects: ["Data Structures"], weeklyHours: 6, intensity: .balanced),
        sessions: [
            StudySession(
                subject: "Data Structures: a deliberately long session title that must wrap instead of truncating",
                estimatedMinutes: 90,
                scheduledAt: .now
            )
        ]
    )

    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [plan]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
    .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Home: small phone (iPhone SE)", traits: .fixedLayout(width: 375, height: 667)) {
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
}

#Preview("Signed in: tutor on pro") {
    SignedInHomeView(
        container: .previewing(
            session: UserSession(
                id: "uid_tutor",
                displayName: "Dr Ali",
                role: .tutor,
                plan: .pro,
                groupIds: ["g_1042", "g_2088"]
            )
        )
    )
}

