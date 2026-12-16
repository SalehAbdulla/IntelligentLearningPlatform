//
//  OfflineCopyClearing.swift
//  StudyForge
//
//  F01/F02 — forgetting one account's local copies (docs/03 §B, M14).
//
//  WHY THIS IS ITS OWN CAPABILITY
//  ------------------------------
//  `MaterialStore` is about reading and writing a library; this is about *forgetting* one. Not every
//  store can honour it — a Firestore-backed library keeps nothing on the device to clear, and an
//  in-memory one evaporates with the process — so making it part of `MaterialStore` would force three
//  empty implementations and let a caller clear something that was never there.
//
//  WHY IT TAKES NO ARGUMENT
//  ------------------------
//  "Clear account X" would be an API for deleting someone else's data. The only honest request is
//  "clear MY copies", and the store already knows who that is (see `FileMaterialStore`'s per-account
//  file). That also means it must be called BEFORE sign-out: afterwards there is no session, and the
//  store would be addressing the anonymous shelf instead of the student's.
//

import Foundation

/// A store that can forget the signed-in account's local copies.
protocol OfflineCopyClearing: Sendable {

    /// Removes the current account's on-device copies. Idempotent, and a no-op when there are none.
    func clearCurrentAccountCopies() async throws
}
