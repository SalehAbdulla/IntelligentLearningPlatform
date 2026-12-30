//
//  InMemoryWalletStore.swift
//  StudyForge
//
//  A `WalletStore` that keeps everything in memory — previews and tests.
//
//  A REAL conformance rather than a stub, mirroring `InMemorySubscriptionStore`: a screen driven by
//  it behaves exactly as it does against the file store, including the append-only rule and the
//  uid scoping.
//

import Foundation

actor InMemoryWalletStore: WalletStore {

    private var rows: [WalletEntry]

    /// When set, every call fails with it until cleared.
    private var failure: WalletError?

    init(seededWith rows: [WalletEntry] = []) {
        self.rows = rows
    }

    // MARK: WalletStore

    func entries(for uid: String) async throws -> [WalletEntry] {
        try failIfForced()
        return WalletRules.history(for: uid, in: rows)
    }

    func balance(for uid: String) async throws -> Int {
        try failIfForced()
        return WalletRules.balance(for: uid, in: rows)
    }

    func append(_ entry: WalletEntry) async throws {
        try failIfForced()
        rows.append(entry)
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: WalletError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
