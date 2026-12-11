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
    /// Measured height of the pinned footer; reserved as scroll content padding.
    @State private var footerHeight: CGFloat = 0

    let onLogInInstead: () -> Void

    init(auth: any AuthService, onLogInInstead: @escaping () -> Void) {
        _viewModel = State(initialValue: SignUpViewModel(auth: auth))
        self.onLogInInstead = onLogInInstead
    }

    /// Injects a prepared view model, so a preview (or a test host) can open the screen already
    /// filled, already failing, or already submitting without driving the UI to get there.
    init(viewModel: SignUpViewModel, onLogInInstead: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onLogInInstead = onLogInInstead
    }

    var body: some View {
        SFAuthScaffold(topPadding: Spacing.s2, bottomPadding: footerHeight) {
            signUpHeader

            rolePicker

            form

            // Directly above the action it explains, not at the top of the form: an error at the
            // top pushes every field down and makes the layout jump at the exact moment the user
            // is trying to read it.
            if let error = viewModel.error {
                SFInlineError(
                    title: error.title,
                    message: error.message,
                    // Retry only for failures that can succeed on a second attempt. "That email
                    // already has an account" is not one of them: the fix is to change the address,
                    // and a button that repeats the same rejection is noise.
                    retry: Self.isTransient(error) ? { Task { await viewModel.submit() } } : nil
                )
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            SFPrimaryButton(
                title: L10n.signUpSubmit.string,
                isLoading: viewModel.isSubmitting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { Task { await viewModel.submit() } },
                loadingTitle: L10n.signUpSubmitting.string
            )

            legal
        }
        // Pinned to the bottom inset rather than trailing the scroll content: as the last item in
        // the stack it floated wherever the form happened to end, leaving a band of empty navy
        // under it on a large phone and pushing it off-screen on a small one.
        .safeAreaInset(edge: .bottom) {
            SFAuthFooter(
                prompt: L10n.signUpHaveAccount.string,
                actionTitle: L10n.signUpLogIn.string,
                alignment: .center,
                action: onLogInInstead
            )
            // Measured here, not via a PreferenceKey: preferences set inside `safeAreaInset`
            // content did not reach the outer view (`reserved=0.0` in the log while the footer
            // was 68 pt tall). Reading the size straight into state on layout is boring and
            // works.
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { footerHeight = proxy.size.height }
                        .onChange(of: proxy.size.height) { _, height in footerHeight = height }
                }
            }
            .background(ColorTokens.surface)
        }
        // Inline, and an empty title: this screen's name is the `.largeTitle` in its own content.
        // Left to default, the bar reserves large-title height with nothing in it — the dead band
        // that sat between the back button and "Create your account".
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        // Appearing and disappearing without animating makes the whole column jump; this pairs
        // with the transition above so the card eases in and the button slides, never blinks.
        .animation(.easeInOut(duration: 0.2), value: viewModel.error)
        // Announced once, when it appears: a VoiceOver user who is mid-form should not have to
        // hunt for why the button did nothing.
        .onChange(of: viewModel.error) { _, newValue in
            guard let newValue else { return }
            AccessibilityNotification.Announcement(
                "\(newValue.title). \(newValue.message)"
            ).post()
        }
        #if DEBUG
        // Screenshot/demo hatch: open the form with an address already typed, so the live
        // validation can be shown without typing. Compiled out of Release, like the other hatches.
        //
        //     xcrun simctl launch <device> com.studyforge.app -authRoute signup -signUpEmail kkk@kk.com
        .task {
            let arguments = ProcessInfo.processInfo.arguments
            guard let flag = arguments.firstIndex(of: "-signUpEmail"),
                  arguments.index(after: flag) < arguments.endIndex else { return }
            viewModel.email = arguments[arguments.index(after: flag)]
            viewModel.emailChanged()
        }
        #endif
    }

    // MARK: Role

    /// Who is joining. First question on the screen, because it decides what onboarding asks next.
    ///
    /// A segmented picker rather than two cards: it is the native control for "one of two", it
    /// reads correctly at accessibility sizes, and VoiceOver announces it as an adjustable
    /// control rather than two unrelated buttons.
    private var rolePicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.signUpRolePrompt.string)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            Picker(L10n.signUpRolePrompt.string, selection: $viewModel.requestedRole) {
                Text(L10n.sessionRoleStudent.string).tag(AppRole.student)
                Text(L10n.sessionRoleTutor.string).tag(AppRole.tutor)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel(L10n.signUpRolePrompt.string)

            // Said plainly, because the alternative is a student who chose "Tutor" wondering why
            // their account behaves like a student's. The claim is the authority, and only an
            // administrator can set it.
            if viewModel.requestedRole == .tutor {
                Label {
                    Text(L10n.signUpTutorNote.string)
                        .font(.footnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "info.circle")
                        .font(.footnote)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(ColorTokens.primary)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.requestedRole)
    }

    // MARK: Errors

    /// Whether trying again could plausibly succeed.
    ///
    /// Network-shaped failures can; input rejections and policy refusals cannot — retrying those
    /// just repeats the same message, which reads as the app not listening.
    private static func isTransient(_ error: AppError) -> Bool {
        switch error {
        case .offline, .timedOut, .server: true
        default: false
        }
    }

    // MARK: Header

    /// Title plus the privacy promise, in that order.
    ///
    /// The promise used to be the subtitle — a sentence that looked like every other subtitle and
    /// was therefore read as one. It is now a `SFPrivacyNote`, which says "this is a system
    /// property", not "this is marketing copy".
    private var signUpHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(L10n.signUpTitle.string)
                .font(.largeTitle.bold())
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            SFPrivacyNote(text: L10n.signUpSubtitle.string)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isHeader)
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
            placeholder: L10n.signUpFirstName.string,
            error: viewModel.firstNameError,
            contentType: .givenName,
            // Names are capitalised; this is the one place where that is true. Autocorrect is off
            // too: it turns surnames into dictionary words.
            autocapitalization: .words,
            autocorrectionDisabled: true,
            showsLabel: false
        )
        .onChange(of: viewModel.firstName) { _, value in viewModel.nameChanged(.firstName, in: value) }
    }

    private var lastNameField: some View {
        SFTextField(
            label: L10n.signUpLastName.string,
            text: $viewModel.lastName,
            placeholder: L10n.signUpLastName.string,
            error: viewModel.lastNameError,
            contentType: .familyName,
            autocapitalization: .words,
            autocorrectionDisabled: true,
            showsLabel: false
        )
        .onChange(of: viewModel.lastName) { _, value in viewModel.nameChanged(.lastName, in: value) }
    }

    private var appleSection: some View {
        // One implementation, two screens: see `SFAppleSignInSection`.
        SFAppleSignInSection(
            kind: .signUp,
            onUnavailable: { viewModel.reportAppleSignInUnavailable() }
        )
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {

            // Off until the capability and the verification endpoint exist. See `AppFeatures`.
            if AppFeatures.signInWithAppleEnabled {
                appleSection
            }

            nameFields

            SFTextField(
                label: L10n.signUpEmail.string,
                text: $viewModel.email,
                placeholder: L10n.signUpEmail.string,
                error: viewModel.emailError,
                keyboard: .emailAddress,
                // `.emailAddress` rather than `.username`: this field *is* the identifier, and
                // the content type is what lets iOS offer the address it already knows.
                contentType: .emailAddress,
                showsLabel: false
            )
            .onChange(of: viewModel.email) { _, _ in viewModel.emailChanged() }

            VStack(alignment: .leading, spacing: Spacing.s3) {
                SFPasswordField(
                    label: L10n.signUpPassword.string,
                    text: $viewModel.password,
                    placeholder: L10n.signUpPassword.string,
                    hint: L10n.signUpPasswordHint.string(AuthInput.minimumPasswordLength),
                    error: viewModel.passwordError,
                    // `.newPassword` so iOS offers a strong password here, and the saved
                    // one on the log-in screen.
                    contentType: .newPassword,
                    submitLabel: .go,
                    onSubmit: { Task { await viewModel.submit() } },
                    showsLabel: false,
                    // The rule ticks off while it is being met, not after submitting.
                    isHintSatisfied: viewModel.password.count >= AuthInput.minimumPasswordLength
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
        // Below the button, centred, `.caption`: this is the smallest type on the screen and it
        // belongs where the eye already is when it decides to tap.
        //
        // The two documents do not exist yet. The URLs below are placeholders and are marked as
        // such; they are centralised here so replacing them is one edit, not two hunts through
        // an attributed string.
        Text(legalSentence)
            .font(.caption)
            .foregroundStyle(ColorTokens.textSecondary)
            .multilineTextAlignment(.center)
            .tint(ColorTokens.primary)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
    }

    // TODO(F01/legal): replace with the published documents before launch.
    private static let termsURL = URL(string: "https://studyforge.app/terms")
    private static let privacyURL = URL(string: "https://studyforge.app/privacy")

    /// Markdown, because SwiftUI renders `[text](url)` as a tappable link *inside* the sentence
    /// with the surrounding words intact — the alternative is a stack of separate `Link`s, which
    /// cannot wrap mid-sentence.
    ///
    /// `AttributedString(markdown:)`, not `AttributedString(_:)`: the plain initialiser does not
    /// parse link syntax, so the sentence would ship with literal brackets in it.
    private var legalSentence: AttributedString {
        let terms = Self.termsURL?.absoluteString ?? ""
        let privacy = Self.privacyURL?.absoluteString ?? ""
        let markdown = "\(L10n.signUpTermsPrefix.string) [\(L10n.signUpTerms.string)](\(terms)) "
            + "\(L10n.signUpTermsJoiner.string) [\(L10n.signUpPrivacy.string)](\(privacy))."

        // No `foregroundColor` pass here: colouring every run would also colour the two links and
        // defeat the tint that marks them. `Text`'s own styling covers the plain runs.
        return (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
    }
}

// MARK: - Previews

/// Fills every field with something that already passes the form's rules.
@MainActor
private func filledSignUpModel(latency: Duration = .zero) -> SignUpViewModel {
    let model = SignUpViewModel(auth: MockAuthService(latency: latency))
    model.firstName = "Sara"
    model.lastName = "Abdulla"
    model.email = "sara@studyforge.test"
    model.password = "correcthorse"
    return model
}

#Preview("A05 Sign up: empty") {
    SignUpView(auth: MockAuthService(latency: .zero), onLogInInstead: {})
}

#Preview("A05 Sign up: filled and valid") {
    SignUpView(viewModel: filledSignUpModel(), onLogInInstead: {})
}

#Preview("A05 Sign up: validation error") {
    let auth = MockAuthService(latency: .zero)
    auth.forceFailure(.emailAlreadyInUse)
    let model = SignUpViewModel(auth: auth)
    model.firstName = "Sara"
    model.lastName = "Abdulla"
    model.email = "taken@studyforge.test"
    model.password = "correcthorse"
    return SignUpView(viewModel: model, onLogInInstead: {})
}

#Preview("A05 Sign up: submitting") {
    // One model, submitted after it is on screen: a slow mock keeps `isSubmitting` true long
    // enough to look at. Submitting a second instance would show an idle screen.
    let model = filledSignUpModel(latency: .seconds(30))
    return SignUpView(viewModel: model, onLogInInstead: {})
        .task { await model.submit() }
}

#Preview("A05 Sign up: light") {
    SignUpView(viewModel: filledSignUpModel(), onLogInInstead: {})
        .preferredColorScheme(.light)
}

#Preview("A05 Sign up: dark") {
    SignUpView(viewModel: filledSignUpModel(), onLogInInstead: {})
        .preferredColorScheme(.dark)
}

#Preview("A05 Sign up: accessibility XXXL") {
    SignUpView(viewModel: filledSignUpModel(), onLogInInstead: {})
        .environment(\.dynamicTypeSize, .accessibility5)
}

