//
//  ProfileView.swift
//  StudyForge
//
//  B06, `16_Profile_View_{M1}` (docs/03 §B, P1). Who the app thinks you are, what you are
//  studying and how much you plan to study, read back from what is already stored.
//
//  THE DESIGN'S STAT ROW AND BADGE STRIP ARE ABSENT, AND THE SCREEN SAYS WHY
//  -----------------------------------------------------------------------
//  Both need a source this project does not have yet: mastery, streaks and earned badges are
//  gamification values a Cloud Function owns, and there are no Cloud Functions (D22). The
//  weekly study time IS real, so it appears in the plan section, and the rest is stated rather
//  than faked, a row of invented zeros would be worse than an honest note.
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
    @State private var isSigningOut = false
    @State private var isConfirmingSignOut = false

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(
            initialValue: ProfileViewModel(
                session: container.session,
                stored: container.storedProfile,
                catalogue: container.catalogue
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {

                header

                if viewModel.pendingTutorRequest {
                    tutorPendingNote
                }

                if viewModel.hasStudyRows {
                    section(viewModel.studiesHeading, rows: viewModel.studyRows, systemImage: "graduationcap")
                }

                if viewModel.hasPlanRows {
                    section(viewModel.planHeading, rows: viewModel.planRows, systemImage: "target")
                }

                progressNote

                shortcutList

                signOutRow
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            L10n.sessionSignOutConfirmTitle.string,
            isPresented: $isConfirmingSignOut,
            titleVisibility: .visible
        ) {
            Button(L10n.sessionSignOutConfirmAction.string, role: .destructive) {
                signOut()
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: {
            Text(L10n.sessionSignOutConfirmBody.string)
        }
        .sensoryFeedback(.warning, trigger: isConfirmingSignOut)
    }

    // MARK: Tutor request

    /// Shown only while a tutor request is waiting.
    ///
    /// The sign-up picker promises a decision; without this row the applicant's only evidence is a
    /// note they saw once, on a screen they have left. It says who decides and what the account can
    /// do in the meantime, and it disappears by itself once the claim lands.
    private var tutorPendingNote: some View {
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
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.fieldFill, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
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

    private func signOut() {
        isSigningOut = true
        Task {
            defer { isSigningOut = false }
            // A failure is not surfaced: there is nothing the user can do with it, and the
            // screen is replaced by the signed-out branch regardless.
            try? await container.auth.signOut()
        }
    }

    // MARK: Sections

    private var header: some View {
        HStack(spacing: Spacing.s4) {
            SFMonogram(name: viewModel.name)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.name)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if !viewModel.email.isEmpty {
                    Text(viewModel.email)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)
        }
        // One statement: the monogram is the name's initials, so reading them out as well would
        // say the person's name twice.
        .accessibilityElement(children: .combine)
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
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        }
    }

    /// Where the design's stat row and badge strip would go.
    ///
    /// A card rather than a silence: someone opening the profile and finding no trace of the
    /// feature would reasonably conclude it had been forgotten, and the reason it is absent is a
    /// decision worth stating.
    private var progressNote: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text(viewModel.progressTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }

            Text(viewModel.progressBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    private var shortcutList: some View {
        NavigationLink {
            ProfileEditView(container: container)
        } label: {
            HStack(spacing: Spacing.s3) {
                Label(viewModel.editTitle, systemImage: "pencil")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)

                Spacer(minLength: 0)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Layout.minTouchTarget)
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
