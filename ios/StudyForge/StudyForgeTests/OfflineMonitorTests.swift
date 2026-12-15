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

/// A probe whose answer can be changed mid-test, to model the network coming back.
private final class SwitchableProbe: ConnectivityProbe, @unchecked Sendable {
    private let state = Mutex((reachable: false, calls: 0))

    init(reachable: Bool) { state.withLock { $0.reachable = reachable } }

    var callCount: Int { state.withLock { $0.calls } }

    func setReachable(_ reachable: Bool) { state.withLock { $0.reachable = reachable } }

    func isReachable() async -> Bool {
        state.withLock { current in
            current.calls += 1
            return current.reachable
        }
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

    @Test("A shown banner clears itself once the network returns, with no path event")
    func offlineVerdictClearsOnItsOwn() async throws {
        let probe = SwitchableProbe(reachable: false)
        let monitor = OfflineMonitor(probe: probe, recheckInterval: .milliseconds(20))

        await monitor.apply(pathIsSatisfied: false)
        #expect(monitor.isOffline == true)

        // No second `apply()` call: this is the Simulator case, where the path stays unsatisfied and
        // would never reconsider the verdict on its own.
        probe.setReachable(true)

        // WAIT FOR THE VERDICT, NOT FOR THE CLOCK.
        // This used a flat 300 ms sleep and asserted. That is a race, not a wait: the re-check
        // timer runs on a scheduled task, so a loaded machine can miss the window entirely and the
        // assertion fails on nothing — observed once in a full parallel run on 15 Dec 2026, and
        // green in isolation. Polling keeps the behaviour under test (the banner clears by itself)
        // while the ceiling means a genuine regression still fails instead of hanging.
        let deadline = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < deadline, monitor.isOffline {
            await Task.yield()
            try await Task.sleep(for: .milliseconds(25))
        }

        #expect(monitor.isOffline == false, "the banner must clear without waiting for a path change")
        #expect(probe.callCount >= 2, "the monitor kept asking while the banner was up")

        monitor.stop()
    }

    @Test("Stopping the monitor ends the re-check")
    func stopEndsRecheck() async throws {
        let probe = SwitchableProbe(reachable: false)
        let monitor = OfflineMonitor(probe: probe, recheckInterval: .milliseconds(20))

        await monitor.apply(pathIsSatisfied: false)
        monitor.stop()

        let callsAtStop = probe.callCount
        try await Task.sleep(for: .milliseconds(200))

        // A probe already in flight when `stop()` landed may still finish, so one extra is allowed.
        #expect(probe.callCount <= callsAtStop + 1, "no traffic after stop()")
    }
}
