//
//  StudyPlanReminderReconciling.swift
//  StudyForge
//
//  F06 / F14 — the lifecycle seam for session reminders.
//
//  THE GAP THIS CLOSES
//  -------------------
//  `ReminderSyncingStudyPlanStore.reconcileReminders()` existed and was correct, and **nothing called it**.
//  Its own note says it is "the lifecycle hook" for a relaunch, a permission change and a preferences
//  change, but a hook nothing invokes is a method. The consequences were all one-directional and all real:
//
//    • A relaunch relied on some screen happening to call `all()`; a student who opened the app and never
//      reached the planner kept whatever the OS still had pending, which may be a stale week.
//    • A student who granted notification permission in Settings (outside the app) got no reminders until
//      the next plan write, because the denied-state reconciliation had already cancelled them.
//    • Turning study reminders off in F14's preferences stopped NEW banners but left the scheduled ones
//      pending, so the student kept receiving reminders they had switched off.
//
//  WHY A PROTOCOL RATHER THAN A CAST IN THE APP LAYER
//  -------------------------------------------------
//  `AppContainer.studyPlans` is `any StudyPlanStore` — the decorator is an implementation detail of the
//  composition. A lifecycle call site that casts to `ReminderSyncingStudyPlanStore` would couple the app
//  shell to one decorator: the day a second decorator wraps it, or the wrapper is replaced, the cast silently
//  returns `nil` and reminders stop reconciling with nothing failing. Naming the capability lets any decorator
//  in the chain answer, and lets the call site be honest when none does.
//
//  WHY `AnyObject`
//  --------------
//  The conformance lives on a class and is reached through a stored property, never copied. Constraining it
//  keeps a future struct conformance from being vended as a value the caller cannot reconcile.
//

import Foundation

/// A plan store that can bring pending session reminders in line with the plans it holds.
///
/// Conformers must be safe to call at any moment: the decorator serialises reconciliations and never writes
/// to a plan, so a call from a scene-phase change cannot corrupt history or lose a save.
protocol StudyPlanReminderReconciling: AnyObject {

    /// Recomputes the desired reminder set from every stored plan and reconciles the scheduler to it.
    ///
    /// Never throws. A failure leaves the student's pending reminders alone rather than cancelling them.
    func reconcileReminders() async
}
