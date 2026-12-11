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

    /// Draw "Sign up with Apple" and its divider on the sign-up screen.
    ///
    /// ⚠️ TODO(F01/backend): set to `true` once (1) `com.apple.developer.applesignin` is in an
    /// entitlements file, (2) an endpoint verifies the identity token against the raw nonce, and
    /// (3) the Apple provider is enabled in the Firebase console. See `SignUpViewModel
    /// .reportAppleSignInUnavailable()` for the stub that runs until then.
    static let signInWithAppleEnabled = false
}
