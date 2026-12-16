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

/// Fans one "remove my copies" request out to every local store that holds some.
///
/// Exists because the account's on-device footprint stopped being one file: the library is one JSON
/// file and the cover images are another directory. A sign-out dialogue that cleared only the library
/// would leave the covers behind — small, but still the previous student's coursework on a shared
/// device, which is exactly what F01's choice promises to remove.
struct CompositeOfflineClearing: OfflineCopyClearing {

    let clearers: [any OfflineCopyClearing]

    func clearCurrentAccountCopies() async throws {
        for clearer in clearers {
            // One failing store must not stop the others: the goal is to remove as much as possible,
            // and a re-run is harmless because every clear is idempotent.
            try? await clearer.clearCurrentAccountCopies()
        }
    }
}
