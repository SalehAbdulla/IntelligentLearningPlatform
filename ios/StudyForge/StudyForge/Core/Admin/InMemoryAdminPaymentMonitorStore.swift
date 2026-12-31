//
//  InMemoryAdminPaymentMonitorStore.swift
//  StudyForge
//
//  F12 (K01) — an `AdminPaymentMonitorStore` that keeps everything in memory, for previews and
//  tests.
//
//  A REAL conformance rather than a stub, mirroring the other in-memory stores, so a screen
//  driven by it behaves exactly as it does against the Firestore store. The forced-failure
//  switch is what lets the error state be exercised without a project.
//

import Foundation

actor InMemoryAdminPaymentMonitorStore: AdminPaymentMonitorStore {

    private var stored: [MonitoredPayment]

    /// When set, every call fails with it until cleared.
    private var failure: AdminError?

    init(seededWith payments: [MonitoredPayment] = []) {
        self.stored = payments
    }

    // MARK: AdminPaymentMonitorStore

    func payments() async throws -> [MonitoredPayment] {
        try failIfForced()
        return stored.sorted { $0.createdAt > $1.createdAt }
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
