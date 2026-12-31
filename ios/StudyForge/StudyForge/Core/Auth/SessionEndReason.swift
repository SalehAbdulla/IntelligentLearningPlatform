//
//  SessionEndReason.swift
//  StudyForge
//
//  F01 — telling an expired session apart from a chosen log-out, and the sign-in screen's notice.
//
//  WHY THE REASON IS RECORDED ON OUR SIDE
//  --------------------------------------
//  Firebase reports both the same way: the user becomes `nil` and the state stream emits `.signedOut`.
//  A revoked token, a disabled account and a student tapping *Log out* are one event to the SDK, and
//  that is fine for Firebase but not for the person holding the phone, who is owed different
//  sentences — "your session expired" is alarming, "you logged out" is not.
//
//  So the app records the difference: it knows when IT ended a session (it is the one calling
//  `signOut()`), and anything else that ends while a session is held was ended by the server.
//
//  THE CASE THIS GETS WRONG, HONESTLY
//  ----------------------------------
//  A launch where the saved token had ALREADY expired looks like a fresh signed-out launch: the
//  listener's first emission is `nil`, and nothing on the device records that a session existed. A
//  guess there would also fire on every first-run install, so it is not guessed at. The notice
//  therefore appears when a session ends WHILE the app holds one — revoked mid-use, disabled by an
//  admin, or expiring across a foreground — which is the case a student is actually confused by.
//

import Foundation

/// Why a session ended.
enum SessionEndReason: String, Sendable, Equatable {

    /// The student chose to log out.
    case signedOut

    /// The session ended without the student asking.
    case expired
}

/// Records why the current session ended.
final class SessionEndTracker: @unchecked Sendable {

    private let lock = NSLock()
    private var endedByUser = false
    private var hadSession = false
    private var lastEnd: SessionEndReason?

    /// - Parameter startsSignedIn: `true` when the auth layer already knows it holds a session.
    init(startsSignedIn: Bool = false) {
        self.hadSession = startsSignedIn
    }

    /// Called by the app immediately before it ends the session itself.
    func willEndByUser() {
        lock.withLock { endedByUser = true }
    }

    /// Called whenever the auth stream reports a session.
    func didSignIn() {
        lock.withLock {
            hadSession = true
            endedByUser = false
            // A new session makes the previous end irrelevant: a stale notice must not survive a login.
            lastEnd = nil
        }
    }

    /// Called when the auth stream reports no session.
    func didEnd() {
        lock.withLock {
            // Never held one this launch: a first-run install, not an expiry.
            guard hadSession else { return }
            hadSession = false
            lastEnd = endedByUser ? .signedOut : .expired
            endedByUser = false
        }
    }

    var reason: SessionEndReason? {
        lock.withLock { lastEnd }
    }
}
