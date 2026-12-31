//
//  SignOutCoordinator.swift
//  StudyForge
//
//  F01 — leaving an account, and what happens to what is on the device (docs/03 §B, M14).
//
//  WHY THIS IS NOT THREE LINES IN THE VIEW
//  ---------------------------------------
//  The ordering is the whole correctness argument, and a sequence that must be in one order but is
//  written where nobody can test it is a sequence that will eventually be reversed by someone
//  tidying up. Clearing the copies has to happen BEFORE sign-out, because the store scopes by the
//  signed-in account: afterwards there is no session, and the clear would address the anonymous
//  shelf and leave the student's library exactly where it was — silently, while telling them it was
//  removed. In a type, that order has a test.
//
//  WHY BOTH STEPS ARE BEST-EFFORT
//  ------------------------------
//  A student must always be able to leave an account. A failed clear is not a reason to trap them in
//  it, and a failed sign-out is not hidden: the auth flow is driven by the auth state stream, so the
//  screen follows the truth rather than this call's return value.
//

import Foundation

struct SignOutCoordinator {

    /// What to do with the account's on-device copies.
    enum OfflineCopies: Sendable {
        /// Leave them for the next sign-in on this device.
        case keep
        /// Remove them before the session ends.
        case remove
    }

    /// The two effects, as closures.
    ///
    /// Stored rather than called through the two protocols so a test can order them without a fake
    /// `AuthService` — the property under test is the *sequence*, and a sequence is exactly what a
    /// narrower seam makes checkable.
    private let clearCopies: () async -> Void
    private let signOutAction: () async -> Void

    /// - Parameter offlineCopies: `nil` when nothing on this device belongs to an account — a
    ///   Firestore-backed library, or a preview — in which case both choices behave the same and the
    ///   UI is expected not to offer the destructive one.
    init(auth: any AuthService, offlineCopies: (any OfflineCopyClearing)? = nil) {
        // Both failures are absorbed here, for the reason in the file note: leaving an account must
        // not be blocked by a clear that failed, and the screen follows the auth stream rather than
        // this call's outcome.
        self.clearCopies = { try? await offlineCopies?.clearCurrentAccountCopies() }
        self.signOutAction = { try? await auth.signOut() }
    }

    /// Test seam: the same sequence, with effects the caller controls.
    init(clearCopies: @escaping () async -> Void, signOut: @escaping () async -> Void) {
        self.clearCopies = clearCopies
        self.signOutAction = signOut
    }

    func signOut(_ copies: OfflineCopies) async {
        if copies == .remove {
            // Before, not after. See the file note.
            await clearCopies()
        }
        await signOutAction()
    }
}
