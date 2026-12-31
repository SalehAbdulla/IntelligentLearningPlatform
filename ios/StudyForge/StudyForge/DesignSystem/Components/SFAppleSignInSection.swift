//
//  SFAppleSignInSection.swift
//  StudyForge
//
//  "Continue with Apple" and its "or" divider, shared by log in and sign up.
//
//  WHY IT EXISTS WHILE BEING SWITCHED OFF
//  -------------------------------------
//  `AppFeatures.signInWithAppleEnabled` is what draws it, not what implements it: the same control
//  belongs on both entry screens, and having two copies would mean two places to fix when the
//  backend lands. Until then neither screen shows it — a button that always fails is a bug with a
//  nice border.
//

import SwiftUI
import AuthenticationServices

struct SFAppleSignInSection: View {

    /// Where the rule goes relative to the button.
    ///
    /// It separates two routes, so it must sit on the side *facing* the other route. Sign-up puts
    /// Apple first, so the divider follows it; log-in puts it last, so the divider precedes it.
    /// A divider after the final control is a line with nothing on the other side of it.
    enum DividerPosition {
        case above
        case below
    }

    /// `.signUp` shows "Sign up with Apple", `.signIn` shows "Continue with Apple" — two of
    /// Apple's own fixed button wordings, which is why they are not in the localisation table.
    var kind: SignInWithAppleButton.Label = .signUp

    var dividerPosition: DividerPosition = .below

    /// Called when Apple returns, until the real credential exchange exists.
    let onUnavailable: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: Spacing.s4) {
            if dividerPosition == .above {
                divider
            }

            appleButton

            if dividerPosition == .below {
                divider
            }
        }
    }

    private var appleButton: some View {
        SignInWithAppleButton(kind) { _ in
            // TODO(F01/backend): build the ASAuthorizationAppleIDRequest with a raw nonce:
            // request `nonce` = SHA256(raw) and scopes [.fullName, .email]. Apple returns the
            // name and address only on FIRST authorisation, so they must be persisted on the
            // callback below rather than read later.
        } onCompletion: { result in
            // A cancelled sheet is a decision, not a failure: no error UI for it.
            if case let .failure(error) = result,
               (error as? ASAuthorizationError)?.code == .canceled {
                return
            }
            // TODO(F01/backend): send identityToken + authorizationCode + rawNonce to the
            // injected auth service. No provider exists yet, so say so plainly instead of
            // pretending a tap signed anyone in.
            onUnavailable()
        }
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        .frame(height: Layout.fieldHeight)
        .clipShape(.rect(cornerRadius: Radius.m))
        .accessibilityLabel(L10n.signUpWithApple.string)
    }

    private var divider: some View {
        HStack(spacing: Spacing.s3) {
            dividerRule
            Text(L10n.signUpOrDivider.string)
                .font(.footnote)
                .foregroundStyle(ColorTokens.textSecondary)
            dividerRule
        }
        .accessibilityHidden(true)
    }

    private var dividerRule: some View {
        Rectangle()
            .fill(ColorTokens.outline)
            .frame(height: 1)
    }
}

// MARK: - Previews

#Preview("SFAppleSignInSection") {
    SFAppleSignInSection(onUnavailable: {})
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
}
