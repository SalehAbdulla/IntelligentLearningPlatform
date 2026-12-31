//
//  ProfileView.swift
//  StudyForge
//
//  B06, `16_Profile_View_{M1}` (docs/03 §B, P1). Who the app thinks you are, what you are
//  studying and how much you plan to study, read back from what is already stored.
//
//  THE DESIGN'S STAT ROW AND BADGE STRIP ARE NOW BUILT, FROM REAL DATA
//  ------------------------------------------------------------------
//  Earlier versions of this screen omitted both and said why: mastery, streaks and badges were
//  described as gamification values a Cloud Function would own, and there is no Cloud Function
//  (D22). That was half right. `ProgressCalculator` already derives mastery, streak and weekly
//  time from the student's own decks, quizzes, sessions and imports, so the stat row is a REAL
//  readout of the same numbers the Progress tab prints. The blank note that used to sit here
//  explaining the absence has gone — an app should not apologise to a student for its own roadmap.
//
//  The badge strip is derived the same way (`ProfileBadges`), and a badge is drawn only once its
//  threshold is met, so the strip is honest on a new account instead of five grey placeholders.
//
//  THIS IS WHERE B07 LIVES
//  -----------------------
//  The design reaches the editor from this screen's shortcut list, so the temporary link on the
//  signed-in home now leads here instead: home → profile → edit is the designed route.
//

import SwiftUI

// Accessibility: the identity block and each grouped section read as one element, with the section headings
// marked as headers and the decorative glyph hidden.

struct ProfileView: View {

    let container: AppContainer

    @State private var viewModel: ProfileViewModel
    @State private var showReportProblem = false

    /// B06's stat row and badge strip. Derived from the same snapshot G10 prints, so the two
    /// screens cannot disagree about a mastery percentage.
    @State private var progressViewModel: ProgressDashboardViewModel

    @State private var isSigningOut = false
    @State private var isConfirmingSignOut = false

    #if DEBUG
    /// The developer account switcher, moved here from Home's navigation bar.
    ///
    /// Switching account is account management, so Profile is where it belongs; on Home it was
    /// costing a toolbar slot above a dashboard that has no room to spare. DEBUG-only, like the
    /// sheet itself: a shipping build has no such sheet compiled in.
    @State private var showsAccountSwitcher = false

    /// Step 5: the capability read-out moved from Home — a collapsed DEBUG row on Profile.
    @State private var showsClaims = false
    #endif

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(
            initialValue: ProfileViewModel(
                session: container.session,
                stored: container.storedProfile,
                catalogue: container.catalogue
            )
        )
        _progressViewModel = State(
            initialValue: ProgressDashboardViewModel(
                materials: container.materials,
                decks: container.decks,
                quizzes: container.quizzes,
                studyPlans: container.studyPlans,
                profile: container.profile
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {

                header

                // Badges are the student's: mastery and streaks are derived from the student's
                // own materials and sessions, and a tutor or admin runs an account that has none.
                // The section is hidden for those roles rather than drawing five locked tiles.
                if !isStaff {
                    badgesSection
                }

                if viewModel.pendingTutorRequest {
                    tutorPendingNote
                }

                // "Your studies" and "Your study plan" are the STUDENT's answers to the wizard —
                // a tutor or admin has none (or, if an old student profile lingers, the rows are
                // not theirs to show). Hidden entirely for staff; the student layout is as it was.
                if !isStaff {
                    if viewModel.hasStudyRows {
                        section(viewModel.studiesHeading, rows: studyRowsWithResolvedCourses,
                                systemImage: "graduationcap")
                    }

                    if viewModel.hasPlanRows {
                        section(viewModel.planHeading, rows: viewModel.planRows, systemImage: "target")
                    }
                }

                // Staff only: the Teaching card (active courses · students · pending reviews),
                // read from the same TutorDashboardViewModel the Studio tab uses.
                if isStaff {
                    teachingCard
                }

                // Tutor order: one grouped card (Notifications · Subscription · Settings) right
                // under the chips, so the whole screen fits without a long scroll.
                shortcutList

                #if DEBUG
                // The developer account switcher now lives INSIDE the Development card, with the
                // other debug tools, rather than a separate row on the screen. DEBUG-only, like
                // the sheet itself: nothing ships.
                SFDevelopmentCard(container: container, onSwitchAccount: {
                    showsAccountSwitcher = true
                })

                // Step 5: the capability read-out ("Your Access" card) moved here from Home — a
                // DEBUG-only row on the account screen, where "what the ID token actually
                // granted" belongs. Collapsed by default.
                claimsCard
                #endif

                signOutRow
            }
            // No large title now: the avatar block is the screen's first element and starts
            // `Layout.rootTopInset` below the status-bar fade.
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Layout.rootTopInset)
            .padding(.bottom, Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        // The tab bar already names this screen ("Profile") — no large title. The bar is hidden
        // (Profile has no toolbar actions), so the avatar block is the first thing under the
        // fade; the name stays set for VoiceOver and for a pushed screen's back button.
        .sfRootScreenTitleHidden(L10n.tabProfile.string)
        .task { await progressViewModel.load() }
        #if DEBUG
        // Seeding or clearing demo data re-runs the profile's progress load (see DemoDataCenter).
        .onReceive(NotificationCenter.default.publisher(for: .studyForgeDemoDataChanged)) { _ in
            Task { await progressViewModel.load() }
        }
        #endif
        .confirmationDialog(
            L10n.sessionSignOutConfirmTitle.string,
            isPresented: $isConfirmingSignOut,
            titleVisibility: .visible
        ) {
            Button(L10n.sessionSignOutConfirmAction.string) {
                signOut(.keep)
            }

            // Offered only when this device actually holds something per account. A "remove offline
            // copies" button on a build whose library is in the cloud would be a promise about data
            // that is not there.
            if container.offlineCopies != nil {
                Button(L10n.sessionSignOutRemoveCopies.string, role: .destructive) {
                    signOut(.remove)
                }
            }

            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: {
            Text(
                container.offlineCopies == nil
                    ? L10n.sessionSignOutConfirmBody.string
                    : L10n.sessionSignOutCopiesBody.string
            )
        }
        .sensoryFeedback(.warning, trigger: isConfirmingSignOut)
        .sheet(isPresented: $showReportProblem) {
            ReportProblemSheet(
                reporterUid: container.session?.id ?? "",
                reporterName: container.session?.displayName ?? ""
            )
        }
        #if DEBUG
        .sheet(isPresented: $showsAccountSwitcher) {
            DeveloperAccountSwitcherSheet(container: container)
        }
        #endif
    }

    // MARK: Tutor request

    /// Shown only while a tutor request is waiting.
    ///
    /// The sign-up picker promises a decision; without this row the applicant's only evidence is a
    /// note they saw once, on a screen they have left. It says who decides and what the account can
    /// do in the meantime, and it disappears by itself once the claim lands.
    private var tutorPendingNote: some View {
        NavigationLink {
            TutorApprovalPendingView(container: container)
        } label: {
            HStack(alignment: .top, spacing: Spacing.s3) {
                Image(systemName: "hourglass")
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(L10n.profileTutorPendingTitle.string)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ColorTokens.textPrimary)

                    Text(L10n.profileTutorPendingBody.string)
                        .font(.footnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: Spacing.s2)

                // The row used to state the situation and stop there. It now opens the screen that
                // explains it: who decides, what still works, and that nothing is lost.
                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .sfHairline(radius: Radius.m, color: ColorTokens.outline)
            .contentShape(Rectangle())
        }
        .buttonStyle(.sfPressSilent)
        .accessibilityElement(children: .combine)
        .accessibilityHint(L10n.profileTutorPendingWhileWaiting.string)
    }

    // MARK: Sign out

    /// The app's only sign-out, and it lives on the account screen.
    ///
    /// It used to sit at the bottom of Home — the screen opened most often, scrolled with
    /// momentum — and behind Settings, which made two destructive doors to the same room. One
    /// door, on the screen a student visits to look at their own account, behind a confirmation.
    private var signOutRow: some View {
        VStack(alignment: .leading, spacing: Self.headerToContent) {
            SFSectionHeader(title: L10n.sessionSignOutSectionHeading.string)

            SFDestructiveRow(
                title: L10n.sessionSignOut.string,
                isLoading: isSigningOut
            ) {
                isConfirmingSignOut = true
            }
        }
    }

    /// The gap from a section header to its content on Profile: 10 pt (the card rhythm the
    /// brief asks for). Section to section is the root `VStack`'s `Spacing.s6` (24 pt).
    private static let headerToContent: CGFloat = 10

    private func signOut(_ copies: SignOutCoordinator.OfflineCopies) {
        isSigningOut = true
        Task {
            defer { isSigningOut = false }
            // The sequence — clear the account's copies, THEN end the session — and its best-effort
            // behaviour live in the coordinator, where the order has a test. This view reports
            // progress and nothing else.
            await SignOutCoordinator(auth: container.auth, offlineCopies: container.offlineCopies)
                .signOut(copies)
        }
    }

    // MARK: Sections

    /// True for the tutor and the admin — the roles whose profile is an account, not a student
    /// record: no badges, no study sections, and the studio row is admin-only.
    private var isStaff: Bool { container.session?.isTutor == true }

    /// The student's study rows with the "Enrolled courses" value resolved against the catalogue
    /// the container holds NOW, at draw time.
    ///
    /// The view model built these rows once in `init` from a `container.catalogue` that was still
    /// `.empty` (it loads asynchronously at launch), so a course id the catalogue knows — `c_104`
    /// → "Data Structures" — was shown raw. The ids and the catalogue are both already on the
    /// container; resolving here re-reads them when the catalogue arrives instead of baking the
    /// empty answer in. Everything else in the row is the view model's.
    private var studyRowsWithResolvedCourses: [DetailRow] {
        let ids = container.storedProfile?.academicProfile?.courseIds ?? []
        guard !ids.isEmpty else { return viewModel.studyRows }
        let resolved = container.catalogue.courseNames(for: ids)
        return viewModel.studyRows.map { row in
            guard row.id == "courses" else { return row }
            return DetailRow(id: row.id, label: row.label, value: resolved)
        }
    }

    /// The Teaching card — tutor / admin only. Numbers come straight from the same
    /// `TutorDashboardViewModel` the Studio uses: **active** courses only (`activeCourses`),
    /// the cohort's students, and the pending review count.
    private var teachingCard: some View {
        TeachingCard(container: container)
    }

    private func roleChipIcon(_ role: AppRole) -> String {
        switch role {
        case .student: "graduationcap.fill"
        case .tutor: "person.crop.rectangle.stack.fill"
        case .admin: "shield.lefthalf.filled"
        }
    }

    private var header: some View {
        // Centred, as B06 draws it: the avatar is the anchor, and the name and address sit under
        // it rather than beside it. A left-aligned row reads as a list item; a centred block reads
        // as "this is you", which is what the screen is for.
        VStack(spacing: Spacing.s3) {
            SFMonogram(name: viewModel.name)

            VStack(spacing: Spacing.s2) {
                // Step 5: a small "Edit profile" button beside the name, rather than a row deep in
                // the shortcut list — the name is what you came to change.
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.name)
                        .font(.sfTitleL)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    NavigationLink {
                        ProfileEditView(container: container)
                    } label: {
                        Image(systemName: "pencil")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: 32, height: 32)
                            .background(ColorTokens.primaryContainer, in: .circle)
                    }
                    .buttonStyle(.sfPress)
                    .accessibilityLabel(viewModel.editTitle)
                }

                if !viewModel.email.isEmpty {
                    Text(viewModel.email)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Role chip — "Tutor" / "Admin" / "Student". A tutor or admin is the role first;
                // the plan chip is the student's and is hidden for an admin (plans do not apply).
                HStack(spacing: Spacing.s2) {
                    if let role = container.session?.role {
                        Label(role.displayName, systemImage: roleChipIcon(role))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .labelStyle(.titleAndIcon)
                            .padding(.horizontal, Spacing.s3)
                            .frame(minHeight: Spacing.s8)
                            .background(ColorTokens.surfaceVariant, in: .capsule)
                            .sfHairline(radius: Radius.full)
                            .accessibilityElement(children: .combine)
                    }

                    // Plan chip is STUDENT-only (D36): the tutor is an approved provider, not a
                    // customer, and an admin has no plan at all. `ProfileVisibility` owns the rule.
                    if let plan = container.session?.plan.displayName,
                       ProfileVisibility.showsPlanChip(for: container.session?.role) {
                        HStack(spacing: Spacing.s2) {
                            Image(systemName: "star.circle.fill")
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.primary)
                                .accessibilityHidden(true)

                            Text("\(L10n.homePlanLabel.string): \(plan)")
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                        .padding(.horizontal, Spacing.s3)
                        .frame(minHeight: Spacing.s8)
                        .background(ColorTokens.surfaceVariant, in: .capsule)
                        .sfHairline(radius: Radius.full)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            // One statement: the monogram is the name's initials, so reading them out as well
            // would say the person's name twice.
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(.isHeader)
    }

    private func section(_ heading: String, rows: [DetailRow], systemImage: String) -> some View {
        VStack(alignment: .leading, spacing: Self.headerToContent) {
            // One section-header component for every role (title case, no uppercase transform) —
            // the same `SFSectionHeader` the dashboards and the other tabs use.
            SFSectionHeader(title: heading)

            VStack(alignment: .leading, spacing: Spacing.s3) {
                ForEach(rows) { row in
                    SFDetailRow(row: row)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .sfElevation(.raised)
        }
    }

    /// B06's badge strip, laid out adaptively — ALL FIVE, the locked ones dimmed with progress.
    ///
    /// Step 5: the strip used to draw only what was earned, which looked like a feature that was
    /// half missing on a new account. Now every badge is drawn: an earned one in colour, a locked
    /// one dimmed with "n / target" beside it, so the student can see what there is to earn.
    @ViewBuilder
    private var badgesSection: some View {
        let all = ProfileBadges.all(from: progressViewModel.snapshot)
        let earnedCount = all.filter(\.earned).count

        VStack(alignment: .leading, spacing: Self.headerToContent) {
            SFSectionHeader(title: L10n.profileBadgesHeading.string) {
                Text(L10n.profileBadgesEarned.string(earnedCount, ProfileBadges.allCount))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            // A fixed 3-column grid with EQUAL tiles: an adaptive grid let a one-line title sit
            // shorter than a two-line one, so the tiles were not level — and a fifth badge could
            // land alone on its own row. Every tile now reserves two label lines (see
            // `badgeTile`) and the remaining slots hold their width, so 5 badges read as 3 + 2
            // with the second row's two tiles the same size as the first row's.
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s3), count: 3),
                alignment: .leading,
                spacing: Spacing.s3
            ) {
                ForEach(all) { state in
                    badgeTile(state)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func badgeTile(_ state: ProfileBadges.BadgeState) -> some View {
        let badge = state.badge

        return VStack(spacing: Spacing.s1) {
            Image(systemName: badge.systemImage)
                .font(.sfTitleM)
                .foregroundStyle(state.earned ? ColorTokens.primary : ColorTokens.textTertiary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(
                    state.earned ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                    in: .rect(cornerRadius: Radius.m)
                )
                .opacity(state.earned ? 1 : 0.55)
                .accessibilityHidden(true)

            Text(badge.title)
                .font(.sfCaption)
                .foregroundStyle(state.earned ? ColorTokens.textSecondary : ColorTokens.textTertiary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                // Reserve two lines so a one-line title does not make its tile shorter than a
                // two-line neighbour's; the grid then aligns.
                .frame(minHeight: 30, alignment: .top)
                .fixedSize(horizontal: false, vertical: true)

            if !state.earned {
                Text(state.progressText)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badge.title)
        .accessibilityValue(state.earned ? L10n.profileBadgeEarned.string : state.progressText)
        .accessibilityAddTraits(.isStaticText)
    }

    /// B06's shortcut list, as the frame draws it: a card of rows, each opening a screen.
    ///
    /// Edit (B07), Notifications (B08/M-series) and Subscription (B13) are the three the design
    /// names that this build can actually open. B06 also draws Accessibility and Language; neither
    /// has a destination yet (the accessibility pass and the Arabic descope, D31), and a row that
    /// leads nowhere is worse than a row that is not there — the same rule `SettingsView` states
    /// for its own missing rows. They are recorded in docs/03 §B rather than drawn inert.
    private var shortcutList: some View {
        VStack(spacing: 0) {
            // Edit profile moved to a button beside the name in the header (step 5), so it is not
            // listed here twice.
            // F14-b: the bell opens the Notifications hub (inbox · preferences · scheduled
            // reminders), NOT preferences alone. Before, this shortcut was labelled "Notifications"
            // but opened the preferences screen — so there was no inbox door outside Home and the
            // label named a screen it did not open.
            // F14-b (revised 25 Dec 2026): tapping **Notifications** shows the notifications — the
            // inbox — directly. Before, this row opened a three-row hub (Inbox · Preferences ·
            // Scheduled reminders) that made you tap twice to see your notifications. The other
            // two are settings-ish, so they are their own rows here on Profile instead.
            shortcut(
                NotificationsInboxView(container: container),
                title: L10n.notificationInboxTitle.string,
                systemImage: "bell"
            )

            shortcut(
                NotificationPreferencesView(
                    store: container.notifications,
                    authorizer: container.notificationAuthorizer,
                    scheduler: container.notificationScheduler,
                    reconciler: container.reminderReconciler
                ),
                title: L10n.notificationPreferencesTitle.string,
                systemImage: "slider.horizontal.3"
            )

            shortcut(
                ScheduledRemindersView(scheduler: container.studyReminders),
                title: L10n.notificationScheduledTitle.string,
                systemImage: "calendar.badge.clock"
            )

            // F02-g — Recently deleted: the 14-day recycle bin for library materials. Deleting a
            // material no longer removes it for good; it waits here, restorable, until its 14 days
            // are up. Reached from Profile as well as the Library's "…" menu, because a student who
            // has just deleted a material thinks of their ACCOUNT (where is it kept?), not of the
            // list it disappeared from. Student-only: a tutor or admin has no library of their own.
            if ProfileVisibility.showsRecentlyDeletedRow(for: container.session?.role) {
                shortcut(
                    RecentlyDeletedView(
                        store: container.materials,
                        covers: container.materialCovers
                    ),
                    title: L10n.libraryRecentlyDeleted.string,
                    systemImage: "trash"
                )
            }

            // F14-g — staff (tutor / admin) can send a notification to a user, a group, a role or
            // everyone. A student has no one to address, so the row is staff-only.
            if ProfileVisibility.canSendNotifications(for: container.session?.role) {
                shortcutDivider
                shortcut(
                    StaffAnnouncementComposerView(
                        viewModel: StaffAnnouncementComposerViewModel(
                            store: container.staffAnnouncements,
                            directory: container.adminDirectory,
                            groupStore: container.groups,
                            senderRole: container.session?.role ?? .tutor,
                            senderName: container.session?.displayName ?? ""
                        )
                    ),
                    title: L10n.staffSend.string,
                    systemImage: "paperplane"
                )
            }

            // Subscription is the STUDENT's paywall entry (D36): a tutor is an approved provider
            // and an admin has no plan, so neither sees it. Notifications and Settings stay for
            // every role. `ManageSubscriptionView` itself is untouched and still used by students.
            if ProfileVisibility.showsSubscriptionRow(for: container.session?.role) {
                shortcutDivider

                shortcut(
                    ManageSubscriptionView(container: container),
                    title: L10n.subscriptionTitle.string,
                    systemImage: "creditcard"
                )
            }

            shortcutDivider

            shortcut(
                SettingsView(container: container),
                title: L10n.notificationSettingsTitle.string,
                systemImage: "gearshape"
            )

            // F12 — a signed-in user's door to the admins: what went wrong, in their own words.
            // The report lands in the moderation queue (K04) as an ordinary content report.
            shortcutDivider

            Button {
                showReportProblem = true
            } label: {
                shortcutRow(
                    title: ReportProblemCopy.entryTitle,
                    systemImage: "exclamationmark.bubble"
                )
            }
            .buttonStyle(.sfPressSilent)

            // F11 — the studio, for the ADMIN only.
            //
            // The tutor reaches the studio as their shell's root, so a row here would be a link
            // back to the screen they just came from (its back button already returns them).
            // An admin's shell opens the ADMIN area, so the studio is a second hat they are
            // allowed to wear and there is no other route to it.
            if container.session?.role == .admin {
                shortcutDivider
                shortcut(
                    TutorDashboardView(container: container),
                    title: L10n.tutorDashboardTitle.string,
                    systemImage: "person.crop.rectangle.stack"
                )
            }
        }
        .padding(.horizontal, Spacing.s4)
        .sfElevation(.card)
    }

    private func shortcut<Destination: View>(
        _ destination: Destination,
        title: String,
        systemImage: String
    ) -> some View {
        NavigationLink {
            destination
        } label: {
            shortcutRow(title: title, systemImage: systemImage)
        }
        .buttonStyle(.sfPressSilent)
    }

    /// One row of the shortcut card: glyph, title, chevron. Shared by the navigation rows and the
    /// report-a-problem button so every row reads the same.
    private func shortcutRow(title: String, systemImage: String) -> some View {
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

    private var shortcutDivider: some View {
        Divider().overlay(ColorTokens.outline)
    }

    #if DEBUG
    /// Step 5: the capability read-out ("Your access") that used to be a card at the bottom of
    /// Home — now a collapsed DEBUG DisclosureGroup on the account screen. It answers "what did
    /// the ID token actually grant?" — the CLAIMS are authoritative, they are what Firestore
    /// rules read.
    private var claimsCard: some View {
        DisclosureGroup(isExpanded: $showsClaims) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                if let session = container.session {
                    claimsRow(L10n.homeRoleLabel.string, session.role.displayName)
                    // D37: the Plan row is STUDENT-only — a tutor is an approved provider and an
                    // admin has no plan, so neither sees a plan anywhere in the UI. The backend
                    // `plan` field is untouched; this is display only.
                    if ProfileVisibility.showsPlanRow(for: session.role) {
                        claimsRow(L10n.homePlanLabel.string, session.plan.displayName)
                    }
                    claimsRow(
                        L10n.homeTutorStudioLabel.string,
                        session.isTutor ? L10n.homeAvailable.string : L10n.homeUnavailable.string
                    )
                    claimsRow(L10n.homeStudyGroupsLabel.string, "\(session.groupIds.count)")
                }
            }
            .padding(.top, Spacing.s2)
        } label: {
            Text(L10n.homeCapabilitiesHeading.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .padding(Spacing.s4)
        .sfElevation(.card)
    }

    private func claimsRow(_ label: String, _ value: String) -> some View {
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

    #endif
}

// MARK: - Teaching card (tutor / admin only)

/// "Teaching": active courses, the cohort's students and the pending review count — the same
/// three numbers the Studio's tiles show, read from the same `TutorDashboardViewModel`.
///
/// Active courses only (`activeCourses`), so an archived course is not counted as a course in
/// teaching; the Students figure IS the cohort snapshot's (which sums enrolments across every
/// course the store returned, archived ones included — the snapshot has no archived filter).
private struct TeachingCard: View {

    let container: AppContainer

    @State private var model: TutorDashboardViewModel
    @State private var loaded = false

    init(container: AppContainer) {
        self.container = container
        _model = State(initialValue: TutorDashboardViewModel(
            uid: container.session?.id ?? "",
            store: container.courses
        ))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SFSectionHeader(title: L10n.profileTeachingHeading.string)

            SFGroupedCard {
                // `SFDetailGroupRow`, not the bare `SFDetailRow`: the bare row has no padding and
                // the rows sat flush against the card's edges. This is the grouped card's own row
                // (16 pt horizontal, 14 pt vertical, 52 pt min, monospaced digits) with a divider
                // inset to the start of the text.
                SFDetailGroupRow(row: DetailRow(id: "courses",
                                                label: L10n.tutorKpiCourses.string,
                                                value: loaded ? "\(model.activeCourses.count)" : "-"))
                SFDetailGroupDivider()
                SFDetailGroupRow(row: DetailRow(id: "students",
                                                label: L10n.tutorKpiStudents.string,
                                                value: loaded ? "\(model.cohort.students)" : "-"))
                SFDetailGroupDivider()
                SFDetailGroupRow(row: DetailRow(id: "pending",
                                                label: L10n.tutorKpiPending.string,
                                                value: loaded ? "\(model.pendingReviewCount)" : "-"))
            }
        }
        .task {
            await model.load()
            loaded = true
        }
    }
}

// MARK: - Previews

#Preview("B06 Profile view") {
    NavigationStack {
        ProfileView(
            container: .previewing(
                session: UserSession(
                    id: "uid_preview",
                    displayName: "Sara Ali",
                    role: .student,
                    plan: .free,
                    groupIds: [],
                    email: "sara@studyforge.test",
                    isEmailVerified: true
                )
            )
        )
    }
}

#Preview("B06 Profile: long name at AX3") {
    NavigationStack {
        ProfileView(
            container: .previewing(
                session: UserSession(
                    id: "uid_preview",
                    displayName: "Abdullah Mohammed Al-Haddad Al-Dosari",
                    role: .student,
                    plan: .pro,
                    groupIds: [],
                    email: "abdullah.mohammed.alhaddad@student.polytechnic.bh",
                    isEmailVerified: true
                )
            )
        )
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("B06 Profile: tutor") {
    NavigationStack {
        ProfileView(container: .previewing(session: .demo(role: .tutor)))
    }
}

#Preview("B06 Profile: tutor: AX3") {
    NavigationStack {
        ProfileView(container: .previewing(session: .demo(role: .tutor)))
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("B06 Profile: admin") {
    NavigationStack {
        ProfileView(container: .previewing(session: .demo(role: .admin)))
    }
}

#Preview("B06 Profile: admin: AX3") {
    NavigationStack {
        ProfileView(container: .previewing(session: .demo(role: .admin)))
    }
    .dynamicTypeSize(.accessibility3)
}
