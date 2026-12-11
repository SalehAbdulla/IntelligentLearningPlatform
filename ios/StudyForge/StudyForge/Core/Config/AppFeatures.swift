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
    /// Turned **on** at the owner's request so the option is visible in the app and in the
    /// submission build. It is not functional yet: with no capability and no verification
    /// endpoint, tapping it reports "not available yet" rather than signing anyone in.
    ///
    /// ⚠️ TODO(F01/backend): it becomes real once (1) `com.apple.developer.applesignin` is in an
    /// entitlements file, (2) an endpoint verifies the identity token against the raw nonce, and
    /// (3) the Apple provider is enabled in the Firebase console. Set this to `false` again if the
    /// submission should not show a control that cannot complete.
    static let signInWithAppleEnabled = true
}
