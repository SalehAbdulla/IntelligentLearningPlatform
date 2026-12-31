//
//  EmailVerificationViewModel.swift
//  StudyForge
//
//  Presentation logic for A06 (`06_SignUp_OTP_Verify_{M1}` as designed).
//
//  WHY A RESEND COOLDOWN IS NOT OPTIONAL
//  ------------------------------------
//  Firebase rate-limits verification emails, and the limiter counts ATTEMPTS — not
//  successes. A user who taps "Resend" three times in a row does not get three emails;
//  they get one email and then a `tooManyRequests` failure, which reads as the app being
//  broken at the exact moment they are already frustrated. A visible countdown turns an
//  invisible server-side limit into an expectation the user can see, and it prevents the
//  failure rather than explaining it afterwards.
//
//  WHY CHECKING IS EXPLICIT
//  ------------------------
//  Verification happens in the user's mail client, which this process cannot observe.
//  There is no callback and no notification — the app has to ASK. That is the entire
//  reason the "I've verified — continue" button exists rather than the screen advancing on
//  its own.
//

import Foundation
import Synchronization

@MainActor
@Observable
final class EmailVerificationViewModel {

    /// The address the link was sent to. Shown so a typo is visible rather than mysterious.
    let email: String

    private(set) var isSending = false
    private(set) var isChecking = false
    private(set) var error: AppError?

    /// True briefly after a successful send, to confirm it happened.
    private(set) var didSend = false

    /// True when `checkVerification` came back still-unverified, so the screen can say so
    /// instead of appearing to do nothing.
    private(set) var isStillUnverified = false

    /// Seconds remaining before another send is allowed. Zero means allowed.
    private(set) var resendSecondsRemaining = 0

    /// Whether the screen has already tried to send the verification email on arrival.
    ///
    /// WHY THIS EXISTS
    /// ---------------
    /// A06's copy says "We sent a verification link…" the moment it appears, but the
    /// provider only sends on request. Sign-in and sign-up never call
    /// `sendEmailVerification()`, so reaching the screen used to display that sentence
    /// for an email nobody had sent. `autoSendIfNeeded()` is the send that makes the
    /// sentence true; this latch keeps it to ONE attempt per screen lifetime, so a SwiftUI
    /// re-render (or the `.task` re-running after a state change) cannot burn through
    /// Firebase's rate limiter with repeat sends.
    private var didAutoSend = false

    private let auth: any AuthService
    private let cooldownSeconds: Int

    /// The countdown task.
    ///
    /// Held behind a `Mutex` and marked `nonisolated` so `deinit` — which is NOT
    /// main-actor isolated — can cancel it. A plain `@MainActor var` cannot be touched
    /// from `deinit` under strict concurrency, and without the cancel a ticking task keeps
    /// its view model alive for the length of the countdown. Same pattern as
    /// `AppContainer.authObservation`.
    private nonisolated let cooldownTask = Mutex<Task<Void, Never>?>(nil)

    /// - Parameter cooldownSeconds: injectable so a test does not have to wait a minute to
    ///   exercise the countdown. Production uses the default.
    init(
        auth: any AuthService,
        email: String,
        cooldownSeconds: Int = 60
    ) {
        self.auth = auth
        self.email = email
        self.cooldownSeconds = cooldownSeconds
    }

    // MARK: Derived state

    var canResend: Bool { resendSecondsRemaining == 0 && !isSending }

    /// The resend button's label: the action, or the countdown that replaces it.
    var resendTitle: String {
        resendSecondsRemaining > 0
            ? L10n.verifyResendIn.string(resendSecondsRemaining)
            : L10n.verifyResend.string
    }

    var isCheckingEnabled: Bool { !isChecking && !isSending }

    // MARK: Actions

    /// Sends the verification email the first time the screen appears.
    ///
    /// A06's heading says "We sent a verification link to …". Nothing upstream — neither
    /// `signIn` nor `signUp` — asks Firebase to send one, and the resend button is the
    /// only other caller, so without this the sentence was a lie for anyone who reached
    /// the screen by signing in: no email was in flight and none had ever been sent.
    ///
    /// Idempotent per screen lifetime: the `.task` that drives it can re-run on a state
    /// change, and a second send would both duplicate the message and spend one of
    /// Firebase's rate-limit attempts.
    func autoSendIfNeeded() async {
        guard !didAutoSend else { return }
        didAutoSend = true
        await sendVerification()
    }

    func sendVerification() async {
        guard canResend else { return }

        isSending = true
        error = nil
        didSend = false
        isStillUnverified = false
        defer { isSending = false }

        do {
            try await auth.sendEmailVerification()
            didSend = true
            startCooldown()
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Asks the provider whether verification has happened yet.
    ///
    /// On success the refreshed session is emitted on the auth stream and `RootView` routes
    /// onward by itself — this method deliberately does not navigate.
    func checkVerification() async {
        guard isCheckingEnabled else { return }

        isChecking = true
        error = nil
        didSend = false
        isStillUnverified = false
        defer { isChecking = false }

        do {
            let session = try await auth.refreshSession()
            // `!= true` rather than `== false`: a nil session means signed out, which is a
            // different situation but not an error to report here.
            if session?.isEmailVerified != true {
                isStillUnverified = true
            }
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Signs out so the user can sign up again with a corrected address.
    ///
    /// The alternative — leaving them stranded on a verification screen for an address
    /// they mistyped — is the worst outcome of this whole flow.
    func signOut() async {
        try? await auth.signOut()
    }

    // MARK: Cooldown

    private func startCooldown() {
        cooldownTask.withLock { $0?.cancel() }
        resendSecondsRemaining = cooldownSeconds

        let task = Task { [weak self] in
            while true {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self else { return }
                if self.tickCountdown() { return }
            }
        }
        cooldownTask.withLock { $0 = task }
    }

    /// Advances the countdown by one second, and reports whether it has now finished.
    ///
    /// The ticker above calls exactly this, so the countdown has **one** definition rather
    /// than one in the loop and one in the test.
    ///
    /// WHY THIS IS A METHOD RATHER THAN CODE INSIDE THE TICKER
    /// The test for this behaviour used to wait on wall-clock time — first a fixed 2500 ms
    /// against a 2000 ms cooldown, then a 20 s poll for the condition. On a loaded CI runner
    /// the second version failed with the countdown **still reading "2 seconds" after 66 s**:
    /// the ticker's `@MainActor` continuation did not get a turn, so nothing ever decremented.
    /// The same commit passed one CI run and failed another, which is the whole problem — a
    /// test that waits for the scheduler to be kind is measuring the runner, not the countdown.
    /// Driving this directly asserts the same logic and finishes in microseconds.
    ///
    /// - Returns: `true` when the countdown has reached zero, so the ticker can stop.
    @discardableResult
    func tickCountdown() -> Bool {
        if resendSecondsRemaining <= 1 {
            resendSecondsRemaining = 0
            return true
        }
        resendSecondsRemaining -= 1
        return false
    }

    deinit {
        // A ticking task outliving its view model would keep a reference alive for the
        // length of the countdown.
        cooldownTask.withLock { $0?.cancel() }
    }
}
