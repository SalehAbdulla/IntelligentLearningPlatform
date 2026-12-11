//
//  SignUpView.swift
//  StudyForge
//
//  A05, `05_SignUp_Email_{M1}` (docs/03 §A, P0).
//
//  Deliberately omitted from the design's version of this screen:
//  · **"Continue with Apple"**, see the note in `LoginView`. Its absence is a recorded
//    decision, not an oversight.
//  · A confirm-password field. The reveal toggle already covers "did I typo it?" without
//    doubling the interaction cost, and the design does not call for one.
//

import SwiftUI

struct SignUpView: View {

    @State private var viewModel: SignUpViewModel

    let onLogInInstead: () -> Void

    init(auth: any AuthService, onLogInInstead: @escaping () -> Void) {
        _viewModel = State(initialValue: SignUpViewModel(auth: auth))
        self.onLogInInstead = onLogInInstead
    }

    var body: some View {
        SFAuthScaffold {
            // This subtitle is a privacy claim, not filler: it states where materials go,
            // which is the architecture decision D24 made real.
            SFAuthHeader(
                title: L10n.signUpTitle.string,
                subtitle: L10n.signUpSubtitle.string
            )

            if let error = viewModel.error {
                SFErrorBanner(
                    error: error,
                    onRecover: { Task { await viewModel.submit() } }
                )
            }

            form

            legal

            SFPrimaryButton(
                title: L10n.signUpSubmit.string,
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { Task { await viewModel.submit() } },
                loadingTitle: L10n.signUpSubmitting.string
            )

            SFAuthFooter(
                prompt: L10n.signUpHaveAccount.string,
                actionTitle: L10n.signUpLogIn.string,
                action: onLogInInstead
            )
        }
    }

    // MARK: Sections

    /// The first and last name fields, side by side where there is room and stacked where there is
    /// not.
    ///
    /// `ViewThatFits` rather than a plain `HStack`: two labelled fields of a third of the screen
    /// each is right at the default type size and wrong at accessibility sizes and on a narrow
    /// device, where "Last name" plus its input get squeezed until the label truncates. The stack is
    /// the fallback, so the pair degrades instead of clipping — and the hint sits under BOTH fields
    /// rather than under the first one, which used to leave the row lopsided before anything was
    /// typed.
    private var nameFields: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Spacing.s4) {
                    firstNameField
                    lastNameField
                }

                VStack(alignment: .leading, spacing: Spacing.s4) {
                    firstNameField
                    lastNameField
                }
            }

            Text(L10n.signUpNameHint.string)
                .font(.sfCaption)
                // `textSecondary`, not `textTertiary`: the tertiary token measures 3.93:1 on
                // this surface in dark (2.56:1 in light) — it is documented as decorative only,
                // and this is a hint a student is meant to read. Secondary measures 12.61:1.
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var firstNameField: some View {
        SFTextField(
            label: L10n.signUpFirstName.string,
            text: $viewModel.firstName,
            error: viewModel.firstNameError,
            contentType: .givenName,
            // Names are capitalised; this is the one place where that is true. Autocorrect is off
            // too: it turns surnames into dictionary words.
            autocapitalization: .words,
            autocorrectionDisabled: true
        )
        .onChange(of: viewModel.firstName) { _, _ in viewModel.didEdit(.firstName) }
    }

    private var lastNameField: some View {
        SFTextField(
            label: L10n.signUpLastName.string,
            text: $viewModel.lastName,
            error: viewModel.lastNameError,
            contentType: .familyName,
            autocapitalization: .words,
            autocorrectionDisabled: true
        )
        .onChange(of: viewModel.lastName) { _, _ in viewModel.didEdit(.lastName) }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {

            nameFields

            SFTextField(
                label: L10n.signUpEmail.string,
                text: $viewModel.email,
                placeholder: "you@example.com",
                error: viewModel.emailError,
                keyboard: .emailAddress,
                contentType: .username
            )
            .onChange(of: viewModel.email) { _, _ in viewModel.didEdit(.email) }

            VStack(alignment: .leading, spacing: Spacing.s3) {
                SFPasswordField(
                    label: L10n.signUpPassword.string,
                    text: $viewModel.password,
                    placeholder: "••••••••",
                    hint: L10n.signUpPasswordHint.string(AuthInput.minimumPasswordLength),
                    error: viewModel.passwordError,
                    // `.newPassword` so iOS offers a strong password here, and the saved
                    // one on the log-in screen.
                    contentType: .newPassword,
                    submitLabel: .go,
                    onSubmit: { Task { await viewModel.submit() } }
                )
                .onChange(of: viewModel.password) { _, _ in viewModel.didEdit(.password) }

                // Only once there is something to measure, a meter at zero on an
                // untouched field is noise.
                if !viewModel.password.isEmpty && viewModel.passwordError == nil {
                    SFPasswordStrengthMeter(
                        strength: viewModel.passwordStrength,
                        rules: viewModel.passwordRules
                    )
                }
            }
        }
    }

    private var legal: some View {
        // Rendered as one wrapping sentence, "By continuing you agree to our Terms of
        // Service and Privacy Policy." Keeping it as one attributed string preserves the
        // sentence's word order and lets it wrap naturally.
        //
        // ⚠️ These are styled as links but are NOT tappable: the documents do not exist
        // yet. Marked here rather than faked with a dead `Link`.
        Text(legalSentence)
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(
                "\(L10n.signUpTermsPrefix.string) \(L10n.signUpTerms.string) "
                + "\(L10n.signUpTermsJoiner.string) \(L10n.signUpPrivacy.string). "
                + L10n.signUpTermsUnavailable.string
            )
    }

    private var legalSentence: AttributedString {
        var sentence = AttributedString(
            "\(L10n.signUpTermsPrefix.string) \(L10n.signUpTerms.string) "
            + "\(L10n.signUpTermsJoiner.string) \(L10n.signUpPrivacy.string)."
        )

        // Styled to read as links; see the note above on why they do not navigate yet.
        for phrase in [L10n.signUpTerms.string, L10n.signUpPrivacy.string] {
            if let range = sentence.range(of: phrase) {
                sentence[range].foregroundColor = ColorTokens.primary
                sentence[range].underlineStyle = .single
            }
        }
        return sentence
    }
}

// MARK: - Previews

#Preview("A05 Sign up") {
    SignUpView(auth: MockAuthService(latency: .zero), onLogInInstead: {})
}

#Preview("A05 Sign up: email already registered") {
    let auth = MockAuthService(latency: .zero)
    auth.forceFailure(.emailAlreadyInUse)

    return SignUpView(auth: auth, onLogInInstead: {})
}

