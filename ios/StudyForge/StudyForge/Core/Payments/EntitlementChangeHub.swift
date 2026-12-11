//
//  EntitlementChangeHub.swift
//  StudyForge
//
//  F13 — the one place an entitlement-change event is published, de-duplicated and delivered.
//
//  WHY AN ACTOR
//  ------------
//  Publishing happens on the main actor (a tap), delivery happens on whichever actor the subscriber
//  runs on, and the pending/token bookkeeping must not race. An actor gives one serialised view of
//  that state with no locks at the call sites, the same shape as the stores in `Core/Payments`.
//
//  WHAT IT GUARANTEES
//  ------------------
//  · **Account-scoped de-duplication.** The key is `accountId` + `token`, never a bare token: one
//    student's receipt id must not suppress another student's event.
//  · **One pending event per account.** A refresh request describes the account's CURRENT state, so
//    an older queued event for the same account is redundant and is replaced.
//  · **Nothing is lost before the subscriber exists.** An event published with no subscriber is
//    held (one per account) and replayed to the first subscriber, then consumed. That covers the
//    launch window and a purchase made before the composition root finished starting.
//  · **Nothing crosses accounts.** Delivery is unfiltered by design — the subscriber must check
//    `accountId`, because only it knows who is signed in now. `discardPending(except:)` is the
//    account-switch hygiene, and `accountSignedOut(_:)` clears both the queue and the token so a
//    re-login is not suppressed.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  It never reads a store, never decides a plan, and never grants anything. It carries a request.
//

import Foundation

actor EntitlementChangeHub: EntitlementChangePublishing {

    /// Live subscribers, keyed so a terminated stream can remove exactly itself.
    private var subscribers: [UUID: AsyncStream<EntitlementChange>.Continuation] = [:]

    /// At most one queued event per account, held only while nobody is listening.
    private var pending: [String: EntitlementChange] = [:]

    /// The last token published per account, for duplicate suppression.
    ///
    /// The stored key is `reason|token`, not the bare token: a purchase and a restore can legitimately
    /// carry the same underlying charge id, and suppressing the restore would skip a re-read that
    /// the student asked for.
    private var lastToken: [String: String] = [:]

    /// How many events were accepted (not suppressed). Diagnostics and tests; not used in decisions.
    private(set) var publishedCount = 0

    init() {}

    // MARK: - Publishing

    func publish(_ change: EntitlementChange) async {
        if let token = change.token {
            let key = change.reason.rawValue + "|" + token
            guard lastToken[change.accountId] != key else { return }
            lastToken[change.accountId] = key
        }
        publishedCount += 1

        guard !subscribers.isEmpty else {
            // Superseded: the fresher event describes the same account's state.
            pending[change.accountId] = change
            return
        }

        // A subscriber is about to be told the newest truth; anything queued is now stale.
        pending[change.accountId] = nil
        for continuation in subscribers.values {
            continuation.yield(change)
        }
    }

    // MARK: - Subscribing

    /// A stream of changes for the subscriber to filter by account.
    ///
    /// Buffering is `newest`: a burst of identical work must not queue up a backlog of refreshes.
    func changes() -> AsyncStream<EntitlementChange> {
        let id = UUID()
        let (stream, continuation) = AsyncStream<EntitlementChange>.makeStream(
            bufferingPolicy: .bufferingNewest(1)
        )

        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.remove(id) }
        }

        // Replay whatever arrived before anyone was listening, then consume it.
        let replay = pending
        pending.removeAll()
        for change in replay.values {
            continuation.yield(change)
        }

        return stream
    }

    private func remove(_ id: UUID) {
        subscribers[id] = nil
    }

    // MARK: - Account lifecycle

    /// Called on sign-out. Clears the account's queued event AND its token.
    ///
    /// Clearing the token matters: without it, the same receipt published after a sign-out and
    /// sign-in would be suppressed as a duplicate and the account would never re-read.
    func accountSignedOut(_ accountId: String) {
        pending[accountId] = nil
        lastToken[accountId] = nil
    }

    /// Called when the signed-in account changes. Anything queued for someone else is dropped:
    /// delivering it would ask the new account's ceiling to move on the old account's evidence.
    func discardPending(except accountId: String) {
        let dropped = pending.keys.filter { $0 != accountId }
        pending = pending.filter { $0.key == accountId }
        // Dropping only the queue would leave a stale token behind, silently suppressing the first
        // event of that account's next session.
        for account in dropped {
            lastToken[account] = nil
        }
    }

    /// Diagnostics and tests: how many events are waiting for a subscriber.
    var pendingCount: Int { pending.count }
}
