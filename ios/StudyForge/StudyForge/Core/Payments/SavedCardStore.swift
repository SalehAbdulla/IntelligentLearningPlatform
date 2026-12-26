//
//  SavedCardStore.swift
//  StudyForge
//
//  F13 — where a student's saved cards live, and the seam that hides WHERE.
//
//  WHY WHOLE-LIST WRITES
//  ---------------------
//  `SubscriptionStore` has one method per fact because a subscription and a receipt are separate
//  facts. A saved card is not: "which card is the default" is a property of the SET (see
//  `SavedCardRules`), so a per-card upsert would make every caller perform a read-modify-write
//  that has to know about the other cards. The store takes the whole list instead, and the view
//  model hands it a list that already came out of `SavedCardRules`.
//
//  UID-SCOPED PER CALL, NOT PER INSTANCE
//  -------------------------------------
//  The same shape as `SubscriptionStore`, and for a concrete reason: the container is built
//  before anybody has signed in, so a uid cannot be a property of the store. Every method takes
//  the uid it acts for, which is also what keeps one student's cards invisible to the next
//  person who signs in on the same device.
//

import Foundation

/// Reads and writes a student's saved cards.
protocol SavedCardStore: Sendable {

    /// The student's saved cards, oldest first — the order they were added in, so a list does
    /// not reshuffle when one of them is made the default.
    func cards(for uid: String) async throws -> [SavedCard]

    /// Replaces the student's saved cards with `cards`.
    ///
    /// Caller-supplied and caller-normalised: `SavedCardRules` is the one place the "single
    /// default" invariant is enforced, and both stores write exactly what they are given.
    func replace(_ cards: [SavedCard], for uid: String) async throws
}

/// Failures from the saved-card store, in the app's own vocabulary.
enum SavedCardStoreError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "saved-card-store-failed")
        }
    }
}
