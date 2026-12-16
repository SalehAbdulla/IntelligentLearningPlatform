//
//  LoginView.swift
//  StudyForge
//
//  A07, `07_Login_{M1}` (docs/03 §A, P0).
//
//  Deferred from the design, deliberately:
//   · **"Continue with Apple"**, shipping a third-party sign-in obliges us to offer
//     Sign in with Apple under App Store Guideline 4.8, which needs a paid Apple
//     Developer account. Omitted rather than shown disabled: a dead social button is a
//     visible defect in a demo, and this app currently has no social sign-in at all.
//   · **Face ID**, needs `LocalAuthentication` plus Keychain credential storage, and a
//     considered decision about what is stored. Deferred to P1; the design's intent is
//     recorded here so it is not silently dropped.
//

import SwiftUI

struct LoginView: View {

    @State private var viewModel: LoginViewModel

    /// Raised when the user wants the reset flow instead.
    let onForgotPassword: () -> Void

    /// Raised when the user needs an account.
    let onCreateAccount: () -> Void

    init(
        auth: any AuthService,
        onForgotPassword: @escaping () -> Void,
        onCreateAccount: @escaping () -> Void
    ) {
        self.auth = auth
        _viewModel = State(initialValue: LoginViewModel(auth: auth))
        self.onForgotPassword = onForgotPassword
        self.onCreateAccount = onCreateAccount
    }

    /// Kept so the screen can say why the last session ended.
    ///
    /// Read once, at construction: this view only exists while signed out, so the reason cannot
    /// change underneath it — a new session replaces the screen entirely.
    private let auth: any AuthService

    var body: some View {
        SFAuthScaffold {
            if auth.sessionEndReason == .expired {
                sessionExpiredNotice
            }

            SFAuthHeader(
                title: L10n.loginTitle.string,
                subtitle: L10n.loginSubtitle.string
            )

            if let error = viewModel.error {
                SFErrorBanner(
                    error: error,
                    // Only offer a retry where retrying could plausibly work. The
                    // banner itself decides, via AppError.recoveryAction.
                    onRecover: { Task { await viewModel.submit() } }
                )
            }

            form

            SFPrimaryButton(
                title: L10n.loginSubmit.string,
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { Task { await viewModel.submit() } },
                loadingTitle: L10n.loginSubmitting.string
            )

            // Apple sits *below* the email route here, the opposite of sign-up: on log-in the
            // common case is a student with an account already, so email leads and the alternative
            // follows it. On sign-up there is no account yet and the shortcuts belong first.
            if AppFeatures.signInWithAppleEnabled {
                SFAppleSignInSection(
                    kind: .signIn,
                    dividerPosition: .above,
                    onUnavailable: { viewModel.reportAppleSignInUnavailable() }
                )
            }

            SFAuthFooter(
                prompt: L10n.loginNoAccount.string,
                actionTitle: L10n.loginCreateAccount.string,
                action: onCreateAccount
            )
        }
    }

    // MARK: Sections

    /// Says why the student is looking at a log-in screen they did not ask for.
    ///
    /// Without it, a revoked session is indistinguishable from a bug: the app was open, and then it
    /// was not. It also reassures rather than alarms — nothing was lost, logging in resumes.
    private var sessionExpiredNotice: some View {
        HStack(alignment: .top, spacing: Spacing.s2) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(L10n.sessionExpiredNotice.string)
                .font(.footnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sfHairline(radius: Radius.m, color: ColorTokens.outline)
        .accessibilityElement(children: .combine)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {

            SFTextField(
                label: L10n.loginEmail.string,
                text: $viewModel.email,
                placeholder: "you@example.com",
                error: viewModel.emailError,
                keyboard: .emailAddress,
                contentType: .username,
                submitLabel: .next
            )
            .onChange(of: viewModel.email) { _, _ in viewModel.emailChanged() }

            // The reset link sits UNDER the password field and is trailing-aligned, because it is
            // about that field: as a separate row further down it floated between the form and the
            // button, which reads as a third option rather than a repair for the line above it.
            VStack(alignment: .trailing, spacing: Spacing.s2) {
                SFPasswordField(
                    label: L10n.loginPassword.string,
                    text: $viewModel.password,
                    placeholder: "••••••••",
                    error: viewModel.passwordError,
                    contentType: .password,
                    submitLabel: .go,
                    onSubmit: { Task { await viewModel.submit() } }
                )
                .onChange(of: viewModel.password) { _, _ in viewModel.didEdit(.password) }

                Button(L10n.loginForgot.string, action: onForgotPassword)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.primary)
                    // The whole 44 pt band is tappable, not just the glyphs.
                    .frame(minHeight: Layout.minTouchTarget, alignment: .trailing)
                    .accessibilityAddTraits(.isButton)
            }
        }
    }
}

// MARK: - Previews

#Preview("A07 Log in") {
    LoginView(
        auth: MockAuthService(latency: .zero),
        onForgotPassword: {},
        onCreateAccount: {}
    )
}

#Preview("A07 Log in: wrong credentials") {
    let auth = MockAuthService(latency: .zero)
    auth.forceFailure(.wrongCredentials)

    return LoginView(auth: auth, onForgotPassword: {}, onCreateAccount: {})
}

#Preview("A07 Log in: offline") {
    let auth = MockAuthService(latency: .zero)
    auth.forceFailure(.networkUnavailable)

    return LoginView(auth: auth, onForgotPassword: {}, onCreateAccount: {})
}
