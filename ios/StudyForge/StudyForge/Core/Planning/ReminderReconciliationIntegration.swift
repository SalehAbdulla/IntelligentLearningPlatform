//
//  ReminderReconciliationIntegration.swift
//  StudyForge
//
//  F14-c / F06-N4 — the M1 side of the reminder-reconciliation handover (docs/24 §4.2).
//
//  M3's `ReminderReconciliation.swift` owns the seam, the closed event set and the coordinator;
//  `ReminderSyncingStudyPlanStore+Reconciling.swift` made the plan store conform. Its header
//  listed the three hook points (permission change, preferences change, scene active) and the
//  reason they were left unapplied: they live in F14 / app-lifecycle files, which are M1's.
//  This file supplies the one default double those files share and the coordinator wiring, so
//  `AppContainer.live()` hands the coordinator the real `ReminderSyncingStudyPlanStore` while a
//  preview or a test that builds the container without a plan store still gets a safe no-op.
//

import Foundation

/// A `ReminderReconciling` that does nothing — the default when the container has no plan store
/// to reconcile against (previews, tests that never touch a plan). It exists so the coordinator
/// has something to hold and the hook calls are unconditional; a real build passes the live store.
struct NoopReminderReconciler: ReminderReconciling {
    func reconcileReminders() async {}
}
