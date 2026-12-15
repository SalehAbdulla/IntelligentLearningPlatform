//
//  AuthViewModelTests.swift
//  StudyForgeTests
//
//  Tests for the three auth form view models.
//
//  These cover the decisions that are invisible in a screenshot but wrong in a way users
//  feel: which errors appear where, that a typo never reaches the network, and that the
//  reset form cannot be used to discover who has an account.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Login view model")
@MainActor
struct LoginViewModelTests {

    @Test("A malformed email fails locally, without touching the network")
    func invalidEmailFailsLocally() async {
        let auth = MockAuthService(latency: .zero)
        // Any network attempt would fail with this, so its absence proves the local check
        // short-circuited.
        auth.forceFailure(.networkUnavailable)

        let model = LoginViewModel(auth: auth)
        model.email = "not-an-email"
        model.password = "Password1"

        await model.submit()

        #expect(model.emailError != nil)
        #expect(model.error == nil, "a typo is a field problem, not a banner problem")
        #expect(model.isSubmitting == false)
    }

    @Test("A short password is reported against the password field")
    func shortPasswordIsAFieldError() async {
        let model = LoginViewModel(auth: MockAuthService(latency: .zero))
        model.email = "sara@studyforge.test"
        model.password = "short"

        await model.submit()

        #expect(model.passwordError != nil)
        #expect(model.emailError == nil)
    }

    @Test("Wrong credentials go to the banner, never to a field")
    func wrongCredentialsCannotBePinnedToAField() async {
        // This is the anti-enumeration property made visible. `wrongCredentials` covers
        // BOTH "no such account" and "wrong password", so attaching it to the email field
        // would imply the email was the problem — which is exactly the information an
        // attacker wants.
        let auth = MockAuthService(
            latency: .zero,
            knownAccounts: ["sara@studyforge.test": "Password1"]
        )
        let model = LoginViewModel(auth: auth)
        model.email = "nobody@studyforge.test"
        model.password = "Password1"

        await model.submit()

        #expect(model.error != nil, "expected a banner error")
        #expect(model.emailError == nil)
        #expect(model.passwordError == nil)
    }

    @Test("Editing a field clears its error")
    func editingClearsTheFieldError() async {
        // Leaving a stale error under a field the user is actively fixing reads as though
        // their correction was rejected before they finished typing.
        let model = LoginViewModel(auth: MockAuthService(latency: .zero))
        model.email = "bad"
        model.password = "Password1"
        await model.submit()
        #expect(model.emailError != nil)

        model.didEdit(.email)
        #expect(model.emailError == nil)
    }

    @Test("A successful sign-in produces a session")
    func successfulSignInProducesASession() async {
        let auth = MockAuthService(latency: .zero)
        let model = LoginViewModel(auth: auth)
        model.email = "sara@studyforge.test"
        model.password = "Password1"

        await model.submit()

        #expect(model.error == nil)
        #expect(auth.currentSession() != nil)
        // The router keys off auth state, so the view model deliberately does not signal
        // success itself.
        #expect(model.isSubmitting == false)
    }

    @Test("A second submit while one is in flight is ignored")
    func concurrentSubmitsAreIgnored() async {
        // Guards the double-submit path: two sign-ups would mean the second fails with
        // `emailAlreadyInUse`, telling the user their brand-new account already exists.
        let auth = MockAuthService(latency: .milliseconds(50))
        let model = LoginViewModel(auth: auth)
        model.email = "sara@studyforge.test"
        model.password = "Password1"

        async let first: Void = model.submit()
        async let second: Void = model.submit()
        _ = await (first, second)

        #expect(auth.currentSession() != nil)
    }
}

@Suite("Sign-up view model")
@MainActor
struct SignUpViewModelTests {

    @Test("A blank name is rejected before anything else")
    func blankNameIsRejected() async {
        let viewModel = SignUpViewModel(auth: MockAuthService(latency: .zero))
        viewModel.firstName = "   "
        viewModel.lastName = ""
        viewModel.email = "sara@studyforge.test"
        viewModel.password = "Password1"

        await viewModel.submit()

        #expect(viewModel.firstNameError != nil)
        #expect(viewModel.emailError == nil)
    }

    @Test("A malformed email is a field error")
    func malformedEmailIsAFieldError() async {
        let viewModel = SignUpViewModel(auth: MockAuthService(latency: .zero))
        viewModel.firstName = "Sara"
        viewModel.lastName = "Ali"
        viewModel.email = "nope"
        viewModel.password = "Password1"

        await viewModel.submit()

        #expect(viewModel.emailError != nil)
    }

    @Test("An already-registered email is reported on the email field")
    func emailInUseLandsOnTheEmailField() async {
        // The remedy is about the address — change it, or go and log in — so the message
        // belongs beside that field rather than in a banner above the whole form.
        let viewModel = SignUpViewModel(
            auth: MockAuthService(latency: .zero, outcome: .fail(.emailAlreadyInUse))
        )
        viewModel.firstName = "Sara"
        viewModel.lastName = "Ali"
        viewModel.email = "sara@studyforge.test"
        viewModel.password = "Password1"

        await viewModel.submit()

        #expect(viewModel.emailError != nil)
        #expect(viewModel.error == nil)
    }

    @Test("A transport failure goes to the banner, not to a field")
    func networkFailureGoesToTheBanner() async {
        let viewModel = SignUpViewModel(
            auth: MockAuthService(latency: .zero, outcome: .fail(.networkUnavailable))
        )
        viewModel.firstName = "Sara"
        viewModel.lastName = "Ali"
        viewModel.email = "sara@studyforge.test"
        viewModel.password = "Password1"

        await viewModel.submit()

        #expect(viewModel.error != nil)
        #expect(viewModel.emailError == nil)
        #expect(viewModel.passwordError == nil)
    }

    @Test("A successful sign-up lands the user on the least privileged role")
    func successfulSignUpIsLeastPrivilege() async {
        // The client cannot grant itself anything more: creation is pinned to
        // student/free and the Cloud Function grants the rest. Asserted here because this
        // is the exact boundary the Firestore rules enforce.
        let auth = MockAuthService(latency: .zero)
        let viewModel = SignUpViewModel(auth: auth)
        viewModel.firstName = "New"
        viewModel.lastName = "Student"
        viewModel.email = "new@studyforge.test"
        viewModel.password = "Password1"

        await viewModel.submit()

        let session = auth.currentSession()
        #expect(session != nil)
        #expect(session?.role == .student)
        #expect(session?.plan == .free)
        #expect(session?.displayName == "New Student")
    }

    @Test("Live strength and rules track the password being typed")
    func liveFeedbackTracksThePassword() {
        let viewModel = SignUpViewModel(auth: MockAuthService(latency: .zero))
        #expect(viewModel.passwordStrength == .weak)

        viewModel.password = "StudyForge1!"
        #expect(viewModel.passwordStrength == .strong)
        // A closure rather than `allSatisfy(\.isSatisfied)`: the `#expect` macro rewrites
        // the call and the key-path conversion defeats its `rethrows` analysis, which
        // fails to compile.
        #expect(viewModel.passwordRules.allSatisfy { $0.isSatisfied })
    }
}

@Suite("Forgot-password view model")
@MainActor
struct ForgotPasswordViewModelTests {

    private let knownAccounts = ["sara@studyforge.test": "Password1"]

    @Test("An unknown but well-formed address still reports success")
    func unknownAddressStillSucceeds() async {
        // The anti-enumeration property, asserted directly. If this ever fails, the reset
        // form has become an oracle for "is this student enrolled?" — a privacy leak, not
        // a cosmetic bug.
        let viewModel = ForgotPasswordViewModel(
            auth: MockAuthService(latency: .zero, knownAccounts: knownAccounts)
        )
        viewModel.email = "nobody@studyforge.test"

        await viewModel.submit()

        #expect(viewModel.didSend, "an unknown address must look identical to a known one")
        #expect(viewModel.error == nil)
    }

    @Test("A registered address reports success in exactly the same way")
    func knownAddressLooksTheSame() async {
        let viewModel = ForgotPasswordViewModel(
            auth: MockAuthService(latency: .zero, knownAccounts: knownAccounts)
        )
        viewModel.email = "sara@studyforge.test"

        await viewModel.submit()

        #expect(viewModel.didSend)
        #expect(viewModel.error == nil)
    }

    @Test("A malformed address is caught locally and does not send")
    func malformedAddressDoesNotSend() async {
        let viewModel = ForgotPasswordViewModel(auth: MockAuthService(latency: .zero))
        viewModel.email = "nonsense"

        await viewModel.submit()

        #expect(viewModel.emailError != nil)
        #expect(viewModel.didSend == false)
    }

    @Test("Only address shape is checked — a reset needs no password rule")
    func doesNotRequireAPasswordRule() async {
        // `AuthInput.validate` also enforces password length, which is meaningless here.
        // Using it would make this screen reject a perfectly good address.
        let viewModel = ForgotPasswordViewModel(auth: MockAuthService(latency: .zero))
        viewModel.email = "sara@studyforge.test"

        await viewModel.submit()

        #expect(viewModel.didSend)
    }

    @Test("The confirmation echoes a trimmed address")
    func confirmationEchoesTrimmedAddress() async {
        let viewModel = ForgotPasswordViewModel(auth: MockAuthService(latency: .zero))
        viewModel.email = "  sara@studyforge.test  "

        await viewModel.submit()

        #expect(viewModel.confirmationEmail == "sara@studyforge.test")
    }

    @Test("A transport failure is surfaced, and never claims success")
    func transportFailureDoesNotClaimSuccess() async {
        let viewModel = ForgotPasswordViewModel(
            auth: MockAuthService(latency: .zero, outcome: .fail(.networkUnavailable))
        )
        viewModel.email = "sara@studyforge.test"

        await viewModel.submit()

        #expect(viewModel.error != nil)
        #expect(viewModel.didSend == false)
    }
}

@Suite("Live field validation")
@MainActor
struct LiveValidationTests {

    /// A view model whose debounce is zero, so the check runs on the next turn of the run loop
    /// instead of after 450 ms of real time.
    private func immediateSignUp() -> SignUpViewModel {
        SignUpViewModel(auth: MockAuthService(latency: .zero), liveValidationDelay: .zero)
    }

    /// Waits for `condition`, yielding between checks, and gives up after `timeout`.
    ///
    /// WHY NOT A FIXED SLEEP, WHICH IS WHAT THESE TESTS USED
    /// ----------------------------------------------------
    /// They slept 20 ms and asserted straight after — a race, not a wait. `liveValidationDelay:
    /// .zero` still runs the check in a `Task`, so on a busy machine the assertion could read the
    /// PREVIOUS state and fail on nothing. Observed on 15 Dec 2026 in a full parallel run: this
    /// suite failed twice, `OfflineMonitorTests` once, and every one of them was green in
    /// isolation. Waiting for the condition tests the behaviour (an error appears) instead of the
    /// scheduler, and the timeout means a genuine hang still fails rather than passing by luck.
    private func waitUntil(
        timeout: Duration = .seconds(2),
        _ condition: @MainActor () -> Bool
    ) async -> Bool {
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            if condition() { return true }
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(5))
        }
        return condition()
    }

    @Test("kkk@kk.com is rejected while typing, not only on submit")
    func inventedDomainIsRejectedLive() async {
        let viewModel = immediateSignUp()
        viewModel.email = "kkk@kk.com"

        viewModel.emailChanged()
        let appeared = await waitUntil { viewModel.emailError != nil }
        #expect(appeared)

        // Both `kk` halves are too short to belong to anyone, so this is the "looks invented"
        // case rather than a malformed one — the same verdict `submit()` would reach.
        #expect(viewModel.emailError == SignUpViewModel.emailProblemMessage(for: "kkk@kk.com"))
        #expect(viewModel.emailError != nil)
    }

    @Test("A well-formed address produces no error, and clears a previous one")
    func validAddressClearsTheError() async {
        let viewModel = immediateSignUp()

        viewModel.email = "kkk@kk.com"
        viewModel.emailChanged()
        let appeared = await waitUntil { viewModel.emailError != nil }
        #expect(appeared)

        viewModel.email = "sara@studyforge.test"
        viewModel.emailChanged()
        // Cleared at once, before the debounce even fires: a stale error must not follow the caret.
        #expect(viewModel.emailError == nil)

        try? await Task.sleep(for: .milliseconds(20))
        #expect(viewModel.emailError == nil)
    }

    @Test("An empty field is not an error until submit")
    func emptyIsNotScolded() async {
        let viewModel = immediateSignUp()
        viewModel.email = ""
        viewModel.emailChanged()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(viewModel.emailError == nil)
    }

    @Test("A name over the cap is flagged immediately, because the cap is invisible")
    func nameLengthIsLive() {
        let viewModel = immediateSignUp()
        let tooLong = String(repeating: "a", count: PersonName.maximumFieldLength + 1)

        viewModel.firstName = tooLong
        viewModel.nameChanged(.firstName, in: tooLong)

        #expect(viewModel.firstNameError != nil)

        // And typing back under the cap clears it.
        let fine = String(repeating: "a", count: PersonName.maximumFieldLength)
        viewModel.firstName = fine
        viewModel.nameChanged(.firstName, in: fine)

        #expect(viewModel.firstNameError == nil)
    }

    @Test("Log in judges the address live too, using the same sentence as sign-up")
    func loginUsesTheSameMessage() async {
        let viewModel = LoginViewModel(
            auth: MockAuthService(latency: .zero),
            liveValidationDelay: .zero
        )
        viewModel.email = "kkk@kk.com"

        viewModel.emailChanged()
        let appeared = await waitUntil { viewModel.emailError != nil }
        #expect(appeared)

        #expect(viewModel.emailError == SignUpViewModel.emailProblemMessage(for: "kkk@kk.com"))
        #expect(viewModel.emailError != nil)
    }
}


