//
//  OfflineMonitorTests.swift
//  StudyForgeTests
//
//  The banner must not lie. On 29 Nov 2026 it said "You're offline" while a profile write and a
//  material import both reached Firestore, because `NWPathMonitor` reported an unsatisfied path on
//  a Simulator with no IPv6 route. These tests pin the fix: an unsatisfied path is CONFIRMED with a
//  real request before the student is told anything, and a satisfied path never triggers one.
//

import Foundation
import Synchronization
import Testing
@testable import StudyForge

/// Answers with a fixed verdict, and counts how often it was asked.
///
/// `Mutex` rather than `NSLock`: the counter is touched from inside an `async` method, and locking
/// across an `await` is unavailable to Swift 6 for good reason.
private final class StubProbe: ConnectivityProbe, @unchecked Sendable {
    private let reachable: Bool
    private let calls = Mutex(0)

    init(reachable: Bool) { self.reachable = reachable }

    var callCount: Int { calls.withLock { $0 } }

    func isReachable() async -> Bool {
        calls.withLock { $0 += 1 }
        return reachable
    }
}

@Suite("Offline monitor")
@MainActor
struct OfflineMonitorTests {

    @Test("A satisfied path clears the banner without spending a request")
    func satisfiedPathNeedsNoProbe() async {
        let probe = StubProbe(reachable: false) // deliberately wrong, to prove it is not consulted
        let monitor = OfflineMonitor(probe: probe)

        await monitor.apply(pathIsSatisfied: true)

        #expect(monitor.isOffline == false)
        #expect(probe.callCount == 0, "a working network must not pay for a confirmation request")
    }

    @Test("An unsatisfied path is confirmed before the banner is shown")
    func unsatisfiedPathIsConfirmed() async {
        let reachableProbe = StubProbe(reachable: true)
        let reachableMonitor = OfflineMonitor(probe: reachableProbe)

        await reachableMonitor.apply(pathIsSatisfied: false)

        // This is the 29 Nov case: the path monitor was wrong, the network was fine.
        #expect(reachableMonitor.isOffline == false)
        #expect(reachableProbe.callCount == 1)

        let deadProbe = StubProbe(reachable: false)
        let deadMonitor = OfflineMonitor(probe: deadProbe)

        await deadMonitor.apply(pathIsSatisfied: false)

        #expect(deadMonitor.isOffline == true, "genuinely offline still shows the banner")
        #expect(deadProbe.callCount == 1)
    }
}
