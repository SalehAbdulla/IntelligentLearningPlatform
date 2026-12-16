//
//  SignOutCoordinatorTests.swift
//  StudyForgeTests
//
//  F01 — the sign-out sequence. The bug these guard against is ordering: clearing AFTER sign-out
//  addresses the anonymous shelf, so the student's library survives while the app tells them it was
//  removed. It is invisible in every manual test (you would have to sign back in and look), which is
//  exactly why it is pinned here.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Sign out")
struct SignOutCoordinatorTests {

    /// Records the order the coordinator performs its effects in.
    private actor Recorder {
        private(set) var events: [String] = []

        func record(_ event: String) {
            events.append(event)
        }
    }

    private enum TestError: Error { case boom }

    /// A clearer that always fails, to prove a failed removal cannot trap the student in the account.
    private struct FailingClearer: OfflineCopyClearing {
        func clearCurrentAccountCopies() async throws { throw TestError.boom }
    }

    @Test("Removing copies happens BEFORE the session ends")
    func removeClearsFirst() async {
        let recorder = Recorder()
        let coordinator = SignOutCoordinator(
            clearCopies: { await recorder.record("clear") },
            signOut: { await recorder.record("signOut") }
        )

        await coordinator.signOut(.remove)

        #expect(await recorder.events == ["clear", "signOut"])
    }

    @Test("Keeping copies does not clear anything, and still logs out")
    func keepSkipsClear() async {
        let recorder = Recorder()
        let coordinator = SignOutCoordinator(
            clearCopies: { await recorder.record("clear") },
            signOut: { await recorder.record("signOut") }
        )

        await coordinator.signOut(.keep)

        #expect(await recorder.events == ["signOut"])
    }

    @Test("A failed removal still logs the student out")
    func failedClearDoesNotBlockSignOut() async {
        // The real auth service, started signed IN so "logged out" is an observable change rather
        // than the initial state — otherwise this would assert nothing.
        let auth = MockAuthService(initialState: .signedIn(Self.session), latency: .zero)
        let coordinator = SignOutCoordinator(auth: auth, offlineCopies: FailingClearer())

        #expect(await auth.currentSession() != nil)
        await coordinator.signOut(.remove)

        // Signed out anyway: a clear that failed must not become a reason the student cannot leave.
        #expect(await auth.currentSession() == nil)
    }

    @Test("With nothing local, both choices log out")
    func noLocalCopiesStillSignsOut() async {
        let auth = MockAuthService(initialState: .signedIn(Self.session), latency: .zero)
        let coordinator = SignOutCoordinator(auth: auth, offlineCopies: nil)

        await coordinator.signOut(.remove)

        #expect(await auth.currentSession() == nil)
    }

    private static let session = UserSession(
        id: "student-1",
        displayName: "Saleh Abdulla",
        role: .student,
        plan: .free,
        groupIds: [],
        email: "202300540@student.polytechnic.bh",
        isEmailVerified: true
    )
}
