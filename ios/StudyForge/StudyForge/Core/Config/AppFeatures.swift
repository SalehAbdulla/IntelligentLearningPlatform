//
//  AppFeatures.swift
//  StudyForge
//
//  Capabilities that are built but switched off.
//
//  WHY A FLAG RATHER THAN A DELETED BUTTON
//  --------------------------------------
//  A control that cannot succeed is not "coming soon", it is a bug the user gets to report. Sign in
//  with Apple is one of these: the code exists, but it needs three things this project does not
//  have yet — the capability in a paid Apple Developer account, server-side verification of the
//  identity token against a raw nonce, and (for testing) an Apple ID on the simulator.
//
//  Until all three exist, the button is not drawn. Flipping this to `true` is the whole release
//  switch; nothing else on the screen changes.
//

import Foundation

enum AppFeatures {

    /// Draw "Sign up with Apple" and its divider on the sign-up and log-in screens.
    ///
    /// **Off for the submission.** Sign in with Apple needs a paid Apple Developer Program
    /// membership to sign the `com.apple.developer.applesignin` entitlement, and this project has
    /// no entitlements file at all — so the button could only ever report that it does not work.
    /// A prominent control that always fails is worse than no control.
    ///
    /// ⚠️ TODO(F01/backend): set to `true` once all three exist:
    ///   1. `com.apple.developer.applesignin` in an entitlements file (Xcode → Signing &
    ///      Capabilities → + Capability → Sign in with Apple) — requires the paid membership.
    ///   2. An Apple **Services ID** and **.p8 key** from the Developer portal.
    ///   3. The Apple provider enabled in Firebase Authentication, with those credentials.
    /// The client half is written and waiting: `SFAppleSignInSection` builds the request and
    /// handles the callback, `LoginViewModel`/`SignUpViewModel.reportAppleSignInUnavailable()`
    /// stand in for the credential exchange until an `AuthService` method exists for it.
    static let signInWithAppleEnabled = false
}
