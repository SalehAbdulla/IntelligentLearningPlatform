//
//  InMemoryAccountRecoveryStore.swift
//  StudyForge
//
//  F12 (K02) — an `AccountRecoveryStore` that keeps everything in memory, for previews and tests.
//
//  A REAL conformance rather than a stub, mirroring the other in-memory stores, so a screen driven by
//  it behaves exactly as it does against the file store. The forced-failure switch is what lets the
//  error state be exercised without corrupting a file.
//

import Foundation

actor InMemoryAccountRecoveryStore: AccountRecoveryStore {

    private var stored: [RecoveryCase]

    /// When set, every call fails with it until cleared.
    private var failure: AdminError?

    init(seededWith cases: [RecoveryCase] = []) {
        self.stored = cases
    }

    // MARK: AccountRecoveryStore

    func cases() async throws -> [RecoveryCase] {
        try failIfForced()
        return stored.sorted { $0.openedAt > $1.openedAt }
    }

    func save(_ recoveryCase: RecoveryCase) async throws {
        try failIfForced()
        if let index = stored.firstIndex(where: { $0.id == recoveryCase.id }) {
            stored[index] = recoveryCase
        } else {
            stored.append(recoveryCase)
        }
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: AdminError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
