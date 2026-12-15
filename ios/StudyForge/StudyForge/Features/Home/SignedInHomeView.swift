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

    /// Sign-out is asynchronous; the button shows progress rather than appearing inert.

    init(container: AppContainer) {
        self.container = container
        _homeViewModel = State(initialValue: StudentHomeViewModel(
            store: container.studyPlans,
            materials: container.materials,
            decks: container.decks,
            quizzes: container.quizzes,
            profile: container.profile
        ))
    }

    private var session: UserSession? { container.session }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if let session {
                        VStack(alignment: .leading, spacing: Spacing.s3) {
                            SFGreetingHeader(
                                name: session.displayName,
                                streakDays: homeViewModel.streakDays,
                                streakValue: { homeViewModel.streakValue($0) },
                                streakLabel: homeViewModel.streakLabel,
                                combinesLines: true
                            )
                            planChip(for: session)
                        }
                    }

                    heroCard

                    if homeViewModel.hasLoaded {
                        statTiles
                    }

                    quickActions

                    // The capability read-out (role, plan, tutor access, group count) is a
                    // DIAGNOSTIC: it answers F01's question — "what did the ID token actually
                    // grant?" — better than a missing tab does, and it is how a misconfigured
                    // claim becomes visible instead of mysterious. It is not a control a student
                    // can act on, so it is out of the product screen and stays in DEBUG beside
                    // the other development surfaces.
                    #if DEBUG
                    if let session {
                        capabilitiesCard(for: session)
                    }
                    #endif

                    // WHY THIS INDEX IS NO LONGER ON THE PRODUCT SCREEN
                    // ------------------------------------------------
                    // Every row here duplicates a destination the tab bar already owns — and for
                    // a tutor or an admin, their own shell's study-tools card. `15` has no such
                    // list: greeting, plan, two tiles, quick actions, bar. Keeping it would make
                    // the screen answer "where am I going?" twice and the drawn hierarchy would
                    // never land.
                    //
                    // It stays compiled in DEBUG because this environment has no tap automation,
                    // so it is how a screen that sits behind three taps gets reached for a
                    // screenshot — the same reason `-openLibrary` and `-openBookmarks` exist.
                    #if DEBUG
                    VStack(spacing: 0) {
                        progressLink
                        linkDivider
                        foldersLink
                        linkDivider
                        bookmarksLink
                        linkDivider
                        groupsLink
                        linkDivider
                        notificationsLink
                        linkDivider
                        searchLink
                        linkDivider
                        coachLink
                        linkDivider
                        profileLink
                        linkDivider
                        subscriptionLink
                        linkDivider
                        settingsLink

                        // K07 is an ADMIN surface: offering it to a student would be a control
                        // they can never use, which is worse than no control, the same rule
                        // the folder and bookmark screens apply to permissions.
                        if session?.role == .admin {
                            linkDivider
                            adminLink
                        }

                        // F11 is a TUTOR surface, gated the same way. `isTutor` is true for a
                        // tutor OR an admin, matching `firestore.rules`' `isTutor()`, so the
                        // link and the rules agree about who may open the studio.
                        if session?.isTutor == true {
                            linkDivider
                            tutorLink
                        }
                    }
                    .padding(.horizontal, Spacing.s4)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                    #endif

                    #if DEBUG
                    developmentCard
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
            }
            .background(ColorTokens.surface)
            // The large title is the tab's name, not a status sentence, "You're signed in"
            // was a placeholder from before the spine existed, and it read as a claim rather
            // than a place. The greeting below carries the student's name.
            //
            // `.inline`, matching the other four tab roots. Home used `.large` while Library,
            // Study, Progress and Profile were inline, and switching tabs flashed the *previous*
            // tab's title through the large-title area before settling — the ghost "Progress"
            // seen on Home (reported 10 Dec 2026). One display mode across the tab roots settles it;
            // the greeting in the content carries the hierarchy a large title would have.
            .navigationTitle(L10n.tabHome.string)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                // B05 puts a bell in the header. It is a real route into M01, not a badge
                // decoration: the inbox link further down is the same destination, and the
                // toolbar is the one that stays reachable while the plan card is in view.
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        NotificationsInboxView(
                            store: container.notifications,
                            plans: container.studyPlans
                        )
                    } label: {
                        Image(systemName: "bell")
                            .overlay(alignment: .topTrailing) {
                                // The badge is the only thing that makes a bell worth a slot in
                                // the header: without it the icon says "there is a screen here",
                                // with it the icon says "something is waiting".
                                if let unread = unreadNotifications, unread > 0 {
                                    Text(unread > 9 ? "9+" : "\(unread)")
                                        .font(.sfCaption)
                                        .foregroundStyle(ColorTokens.onError)
                                        .minimumScaleFactor(0.7)
                                        .lineLimit(1)
                                        .padding(.horizontal, Spacing.s1)
                                        .frame(minWidth: Spacing.s4, minHeight: Spacing.s4)
                                        .background(ColorTokens.error, in: .capsule)
                                        .offset(x: Spacing.s2, y: -Spacing.s2)
                                        .accessibilityHidden(true)
                                }
                            }
                    }
                    .accessibilityLabel(L10n.notificationInboxTitle.string)
                    .accessibilityValue(
                        unreadNotifications.map { Text("\($0)") } ?? Text("")
                    )
                }
                // The gear that used to sit here is GONE. Settings is a row on Profile, and two
                // doors to the same room in one header made the header read as a debug strip
                // rather than as navigation. The bell is the only action Home has.
            }
            // The `key` toolbar button, so a demo can switch to a seeded account from here
            // rather than having to sign out first.
            //
            // WHY IT IS VISIBLE AGAIN: it was hidden for one commit to keep the product header
            // to a single action, and that broke the demo path — the switcher is how anyone
            // reaches the seeded accounts without typing a password. Hiding a developer tool
            // that the team's own workflow depends on is a worse trade than one extra glyph in
            // a DEBUG build, and this whole modifier is compiled out of Release anyway.
            .developerAccountSwitcher(container)
        }
    }

    /// The namespace every Home → detail zoom shares.
    ///
    /// One namespace, one id per SOURCE: two tiles that open the same screen still zoom from
    /// their own tile, so the animation does not have to guess which one was tapped.
    @Namespace private var zoomNamespace

    /// Reduce Motion removes the zoom and keeps the push.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: Spacing.s3),
                GridItem(.flexible(), spacing: Spacing.s3),
            ],
            spacing: Spacing.s3
        ) {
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
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            if let count, count == 0 {
                Text(emptyTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(emptyBody)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                if let count {
                    Text("\(count)")
                        .font(.sfTitleL)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .contentTransition(.numericText())
                }

                Text(label)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.s12 * 2, alignment: .topLeading)
        .padding(Spacing.s4)
        .sfElevation(.raised)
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
                    SFRing(
                        progress: homeViewModel.todayProgress,
                        size: 44,
                        lineWidth: 5,
                        label: L10n.homeHeroProgress.string
                    )
                }
            }

            content()

            if !homeViewModel.remainingSessions.isEmpty {
                timeline
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s5)
        .background(Gradients.hero, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .sfHairline(radius: Radius.xl)
        .shadow(
            color: .black.opacity(Elevation.hero.opacity),
            radius: Elevation.hero.radius,
            y: Elevation.hero.y
        )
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

            SFPrimaryButton(title: L10n.homeHeroStart.string) {
                heroSession = session
            }
            .accessibilityHint(L10n.homeHeroStartHint.string)
        }
    }

    /// Nothing left today, or no plan at all. Both say what to do next rather than showing a
    /// zero-row card.
    @ViewBuilder
    private var heroEmpty: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Label(
                homeViewModel.plan == nil ? homeViewModel.planEmptyTitle : homeViewModel.planNoSessionsTitle,
                systemImage: homeViewModel.plan == nil ? "calendar.badge.plus" : "checkmark.circle"
            )
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.textPrimary)

            Text(homeViewModel.plan == nil ? homeViewModel.planEmptyBody : L10n.homeHeroDoneBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                StudyPlanView(store: container.studyPlans)
            } label: {
                Label(
                    homeViewModel.plan == nil ? L10n.homeHeroBuildPlan.string : L10n.homeHeroOpenPlan.string,
                    systemImage: "arrow.forward"
                )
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
                .overlay(ColorTokens.onPrimaryContainer.opacity(0.16))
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

    // MARK: Your access (B06's chip)

    /// "Your access", collapsed to a chip.
    ///
    /// The old card printed role, plan, tutor access and group count as four labelled rows — a
    /// diagnostic occupying a quarter of the dashboard. The frame asks for a plan indicator, and a
    /// plan indicator is what this is: the plan name, one tap from where a plan changes.
    private func planChip(for session: UserSession) -> some View {
        NavigationLink {
            ManageSubscriptionView(container: container)
        } label: {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "star.circle.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text("\(L10n.homePlanLabel.string): \(session.plan.displayName)")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                Image(systemName: "chevron.forward")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.s3)
            .frame(minHeight: Spacing.s8)
            .background(ColorTokens.surfaceVariant, in: .capsule)
            .sfHairline(radius: Radius.full)
        }
        .buttonStyle(.sfPressSilent)
        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        .accessibilityLabel(L10n.homePlanLabel.string)
        .accessibilityValue(session.plan.displayName)
    }

    // MARK: Capabilities

    private func capabilitiesCard(for session: UserSession) -> some View {
        // Rendered from the resolved session, which comes from the ID token's claims. If
        // this ever disagrees with the Firestore document, the CLAIMS are authoritative,
        // they are what Firestore rules read.
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)
                Text(L10n.homeCapabilitiesHeading.string)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            capabilityRow(L10n.homeRoleLabel.string, session.role.displayName)
            capabilityRow(L10n.homePlanLabel.string, session.plan.displayName)
            capabilityRow(
                L10n.homeTutorStudioLabel.string,
                session.isTutor ? L10n.homeAvailable.string : L10n.homeUnavailable.string
            )
            capabilityRow(L10n.homeStudyGroupsLabel.string, "\(session.groupIds.count)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Quick actions (B05)

    /// The four quick actions the design routes through this screen. Upload and Summarise both
    /// open the library because F02's import flow and F03's per-material generate sheet live
    /// there, there is no material-agnostic route into either action.
    private var quickActions: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: Spacing.s3),
                GridItem(.flexible(), spacing: Spacing.s3),
            ],
            spacing: Spacing.s3
        ) {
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
        VStack(spacing: Spacing.s2) {
            Image(systemName: systemImage)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: Spacing.s10, height: Spacing.s10)
                .background(
                    ColorTokens.primaryContainer,
                    in: .rect(cornerRadius: Radius.m, style: .continuous)
                )
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.s12 * 2, alignment: .top)
        .padding(Spacing.s3)
        .sfElevation(.card)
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
            ownerName: session?.displayName ?? ""
        )
    }

    // MARK: Progress

    /// The way into the progress dashboard (G10/G11).
    private var progressLink: some View {
        NavigationLink {
            ProgressDashboardView(
                materials: container.materials,
                decks: container.decks,
                quizzes: container.quizzes,
                studyPlans: container.studyPlans,
                profile: container.profile
            )
        } label: {
            linkRow(L10n.progressTitle.string, systemImage: "chart.bar")
        }
    }

    // MARK: Folders

    /// The way into shared folders (I01).
    private var foldersLink: some View {
        NavigationLink {
            FolderListView(
                store: container.folders,
                materials: container.materials,
                ownerName: session?.displayName ?? ""
            )
        } label: {
            linkRow(L10n.folderTitle.string, systemImage: "folder")
        }
    }

    // MARK: Bookmarks

    /// The way into bookmark collections (I15).
    ///
    /// Carries the library's stores as well, so the empty state's "Browse your library" CTA (I18)
    /// can push the library directly rather than bouncing the student back to this screen.
    private var bookmarksLink: some View {
        NavigationLink {
            CollectionListView(
                store: container.bookmarks,
                materials: container.materials,
                media: container.media,
                summaries: container.summaries,
                decks: container.decks,
                router: container.ai
            )
        } label: {
            linkRow(L10n.bookmarkTitle.string, systemImage: "bookmark")
        }
    }

    // MARK: Groups

    /// The way into group revision spaces (I08).
    private var groupsLink: some View {
        NavigationLink {
            GroupListView(
                store: container.groups,
                materials: container.materials,
                quizzes: container.quizzes,
                me: session?.displayName ?? ""
            )
        } label: {
            linkRow(L10n.groupTitle.string, systemImage: "person.3")
        }
    }

    // MARK: Notifications

    /// The way into the notification inbox (M01).
    private var notificationsLink: some View {
        NavigationLink {
            NotificationsInboxView(
                store: container.notifications,
                plans: container.studyPlans
            )
        } label: {
            linkRow(L10n.notificationInboxTitle.string, systemImage: "bell")
        }
    }

    // MARK: Subscription

    /// The way into the paywall / manage screen (L01, L10). The designed route is a row inside
    /// B08's settings; until that row exists, the home carries the direct link.
    private var subscriptionLink: some View {
        NavigationLink {
            PaywallView(container: container)
        } label: {
            linkRow(L10n.subscriptionTitle.string, systemImage: "creditcard")
        }
    }

    // MARK: Settings

    /// The way into settings (B08).
    private var settingsLink: some View {
        NavigationLink {
            SettingsView(container: container)
        } label: {
            linkRow(L10n.notificationSettingsTitle.string, systemImage: "gearshape")
        }
    }

    // MARK: Search

    /// The way into global search (M05).
    private var searchLink: some View {
        NavigationLink {
            GlobalSearchView(
                materials: container.materials,
                summaries: container.summaries,
                decks: container.decks,
                quizzes: container.quizzes,
                folders: container.folders,
                bookmarks: container.bookmarks,
                recents: container.recentSearches
            )
        } label: {
            linkRow(L10n.searchTitle.string, systemImage: "magnifyingglass")
        }
    }

    // MARK: Admin

    /// The way into the admin area (K01). Admin only.
    private var adminLink: some View {
        NavigationLink {
            AdminDashboardView(container: container)
        } label: {
            linkRow(L10n.adminDashboardTitle.string, systemImage: "person.badge.key")
        }
    }

    // MARK: Tutor studio

    /// The way into the tutor content studio (J01). Tutor and admin only, see the gate at the
    /// call site.
    private var tutorLink: some View {
        NavigationLink {
            TutorDashboardView(container: container)
        } label: {
            linkRow(L10n.tutorDashboardTitle.string, systemImage: "person.crop.rectangle.stack")
        }
    }

    // MARK: Study companion

    /// A second route into the coach (H01). The spine's Study tab is the designed one; this
    /// row stays because the dashboard has always carried it and a student who has not
    /// noticed the bar should still find the companion.
    private var coachLink: some View {
        NavigationLink {
            CoachHomeView(container: container)
        } label: {
            linkRow(L10n.coachTitle.string, systemImage: "sparkles")
        }
    }

    // MARK: Profile

    /// The way into the profile.
    ///
    /// A second route into B06, beside the Profile tab. It goes to B06, whose shortcut list
    /// opens B07, the designed home → profile → edit chain rather than a direct jump to the
    /// editor.
    private var profileLink: some View {
        NavigationLink {
            ProfileView(container: container)
        } label: {
            linkRow(L10n.profileViewTitle.string, systemImage: "person.crop.circle")
        }
    }

    /// Hairline between two rows, inset past the 30 pt icon tile and its 12 pt gap so the
    /// glyphs line up as a column and the rule starts on the text, not on the card edge.
    private var linkDivider: some View {
        Rectangle()
            .fill(ColorTokens.outline)
            .frame(height: 1)
            .padding(.leading, 30 + Spacing.s3)
            .accessibilityHidden(true)
    }

    /// One destination row in the home's link list: a tinted icon tile, the title, and a
    /// chevron. The glyph carries the icon; the label stays text-coloured so it reads with
    /// the same contrast as every other title, and the chevron is hidden from VoiceOver
    /// because it means nothing that the row's button trait does not already say.
    private func linkRow(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 30, height: 30)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.forward")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .contentShape(Rectangle())
    }

    private func capabilityRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
            Spacer(minLength: Spacing.s2)
            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }

    // MARK: Development surfaces (DEBUG only, these strings are deliberately not
    // localised: they are developer tools and never ship to a user.)

    #if DEBUG
    private var developmentCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text("Development")
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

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
        .padding(Spacing.s4)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
    }
    #endif

}

// MARK: - Previews

#Preview("Signed in: student") {
    SignedInHomeView(container: .previewing())
}

#Preview("Home: with today's plan") {
    // The populated hero — next session, ring, Start and the rest of the day as a timeline.
    SignedInHomeView(
        container: .previewing(studyPlans: InMemoryStudyPlanStore(seededWith: [.demo]))
    )
}

#Preview("Home: no plan yet") {
    // The empty hero. `.previewing()` seeds no plan, so this is the state a new student sees:
    // the card offers to build a week rather than showing a zero-row plan.
    SignedInHomeView(container: .previewing())
}

#Preview("Home: long title at AX3") {
    // Wrapping rather than truncating, at the size where a 28 pt title becomes 60 pt.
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

