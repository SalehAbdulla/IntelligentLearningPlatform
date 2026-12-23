//
//  StudyReminderReconciliationTests.swift
//  StudyForgeTests
//
//  F06-N4 — the TRIGGER layer. Nothing here re-tests the reconciliation engine: the 28 cases in
//  `StudySessionReminderSyncTests` already pin the desired set, the 30-minute lead, quiet-hour
//  suppression, permission handling, the ten-reminder cap, identifier stability, reschedule
//  (`Rescheduling a session updates the fire time (same id, no duplicate)`), re-plan, duplicate
//  suppression and the "reconcile on the next plan read" behaviour that F06-N4 exists to remove the
//  *need* for.
//
//  What was missing is a caller. These tests prove the caller exists, fires once per event, preserves
//  arrival order, and survives concurrent events — using the seam, with no plan access at all.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Reminder reconciliation triggers (F06-N4)")
@MainActor
struct StudyReminderReconciliationTests {

    /// Records how many times reconciliation was asked for.
    ///
    /// AN ACTOR, NOT A LOCKED CLASS. `NSLock.lock()` is unavailable from an `async` context — an error,
    /// not a warning, in the Swift 6 language mode this project builds with — so the double is an actor
    /// and needs no lock at all. It is deliberately non-throwing, because the protocol is: a double that
    /// could throw would be testing an interface that does not exist.
    private actor SpyReconciler: ReminderReconciling {

        private(set) var callCount = 0

        func reconcileReminders() async {
            callCount += 1
        }
    }

    @Test("A permission change reconciles, with no plan read")
    func permissionChangeReconciles() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        let handled = await coordinator.handle(.permissionChanged)

        #expect(handled == .permissionChanged)
        let calls = await spy.callCount
        #expect(calls == 1, "one event, one reconciliation")
        #expect(coordinator.handledEvents == [.permissionChanged])
    }

    @Test("A preference change reconciles, with no plan read")
    func preferenceChangeReconciles() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        await coordinator.handle(.preferencesChanged)

        let calls = await spy.callCount
        #expect(calls == 1, "quiet hours moved and nothing was written to a plan")
    }

    @Test("Returning to the foreground reconciles, with no plan read")
    func sceneActivationReconciles() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        await coordinator.handle(.sceneBecameActive)

        let calls = await spy.callCount
        #expect(calls == 1)
    }

    @Test("Every lifecycle event reconciles exactly once")
    func everyEventReconcilesOnce() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        for event in ReminderReconciliationEvent.allCases {
            await coordinator.handle(event)
        }

        let calls = await spy.callCount
        #expect(calls == ReminderReconciliationEvent.allCases.count)
        #expect(coordinator.handledEvents == ReminderReconciliationEvent.allCases)
    }

    @Test("The event set is exactly the three the requirement names")
    func eventSetIsClosed() {
        // A new case is an owner decision, not a caller's convenience. If someone adds one, this fails
        // and the handover has to record why.
        #expect(ReminderReconciliationEvent.allCases.count == 3)
        #expect(ReminderReconciliationEvent.allCases.map(\.rawValue)
                == ["permissionChanged", "preferencesChanged", "sceneBecameActive"])
    }

    @Test("Events are handled in the order they arrive")
    func orderIsPreserved() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        await coordinator.handle(.permissionChanged)
        await coordinator.handle(.preferencesChanged)
        await coordinator.handle(.sceneBecameActive)

        #expect(coordinator.handledEvents == [.permissionChanged, .preferencesChanged, .sceneBecameActive])
        let calls = await spy.callCount
        #expect(calls == 3)
    }

    @Test("Concurrent events each reconcile exactly once")
    func concurrentEventsReconcileOnceEach() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)

        // Six overlapping callbacks — the shape of a permission sheet closing while the scene becomes
        // active. Each must reach the reconciler; none may be dropped or doubled by the race.
        //
        // Launched as independent main-actor `Task`s and awaited together rather than
        // `withTaskGroup`: the strict-concurrency region checker cannot type-check a `group.addTask`
        // closure that captures the main-actor-bound `coordinator` + loop `event`
        // ("pattern that the region-based isolation checker does not understand"). Six Tasks started
        // before any is awaited is the same overlap — every handle suspends on the actor, so they
        // queue on it exactly as the fan-out meant.
        var handles: [Task<Void, Never>] = []
        for _ in 0..<2 {
            for event in ReminderReconciliationEvent.allCases {
                handles.append(Task { @MainActor in await coordinator.handle(event) })
            }
        }
        for handle in handles { await handle.value }

        let calls = await spy.callCount
        #expect(calls == 6)
        #expect(coordinator.handledEvents.count == 6)
    }

    @Test("The diagnostic history is bounded while the total keeps counting")
    func diagnosticHistoryIsBounded() async {
        let spy = SpyReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: spy)
        let limit = ReminderReconciliationCoordinator.diagnosticHistoryLimit

        for _ in 0..<(limit + 5) {
            await coordinator.handle(.sceneBecameActive)
        }

        // The list a coordinator keeps for the whole app session must not grow with uptime, and the
        // counter must still tell the truth about how many events were dispatched.
        #expect(coordinator.handledEvents.count == limit)
        #expect(coordinator.dispatchedCount == limit + 5)
        #expect(coordinator.lastDispatchedEvent == .sceneBecameActive)

        let calls = await spy.callCount
        #expect(calls == limit + 5, "bounding the history must not drop a reconciliation")
    }
}
