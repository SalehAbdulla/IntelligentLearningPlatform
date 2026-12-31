//
//  SignedInHomeView.swift
//  StudyForge
//
//  F07 / B05, `15_Home_Dashboard_Student`: where an authenticated user lands until the
//  role-specific tab bars exist.
//
//  WHAT THIS SCREEN IS (after the Home simplification)
//  ---------------------------------------------------
//  Top to bottom:
//    · Header   greeting + bell, then the 7-day streak strip (dots for the week, flame + count).
//    · Hero     "Today": paged session cards when a plan exists (or the compact no-plan hero).
//    · Quick actions  a horizontal chip row: Upload · Summarise · Quizzes · Study plan.
//    · Due now  ONE row card merging the due cards and quizzes, split by a hairline.
//    · Continue studying  a horizontal carousel of recent materials (hidden when empty).
//    · Development  DEBUG-only, collapsed, at the very bottom.
//  At most two horizontal scrollers are on screen at once: the quick-action chips always, plus
//  either the hero's session pager (when a plan has sessions today) or the Continue carousel.
//
//  Every number on it is read from stores the app already keeps, the streak from
//  `ProgressCalculator` through the dashboard's view model, today's sessions from the plan
//  store, the due count from the deck store, so nothing is faked: an element whose source
//  has no data stays hidden rather than showing an invented value.
//
//  The S0 development surfaces stay reachable from here, DEBUG-only, so they remain
//  demonstrable without cluttering the product path.
//

import SwiftUI

// Accessibility: the greeting header reads as one statement with the streak as its own labelled
// value, each plan row announces its subject, duration and time, and every destination is a
// labelled `NavigationLink` with a 44 pt target, so the home reads as a list of places to go
// rather than bare glyphs.

struct SignedInHomeView: View {

    let container: AppContainer

    /// B05's data: today's plan, the streak and the due-cards count (F07).
    @State private var homeViewModel: StudentHomeViewModel

    /// Unread notifications for the bell's badge — read from the ONE shared model (F14-b), so the
    /// bell cannot disagree with the inbox after a row is marked read there.
    private var unreadNotifications: Int? { container.notificationBadge.unread }

    /// One route for the Home's pushed destinations (decks, quizzes, the plan, the library). One
    /// binding rather than four `isPresented` flags so two controls can never fight over the same
    /// destination — the chips and the "Due now" row open the same screens.
    @State private var route: HomeRoute?

    /// The recent materials the "Continue studying" carousel shows (loaded in `.task` from the
    /// container's own store; the section is hidden when empty).
    @State private var recentMaterials: [Material] = []

    /// F14 / M02: whether the permission primer is showing.
    ///
    /// WHY HOME AND NOT ONLY PROFILE → PREFERENCES
    /// ------------------------------------------
    /// The primer existed but was reachable only as a sheet from the preferences screen, and the
    /// only `requestAuthorization()` call was that screen's "send a test reminder" button. A
    /// student who never opened preferences therefore never saw the prompt, and the app could
    /// never show a reminder — iOS would swallow it. Showing the primer once, on the first Home
    /// load while the answer is still `notDetermined`, is what makes reminders reachable at all.
    @State private var isPrimingNotifications = false

    /// Whether this screen has already checked the notification permission in this lifetime.
    /// A latch so re-running `.task` (demo seam in DEBUG, tab switches) cannot re-present the
    /// primer over and over — the system prompt itself can only ever appear once anyway.
    @State private var didCheckNotificationPermission = false

    /// DEBUG only: whether the Development DisclosureGroup at the bottom of the screen is open.
    /// Collapsed by default so the tools are reachable without costing a pixel of the dashboard.
    #if DEBUG
    @State private var showsDevelopment = false

    /// The token the `.task` below watches: `demo.reloadToken` in DEBUG, a constant otherwise.
    private var demoReloadToken: Int {
        #if DEBUG
        container.demo.reloadToken
        #else
        0
        #endif
    }
    #endif

    /// Sign-out is asynchronous; the button shows progress rather than appearing inert.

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

    /// Step 1 (Home simplification): the Home header.
    ///
    ///   Row 1  greeting (ONE line, shrinks to 80%) .......... bell (44 pt, with SFToolbarBadge)
    ///   Row 2  the 7-day streak strip (Mon → Sun dots, today ringed, flame + count at the end)
    ///
    /// The date line is gone — it added little — and the streak chip is now the strip: seven
    /// dots say WHAT the streak is made of, and at 0 they are empty with no "Start your streak"
    /// text. At accessibility sizes the rows stack vertically.
    private func header(for session: UserSession) -> some View {
        let greeting = SFGreetingHeader(
            name: session.displayName,
            streakDays: nil,
            streakValue: { homeViewModel.streakValue($0) },
            streakLabel: homeViewModel.streakLabel,
            // At accessibility sizes the header stacks the greeting and the bell, and the
            // greeting must NOT stay the one-line shrink form — it was truncating "Good
            // afternoon,…" at AX3 (seen on the simulator). The stacked form wraps instead.
            combinesLines: !dynamicTypeSize.isAccessibilitySize
        )

        let streak = SFStreakWeekStrip(
            activity: homeViewModel.weeklyActivity,
            streakDays: homeViewModel.streakDays,
            label: homeViewModel.streakLabel
        )

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    greeting
                    HStack {
                        Spacer(minLength: 0)
                        notificationsButton
                    }
                    streak
                }
            } else {
                // Step 4 spacing trim: 4 pt between the greeting row and the streak strip
                // (was 8) — the two read as one header block, and the 4 pt is given back to the
                // content below (which must fit above the tab bar at rest).
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    HStack(alignment: .center, spacing: Spacing.s3) {
                        greeting
                        Spacer(minLength: Spacing.s2)
                        notificationsButton
                    }

                    streak
                }
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let session {
                        // Step 1: row 1 = greeting on ONE line + the bell (trailing);
                        // row 2 = the 7-day streak strip. The date line is gone.
                        // At accessibility sizes the rows stack vertically.
                        header(for: session)
                    }

                    staggered(0) { heroCard }

                    // Step 2: the quick actions are a horizontal chip row — and the first chip
                    // is inset by the same screen margin as the cards above.
                    staggered(1) { quickActions }

                    // Step 1: one "Due now" row merges the old due tiles.
                    if homeViewModel.hasLoaded {
                        staggered(2) { dueNowRow }
                    }

                    // Step 3: Continue studying — hidden when there is nothing to show (and while
                    // the hero is paged, so the screen never has more than two scrollers).
                    if showsContinueStudying {
                        staggered(3) { continueStudying }
                    }

                    // Step 5: the capability read-out moved to Profile (a DEBUG row there),
                    // and the Development section is a collapsed DisclosureGroup at the very
                    // bottom of the DEBUG build only.
                    #if DEBUG
                    staggered(4) { developmentCard }
                    #endif
                }
                // Step 4 spacing trim: 12 pt above the greeting (was 16), 16 pt on the other
                // three sides — the top edge is the first thing the reader's eye skips, and the
                // 4 pt is what lets the Continue studying card end above the tab bar at rest.
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, Spacing.s3)
                .padding(.bottom, Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            // DEBUG: seeding or clearing demo data bumps `demo.reloadToken`, which re-runs this
            // `.task` so the screen re-reads without the Developer card needing a handle on the
            // view model. In a release build there is no demo center to watch.
            .task(id: demoReloadToken) {
                await homeViewModel.load()
                await container.notificationBadge.refresh()
                // Step 3: the "Continue studying" carousel reads the recent materials directly
                // from the container's store (the store already sorts newest-first). Empty → the
                // section hides itself.
                recentMaterials = (try? await container.materials.all()) ?? []
                // Step 6: kick off the staggered reveal once the data has landed (Reduce Motion
                // ignores it — the sections are just there).
                revealed = true
                // F14 / M02: the first time a signed-in student lands on Home with the permission
                // still undecided, offer the primer. Without this the primer was reachable only
                // from Profile → notification preferences and the app could never be allowed to
                // notify a student who never went there.
                await primeNotificationPermissionIfNeeded()
            }
            .sheet(isPresented: $isPrimingNotifications) {
                NotificationPermissionView(
                    authorizer: container.notificationAuthorizer,
                    reconciler: container.reminderReconciler
                ) { isPrimingNotifications = false }
            }
            .background(ColorTokens.surface)
            // Preview-only: the scrolled state (see `previewScrolled`). Nothing in the app sets it.
            .defaultScrollAnchor(previewScrolled ? .bottom : .top)
            // NO NAVIGATION BAR ON HOME.
            //
            // Reported twice: first "we are repeating the page name, where it's already exists
            // in the bottom navbar", then "the key and the notification are taking too much
            // space at the top". Both are the same root cause — once the titles went, the bar
            // survived only to hold two icons, i.e. ~44 pt of chrome above a screen whose first
            // useful pixel is the greeting.
            //
            // So: the bar is gone, the bell moved into the greeting row, and the DEBUG account
            // switcher moved to Profile, where switching accounts belongs anyway. Pushed screens
            // are unaffected — each brings its own bar and its own back button.
            .toolbar(.hidden, for: .navigationBar)
            // F14: this is the Home tab's consumer. The delegate wrote a pending target into
            // `notificationRoute` (`NotificationRoute`); the shell switched to the owning tab; this
            // modifier takes what Home owns (decks, quizzes, groups, the plan) and pushes it inside
            // Home's own stack. `progress` belongs to the Progress tab and is never taken here.
            // INSIDE the stack, because `navigationDestination` only works on a stack's content.
            .notificationDestinations(
                route: container.notificationRoute,
                container: container,
                tab: .home
            )
            // The one Home route: the quick-action chips and the "Due now" row push these.
            .navigationDestination(item: $route) { route in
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
                    // Home is signed in, so the session is here; the binding exists so the settings
                    // file can never be keyed on an empty id if that ever stops being true.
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
        }
    }

    /// The destinations Home pushes: the deck list, the quiz list, the plan, the library, and the
    /// six that used to be buried in the Library's "…" menu — search, courses, folders,
    /// collections, groups and the calendar (Home keeps them one tap away for both roles) — plus the
    /// recall space, which is the decks' own screen rather than a library tool.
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

    // MARK: Notifications (B05)

    /// Offers the M02 primer once per screen lifetime when the permission is still undecided.
    ///
    /// WHY A LATCH, NOT A FLAG ON THE CONTAINER
    /// ----------------------------------------
    /// The answer that matters is iOS's, not ours: `currentStatus()` reads the real setting, so a
    /// student who already granted or denied never sees the primer. The latch only stops this
    /// screen re-presenting the sheet when `.task` re-runs while the sheet is already up. The
    /// state is deliberately not persisted — a reinstall clears the permission, and reading the
    /// system answer each launch is what makes the primer appear again exactly when iOS would
    /// prompt again.
    private func primeNotificationPermissionIfNeeded() async {
        guard !didCheckNotificationPermission else { return }
        didCheckNotificationPermission = true

        let status = await container.notificationAuthorizer.currentStatus()
        guard NotificationPermissionViewModel.shouldPrompt(for: status) else { return }
        isPrimingNotifications = true
    }

    /// The bell and its unread badge, as a control in the content rather than in a navigation bar.
    ///
    /// It sits in the greeting row at a full 44 pt target, so it reads as part of the header
    /// rather than as chrome floating above it. The badge is the only reason a bell earns a place
    /// at all: without it the icon says "there is a screen here", with it the icon says
    /// "something is waiting".
    private var notificationsButton: some View {
        NavigationLink {
            NotificationsInboxView(container: container)
        } label: {
            Image(systemName: "bell")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(ColorTokens.surfaceVariant, in: .circle)
                .sfHairline(radius: Radius.full)
                .overlay(alignment: .topTrailing) {
                    SFToolbarBadge(count: unreadNotifications ?? 0)
                }
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(L10n.notificationInboxTitle.string)
        .accessibilityValue(unreadNotifications.map { Text("\($0)") } ?? Text(""))
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Step 6: staggered appear animation for the Home sections. `revealed` flips on appear;
    /// each section fades and lifts by a small offset, staggered by its index. Reduce Motion
    /// skips the whole thing (the sections are simply there).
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

    // MARK: Due now (step 1)

    /// ONE "Due now" row: the two old tiles — what is due NOW (cards) and what is waiting to be
    /// TAKEN (quizzes) — merged into a card of two compact tappable segments split by a hairline.
    ///
    /// The left segment opens the deck list (E01) and the right one the quiz list; each is its
    /// own button. A store that has not answered leaves its segment in its empty state rather
    /// than showing an invented zero.
    private var dueNowRow: some View {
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

    // MARK: Continue studying (step 3)

    /// The continuing section is shown only when there is at least one recent material AND the
    /// hero is NOT itself a horizontal pager (step 5: max two horizontal scrollers on Home at
    /// once — the pager counts as one, the quick-action chips as another, so the carousel gives
    /// way to the pager).
    private var showsContinueStudying: Bool {
        !recentMaterials.isEmpty && !isHeroPaged
    }

    /// True when the hero shows today's sessions as paged cards (a plan with pending sessions).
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

    /// Step 5: the NO-PLAN hero, compact — a calendar icon, "No plan yet", one line of body
    /// text, and a full-width accent-gradient "Build a study plan" button (52 pt, press style +
    /// haptic). A smaller height than the full hero: there is no ring, no timeline and no
    /// "Today" label to carry, because there are no sessions to show.
    private var compactNoPlanHero: some View {
        // Step 4 spacing trim: the hero's internal gap and vertical padding are the first place
        // to give when the screen is a few points too tall (the "Continue studying" card
        // otherwise runs under the tab bar on the no-plan screen). The components are unchanged.
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(alignment: .center, spacing: Spacing.s2) {
                Image(systemName: "calendar.badge.plus")
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .accessibilityHidden(true)

                Text(homeViewModel.planEmptyTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            .accessibilityAddTraits(.isHeader)

            Text(homeViewModel.planEmptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                StudyPlanView(store: container.studyPlans)
            } label: {
                Text(L10n.homeHeroBuildPlan.string)
                    .font(.sfTitleS)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Gradients.accentFill, in: .rect(cornerRadius: Radius.m, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 0.75)
                    }
                    .shadow(color: ColorTokens.primary.opacity(0.25), radius: 10, y: 4)
            }
            .buttonStyle(.sfPress)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Step 4 spacing trim: 16 pt horizontal, 12 pt vertical (was 16 all round).
        .padding(.horizontal, Spacing.s4)
        .padding(.vertical, Spacing.s3)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .shadow(
            color: .black.opacity(Elevation.card.opacity),
            radius: Elevation.card.radius,
            y: Elevation.card.y
        )
    }

    // MARK: Today hero (B05)

    /// The next session to the sheet where it is started and finished (G06).
    ///
    /// A sheet and the SAME plan view model the card reads, so marking the session done on the
    /// sheet updates the ring behind it. Opening a second plan store here would have shown the
    /// student a stale card the moment they came back.
    @State private var heroSession: StudySession?

    /// The one thing on Home that asks to be tapped: today's next session.
    ///
    /// WHY A HERO AND NOT ANOTHER CARD
    /// -------------------------------
    /// The old screen opened with a plan card carrying the same weight as everything under it, so
    /// nothing read as "the next thing to do". This card is the only hero elevation on the screen,
    /// the only gradient, and the only filled button — three signals that agree. The rest of
    /// today's sessions follow as paged cards (step 4), not the old vertical timeline.
    private var heroCard: some View {
        Group {
            if let error = homeViewModel.planError {
                SFErrorBanner(error: error, onRecover: { Task { await homeViewModel.load() } })
            } else if !homeViewModel.hasLoaded {
                heroShell {
                    ProgressView()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(ColorTokens.onPrimaryContainer)
                }
            } else if homeViewModel.nextSession != nil {
                // Step 4: today's sessions as horizontally paged cards — the next session
                // first, then the rest of today's pending sessions, the next card peeking in
                // from the right. Replaces the vertical timeline.
                heroShell { heroSessionPager }
            } else if homeViewModel.plan == nil {
                // Step 5: NO PLAN yet — a compact card (icon, title, one line, one gradient CTA)
                // instead of the full hero with its "Today" label and ring. The full hero is for
                // the day's sessions.
                compactNoPlanHero
            } else {
                heroShell { heroEmpty }
            }
        }
        .sheet(item: $heroSession) { session in
            StudySessionDetailView(
                viewModel: homeViewModel.sessionDetailModel,
                sessionId: session.id
            )
        }
    }

    /// The shared chrome: label, ring, content.
    private func heroShell<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(alignment: .center) {
                Text(L10n.homeHeroToday.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .textCase(.uppercase)
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: Spacing.s2)

                if homeViewModel.hasLoaded, !homeViewModel.todaySessions.isEmpty {
                    todayProgressRing
                }
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s5)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .sfHairline(radius: Radius.xl)
        .shadow(
            color: .black.opacity(Elevation.hero.opacity),
            radius: Elevation.hero.radius,
            y: Elevation.hero.y
        )
    }

    /// How many of today's sessions are finished (completed or skipped — a skipped session no
    /// longer needs the student's time, same rule as `todayProgress`).
    private var todayCompleted: Int {
        homeViewModel.todaySessions.filter { $0.status != .pending }.count
    }

    private var todayTotal: Int { homeViewModel.todaySessions.count }

    /// Step 3: the ring shows "completed / total" (e.g. "0/3") instead of a bare "0%", with the
    /// text label next to it and a numeric content transition on the count.
    ///
    /// A bare "0%" at the start of the day reads like a score of nothing; "0/3" reads as "three
    /// sessions ahead, none done yet". The ring's own `SFRing` is unchanged — it still carries the
    /// fraction as its progress; the number inside is drawn here so it can be a count, not a
    /// percentage.
    private var todayProgressRing: some View {
        HStack(spacing: Spacing.s2) {
            SFRing(
                progress: homeViewModel.todayProgress,
                size: 44,
                lineWidth: 5,
                label: L10n.homeHeroProgress.string,
                centerText: "\(todayCompleted)/\(todayTotal)"
            )
            .animation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion), value: todayCompleted)

            Text(L10n.homeHeroProgress.string)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.onPrimaryContainer)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        // The ring + its caption is a compact stat cluster (44 pt ring, 12 pt label) — at AX3 the
        // label grew to 31 pt and wrapped into "To-day's progr…" beside a fixed 44 pt ring (26 Dec
        // 2026). Capped so the cluster stays a cluster; the hero's session card keeps full scaling.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.homeHeroProgress.string)
        .accessibilityValue("\(todayCompleted) of \(todayTotal)")
    }

    /// Today's pending sessions, the next one first — the hero's pages (step 4).
    private var pendingToday: [StudySession] {
        var sessions: [StudySession] = []
        if let next = homeViewModel.nextSession { sessions.append(next) }
        sessions.append(contentsOf: homeViewModel.remainingSessions)
        return sessions
    }

    /// Step 4: the hero's paged sessions. First page = the next session (with the Start
    /// button), then the rest of today's pending sessions; the next card peeks in from the
    /// right; page dots below. The ring and the "Today" label stay in `heroShell`.
    private var heroSessionPager: some View {
        SFHeroSessionPager(
            sessions: pendingToday,
            detail: { session in
                "\(homeViewModel.planDuration(session.estimatedMinutes)) · \(session.scheduledAt.formatted(date: .omitted, time: .shortened))"
            },
            onStart: { session in heroSession = session },
            previewStartPage: heroPreviewStartPage
        )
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

    /// Nothing left today, or no plan at all. Both say what to do next rather than showing a
    /// zero-row card.
    @ViewBuilder
    /// Plan exists but there is nothing left to do today (all sessions done or skipped).
    /// The NO-PLAN case is the compact hero above (step 5).
    private var heroEmpty: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Label(homeViewModel.planNoSessionsTitle, systemImage: "checkmark.circle")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(L10n.homeHeroDoneBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                StudyPlanView(store: container.studyPlans)
            } label: {
                Label(L10n.homeHeroOpenPlan.string, systemImage: "arrow.forward")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .buttonStyle(.sfPress)
        }
    }

    // MARK: Quick actions (B05 · chip row, step 2)

    /// The four quick actions as a horizontal chip row — Upload, Summarise, Quizzes, Study plan.
    ///
    /// Upload and Summarise both open the library (F02's import flow and F03's per-material
    /// generate sheet live there, there is no material-agnostic route into either action);
    /// Quizzes opens the quiz list; Study plan opens the plan. Same four existing destinations
    /// the 2x2 grid had — only the shape changed: one row of ~48 pt chips instead of a grid
    /// that took a third of the fold.
    private var quickActions: some View {
        SFQuickActionChips(chips: [
            SFQuickActionChips.Chip(
                id: "upload",
                title: L10n.onboardingStepUploadTitle.string,
                systemImage: "square.and.arrow.up",
                action: { route = .library }
            ),
            SFQuickActionChips.Chip(
                id: "summarise",
                title: L10n.librarySummarise.string,
                systemImage: "doc.text",
                action: { route = .library }
            ),
            SFQuickActionChips.Chip(
                id: "quizzes",
                title: L10n.quizTitle.string,
                systemImage: "checklist",
                action: { route = .quizzes }
            ),
            SFQuickActionChips.Chip(
                id: "plan",
                title: L10n.planTitle.string,
                systemImage: "calendar",
                action: { route = .plan }
            ),
            // The six that used to live only in the Library's "…" menu. On Home they are one tap
            // away for both roles — the tutor and the student see the same six.
            SFQuickActionChips.Chip(
                id: "search",
                title: L10n.searchTitle.string,
                systemImage: "magnifyingglass",
                action: { route = .search }
            ),
            SFQuickActionChips.Chip(
                id: "courses",
                title: L10n.libraryCoursesTitle.string,
                systemImage: "books.vertical",
                action: { route = .courses }
            ),
            SFQuickActionChips.Chip(
                id: "folders",
                title: L10n.folderTitle.string,
                systemImage: "folder",
                action: { route = .folders }
            ),
            SFQuickActionChips.Chip(
                id: "collections",
                title: L10n.bookmarkTitle.string,
                systemImage: "bookmark",
                action: { route = .collections }
            ),
            SFQuickActionChips.Chip(
                id: "groups",
                title: L10n.groupTitle.string,
                systemImage: "person.3",
                action: { route = .groups }
            ),
            // The recall space is about the decks, not about a Library menu that already has an
            // entry for them, so it sits here with the rest of the one-tap destinations.
            SFQuickActionChips.Chip(
                id: "recall",
                title: L10n.flashcardReviewTitle.string,
                systemImage: "brain.head.profile",
                action: { route = .recall }
            ),
            SFQuickActionChips.Chip(
                id: "calendar",
                title: L10n.calendarTitle.string,
                systemImage: "calendar.day.timeline.left",
                action: { route = .calendar }
            ),
        ])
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

    // MARK: Development surfaces (DEBUG only, these strings are deliberately not
    // localised: they are developer tools and never ship to a user.)
    //
    // Step 5: a DisclosureGroup, collapsed by default, at the very bottom of the screen — the
    // DEBUG build still has the tools a demo needs, but they cost nothing visible until opened.

    #if DEBUG
    private var developmentCard: some View {
        DisclosureGroup(isExpanded: $showsDevelopment) {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                // Answers "which Firebase am I actually talking to?" without a debugger.
                Text("\(container.firebaseSource.displayName) · \(container.environment.displayName)")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                NavigationLink("Design system gallery") { DesignSystemGallery() }
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)

                NavigationLink("AI spike") { AISpikeView() }
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)

                // Demo profiles: writes through the app's own stores (DemoSeeder); "Clear" removes
                // only `demo_`-marked items. All developer strings — deliberately not localised.
                Divider()

                Text(container.demo.isActive
                     ? "Demo data active · \(container.demo.activeCount) items"
                     : "No demo data")
                    .font(.sfFootnote)
                    .foregroundStyle(container.demo.isActive ? ColorTokens.success : ColorTokens.textSecondary)

                Text(container.demo.statusLine)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)

                // On a real Firebase project the seeded documents are refused by the rules, so
                // the buttons above can only say "unavailable". The profiles are still one command
                // away: the offline hatch swaps the whole container for in-memory fixtures.
                if container.firebaseSource == .realProject {
                    Text("To see a profile on this device, relaunch with:\nxcrun simctl launch booted com.studyforge.app -demoProfile busy")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .textSelection(.enabled)
                }

                HStack(spacing: Spacing.s2) {
                    ForEach(DemoProfile.allCases) { profile in
                        Button(profile.title) {
                            Task { await container.demo.seed(profile, in: container) }
                        }
                        .font(.sfCaption)
                        .buttonStyle(.bordered)
                        .tint(container.demo.activeProfile == profile
                              ? ColorTokens.primary : ColorTokens.textSecondary)
                        .frame(minHeight: Layout.minTouchTarget)
                    }
                }

                Button("Clear demo data", role: .destructive) {
                    Task { await container.demo.clear(in: container) }
                }
                .font(.sfCaption)
                .frame(minHeight: Layout.minTouchTarget)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.s2)
        } label: {
            Text("Development")
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .padding(Spacing.s4)
        .sfElevation(.card)
    }
    #endif

}

// MARK: - Previews

/// Four recent materials for the "Continue studying" carousel previews.
private let homePreviewMaterials: [Material] = [
    Material(title: "Lecture 4: Normalisation", courseId: "cs201", source: .pdf,
             text: "Normalisation removes redundancy.", pageCount: 22, tags: ["databases"],
             createdAt: .now.addingTimeInterval(-3_600)),
    Material(title: "Data Structures: week 3 scan", courseId: "c_104", source: .scan,
             text: "Trees, heaps and hashing.", pageCount: 8, tags: ["data-structures"],
             createdAt: .now.addingTimeInterval(-7_200)),
    Material(title: "Big-O cheat sheet", source: .link,
             text: "https://example.test/big-o", tags: ["complexity"],
             createdAt: .now.addingTimeInterval(-10_800)),
    Material(title: "Chemistry: key formulas", source: .text,
             text: "Rate equations and equilibria.", tags: ["chemistry"],
             createdAt: .now.addingTimeInterval(-14_400)),
]

#Preview("Home: no plan + no materials") {
    // New student: the compact no-plan hero, the chip row, the Due now row in its friendly
    // "All clear" state, and NO Continue studying section (nothing to show → hidden).
    SignedInHomeView(container: .previewing())
}

#Preview("Home at rest (no plan + 4 materials)") {
    // Step 6: the no-plan screen with four materials — the compact hero, the chip row, the Due
    // now row, and the Continue studying header + the full 120 pt card above the tab bar.
    SignedInHomeView(
        container: .previewing(
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
}

#Preview("Home: Busy (DemoFixtures)") {
    // The Busy profile the Developer section's "Busy" button seeds — built from the same
    // `DemoFixtures.busy(now:)` the seeder writes, so the preview and the device cannot drift.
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
    // The full screen: paged hero (first page = next session), the quick-action chip row, the
    // "Due now" row, and the Continue studying carousel (4 materials) — with the hero NOT paged
    // the carousel shows. `.demo` is a plan with three sessions today.
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        )
    )
}

#Preview("Home: scrolled to the end") {
    // Scrolled to the bottom (preview-only `previewScrolled`): content under the status bar
    // shows the soft top fade, and content behind the bar shows the opaque bottom backdrop.
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: homePreviewMaterials)
        ),
        previewScrolled: true
    )
}

#Preview("Home: streak 0") {
    // Activity exists (so the strip is drawn) but nothing landed today or yesterday → the
    // dots are empty, no flame, no "Start your streak" text.
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: [
                Material(
                    title: "Old notes",
                    source: .text,
                    text: "Body",
                    createdAt: .now.addingTimeInterval(-86_400 * 5)
                ),
            ])
        )
    )
}

#Preview("Home: streak 7") {
    // Seven consecutive days of activity → the strip fills and the flame + count shows.
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: .now)
    let materials = (0..<7).map { day in
        Material(
            title: "Day \(day + 1)",
            source: .text,
            text: "Body",
            createdAt: calendar.date(byAdding: .day, value: -day, to: today) ?? today
        )
    }
    SignedInHomeView(
        container: .previewing(
            studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]),
            materials: InMemoryMaterialStore(seededWith: materials)
        )
    )
}

#Preview("Home: AX3") {
    // The screens at accessibility size: wrapping rather than truncating, the strip/cards
    // growing taller, every horizontal scroller still readable.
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
