//
//  AuthService.swift
//  StudyForge
//
//  The authentication contract. Firebase is an implementation detail behind it, which
//  is what lets every screen be built, previewed and tested without a Firebase project.
//
//  DEPENDENCY DIRECTION
//  --------------------
//  Nothing above this file imports Firebase. `FirebaseAuthService` is the only place
//  that does, so replacing or mocking auth touches exactly one type.
//

import Foundation

// MARK: - State

/// The authentication state machine. `unknown` is a real state, not a placeholder:
/// Firebase resolves the persisted session asynchronously, and treating "not yet
/// answered" as "signed out" is what causes the classic sign-in flash on launch.
enum AuthState: Sendable, Equatable {
    case unknown
    case signedOut
    case signedIn(UserSession)

    var session: UserSession? {
        if case .signedIn(let session) = self { return session }
        return nil
    }

    /// True once the first answer has arrived, whatever it was.
    var isResolved: Bool { self != .unknown }
}

// MARK: - Errors

/// Authentication failures, in the app's own vocabulary.
enum AuthError: Error, Equatable {

    case invalidEmail
    case weakPassword(reason: String)
    case emailAlreadyInUse

    /// Deliberately covers BOTH "no such account" and "wrong password".
    ///
    /// Firebase merges these, and we keep them merged on purpose: distinguishing them
    /// would let anyone test whether a given student's email is registered, which for a
    /// university app leaks who is enrolled. The cost is a slightly less specific
    /// message, which is the right trade.
    case wrongCredentials

    case userDisabled
    case tooManyRequests
    case networkUnavailable
    /// The sign-in method is not enabled in the project (e.g. Email/Password, Apple).
    case methodNotEnabled
    case missingDisplayName

    /// A half of a person's name that cannot be stored, with the sentence that says why.
    ///
    /// Carries its message rather than enumerating a case per rule: the reachable failures are
    /// "empty", "too long" and "contains something that is not a name character", and a form
    /// needs one sentence per field, not three error types per field.
    case invalidName(reason: String)

    /// The address is well-formed, but its DOMAIN cannot belong to a real person or
    /// organisation — `ggg@gg.com`, `a@b.co`, `user@mailinator.com`.
    ///
    /// Kept separate from `invalidEmail` because the fix is different and so is the sentence:
    /// "check the part after @" is actionable, "that doesn't look like an email address" is not,
    /// when the address the student typed does look like one.
    case implausibleEmailDomain
    case unknown(underlying: String)

    /// Maps to the app's single user-facing error type so no screen sees a raw
    /// `AuthError` or a Firebase code (docs/04 §8).
    var asAppError: AppError {
        switch self {
        case .invalidEmail:
            .authInvalidInput(reason: "That doesn't look like an email address.")
        case .weakPassword(let reason):
            .authInvalidInput(reason: reason)
        case .missingDisplayName:
            .authInvalidInput(reason: "Please enter your name so your tutor can identify you.")
        case .invalidName(let reason):
            .authInvalidInput(reason: reason)
        case .implausibleEmailDomain:
            .authInvalidInput(
                reason: "Check the part after @: that domain doesn't look like a real one."
            )
        case .emailAlreadyInUse:
            .authInvalidInput(reason: "An account already exists for that email. Try signing in instead.")
        case .wrongCredentials:
            .authFailed(reason: "We couldn't find an account with those details.")
        case .userDisabled:
            .notPermitted
        case .tooManyRequests:
            .authFailed(reason: "Too many attempts. Please wait a few minutes and try again.")
        case .networkUnavailable:
            .offline
        case .methodNotEnabled:
            .server(reference: "auth-method-disabled")
        case .unknown:
            .unknown
        }
    }
}

// MARK: - The contract

/// An authentication provider.
///
/// Conformers are `Sendable` because sign-in work runs off the main actor; only the
/// resulting state hops back.
protocol AuthService: Sendable {

    /// Emits the current state immediately, then every subsequent change.
    ///
    /// A stream rather than a callback so that a view model cannot leak a closure into
    /// a longer-lived object — the subscription's lifetime stays explicit.
    func stateChanges() -> AsyncStream<AuthState>

    /// The current session, or `nil`. Synchronous because callers already hold the
    /// stream's latest value; this is for one-off reads.
    func currentSession() -> UserSession?

    @discardableResult
    func signUp(
        email: String,
        password: String,
        name: PersonName,
        requestedRole: AppRole
    ) async throws -> UserSession

    @discardableResult
    func signIn(email: String, password: String) async throws -> UserSession

    func signOut() async throws

    /// Why the session most recently ended, or `nil` if it has not.
    ///
    /// Exists so the signed-out screens can say "your session expired" instead of reciting a log-out
    /// they did not perform. Firebase reports both the same way — see `SessionEndTracker`.
    var sessionEndReason: SessionEndReason? { get }

    /// Changes the signed-in user's display name.
    ///
    /// WHY THIS IS AN AUTH CONCERN AND NOT A PROFILE ONE
    /// ------------------------------------------------
    /// `UserSession.displayName` is read from the Auth record (`user.displayName`), so a name
    /// written only to `users/{uid}` would leave every screen showing the old name until the
    /// next token happened to refresh. This updates the Auth record — the source of truth —
    /// and re-emits auth state, so the session and everything reading it update at once. The
    /// Firestore field is written in the same call, because a tutor roster reads the document
    /// and must not disagree with what the student sees.
    ///
    /// - Parameter displayName: the new name. Surrounding whitespace is trimmed, and an empty
    ///   result is rejected rather than saved.
    /// - Throws: `AuthError.missingDisplayName` if the name is blank.
    /// - Throws: `AuthError.wrongCredentials` if nobody is signed in — there is no record to
    ///   rename.
    func updateDisplayName(_ displayName: String) async throws

    /// Sends a reset email. Deliberately does NOT report whether the address exists —
    /// see `AuthError.wrongCredentials`.
    func sendPasswordReset(to email: String) async throws

    /// Sends the email-verification message to the currently signed-in user.
    ///
    /// Called when a user arrives on A06 (through `EmailVerificationViewModel
    /// .autoSendIfNeeded()`), because neither `signIn` nor `signUp` asks the provider for
    /// one — the screen's "We sent a verification link" promise would otherwise be false.
    /// The screen and the resend button both go through the same rate limiter.
    ///
    /// - Throws: `AuthError.tooManyRequests` if Firebase's rate limiter rejects it. A
    ///   caller MUST surface that distinctly rather than retrying, because the limiter
    ///   makes repeated attempts worse, not better.
    /// - Throws: `AuthError.wrongCredentials` if nobody is signed in — there is no
    ///   address to send to.
    func sendEmailVerification() async throws

    /// Reloads the user from the provider and re-emits auth state.
    ///
    /// WHY THIS EXISTS
    /// `emailVerified` flips **server-side**, when the user clicks a link in their inbox —
    /// something this process cannot observe. Without an explicit reload the app would
    /// keep showing A06 to a user who has already verified, until the token happened to
    /// refresh on its own.
    ///
    /// - Returns: the refreshed session, or `nil` if reloading found nobody signed in.
    /// - Note: the resulting state is also emitted on `stateChanges()`, so `RootView`
    ///   routes onward without the caller having to pass the result anywhere.
    @discardableResult
    func refreshSession() async throws -> UserSession?
}

// MARK: - Shared input validation

/// Credential rules, shared by every `AuthService`.
///
/// A separate type rather than a protocol extension, for two reasons:
///  · static members declared in a protocol extension cannot be called on the
///    existential metatype, so `AuthService.validate(...)` does not compile;
///  · validation is not part of the SERVICE contract — it is an input rule that the
///    real service and the mock both happen to share, which is exactly what keeps them
///    from drifting apart.
enum AuthInput {

    /// Minimum password length.
    ///
    /// Firebase accepts 6; we require 8. A client rule stricter than the server's is
    /// safe — the server would accept it anyway — and is the difference between an
    /// assessed security posture and a passed-through default.
    static let minimumPasswordLength = 8

    /// A ceiling, not a style rule.
    ///
    /// Firebase rejects passwords at roughly 4096 bytes, but the failure arrives as a generic server
    /// error after a round trip. Capping here turns a pasted megabyte — a real paste accident, not a
    /// hypothetical — into an immediate, local sentence instead.
    static let maximumPasswordLength = 1024

    /// Validates input before any network call.
    ///
    /// Checking locally gives the user an instant answer instead of a round trip that
    /// was always going to fail.
    static func validate(email: String, password: String) throws {
        switch emailProblem(email) {
        case nil:
            break
        case .malformed?:
            throw AuthError.invalidEmail
        case .domainLooksInvented?:
            throw AuthError.implausibleEmailDomain
        }

        guard password.count >= minimumPasswordLength else {
            throw AuthError.weakPassword(
                reason: "Use at least \(minimumPasswordLength) characters so your account stays secure."
            )
        }

        guard password.count <= maximumPasswordLength else {
            throw AuthError.weakPassword(
                reason: "That password is very long. Keep it under \(maximumPasswordLength) characters."
            )
        }
    }

    /// Structural and domain check. `true` when `emailProblem(_:)` finds nothing.
    static func isPlausibleEmail(_ email: String) -> Bool {
        emailProblem(email) == nil
    }

    /// Why an address was refused, when it was.
    ///
    /// Two kinds, because they need different sentences: a MALFORMED address is a typo in what
    /// was typed, while a well-formed address on an impossible domain (`ggg@gg.com`) is a
    /// placeholder somebody meant to replace.
    enum EmailProblem: Sendable, Equatable {
        case malformed
        case domainLooksInvented
    }

    /// Domain suffixes that are TWO labels long.
    ///
    /// The detail a naive validator gets wrong. In `student@university.ac.uk` the label that
    /// belongs to the institution is `university`, not `ac` — so a rule like "the part before the
    /// dot must be 3+ characters" would reject every `.ac.uk`, `.co.uk` and `.com.au` address
    /// while happily accepting `ggg@gg.com`. The registrable label is the third from the end for
    /// these suffixes and the second for everything else.
    ///
    /// Not a full Public Suffix List: a curated subset covering what a cohort types. A missing
    /// entry only means the looser rule applies, never a false rejection.
    private static let twoLabelSuffixes: Set<String> = [
        "co.uk", "ac.uk", "org.uk", "gov.uk", "net.uk", "sch.uk",
        "com.au", "net.au", "org.au", "edu.au",
        "co.nz", "co.za", "co.in", "co.jp", "or.jp", "ne.jp", "ac.jp",
        "com.br", "com.mx", "com.tr", "com.sa", "com.bh", "com.ae", "co.ae",
        "edu.sa", "edu.bh", "com.kw", "com.qa", "com.om", "com.eg", "com.jo",
        "com.sg", "com.hk", "com.my", "com.pk", "com.ng", "com.ph",
    ]

    /// Real domains whose registrable label is shorter than three characters.
    ///
    /// The length rule is what refuses `gg.com`, and it would also refuse these. Listed by name
    /// rather than weakening the rule: a two-letter domain is overwhelmingly a placeholder, and
    /// the handful that are real are known.
    private static let shortDomainAllowlist: Set<String> = [
        "x.com", "me.com", "qq.com", "fb.com", "aa.com",
    ]

    /// Throwaway-mail providers. Refused, not warned about: an account created here cannot be
    /// verified later and cannot be contacted by a tutor.
    private static let disposableDomains: Set<String> = [
        "mailinator.com", "guerrillamail.com", "sharklasers.com", "10minutemail.com",
        "temp-mail.org", "tempmail.com", "throwawaymail.com", "yopmail.com",
        "dispostable.com", "getnada.com", "maildrop.cc", "trashmail.com",
    ]

    /// Shortest registrable label accepted: `ggg@gg.com` is refused, `ggg@ggg.com` is not.
    private static let minimumRegistrableLabelLength = 3

    /// Returns `nil` for an acceptable address, or the problem with it.
    ///
    /// Runs before any network call, so a typo gets an instant answer. Shared by the mock and the
    /// real service — which is what stops the mock accepting input production would reject.
    static func emailProblem(_ rawEmail: String) -> EmailProblem? {
        let email = rawEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // 254 is the RFC 5321 maximum total length; 64 is the local-part maximum.
        guard !email.isEmpty, email.count <= 254 else { return .malformed }
        guard !email.contains(where: \.isWhitespace) else { return .malformed }

        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return .malformed }

        let local = String(parts[0])
        let domain = String(parts[1])

        guard !local.isEmpty, local.count <= 64 else { return .malformed }
        // A dot at either end, or two in a row, is never valid — and it is the shape of the
        // copy-paste accidents that end in a bounce.
        guard !local.hasPrefix("."), !local.hasSuffix("."), !local.contains("..") else {
            return .malformed
        }
        guard local.allSatisfy({ $0.isLetter || $0.isNumber || Self.localPartCharacters.contains($0) })
        else { return .malformed }

        let labels = domain.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard labels.count >= 2 else { return .malformed }

        for label in labels {
            guard (1...63).contains(label.count) else { return .malformed }
            guard !label.hasPrefix("-"), !label.hasSuffix("-") else { return .malformed }
            guard label.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" }) else {
                return .malformed
            }
        }

        guard let tld = labels.last, tld.count >= 2, tld.allSatisfy(\.isLetter) else {
            return .malformed
        }

        if Self.disposableDomains.contains(domain) { return .domainLooksInvented }

        // A `co.uk` / `ac.uk` / `edu.au` suffix is a CONTROLLED registry: a domain under it is
        // real by construction, and its own label may legitimately be short (`ox.ac.uk`,
        // `cs.ox.ac.uk`). Applying the length rule here would refuse Oxford to catch `gg.com`.
        let suffixIsTwoLabels = labels.count >= 3
            && Self.twoLabelSuffixes.contains(labels.suffix(2).joined(separator: "."))
        if suffixIsTwoLabels { return nil }

        let registrable = labels[labels.count - 2]

        if Self.shortDomainAllowlist.contains(domain) { return nil }

        guard registrable.count >= Self.minimumRegistrableLabelLength,
              registrable.contains(where: \.isLetter)
        else { return .domainLooksInvented }

        return nil
    }

    /// The non-alphanumeric characters RFC 5322 §3.2.3 allows unquoted in the local part.
    private static let localPartCharacters = Set("!#$%&'*+/=?^_`{|}~-.")
}

// MARK: - Convenience

extension AuthService {

    /// Registration with no stated role.
    ///
    /// An overload rather than a default argument: protocol requirements cannot carry default
    /// values, and most call sites — tests, previews, fixtures — genuinely mean "the ordinary
    /// student case". Only the sign-up form asks.
    func signUp(email: String, password: String, name: PersonName) async throws -> UserSession {
        try await signUp(email: email, password: password, name: name, requestedRole: .student)
    }
}

extension AuthService {

    /// A provider that cannot tell an expiry from a log-out reports nothing, rather than guessing.
    ///
    /// Guessing is the failure mode that matters: a wrong "your session expired" on every ordinary
    /// log-out would teach students to distrust the one message that is supposed to mean something.
    var sessionEndReason: SessionEndReason? { nil }
}


