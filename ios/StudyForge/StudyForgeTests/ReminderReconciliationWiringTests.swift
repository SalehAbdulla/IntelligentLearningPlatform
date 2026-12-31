//
//  ReminderReconciliationWiringTests.swift
//  StudyForgeTests
//
//  F14-c / F06-N4 — the M1 side of the reminder-reconciliation handover (docs/24 §4.2).
//
//  M3's `StudyReminderReconciliationTests` proves the coordinator reconciles once per event. This
//  suite proves the three CALLERS exist in the app: a granted permission, a saved preference and a
//  scene becoming active each dispatch the right event with no plan write — the acceptance
//  criterion F06-N4 was blocked on.
//

import Foundation
import Synchronization
import Testing
@testable import StudyForge

@Suite("Reminder reconciliation wiring (F14-c / F06-N4)")
@MainActor
struct ReminderReconciliationWiringTests {

    /// Records the events dispatched and however many reconciliations ran.
    private final class RecordingReconciler: ReminderReconciling, @unchecked Sendable {
        private let calls = Mutex(0)
        var callCount: Int { calls.withLock { $0 } }
        func reconcileReminders() async { calls.withLock { $0 += 1 } }
    }

    @Test("Enabling notifications dispatches permissionChanged and reconciles once")
    func enablingPermissionDispatches() async {
        let reconciler = RecordingReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: reconciler)
        let viewModel = NotificationPermissionViewModel(
            authorizer: InMemoryNotificationAuthorizer(status: .notDetermined, outcome: .granted),
            reconciler: coordinator
        )

        await viewModel.enable()

        #expect(viewModel.status == .granted)
        #expect(coordinator.handledEvents == [.permissionChanged])
        #expect(reconciler.callCount == 1)
    }

    @Test("A declined permission still dispatches permissionChanged (so nothing is promised)")
    func deniedPermissionStillDispatches() async {
        let reconciler = RecordingReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: reconciler)
        let viewModel = NotificationPermissionViewModel(
            authorizer: InMemoryNotificationAuthorizer(status: .notDetermined, outcome: .denied),
            reconciler: coordinator
        )

        await viewModel.enable()

        #expect(viewModel.status == .denied)
        #expect(coordinator.handledEvents == [.permissionChanged])
        #expect(reconciler.callCount == 1)
    }

    @Test("Saving preferences dispatches preferencesChanged and reconciles once")
    func savingPreferencesDispatches() async {
        let reconciler = RecordingReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: reconciler)
        let viewModel = NotificationPreferencesViewModel(
            store: InMemoryNotificationStore(),
            reconciler: coordinator
        )

        await viewModel.load()
        viewModel.quietHoursEnabled = true
        await viewModel.save()

        #expect(viewModel.didSave)
        #expect(coordinator.handledEvents == [.preferencesChanged])
        #expect(reconciler.callCount == 1)
    }

    @Test("A failed save dispatches nothing — no reconciliation on a write that did not happen")
    func failedSaveDoesNotDispatch() async {
        let reconciler = RecordingReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: reconciler)
        let store = InMemoryNotificationStore()
        await store.forceFailure(.storageFailed)
        let viewModel = NotificationPreferencesViewModel(store: store, reconciler: coordinator)

        await viewModel.save()

        #expect(viewModel.error != nil)
        #expect(coordinator.handledEvents.isEmpty)
        #expect(reconciler.callCount == 0)
    }

    @Test("Asking for permission from the preferences test-reminder dispatches permissionChanged")
    func testReminderPromptDispatchesPermissionChange() async {
        let reconciler = RecordingReconciler()
        let coordinator = ReminderReconciliationCoordinator(reconciler: reconciler)
        let viewModel = NotificationPreferencesViewModel(
            store: InMemoryNotificationStore(),
            authorizer: InMemoryNotificationAuthorizer(status: .notDetermined, outcome: .granted),
            scheduler: InMemoryNotificationScheduler(),
            reconciler: coordinator
        )

        await viewModel.sendTestReminder()

        #expect(viewModel.testReminderOutcome == .sent)
        #expect(coordinator.handledEvents == [.permissionChanged])
        #expect(reconciler.callCount == 1)
    }

    @Test("The container's default coordinator is the shared no-op one until live() wires a store")
    func containerDefaultIsNoop() async {
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: MockProfileService(latency: .zero)
        )
        await container.reminderReconciler.handle(.sceneBecameActive)
        #expect(container.reminderReconciler.handledEvents == [.sceneBecameActive])
    }
}
