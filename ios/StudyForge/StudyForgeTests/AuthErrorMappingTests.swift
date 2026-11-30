//
//  AuthErrorMappingTests.swift
//  StudyForgeTests
//
//  Tests that every way sign-in can fail arrives at the user as something specific and
//  actionable, rather than a generic "Something went wrong".
//
//  This is the test file that would have caught the `AppError.from` bug the AI work
//  uncovered, applied to auth. The same mistake is easy to make twice.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Auth error surface")
struct AuthErrorMappingTests {

    @Test("Invalid input maps to the actionable input error")
    func invalidInputMaps() {
        for error in [AuthError.invalidEmail, .emailAlreadyInUse, .missingDisplayName] {
            guard case .authInvalidInput = error.asAppError else {
                Issue.record("\(error) should map to .authInvalidInput")
                return
            }
        }
    }

    @Test("Every input error gives a specific reason, not a generic one")
    func inputErrorsAlwaysCarryAReason() {
        // The weakPassword reason is taken from the REAL validator rather than a
        // hand-written fixture. Writing "too short" here would assert on the test's own
        // string and pass even if production emitted something useless.
        var errors: [AuthError] = [.invalidEmail, .emailAlreadyInUse, .missingDisplayName]
        do {
            try AuthInput.validate(email: "sara@studyforge.test", password: "short")
            Issue.record("expected a weakPassword error from the validator")
        } catch let error as AuthError {
            errors.append(error)
        } catch {
            Issue.record("expected an AuthError, got \(error)")
        }

        for error in errors {
            guard case .authInvalidInput(let reason) = error.asAppError else {
                Issue.record("\(error) should be an input error")
                return
            }
            #expect(reason.count >= 15, "\(error) needs a message that explains the problem")
        }
    }

    @Test("Bad credentials map to a retryable failure, not an input error")
    func wrongCredentialsMapToFailure() {
        // The user's next action is to retry or reset, not to re-read the form — so
        // these must not be grouped with validation problems.
        guard case .authFailed = AuthError.wrongCredentials.asAppError else {
            Issue.record("wrongCredentials should map to .authFailed")
            return
        }
        guard case .authFailed = AuthError.tooManyRequests.asAppError else {
            Issue.record("tooManyRequests should map to .authFailed")
            return
        }
    }

    @Test("Connectivity and permission failures keep their own identity")
    func specialisedErrorsArePreserved() {
        #expect(AuthError.networkUnavailable.asAppError == .offline)
        #expect(AuthError.userDisabled.asAppError == .notPermitted)
    }

    @Test("An unmapped Firebase failure degrades to unknown, never to success")
    func unknownFailuresStayFailures() {
        #expect(AuthError.unknown(underlying: "weird").asAppError == .unknown)
    }

    @Test("Every auth error produces copy a student can read")
    func everyErrorHasUsableCopy() {
        let errors: [AuthError] = [
            .invalidEmail,
            .weakPassword(reason: L10n.authErrorWeakPassword.string),
            .emailAlreadyInUse,
            .wrongCredentials,
            .userDisabled,
            .tooManyRequests,
            .networkUnavailable,
            .methodNotEnabled,
            .missingDisplayName,
            .unknown(underlying: "x"),
        ]

        // WHY NOT A MINIMUM LENGTH
        // ------------------------
        // This used to assert `message.count >= 20`. That was a proxy for "somebody wrote a
        // sentence", and it was safe only while every reason was an English literal inside
        // `Core/Auth`. Now that the reasons come from the catalogue, the same assertion
        // measures how many characters English needs rather than whether the copy is usable:
        // the Arabic `auth.error.nameRequired` is 18 characters and says everything it must.
        // A character count is the wrong invariant — it rejects good Arabic while accepting
        // English padding, and it would fail on any device whose language is not English.
        //
        // The invariants below are language-independent AND stricter about the three
        // failures that actually reach a student:
        //   · empty or whitespace-only copy  -> a banner with nothing in it
        //   · the raw localisation key       -> `NSLocalizedString` returns the key when the
        //                                       entry is missing, and "auth.error.invalidEmail"
        //                                       on screen is the exact bug L10nTests guards
        //   · punctuation only, any script   -> looks like copy, says nothing
        let keys = Set(L10n.allCases.map(\.rawValue))

        func expectUsable(_ text: String, _ what: String, for error: AuthError) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            #expect(!trimmed.isEmpty, "\(error) has an empty \(what)")
            #expect(!keys.contains(text), "\(error) leaks the localisation key as its \(what)")
            #expect(
                text.unicodeScalars.contains { CharacterSet.alphanumerics.contains($0) },
                "\(error) has a \(what) with no letter or digit in any script"
            )
        }

        for error in errors {
            let appError = error.asAppError
            expectUsable(appError.title, "title", for: error)
            expectUsable(appError.message, "message", for: error)
            // English-only jargon guard, kept from before: the word "Error" must never reach a
            // student. It cannot fire in another language, which is why it is not the only check.
            #expect(!appError.message.contains("Error"), "\(error) must not leak the word 'Error'")
        }
    }

    @Test("A raw AuthError reaching AppError.from is translated, not degraded to unknown")
    func authErrorSurvivesTheGenericMapping() {
        // The same regression class as the AI error bug: without this branch the
        // sign-in screen would say "Something went wrong" and lose the reason.
        #expect(AppError.from(AuthError.networkUnavailable) == .offline)
        #expect(AppError.from(AuthError.userDisabled) == .notPermitted)
        #expect(AppError.from(AuthError.invalidEmail) != .unknown)
    }

    // MARK: - D1 · the reasons come from the catalogue

    /// The reason carried by either auth failure case, or `nil` for the cases that
    /// carry no reason of their own (`.offline`, `.notPermitted`, `.unknown`).
    private func reason(of error: AuthError) -> String? {
        switch error.asAppError {
        case .authInvalidInput(let reason), .authFailed(let reason): reason
        default: nil
        }
    }

    @Test("Every reason is the catalogue's copy, not an English literal")
    func reasonsComeFromTheCatalogue() {
        // Before D1 these were six literals inside `AuthError.asAppError`, so an Arabic
        // user read an English sentence. Equality with `L10n` is the regression guard:
        // re-introducing a literal fails here even though the sentence still "reads fine".
        #expect(reason(of: .invalidEmail) == L10n.authErrorInvalidEmail.string)
        #expect(reason(of: .missingDisplayName) == L10n.authErrorNameRequired.string)
        #expect(reason(of: .emailAlreadyInUse) == L10n.authErrorEmailInUse.string)
        #expect(reason(of: .wrongCredentials) == L10n.authErrorWrongCredentials.string)
        #expect(reason(of: .tooManyRequests) == L10n.authErrorTooManyAttempts.string)
    }

    @Test("D1 cannot silently regress to the English literals it removed")
    func reasonsAreNotTheFormerLiterals() {
        // WHY THIS EXISTS ALONGSIDE THE EQUALITY TEST
        // -------------------------------------------
        // `reasonsComeFromTheCatalogue` compares the reason with `L10n.…string` — but on an
        // ENGLISH run a re-hardcoded English sentence is byte-identical to the English
        // catalogue value, so that test alone cannot see the regression coming back.
        // These are the exact sentences D1 deleted; naming them makes undoing D1 fail in the
        // same language it was written in.
        let former: [(AuthError, String)] = [
            (.invalidEmail, "That doesn't look like an email address."),
            (.missingDisplayName, "Please enter your name so your tutor can identify you."),
            (.emailAlreadyInUse, "An account already exists for that email. Try signing in instead."),
            (.wrongCredentials, "We couldn't find an account with those details."),
            (.tooManyRequests, "Too many attempts. Please wait a few minutes and try again."),
        ]

        for (error, literal) in former {
            #expect(reason(of: error) != literal,
                    "\(error) has regressed to the English literal D1 removed")
        }
    }

    @Test("The weak-password sentence is built from the rule that enforces it")
    func weakPasswordReasonUsesTheRealMinimum() {
        // Taken from the REAL validator, not a fixture: a sentence that says "8" while
        // `AuthInput.minimumPasswordLength` moved to 10 would pass a hand-written test.
        var validatorReason: String?
        do {
            try AuthInput.validate(email: "sara@studyforge.test", password: "short")
            Issue.record("expected a weakPassword error from the validator")
        } catch let error as AuthError {
            validatorReason = reason(of: error)
        } catch {
            Issue.record("expected an AuthError, got \(error)")
        }

        let expected = L10n.authErrorPasswordTooShort.string(AuthInput.minimumPasswordLength)
        #expect(validatorReason == expected)
        #expect(validatorReason?.contains("\(AuthInput.minimumPasswordLength)") == true,
                "the sentence must state the minimum the validator actually applies")
    }

    @Test("A provider weak-password reason travels through the mapping unchanged")
    func providerWeakPasswordReasonPassesThrough() {
        // LIMIT, stated so the name does not over-promise: this does NOT exercise the
        // producer. `FirebaseAuthService` maps `AuthErrorCode.weakPassword` to
        // `.weakPassword(reason: L10n.authErrorWeakPassword.string)`, but reaching that
        // function would mean linking Firebase into the test bundle, and docs/09 D23
        // deliberately keeps the suite hermetic (no vendor SDK, no network).
        //
        // So this asserts the half that IS reachable from here: whatever reason the producer
        // supplies reaches the banner verbatim, and it still lands in the fixable-input
        // bucket rather than the retry bucket. The producer half is guarded by the absence of
        // the former literal in shipped source and by the catalogue gate on the key.
        let supplied = L10n.authErrorWeakPassword.string

        guard case .authInvalidInput(let carried) = AuthError.weakPassword(reason: supplied).asAppError else {
            Issue.record("a weak password must map to .authInvalidInput, not a retryable failure")
            return
        }
        #expect(carried == supplied)
    }

    @Test("The wrong-credentials copy never hints that an address is unregistered")
    func wrongCredentialsCopyStaysNeutral() {
        // Account-enumeration protection is behavioural (unknown account and wrong
        // password are the same error) AND textual: copy that says "no account found"
        // leaks the same fact the merged error exists to hide.
        let message = L10n.authErrorWrongCredentials.string.lowercased()
        for hint in ["no account", "not found", "doesn't exist", "unregistered", "unknown email"] {
            #expect(!message.contains(hint), "the copy must not hint at account existence: '\(hint)'")
        }
    }
}
