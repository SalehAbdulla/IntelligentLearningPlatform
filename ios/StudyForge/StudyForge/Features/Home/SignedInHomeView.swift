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
                            // Greeting on the left, bell on the right: the navigation bar is gone
                            // (see the note on `.toolbar(.hidden)`), so the one control Home has
                            // lives beside the greeting instead of costing a 44 pt strip above it.
                            HStack(alignment: .top, spacing: Spacing.s3) {
                                SFGreetingHeader(
                                    name: session.displayName,
                                    // The streak moved to the chip row, beside the plan chip.
                                    streakDays: nil,
                                    streakValue: { homeViewModel.streakValue($0) },
                                    streakLabel: homeViewModel.streakLabel,
                                    combinesLines: true
                                )

                                notificationsButton
                            }

                            HStack(spacing: Spacing.s2) {
                                if let days = homeViewModel.streakDays {
                                    SFStreakChip(
                                        days: days,
                                        value: { homeViewModel.streakValue($0) },
                                        label: homeViewModel.streakLabel
                                    )
                                }

                                planChip(for: session)

                                Spacer(minLength: 0)
                            }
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
                    if let unread = unreadNotifications, unread > 0 {
                        badge(unread)
                    }
                }
        }
        .buttonStyle(.sfPress)
        .accessibilityLabel(L10n.notificationInboxTitle.string)
        .accessibilityValue(unreadNotifications.map { Text("\($0)") } ?? Text(""))
    }

    /// The unread count. Hidden from VoiceOver: the button's own value already carries it.
    private func badge(_ unread: Int) -> some View {
        Text(unread > 9 ? "9+" : "\(unread)")
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.onError)
            .minimumScaleFactor(0.7)
            .lineLimit(1)
            .padding(.horizontal, Spacing.s1)
            .frame(minWidth: Spacing.s4, minHeight: Spacing.s4)
            .background(ColorTokens.error, in: .capsule)
            .offset(x: Spacing.s1, y: -Spacing.s1)
            .accessibilityHidden(true)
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
            recentSearches: container.recentSearches,
            coursesDestination: { AnyView(CoursesListView(container: container)) },
            materialDestination: { AnyView(MaterialDetailView(container: container, material: $0)) },
            generateDestination: { AnyView(MaterialActionsSheet(container: container, material: $0)) },
            covers: container.materialCovers,
            ownerName: session?.displayName ?? ""
        )
    }

    /// One labelled line in the DEBUG capability read-out.
    ///
    /// Lived with the index that was just deleted; it belongs to `capabilitiesCard`, which is
    /// still here (DEBUG only), so it stays too.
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

