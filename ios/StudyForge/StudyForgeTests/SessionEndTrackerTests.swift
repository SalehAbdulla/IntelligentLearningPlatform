//
//  SessionEndTrackerTests.swift
//  StudyForgeTests
//
//  F01 — why the session ended. The bug these guard against is the banner crying wolf: telling a
//  student "your session expired" when they logged out on purpose teaches them to distrust the one
//  message that is supposed to mean something.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Session end reason")
struct SessionEndTrackerTests {

    @Test("Logging out on purpose is recorded as a log-out")
    func userInitiated() {
        let tracker = SessionEndTracker()
        tracker.didSignIn()

        tracker.willEndByUser()
        tracker.didEnd()

        #expect(tracker.reason == .signedOut)
    }

    @Test("A session that ends by itself is recorded as expired")
    func externalEndIsExpiry() {
        let tracker = SessionEndTracker()
        tracker.didSignIn()

        // No `willEndByUser`: the server revoked the token while the app held a session.
        tracker.didEnd()

        #expect(tracker.reason == .expired)
    }

    @Test("A launch with no session is not an expiry")
    func noSessionIsNotExpiry() {
        let tracker = SessionEndTracker()

        // The listener's first emission on a fresh install is `nil`. Reporting that as an expiry would
        // greet every new student with "your session expired".
        tracker.didEnd()

        #expect(tracker.reason == nil)
    }

    @Test("Signing in clears the previous reason")
    func signingInResets() {
        let tracker = SessionEndTracker()
        tracker.didSignIn()
        tracker.didEnd()
        #expect(tracker.reason == .expired)

        tracker.didSignIn()

        // Otherwise the notice would survive the very login that answers it.
        #expect(tracker.reason == nil)
    }

    @Test("A user log-out is not remembered against the next external end")
    func reasonDoesNotLeak() {
        let tracker = SessionEndTracker()
        tracker.didSignIn()
        tracker.willEndByUser()
        tracker.didEnd()
        #expect(tracker.reason == .signedOut)

        // Next session, ended by the server: the stale flag must not turn it into another log-out.
        tracker.didSignIn()
        tracker.didEnd()
        #expect(tracker.reason == .expired)
    }
}
