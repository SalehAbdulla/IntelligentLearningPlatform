//
//  AuthFormChrome.swift
//  StudyForge
//
//  The shared shell, header and footer for the three signed-out forms.
//
//  WHY ONE SET OF CHROME
//  ---------------------
//  Log in (A07), sign up (A05) and reset password (A08) are three copies of the same
//  layout: a screen margin, a 640 pt content cap, a title/subtitle pair, and a bottom
//  cross-link. Kept as three copies they had already drifted: the reset form had no footer
//  link at all, and each screen carried its own copy of the same padding values. One
//  scaffold makes the pages the same shape by construction, so a margin or spacing change
//  lands on all three at once.
//
//  The fields themselves still come from `SFTextField` and `SFPasswordField`; this file
//  only decides where they sit on the page.
//

import SwiftUI

/// The page chrome shared by the signed-out forms.
struct SFAuthScaffold<Content: View>: View {

    private let content: () -> Content

    /// Gap between the navigation bar and the first line of the form.
    ///
    /// Parameterised rather than fixed: on the log-in root there is no bar and the default margin
    /// is right, while a *pushed* screen already has a back button and its bar for spacing, so the
    /// same margin there leaves a dead band under it that reads as a layout bug.
    private let topPadding: CGFloat

    /// Extra space below the last row, so a pinned footer cannot cover it. Zero on screens with
    /// no footer.
    private let bottomPadding: CGFloat

    init(
        topPadding: CGFloat = Layout.screenMargin,
        bottomPadding: CGFloat = 0,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.topPadding = topPadding
        self.bottomPadding = bottomPadding
        self.content = content
    }

    var body: some View {
        ScrollView {
            // `s5`, not `s6`: on a 667 pt screen the form was overflowing by roughly a line, and a
            // legal sentence with its last line hidden behind the pinned footer reads as broken
            // rather than scrollable. Four points a gap is invisible; the line is not.
            VStack(alignment: .leading, spacing: Spacing.s5) {
                content()
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.bottom, Layout.screenMargin + bottomPadding)
            .padding(.top, topPadding)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .scrollDismissesKeyboard(.interactively)
    }
}

/// The title and subtitle at the top of every signed-out form.
struct SFAuthHeader: View {

    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(title)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(subtitle)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, Spacing.s8)
        // One heading announcement instead of two loose lines.
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// The bottom cross-link, e.g. "Already have an account? Log in".
struct SFAuthFooter: View {

    let prompt: String
    let actionTitle: String
    var alignment: HorizontalAlignment = .leading
    let action: () -> Void

    var body: some View {
        HStack(spacing: Spacing.s1) {
            Text(prompt)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Button(actionTitle, action: action)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget)
                .accessibilityAddTraits(.isButton)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
        .padding(.bottom, Spacing.s6)
        // Hairline so content passing behind the pinned footer reads as behind it, not as part of
        // the footer.
        .overlay(alignment: .top) {
            Rectangle()
                .fill(ColorTokens.outline)
                .frame(height: 1)
                .opacity(0.6)
        }
        .background(ColorTokens.surface)
    }
}

// MARK: - Previews

#Preview("Auth chrome") {
    SFAuthScaffold {
        SFAuthHeader(
            title: "Welcome back",
            subtitle: "Sign in to pick up where you left off."
        )

        SFAuthFooter(
            prompt: "New to StudyForge?",
            actionTitle: "Create an account",
            action: {}
        )
    }
}
