//
//  ReminderReconciliation.swift
//  StudyForge
//
//  F06-N4 — the TRIGGER layer for reminder reconciliation.
//
//  THE GAP THIS CLOSES (N4-1)
//  -------------------------
//  `ReminderSyncingStudyPlanStore.reconcileReminders()` is public, idempotent and safe to call at any
//  time — and, before this file, it had **no caller anywhere in the app** (`grep -rn reconcileReminders`
//  returned only its own declaration). Reconciliation therefore only ever happened as a side effect of
//  `all()`, `plan(id:)`, `add` or `delete`, i.e. **on the next plan read or write**. F06-N4's acceptance
//  criterion is exactly that this must not be required: *toggling permission or quiet hours
//  re-reconciles without a plan write*.
//
//  WHY THIS IS IN M3'S LANE AND THE HOOKS ARE NOT
//  ---------------------------------------------
//  The handover records F06-N4 as **BLOCKED — DEPENDENCY (M1)**: the three hook points live in
//  F14 / app-lifecycle files (`Core/Notifications/`, `App/`, `Features/Notifications/`), which are
//  M1's. So this file owns everything that can be owned here — the seam, the event vocabulary and the
//  coordinator — and M1 applies three one-line calls (diff prepared separately, NOT applied).
//
//  WHAT THIS FILE DOES NOT DO
//  -------------------------
//  No scheduling rule, no retry policy, no time-zone event, no permission request. It calls one
//  existing, already-tested method and nothing else. In particular it **cannot prompt**: the store
//  reads permission status read-only (`currentStatus()`, never `requestAuthorization`), a rule the
//  existing suite asserts (`Denied permission … never prompts`, `Not-determined permission does not
//  prompt from F06`).
//

import Foundation

/// The one capability the coordinator needs: "bring the pending reminders in line with the plans".
///
/// MATCHES THE STORE'S REAL CONTRACT — `async`, **not throwing**. `ReminderSyncingStudyPlanStore`
/// deliberately swallows scheduler and preference failures so a notification problem can never surface
/// into a plan read or write, which means an outcome is not something the caller can observe. A throwing
/// protocol would have been a testing convenience invented on top of a non-throwing reality, and the
/// first caller to `try?` it would quietly lose the distinction the type pretended to make.
///
/// The distinction between *scheduler failure*, *preference-read failure* and *successful
/// reconciliation* stays where it is implemented and tested: `performReconcile` reads preferences first
/// and aborts **without cancelling** on failure (failing toward "leave the student's reminders alone"),
/// and its `catch` exists so the next reconciliation retries. Nothing here re-classifies that.
protocol ReminderReconciling: Sendable {

    /// Recomputes the desired reminder set and brings the scheduler in line with it.
    ///
    /// Idempotent and safe to call concurrently: the store serialises runs through its own chain so the
    /// last one always reflects the last persisted state.
    func reconcileReminders() async
}

/// The lifecycle moments F06-N4 names. Deliberately a closed set — a new event means a new owner
/// decision, not a new case slipped in by a caller.
enum ReminderReconciliationEvent: String, Equatable, Sendable, CaseIterable {

    /// Notification permission was granted, denied or revoked.
    case permissionChanged

    /// Study reminders were enabled/disabled, or quiet hours were moved.
    case preferencesChanged

    /// The scene became active again.
    case sceneBecameActive
}

/// Routes lifecycle events to exactly one reconciliation each, in arrival order.
///
/// ACTOR ISOLATION: `@MainActor`, because every caller is a view-lifecycle or permission callback, which
/// is main-actor-bound on this platform. Two overlapping `handle` calls queue on the actor, so the
/// ACCEPTANCE order is deterministic; the store's own chain then guarantees the EXECUTION order, so a
/// slower earlier reconcile can never overwrite the result of a later one (pinned by the existing
/// `A frozen stale reconcile is deterministically superseded by the newer write`).
@MainActor
final class ReminderReconciliationCoordinator {

    /// How many recent events are kept for diagnostics.
    ///
    /// BOUNDED ON PURPOSE (corrected 2 Dec 2026). The first version appended to `handledEvents` for the
    /// lifetime of the process, so a coordinator that lives as long as the app would grow a list forever
    /// — production state that existed only because a test wanted to read an order. Ten covers any burst
    /// a caller can produce and then stops; the true total is kept in a counter, which cannot grow.
    static let diagnosticHistoryLimit = 10

    private let reconciler: any ReminderReconciling

    /// Total events dispatched since launch. A counter, so memory cannot grow with uptime.
    private(set) var dispatchedCount = 0

    /// The most recent events, oldest first, capped at `diagnosticHistoryLimit`.
    private(set) var handledEvents: [ReminderReconciliationEvent] = []

    /// The most recent event, or `nil` before the first.
    var lastDispatchedEvent: ReminderReconciliationEvent? { handledEvents.last }

    init(reconciler: any ReminderReconciling) {
        self.reconciler = reconciler
    }

    /// Dispatches one lifecycle event to the reconciler.
    ///
    /// - Returns: the event that was DISPATCHED — **not a success signal** (corrected 2 Dec 2026).
    ///   `ReminderReconciling.reconcileReminders()` is non-throwing and reports no outcome, because the
    ///   store deliberately swallows scheduler and preference failures, so "the reconciler was asked" is
    ///   the only claim this method can honestly make. A caller that treats this value as "reminders are
    ///   now correct" is reading a stronger statement than the type contains. The distinction between
    ///   scheduler failure, preference-read failure and a successful reconcile stays inside
    ///   `performReconcile`, where it is implemented and tested.
    ///
    /// CONCURRENCY, STATED PRECISELY. This method suspends at the `await`, and an actor is REENTRANT
    /// while it is suspended — so a second `handle` can begin before the first one's reconcile finishes.
    /// `MainActor` therefore guarantees the **dispatch order**, and nothing about the **completion
    /// order**. Completion is serialised by `ReminderSyncingStudyPlanStore`'s own reconcile chain, which
    /// runs each enqueued pass after the previous one and re-reads the plans inside the lock; the
    /// existing test "A frozen stale reconcile is deterministically superseded by the newer write" pins
    /// that. Claiming the actor ordered completion would be wrong, and would hide the very mechanism that
    /// makes overlapping events safe.
    ///
    /// EVERY event reconciles. That is not a policy choice: reconciliation is idempotent and never writes
    /// a plan, so "reconcile on each of these three moments" is F06-N4's acceptance criterion rather than
    /// an invented rule. No event is filtered, deferred or coalesced here — coalescing would be a policy,
    /// and the store already makes a redundant run cheap and harmless.
    @discardableResult
    func handle(_ event: ReminderReconciliationEvent) async -> ReminderReconciliationEvent {
        dispatchedCount += 1
        handledEvents.append(event)
        if handledEvents.count > Self.diagnosticHistoryLimit {
            handledEvents.removeFirst(handledEvents.count - Self.diagnosticHistoryLimit)
        }
        await reconciler.reconcileReminders()
        return event
    }
}
