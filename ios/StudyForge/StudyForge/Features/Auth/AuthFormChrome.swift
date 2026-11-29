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

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                content()
            }
            .padding(Layout.screenMargin)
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Spacing.s6)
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
