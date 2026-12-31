//
//  TutorApprovalPendingView.swift
//  StudyForge
//
//  F01 — the state a student sits in after asking to teach.
//
//  WHY THIS IS A SCREEN AND NOT A ROW
//  ----------------------------------
//  Profile carried a two-line note: "your request is waiting". That answers the question once, on a
//  screen the student has to already be on, and says nothing about what to do in the meantime. A
//  request that can sit for days needs to explain itself — who decides, what still works, and that
//  nothing they do now is wasted — because the alternative is a student assuming the app is broken
//  or that they were rejected silently.
//
//  WHY THERE IS NO "CHECK AGAIN" BUTTON
//  -----------------------------------
//  The role is a custom claim on the ID token; the app cannot grant it and cannot force a refresh
//  from here (that needs `AuthService` work). A button that re-read a cached claim would either do
//  nothing or, worse, appear to and then still say "pending" — so the screen states the truth
//  instead: the studio appears on its own once an administrator approves.
//

import SwiftUI

struct TutorApprovalPendingView: View {

    let container: AppContainer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header
                whileWaiting
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(L10n.profileTutorPendingTitle.string)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Image(systemName: "hourglass")
                .font(.sfDisplayL)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(L10n.profileTutorPendingTitle.string)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(L10n.profileTutorPendingBody.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var whileWaiting: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(L10n.profileTutorPendingWhileWaiting.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                line(L10n.profileTutorPendingLibrary.string, "books.vertical")
                Divider().overlay(ColorTokens.outline)
                line(L10n.profileTutorPendingStudy.string, "sparkles")
                Divider().overlay(ColorTokens.outline)
                line(L10n.profileTutorPendingProgress.string, "chart.bar")
            }
            .padding(.horizontal, Spacing.s4)
            .sfElevation(.card)
        }
    }

    private func line(_ text: String, _ symbol: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: Spacing.s8, height: Spacing.s8)
                .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.s))
                .accessibilityHidden(true)

            Text(text)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("F01 tutor approval pending") {
    NavigationStack {
        TutorApprovalPendingView(container: .previewing())
    }
}
