//
//  SignUpViewModel.swift
//  StudyForge
//
//  Presentation logic for A05 (`05_SignUp_Email_{M1}`).
//
//  DEVIATION FROM THE DESIGN — READ THIS
//  -------------------------------------
//  docs/02/03 describe the sign-up sequence as:
//      … → Sign up email → **OTP verify** → Role select → Profile wizard → Role home
//
//  Firebase email/password authentication has no OTP step. It sends a **link**, not a
//  6-digit code. A real OTP would mean phone auth (SMS, per-message cost, and a Billable
//  dependency) or a custom code service on Cloud Functions (Blaze — we are deliberately
//  on Spark, see D24).
//
//  So F01 aims at the same GOAL — "get a *verified* user onto the correct role home" —
//  through email verification instead. That is a real mechanism, it is free, and it
//  genuinely verifies possession of the address. Screen A06 is therefore re-specified as
//  a verification *status* screen rather than a code-entry screen, and the design docs
//  should be updated to match rather than left contradicting the app.
//

import Foundation

@MainActor
@Observable
final class SignUpViewModel {

    enum Field: Hashable {
        case firstName
        case lastName
        case email
        case password
    }

    // MARK: Bound state

    /// The name is two fields as of Sprint 2. `displayName` is composed from them by
    /// `PersonName`, so every screen that reads a display name is untouched.
    var firstName = ""
    var lastName = ""
    var email = ""
    var password = ""

    /// What the applicant says they are.
    ///
    /// Chosen first, before any details, because it decides what the rest of onboarding asks for.
    /// It is a *request*: `signUp` records it in `users/{uid}.requestedRole`, while the real role
    /// stays `student` until a trusted server sets the custom claim. See `FirebaseAuthService
    /// .writeUserProfile`.
    var requestedRole: AppRole = .student

    // MARK: Derived state

    private(set) var isSubmitting = false
    private(set) var error: AppError?
    private(set) var fieldErrors: [Field: String] = [:]

    private let auth: any AuthService

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: Live feedback

    var firstNameError: String? { fieldErrors[.firstName] }
    var lastNameError: String? { fieldErrors[.lastName] }
    var emailError: String? { fieldErrors[.email] }
    var passwordError: String? { fieldErrors[.password] }

    /// Live strength band. Deliberately recomputed from the current password rather than
    /// stored, so it cannot fall out of step with the text in the field.
    var passwordStrength: PasswordStrength { PasswordEvaluator.strength(of: password) }

    /// The live rule checklist. Always all three, with satisfied flags — a list that
    /// grows as you type is harder to read than one that ticks off.
    var passwordRules: [PasswordRule] { PasswordEvaluator.rules(for: password) }

    var isSubmitEnabled: Bool { !isSubmitting && isFormValid }

    /// Whether every rule that can be checked without the network is satisfied.
    ///
    /// This drives the disabled state of the button. It is deliberately the *same* checks
    /// `submit()` runs before it touches the network, so a button that is enabled can never
    /// fail on a rule the form could have told you about beforehand.
    var isFormValid: Bool {
        PersonName.problem(in: firstName, field: .firstName) == nil
            && PersonName.problem(in: lastName, field: .lastName) == nil
            && AuthInput.emailProblem(email) == nil
            && password.count >= AuthInput.minimumPasswordLength
    }

    // MARK: Actions

    /// Reports that Apple sign-in is not wired up yet.
    ///
    /// TODO(F01/backend): replace with the real Apple credential exchange. Until the Firebase
    /// Apple provider and a nonce-issuing endpoint exist, tapping Apple must not silently do
    /// nothing — a button that appears to work and does not is indistinguishable from a bug.
    func reportAppleSignInUnavailable() {
        // `.authFailed` rather than a new case: the banner already has a Retry affordance and an
        // `authFailed` reason is exactly "this path did not sign you in, here is why".
        error = .authFailed(reason: L10n.appleSignInUnavailable.string)
    }

    func didEdit(_ field: Field) {
        guard fieldErrors[field] != nil else { return }
        fieldErrors[field] = nil
    }

    func submit() async {
        guard !isSubmitting else { return }

        error = nil
        fieldErrors = [:]

        // Both halves are checked here, and BOTH messages are set at once when both are wrong:
        // reporting one empty field at a time makes the student submit twice to learn twice.
        if let problem = PersonName.problem(in: firstName, field: .firstName) {
            fieldErrors[.firstName] = problem
        }
        if let problem = PersonName.problem(in: lastName, field: .lastName) {
            fieldErrors[.lastName] = problem
        }
        guard fieldErrors.isEmpty else { return }

        do {
            try AuthInput.validate(email: email, password: password)
        } catch let authError as AuthError {
            route(authError)
            return
        } catch {
            self.error = AppError.from(error)
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            _ = try await auth.signUp(
                email: email,
                password: password,
                name: PersonName(
                    firstName: PersonName.normalise(firstName),
                    lastName: PersonName.normalise(lastName)
                ),
                requestedRole: requestedRole
            )
            // Success flips auth state; the router takes over from here.
        } catch let authError as AuthError {
            route(authError)
        } catch {
            self.error = AppError.from(error)
        }
    }

    // MARK: Error routing

    private func route(_ authError: AuthError) {
        switch authError {
        case .invalidName(let reason):
            // The service re-validates what the form already checked, so reaching here means the
            // two disagreed. Show it on the name fields rather than the banner: whichever half is
            // wrong, that is where the student has to type.
            fieldErrors[.firstName] = reason
        case .invalidEmail, .emailAlreadyInUse:
            // `emailAlreadyInUse` belongs on the email field: the fix is to change the
            // address or go and log in, both of which are decisions about that field.
            fieldErrors[.email] = authError.asAppError.message
        case .implausibleEmailDomain:
            // Well-formed but impossible domain. It is still the email field's problem — the
            // message just points at the half that is wrong.
            fieldErrors[.email] = authError.asAppError.message
        case .weakPassword:
            fieldErrors[.password] = authError.asAppError.message
        default:
            error = authError.asAppError
        }
    }
}
