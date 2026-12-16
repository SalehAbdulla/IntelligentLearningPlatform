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

                statSection

                badgesSection

                if viewModel.pendingTutorRequest {
                    tutorPendingNote
                }

                if viewModel.hasStudyRows {
                    section(viewModel.studiesHeading, rows: viewModel.studyRows, systemImage: "graduationcap")
                }

                if viewModel.hasPlanRows {
                    section(viewModel.planHeading, rows: viewModel.planRows, systemImage: "target")
                }

                shortcutList

                #if DEBUG
                developerSwitcherRow
                #endif

                signOutRow
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .task { await progressViewModel.load() }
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
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(L10n.sessionSignOutSectionHeading.string)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            SFDestructiveRow(
                title: L10n.sessionSignOut.string,
                isLoading: isSigningOut
            ) {
                isConfirmingSignOut = true
            }
        }
        .padding(.top, Spacing.s2)
    }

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

    private var header: some View {
        // Centred, as B06 draws it: the avatar is the anchor, and the name and address sit under
        // it rather than beside it. A left-aligned row reads as a list item; a centred block reads
        // as "this is you", which is what the screen is for.
        VStack(spacing: Spacing.s3) {
            SFMonogram(name: viewModel.name)

            VStack(spacing: Spacing.s1) {
                Text(viewModel.name)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if !viewModel.email.isEmpty {
                    Text(viewModel.email)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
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
        VStack(alignment: .leading, spacing: Spacing.s3) {

            HStack(spacing: Spacing.s2) {
                Image(systemName: systemImage)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text(heading)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .textCase(.uppercase)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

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

    /// B06's stat row: mastery, streak, hours this week — the same three numbers G10 prints.
    ///
    /// Rendered only once the snapshot has real activity, because three tiles of zeroes is a
    /// claim about a student's week rather than a rendering of it. That is the same judgement the
    /// streak pill and the due-cards badge make on Home.
    @ViewBuilder
    private var statSection: some View {
        if let snapshot = progressViewModel.snapshot, snapshot.hasData {
            SFStatRow(stats: [
                .init(
                    id: "mastery",
                    value: progressViewModel.masteryValue(snapshot.masteryPercent),
                    label: progressViewModel.masteryLabel,
                    systemImage: "chart.line.uptrend.xyaxis"
                ),
                .init(
                    id: "streak",
                    value: progressViewModel.streakValue(snapshot.streakDays),
                    label: progressViewModel.streakLabel,
                    systemImage: "flame.fill"
                ),
                .init(
                    id: "week",
                    value: progressViewModel.hoursValue(
                        progressViewModel.hours(fromMinutes: snapshot.minutesThisWeek)
                    ),
                    label: progressViewModel.hoursLabel,
                    systemImage: "clock.fill"
                ),
            ])
        }
    }

    /// B06's badge strip, laid out adaptively.
    ///
    /// A fixed row of five fits only at the default text size: five captions such as "100 cards
    /// mastered" share 358 pt and either truncate or overflow the moment Dynamic Type grows. An
    /// adaptive grid keeps the frame's single-row look at the default size and wraps to a second
    /// row rather than clipping at AX sizes — the same reasoning the app's other grids use.
    @ViewBuilder
    private var badgesSection: some View {
        let earned = ProfileBadges.earned(from: progressViewModel.snapshot)

        if !earned.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(L10n.profileBadgesHeading.string)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .textCase(.uppercase)
                        .accessibilityAddTraits(.isHeader)

                    Spacer(minLength: Spacing.s2)

                    Text(L10n.profileBadgesEarned.string(earned.count, ProfileBadges.allCount))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 72), spacing: Spacing.s3)],
                    alignment: .leading,
                    spacing: Spacing.s3
                ) {
                    ForEach(earned) { badge in
                        badgeTile(badge)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func badgeTile(_ badge: ProfileBadge) -> some View {
        VStack(spacing: Spacing.s1) {
            Image(systemName: badge.systemImage)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.primary)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                .accessibilityHidden(true)

            Text(badge.title)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badge.title)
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
            shortcut(
                ProfileEditView(container: container),
                title: viewModel.editTitle,
                systemImage: "pencil"
            )

            shortcutDivider

            shortcut(
                NotificationPreferencesView(
                    store: container.notifications,
                    authorizer: container.notificationAuthorizer,
                    scheduler: container.notificationScheduler
                ),
                title: L10n.notificationInboxTitle.string,
                systemImage: "bell"
            )

            shortcutDivider

            shortcut(
                ManageSubscriptionView(container: container),
                title: L10n.subscriptionTitle.string,
                systemImage: "creditcard"
            )

            shortcutDivider

            shortcut(
                SettingsView(container: container),
                title: L10n.notificationSettingsTitle.string,
                systemImage: "gearshape"
            )

            // F11, for the roles that may open it — `isTutor` is true for a tutor AND an admin,
            // matching `firestore.rules`' `isTutor()`. It lives here because Home's index (which
            // used to carry this row) is gone, and the studio is a role tool rather than a
            // daily destination. An admin is the one role that will look for it: their own shell
            // opens the admin area, and the studio is a second hat they are allowed to wear.
            if container.session?.isTutor == true {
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
        .buttonStyle(.sfPressSilent)
    }

    private var shortcutDivider: some View {
        Divider().overlay(ColorTokens.outline)
    }

    #if DEBUG
    /// "Switch account" — the developer switcher, as a row.
    ///
    /// It used to be a key in Home's navigation bar. Home no longer has a bar, and a demo still
    /// has to reach the seeded accounts without typing a password, so the affordance moved to the
    /// one screen that is ABOUT the account. Nothing ships: both this row and the sheet behind it
    /// are compiled out of Release.
    private var developerSwitcherRow: some View {
        Button {
            showsAccountSwitcher = true
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: "key")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.s))
                    .accessibilityHidden(true)

                Text("Switch account")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                Text("Developer")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.sfPressSilent)
        .accessibilityLabel("Switch account, developer tool")
    }
    #endif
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
