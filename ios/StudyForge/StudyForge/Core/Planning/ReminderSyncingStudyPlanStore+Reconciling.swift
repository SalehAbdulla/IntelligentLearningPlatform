//
//  ReminderSyncingStudyPlanStore+Reconciling.swift
//  StudyForge
//
//  F06-N4 — the one line that makes the existing store satisfy the new seam.
//
//  WHY A SEPARATE FILE
//  ------------------
//  `ReminderReconciliation.swift` holds the protocol, the event and the coordinator, and it imports
//  nothing but Foundation — which is what lets its arithmetic and its ordering be type-checked and
//  executed on a machine that has no UserNotifications framework. This conformance is the only place the
//  two worlds meet, so it is kept apart: the seam stays provable, and the conformance stays one line.
//
//  WHY THIS IS A CONFORMANCE AND NOT A CHANGE
//  -----------------------------------------
//  `ReminderSyncingStudyPlanStore` ALREADY declares `func reconcileReminders() async` (line 140 of the
//  original file). Nothing about the store is modified, extended behaviourally, or re-ordered — an
//  extension that adds conformance and no members cannot change existing semantics, which is exactly the
//  guarantee F06-N4 needs over a file that 28 passing tests already cover.
//

import Foundation

extension ReminderSyncingStudyPlanStore: ReminderReconciling {}

// MARK: - M1 wiring (PREPARED, NOT APPLIED)
//
// The hook points belong to F14 / app-lifecycle files, so they are M1's to apply. The three calls are:
//
//   App/AppContainer.swift  (or wherever the notification authorizer's result is handled)
//     notificationCoordinator.handle(.permissionChanged)      // after permission is granted/denied
//
//   Features/Notifications/…  (the preferences save path, after quiet hours or the toggle is written)
//     notificationCoordinator.handle(.preferencesChanged)
//
//   App/RootView.swift  (the scenePhase observer)
//     if phase == .active { notificationCoordinator.handle(.sceneBecameActive) }
//
// `notificationCoordinator` is one `ReminderReconciliationCoordinator(reconciler: studyPlans)` value,
// created where the store is created. No retry, timer or time-zone event is proposed: those would be
// new policies, and F06-N4 asks for these three moments only.
