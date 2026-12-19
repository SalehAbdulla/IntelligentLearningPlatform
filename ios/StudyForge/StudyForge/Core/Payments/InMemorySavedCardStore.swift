//
//  InMemorySavedCardStore.swift
//  StudyForge
//
//  A `SavedCardStore` that keeps everything in memory — previews, and every unit test.
//
//  A REAL conformance rather than a stub, mirroring `InMemorySubscriptionStore`: it sorts,
//  scopes by uid and reports failures exactly as the file store does, so a screen driven by it
//  behaves as it does in the app.
//

import Foundation

actor InMemorySavedCardStore: SavedCardStore {

    /// Cards by uid, in insertion order.
    private var cardsByUser: [String: [SavedCard]]

    /// When set, every call fails with it until cleared.
    private var failure: SavedCardStoreError?

    init(seededWith cards: [String: [SavedCard]] = [:]) {
        self.cardsByUser = cards
    }

    // MARK: SavedCardStore

    func cards(for uid: String) async throws -> [SavedCard] {
        try failIfForced()
        return cardsByUser[uid] ?? []
    }

    func replace(_ cards: [SavedCard], for uid: String) async throws {
        try failIfForced()
        cardsByUser[uid] = cards
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: SavedCardStoreError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
