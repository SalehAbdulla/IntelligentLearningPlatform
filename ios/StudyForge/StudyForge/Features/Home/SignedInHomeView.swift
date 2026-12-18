//
//  SignedInHomeView.swift
//  StudyForge
//
//  F07 / B05, `15_Home_Dashboard_Student`: where an authenticated user lands until the
//  role-specific tab bars exist.
//
//  WHAT THIS SCREEN IS
//  -------------------
//  The student home as the design draws it: a greeting with the streak pill, today's plan,
//  the due-cards badge, and the four quick actions (Upload, Summarise, Quizzes, Plan).
//  Every number on it is read from stores the app already keeps, the streak from
//  `ProgressCalculator` through the dashboard's view model, today's sessions from the plan
//  store, the due count from the deck store, so nothing is faked: an element whose source
//  has no data stays hidden rather than showing an invented value.
//
//  It also still answers F01's diagnostic question. The capability card renders WHO the app
//  thinks you are and WHICH capabilities the ID token granted, so when claims are
//  misconfigured the bug surfaces here, role and plan are exactly what `CustomClaims`
//  resolves, instead of being guessed at from a missing tab.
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

    /// Unread notifications, for the bell's badge.
    ///
    /// `nil` until the store answers, so the bell is never badged with an invented zero — the same
    /// rule the streak pill and the due tiles follow.
    @State private var unreadNotifications: Int?

    /// DEBUG only: whether the Development DisclosureGroup at the bottom of the screen is open.
    /// Collapsed by default so the tools are reachable without costing a pixel of the dashboard.
    #if DEBUG
    @State private var showsDevelopment = false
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

    /// The small line under the greeting: today's date, e.g. "Thursday, 18 December".
    ///
    /// A static formatted date instead of `Date.now` stored: the screen re-renders on its own
    /// state changes and this is cheap; a stored value would go stale across midnight.
    private static var todayLine: String {
        Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    /// Step 2: the Home header.
    ///
    ///   Row 1  greeting (ONE line, shrinks to 80%) .......... bell (44 pt, with SFToolbarBadge)
    ///   Row 2  today's date (secondary) .................... streak chip
    ///
    /// At accessibility sizes two things cannot sit side by side in 390 pt, so the rows stack:
    /// the greeting takes the width, then the bell and the date/streak get their own row each.
    private func header(for session: UserSession) -> some View {
        let greeting = SFGreetingHeader(
            name: session.displayName,
            streakDays: nil,
            streakValue: { homeViewModel.streakValue($0) },
            streakLabel: homeViewModel.streakLabel,
            combinesLines: true
        )

        let date = Text(Self.todayLine)
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.textSecondary)
            .accessibilityAddTraits(.isStaticText)

        let streak = Group {
            if let days = homeViewModel.streakDays {
                SFStreakChip(
                    days: days,
                    value: { homeViewModel.streakValue($0) },
                    label: homeViewModel.streakLabel
                )
            }
        }

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    greeting
                    HStack {
                        date
                        Spacer(minLength: Spacing.s2)
                        streak
                    }
                    HStack {
                        Spacer(minLength: 0)
                        notificationsButton
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    HStack(alignment: .center, spacing: Spacing.s3) {
                        greeting
                        Spacer(minLength: Spacing.s2)
                        notificationsButton
                    }

                    HStack(alignment: .center, spacing: Spacing.s2) {
                        date
                        Spacer(minLength: Spacing.s2)
                        streak
                    }
                }
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let session {
                        // Step 2: row 1 = greeting on ONE line + the bell (trailing);
                        // row 2 = the date on the left (secondary) + the streak chip on the right.
                        // At accessibility sizes the two rows stack vertically: the greeting
                        // takes its own line(s), and the bell and date/streak sit beneath it.
                        header(for: session)
                    }

                    staggered(0) { heroCard }

                    if homeViewModel.hasLoaded {
                        staggered(1) { statTiles }
                    }

                    staggered(2) { quickActions }

                    // Step 5: the capability read-out moved to Profile (a DEBUG row there),
                    // and the Development section is a collapsed DisclosureGroup at the very
                    // bottom of the DEBUG build only.
                    #if DEBUG
                    staggered(3) { developmentCard }
                    #endif
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .task {
                await homeViewModel.load()
                unreadNotifications = (try? await container.notifications.all())?
                    .filter { !$0.isRead }
                    .count
                // Step 6: kick off the staggered reveal once the data has landed (Reduce Motion
                // ignores it — the sections are just there).
                revealed = true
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
        }
    }

    // MARK: Notifications (B05)

    /// The bell and its unread badge, as a control in the content rather than in a navigation bar.
    ///
    /// It sits in the greeting row at a full 44 pt target, so it reads as part of the header
    /// rather than as chrome floating above it. The badge is the only reason a bell earns a place
    /// at all: without it the icon says "there is a screen here", with it the icon says
    /// "something is waiting".
    private var notificationsButton: some View {
        NavigationLink {
            NotificationsInboxView(
                store: container.notifications,
                plans: container.studyPlans,
                destination: { AnyView(NotificationTargetView(target: $0, container: container)) }
            )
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

    /// The namespace every Home → detail zoom shares.
    ///
    /// One namespace, one id per SOURCE: two tiles that open the same screen still zoom from
    /// their own tile, so the animation does not have to guess which one was tapped.
    @Namespace private var zoomNamespace

    /// Reduce Motion removes the zoom and keeps the push.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Step 6: one column at accessibility sizes — two 180 pt tiles at AX3 cannot hold a title
    /// and a label without clipping, so the grids collapse to a list.
    private var homeColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: Spacing.s3), count: count)
    }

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

    // MARK: Zoom transitions

    /// Marks a tile as the source of a zoom.
    @ViewBuilder
    private func zoomSource<Content: View>(
        _ id: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if reduceMotion {
            content()
        } else {
            content().matchedTransitionSource(id: id, in: zoomNamespace)
        }
    }

    /// The other half: the destination grows out of the tile named by `id`.
    ///
    /// Worth the two extra wrappers: a dashboard made of tiles that push a plain slide looks like
    /// a list of links, while the same dashboard where the tile BECOMES the screen reads as one
    /// surface opening. The push is unchanged, so Reduce Motion loses nothing but the flourish.
    @ViewBuilder
    private func zoomDestination<Content: View>(
        _ id: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if reduceMotion {
            content()
        } else {
            content().navigationTransition(.zoom(sourceID: id, in: zoomNamespace))
        }
    }

    // MARK: Stat tiles (B05)

    /// The design's pair of tiles: what is due NOW, and what is waiting to be TAKEN.
    ///
    /// Both are destinations rather than read-outs — "cards due" opens the deck list (E01) and
    /// "quizzes" opens the quiz list — because a number on a dashboard is a question, and the
    /// tile is the answer. A store that has not answered drops its number and keeps its route,
    /// the same rule the streak pill follows: a zero the store never reported must not be shown.
    private var statTiles: some View {
        LazyVGrid(columns: homeColumns, spacing: Spacing.s3) {
            NavigationLink {
                zoomDestination("decks") {
                    DeckListView(
                        materialStore: container.materials,
                        deckStore: container.decks,
                        router: container.ai
                    )
                }
            } label: {
                zoomSource("decks") {
                    statTile(
                        count: homeViewModel.dueCards,
                        label: homeViewModel.cardsDueLabel,
                        systemImage: "rectangle.stack",
                        emptyTitle: L10n.homeCardsDueEmptyTitle.string,
                        emptyBody: L10n.homeCardsDueEmptyBody.string,
                        spokenValue: { "\($0) \(L10n.deckDueLabel.string)" }
                    )
                }
            }

            NavigationLink {
                zoomDestination("quizzes") {
                    QuizListView(
                        materialStore: container.materials,
                        quizStore: container.quizzes,
                        router: container.ai
                    )
                }
            } label: {
                zoomSource("quizzes") {
                    statTile(
                        count: homeViewModel.quizCount,
                        label: homeViewModel.quizzesLabel,
                        systemImage: "checklist",
                        emptyTitle: L10n.homeQuizzesEmptyTitle.string,
                        emptyBody: L10n.homeQuizzesEmptyBody.string,
                        spokenValue: { "\($0)" }
                    )
                }
            }
        }
        .buttonStyle(.sfPress)
    }

    /// Step 5: the NO-PLAN hero, compact — a calendar icon, "No plan yet", one line of body
    /// text, and a full-width accent-gradient "Build a study plan" button (52 pt, press style +
    /// haptic). A smaller height than the full hero: there is no ring, no timeline and no
    /// "Today" label to carry, because there are no sessions to show.
    private var compactNoPlanHero: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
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
        .padding(Spacing.s4)
        .background(Gradients.heroBrand, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
        .shadow(
            color: .black.opacity(Elevation.card.opacity),
            radius: Elevation.card.radius,
            y: Elevation.card.y
        )
    }

    /// One tile: the count when there is one, or an encouraging sentence when there is nothing.
    ///
    /// WHY EMPTY IS A STATE AND NOT A ZERO
    /// ----------------------------------
    /// "0 cards due" is a dead number: it reports absence without saying whether that is good or
    /// broken. A zero here is GOOD NEWS, so the tile says so and still leads somewhere — the same
    /// destination it has when the number is real. `nil` (the store has not answered) keeps the
    /// number off the screen entirely rather than inventing one.
    private func statTile(
        count: Int?,
        label: String,
        systemImage: String,
        emptyTitle: String,
        emptyBody: String,
        spokenValue: (Int) -> String
    ) -> some View {
        // Step 4: ONE shared `DueTile` layout for both tiles — a fixed 24 x 24 icon frame, the
        // title, then a one-line subtitle, all top-leading so the two titles share a baseline.
        // The tiles take the tallest tile's height so they line up.
        DueTile(
            systemImage: systemImage,
            title: count == 0 ? emptyTitle : (count.map { "\($0)" } ?? ""),
            subtitle: count == 0 ? emptyBody : label,
            isCount: count != 0,
            wrapsSubtitle: dynamicTypeSize.isAccessibilitySize
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count == 0 ? emptyTitle : label)
        .accessibilityValue(count.map(spokenValue) ?? "")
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
    /// the only gradient, and the only filled button — three signals that agree. The remaining
    /// sessions sit underneath as a quiet timeline, because they are context, not competition.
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
            } else if let next = homeViewModel.nextSession {
                heroShell { nextUp(next) }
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

    /// The shared chrome: label, ring, content, timeline.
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

            if !homeViewModel.remainingSessions.isEmpty {
                timeline
            }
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.homeHeroProgress.string)
        .accessibilityValue("\(todayCompleted) of \(todayTotal)")
    }

    private func nextUp(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(session.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(homeViewModel.planDuration(session.estimatedMinutes)) · \(session.scheduledAt.formatted(date: .omitted, time: .shortened))")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            // Step 3: the hero's Start is the accent gradient (blue → indigo), 52 pt tall, with the
            // shared press style (scale + haptic). A bespoke button here rather than `SFPrimaryButton`
            // because that component is the flat `primaryFill` control used across forms.
            Button {
                heroSession = session
            } label: {
                Text(L10n.homeHeroStart.string)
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
            .accessibilityHint(L10n.homeHeroStartHint.string)
        }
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

    /// The rest of today, under the hero. Quiet on purpose: these rows are context, and giving
    /// them the hero's weight is what made the old screen feel like a pile of equal cards.
    private var timeline: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Divider()
                .overlay(ColorTokens.hairline)
                .padding(.bottom, Spacing.s2)

            ForEach(homeViewModel.remainingSessions) { session in
                Button {
                    heroSession = session
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: "circle.dashed")
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.onPrimaryContainer.opacity(0.75))
                            .accessibilityHidden(true)

                        Text(session.subject)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: Spacing.s2)

                        Text(session.scheduledAt.formatted(date: .omitted, time: .shortened))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(
                        "\(session.subject), \(homeViewModel.planDuration(session.estimatedMinutes)), \(session.scheduledAt.formatted(date: .omitted, time: .shortened))"
                    )
                    .accessibilityAddTraits(.isButton)
                }
                .buttonStyle(.sfPressSilent)
            }
        }
    }

    // MARK: Quick actions (B05)

    /// The four quick actions the design routes through this screen. Upload and Summarise both
    /// open the library because F02's import flow and F03's per-material generate sheet live
    /// there, there is no material-agnostic route into either action.
    private var quickActions: some View {
        LazyVGrid(columns: homeColumns, spacing: Spacing.s3) {
            NavigationLink {
                zoomDestination("library-upload") { libraryDestination }
            } label: {
                zoomSource("library-upload") {
                    quickTile(L10n.onboardingStepUploadTitle.string, systemImage: "square.and.arrow.up")
                }
            }
            NavigationLink {
                zoomDestination("library-summarise") { libraryDestination }
            } label: {
                zoomSource("library-summarise") {
                    quickTile(L10n.librarySummarise.string, systemImage: "doc.text")
                }
            }
            NavigationLink {
                zoomDestination("quizzes-quick") {
                    QuizListView(
                        materialStore: container.materials,
                        quizStore: container.quizzes,
                        router: container.ai
                    )
                }
            } label: {
                zoomSource("quizzes-quick") {
                    quickTile(L10n.quizTitle.string, systemImage: "checklist")
                }
            }
            NavigationLink {
                zoomDestination("plan") { StudyPlanView(store: container.studyPlans) }
            } label: {
                zoomSource("plan") {
                    quickTile(L10n.planTitle.string, systemImage: "calendar")
                }
            }
        }
        .buttonStyle(.sfPress)
    }

    /// One quick action.
    ///
    /// Every tile now uses the SAME glyph treatment — a rounded square of `primaryContainer`
    /// behind a primary glyph — because four slightly different icon treatments was the reason the
    /// grid read as four unrelated buttons rather than one control group.
    private func quickTile(_ title: String, systemImage: String) -> some View {
        // Step 4: a leading tinted icon square with the label beside it, left-aligned, ~72pt
        // tall — an action row in a card, not a hero tile. The labelled statement is the whole
        // button; the glyph is decorative.
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 40, height: 40)
                .background(
                    ColorTokens.primaryContainer,
                    in: .rect(cornerRadius: Radius.m, style: .continuous)
                )
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s2)
        // Step 5: quick actions are FLAT — a list-row surface with a hairline and no shadow, so
        // the hero (Today) and the raised due tiles stay the things with weight on the screen.
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
        .sfHairline(radius: Radius.l)
    }

    /// The library (C08), both Upload and Summarise land here.
    ///
    /// Carries every store the library's own overflow menu needs, so reaching folders, collections
    /// and groups does not depend on which of the two routes the student took in.
    private var libraryDestination: some View {
        MaterialLibraryView(
            store: container.materials,
            media: container.media,
            summaryStore: container.summaries,
            deckStore: container.decks,
            router: container.ai,
            bookmarkStore: container.bookmarks,
            folderStore: container.folders,
            groupStore: container.groups,
            quizStore: container.quizzes,
            recentSearches: container.recentSearches,
            coursesDestination: { AnyView(CoursesListView(container: container)) },
            materialDestination: { AnyView(MaterialDetailView(container: container, material: $0)) },
            generateDestination: { AnyView(MaterialActionsSheet(container: container, material: $0)) },
            covers: container.materialCovers,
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

// MARK: - Due tile (shared layout)

/// The one layout both Home due tiles use (step 4), so the two cards cannot drift apart.
///
/// A fixed 24 x 24 icon frame on top-leading (so the glyph never changes the title's baseline),
/// then the title, then a one-line subtitle — all top-leading, and the tile takes the tallest
/// tile's height in the grid. When the tile carries a COUNT the title is the number in the
/// accent colour and it rolls; otherwise the title is the friendly sentence ("All clear").
private struct DueTile: View {

    let systemImage: String
    let title: String
    let subtitle: String
    let isCount: Bool
    let wrapsSubtitle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 24, height: 24, alignment: .leading)
                .accessibilityHidden(true)

            Text(title)
                .font(isCount ? .sfTitleL : .sfBodyEmph)
                .foregroundStyle(isCount ? ColorTokens.accentText : ColorTokens.textPrimary)
                .contentTransition(.numericText())
                .lineLimit(wrapsSubtitle ? nil : 1)

            Text(subtitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                // One line at default sizes with NO truncation: the two tiles sit side by side in
                // ~170 pt each, so "Make one from a material" shrinks to fit rather than clipping
                // to an ellipsis. Wraps at accessibility sizes so AX3 never clips it.
                .lineLimit(wrapsSubtitle ? nil : 1)
                .minimumScaleFactor(wrapsSubtitle ? 1 : 0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.s4)
        .sfElevation(.raised)
    }
}

// MARK: - Previews

#Preview("Signed in: student") {
    SignedInHomeView(container: .previewing())
}

#Preview("Home: at rest (plan with 3 sessions)") {
    // The populated hero — next session, ring (0/3), Start and the rest of the day as a timeline.
    // `.demo` is a plan with three sessions today. At rest: no scroll offset, no top fade seam.
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]))
    )
}

#Preview("Home: scrolled") {
    // Scrolled to the bottom (preview-only `previewScrolled`): content under the status bar
    // shows the soft top fade, and content behind the bar shows the opaque bottom backdrop.
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [.demo])),
        previewScrolled: true
    )
}

#Preview("Home: no plan yet") {
    // The COMPACT no-plan hero (step 5): calendar icon, "No plan yet", one line, gradient CTA.
    // `.previewing()` seeds no plan, so this is the state a new student sees.
    SignedInHomeView(container: .previewing())
}

#Preview("Home: AX3 (long title)") {
    // Wrapping rather than truncating, at the size where a 28 pt title becomes 60 pt — and the
    // notch/caption of the tab bar at AX3 are checked in the SFTabBar AX3 preview.
    let plan = StudyPlan(
        input: StudyPlanInput(subjects: ["Data Structures"], weeklyHours: 6, intensity: .balanced),
        sessions: [
            StudySession(
                subject: "Data Structures — a deliberately long session title that must wrap instead of truncating",
                estimatedMinutes: 90,
                scheduledAt: .now
            )
        ]
    )

    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [plan]))
    )
    .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Home: streak 0") {
    // Activity exists (so the header shows a streak chip) but nothing landed today or
    // yesterday — the chip shows the neutral "Start your streak".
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
    // Seven consecutive days of activity → the warm accent chip.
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

#Preview("Home: small phone (iPhone SE)") {
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]))
    )
    .previewDevice(PreviewDevice(rawValue: "iPhone SE (3rd generation)"))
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

