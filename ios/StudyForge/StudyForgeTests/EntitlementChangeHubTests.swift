//
//  EntitlementChangeHubTests.swift
//  StudyForgeTests
//
//  F13 — the Payments-owned entitlement-change seam. These tests pin what the hub guarantees and
//  what the paywall publishes; they do NOT re-test the AI decision rules, which live in
//  `AICostGovernorTests` and are unchanged by this work.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Test doubles

private actor RecordingPublisher: EntitlementChangePublishing {
    private(set) var events: [EntitlementChange] = []
    func publish(_ change: EntitlementChange) async { events.append(change) }
    func count() -> Int { events.count }
}

private struct FailingRestoreGateway: PaymentGateway {
    struct Boom: Error {}
    func startCheckout(order: Order, method: PaymentMethod) async throws -> PaymentOutcome {
        .failed(.gatewayUnavailable)
    }
    func restoreEntitlements(uid: String) async throws -> Subscription? { throw Boom() }
}

// MARK: - Hub

@Suite("Entitlement change hub (F13)")
struct EntitlementChangeHubTests {

    @Test("The same receipt publishes once, and two receipts publish twice")
    func duplicateTokensAreSuppressed() async {
        let hub = EntitlementChangeHub()

        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))
        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))
        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))

        #expect(await hub.pendingCount == 1, "a replayed receipt must not queue a second event")

        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-2"))
        #expect(await hub.pendingCount == 1, "one pending per account: the fresher event replaces it")
    }

    @Test("De-duplication is account-scoped, so one account's token cannot suppress another's")
    func dedupeKeyIsAccountAndToken() async {
        let hub = EntitlementChangeHub()

        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))
        await hub.publish(EntitlementChange(accountId: "u2", reason: .purchase, token: "receipt-1"))

        #expect(await hub.pendingCount == 2,
                "the same-looking receipt id for a different account is a different purchase")
    }

    @Test("An event published before the subscriber exists is replayed once, then consumed")
    func pendingIsReplayedAndConsumed() async {
        let hub = EntitlementChangeHub()
        await hub.publish(EntitlementChange(accountId: "u1", reason: .restore, token: "tap_1"))

        let stream = await hub.changes()
        var iterator = stream.makeAsyncIterator()
        let first = await iterator.next()

        #expect(first == EntitlementChange(accountId: "u1", reason: .restore, token: "tap_1"))
        #expect(await hub.pendingCount == 0, "the replay consumes the queue rather than copying it")
    }

    @Test("Signing out clears the queue and the token, so a re-login is not suppressed")
    func signOutClearsPendingAndToken() async {
        let hub = EntitlementChangeHub()
        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))

        await hub.accountSignedOut("u1")
        #expect(await hub.pendingCount == 0)

        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1"))
        #expect(await hub.pendingCount == 1, "the token was forgotten with the account")
    }

    @Test("A restore that reuses a purchase's charge id is not suppressed")
    func restoreAfterPurchaseWithTheSameTokenPublishes() async {
        let hub = EntitlementChangeHub()

        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "tap_1"))
        await hub.publish(EntitlementChange(accountId: "u1", reason: .restore, token: "tap_1"))

        #expect(await hub.publishedCount == 2,
                "the dedupe key is reason + token: a restore is a different request for the same charge")
    }

    @Test("A repeated completion publishes nothing further")
    func repeatedCompletionAddsNoEvent() async {
        let hub = EntitlementChangeHub()
        let purchase = EntitlementChange(accountId: "u1", reason: .purchase, token: "receipt-1")

        await hub.publish(purchase)
        await hub.publish(purchase)   // a second Done, or a re-rendered screen
        await hub.publish(purchase)

        #expect(await hub.publishedCount == 1)
        #expect(await hub.pendingCount == 1)
    }

    @Test("Switching account drops events queued for anyone else")
    func discardPendingKeepsOnlyTheCurrentAccount() async {
        let hub = EntitlementChangeHub()
        await hub.publish(EntitlementChange(accountId: "u1", reason: .purchase, token: "r1"))
        await hub.publish(EntitlementChange(accountId: "u2", reason: .purchase, token: "r2"))

        await hub.discardPending(except: "u2")
        #expect(await hub.pendingCount == 1)

        let stream = await hub.changes()
        var iterator = stream.makeAsyncIterator()
        #expect(await iterator.next()?.accountId == "u2",
                "the surviving event must belong to the account now signed in")
    }
}

// MARK: - Paywall restore publishing

@Suite("Paywall restore publishes a refresh request (F13)")
@MainActor
struct PaywallRestorePublishTests {

    private func activeRecord(uid: String = "u1") -> Subscription {
        Subscription(
            id: uid,
            plan: .plus,
            status: .active,
            periodStart: .now.addingTimeInterval(-3_600),
            periodEnd: .now.addingTimeInterval(86_400),
            tapChargeId: "tap_active",
            autoRenews: true
        )
    }

    private func viewModel(
        store: any SubscriptionStore,
        gateway: any PaymentGateway,
        changes: any EntitlementChangePublishing
    ) -> PaywallViewModel {
        PaywallViewModel(uid: "u1", store: store, gateway: gateway, changes: changes)
    }

    @Test("A restore that finds an active subscription publishes one event and confirms access")
    func restoreWithActiveSubscriptionPublishes() async throws {
        let store = InMemorySubscriptionStore()
        try await store.upsert(activeRecord())
        let changes = RecordingPublisher()
        let model = viewModel(
            store: store,
            gateway: SimulatedTapGateway(store: store, latency: .zero),
            changes: changes
        )

        await model.restore()

        guard case .success = model.restoreState else {
            Issue.record("expected .success, got " + String(describing: model.restoreState))
            return
        }
        #expect(await changes.count() == 1)
        let event = await changes.events.first
        #expect(event?.accountId == "u1")
        #expect(event?.reason == .restore)
        #expect(event?.token == "tap_active", "the token is the charge id, used only for dedupe")
        #expect(model.isPremium, "the paywall's own read confirms what the store holds")
    }

    @Test("A restore that finds nothing still publishes, and grants nothing")
    func restoreWithNothingPublishesButDoesNotGrant() async {
        let store = InMemorySubscriptionStore()
        let changes = RecordingPublisher()
        let model = viewModel(
            store: store,
            gateway: SimulatedTapGateway(store: store, latency: .zero),
            changes: changes
        )

        await model.restore()

        guard case .none = model.restoreState else {
            Issue.record("expected .none, got " + String(describing: model.restoreState))
            return
        }
        #expect(await changes.count() == 1, "a refund can look like 'nothing to restore'")
        #expect(await changes.events.first?.token == nil)
        #expect(model.isPremium == false, "the event is a request to re-read, never a grant")
    }

    @Test("A failed restore publishes nothing")
    func failedRestorePublishesNothing() async {
        let changes = RecordingPublisher()
        let model = viewModel(
            store: InMemorySubscriptionStore(),
            gateway: FailingRestoreGateway(),
            changes: changes
        )

        await model.restore()

        guard case .error = model.restoreState else {
            Issue.record("expected the error state, got " + String(describing: model.restoreState))
            return
        }
        #expect(await changes.count() == 0, "an unreadable answer must not disturb the ceiling")
    }

    @Test("Two restores that both find nothing each publish a refresh request")
    func repeatedEmptyRestoresBothPublish() async {
        let store = InMemorySubscriptionStore()
        let changes = RecordingPublisher()
        let model = viewModel(
            store: store,
            gateway: SimulatedTapGateway(store: store, latency: .zero),
            changes: changes
        )

        await model.restore()
        await model.restore()

        #expect(await changes.count() == 2,
                "a nil token is never deduplicated: each restore is a fresh request to re-read")
    }
}

// MARK: - Production integration

/// A store that holds every entitlement read open until the test releases it, and records the order
/// and concurrency of those reads.
///
/// Deterministic by construction: nothing waits on a sleep. The test subscribes to `began()` and
/// resumes a read with `releaseNext()` / `releaseAll()`, so "the read has started" and "the read may
/// finish" are explicit events rather than a race against a timer.
private actor GatedRecordingStore: SubscriptionStore {

    struct State: Sendable {
        let started: Int
        let completed: Int
        let inFlight: Int
        let maxInFlight: Int
        let startOrder: [Int]
        let completionOrder: [Int]
    }

    let inner: InMemorySubscriptionStore

    private let beganStream: AsyncStream<Void>
    private let beganContinuation: AsyncStream<Void>.Continuation
    private var pending: [CheckedContinuation<Void, Never>] = []

    private var started = 0
    private var completed = 0
    private var inFlight = 0
    private var maxInFlight = 0
    private var startOrder: [Int] = []
    private var completionOrder: [Int] = []

    init(inner: InMemorySubscriptionStore = InMemorySubscriptionStore()) {
        self.inner = inner
        var continuation: AsyncStream<Void>.Continuation!
        beganStream = AsyncStream { continuation = $0 }
        beganContinuation = continuation
    }

    /// Yields once per entitlement read, the moment the read starts.
    func began() -> AsyncStream<Void> { beganStream }

    func releaseNext() {
        guard !pending.isEmpty else { return }
        pending.removeFirst().resume()
    }

    func releaseAll() {
        pending.forEach { $0.resume() }
        pending.removeAll()
    }

    var state: State {
        State(started: started, completed: completed, inFlight: inFlight,
              maxInFlight: maxInFlight, startOrder: startOrder, completionOrder: completionOrder)
    }

    // MARK: SubscriptionStore

    func subscription(for uid: String) async throws -> Subscription? {
        started += 1
        startOrder.append(started)
        inFlight += 1
        maxInFlight = max(maxInFlight, inFlight)
        beganContinuation.yield()
        await withCheckedContinuation { pending.append($0) }
        // The operation is only "completely finished" once the underlying read has returned or
        // thrown, so the counters are released on the way out — including on a throw.
        defer {
            inFlight -= 1
            completed += 1
            completionOrder.append(completed)
        }
        return try await inner.subscription(for: uid)
    }
    func upsert(_ subscription: Subscription) async throws { try await inner.upsert(subscription) }
    func payments(for uid: String) async throws -> [PaymentRecord] { try await inner.payments(for: uid) }
    func record(_ payment: PaymentRecord) async throws { try await inner.record(payment) }
    func succeededPayment(idempotencyKey: String) async throws -> PaymentRecord? {
        try await inner.succeededPayment(idempotencyKey: idempotencyKey)
    }
    func subscriptionChanges(for uid: String) async -> AsyncStream<Subscription?> {
        await inner.subscriptionChanges(for: uid)
    }
}

/// Integration: the real container, the real chain, a real account switch mid-read.
@Suite("Entitlement refresh across an account switch (F13, integration)")
@MainActor
struct EntitlementRefreshAccountSwitchTests {

    private func session(_ uid: String) -> UserSession {
        UserSession(id: uid, displayName: uid, role: .student, plan: .free,
                    groupIds: [], email: uid + "@example.test", isEmailVerified: true)
    }

    private func container(_ store: GatedRecordingStore) -> AppContainer {
        AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: store
        )
    }

    @Test("A delayed u1 read cannot overwrite the new account's entitlement after a switch")
    func staleReadCannotOverwriteTheNewAccount() async {
        let store = GatedRecordingStore(inner: InMemorySubscriptionStore(seededWith: [
            Subscription(id: "u1", plan: .pro, status: .active,
                         periodEnd: Date().addingTimeInterval(86_400), autoRenews: true)
        ]))
        let app = container(store)

        // 1. u2 is signed in and its own read lands first: a known baseline to protect.
        app.session = session("u2")
        let baseline = Task { await app.refreshAIEntitlement() }
        let beganStream = await store.began()
        var began = beganStream.makeAsyncIterator()
        _ = await began.next()               // u2's read has started (no sleep involved)
        await store.releaseNext()
        await baseline.value
        #expect(app.aiEntitlement.accountId == "u2")

        // 2. u1 signs in; its read starts and the store holds it open.
        app.session = session("u1")
        let stale = Task { await app.refreshAIEntitlement() }
        _ = await began.next()               // deterministic: u1's read is now in flight

        // 3. The student switches back to u2 before u1's read finishes, then it completes.
        app.session = session("u2")
        await store.releaseNext()
        await stale.value

        // 4. u1's paid answer must not be applied: u2's record still stands, on the free floor.
        #expect(app.aiEntitlement.accountId == "u2",
                "the container must still be showing u2 after u1's late read landed")
        #expect(app.aiEntitlement.plan == .free,
                "u1's Pro record must never become u2's ceiling")
    }
}

// MARK: - FIFO contract

@Suite("Entitlement refresh is serialised (F13, integration)")
@MainActor
struct EntitlementRefreshSerialisationTests {

    /// Runs after every MainActor task that was already enqueued when it was created.
    ///
    /// `refreshAIEntitlement` does all of its queueing synchronously before its first suspension, so a
    /// refresh task that has "run" has either started a read or parked behind its predecessor. A
    /// fence enqueued *after* requests 2 and 3 therefore proves they were both processed — not merely
    /// created — without a sleep, a poll, or a guess about timers.
    private func mainActorFence() async {
        await withCheckedContinuation { continuation in
            Task { @MainActor in continuation.resume() }
        }
    }

    @Test("Queued refreshes run one at a time, in order, and none is dropped")
    func queuedRefreshesAreSerialised() async {
        let store = GatedRecordingStore()
        let app = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: store
        )
        app.session = UserSession(id: "u1", displayName: "u1", role: .student, plan: .free,
                                  groupIds: [], email: "u1@example.test", isEmailVerified: true)

        // Three requests, queued while the first read is still suspended.
        let first = Task { await app.refreshAIEntitlement() }
        let beganStream = await store.began()
        var began = beganStream.makeAsyncIterator()
        _ = await began.next()

        let second = Task { await app.refreshAIEntitlement() }
        let third = Task { await app.refreshAIEntitlement() }

        // Proof that 2 and 3 entered the chain, not just that they were created: after the fence,
        // both have run everything up to their first suspension. If the chain did not serialise,
        // they would have called the store and `started` would already be 3.
        await mainActorFence()
        let queued = await store.state
        #expect(queued.started == 1,
                "requests 2 and 3 must be waiting behind read 1, not reading concurrently")
        #expect(queued.inFlight == 1, "read 1 is still the only operation in flight")

        // Each release lets exactly one read finish, which lets exactly one start.
        await store.releaseNext()
        _ = await began.next()
        await store.releaseNext()
        _ = await began.next()
        await store.releaseNext()

        await first.value
        await second.value
        await third.value

        let state = await store.state

        #expect(state.maxInFlight == 1,
                "two entitlement reads were in flight at once — the chain is not serialising")
        #expect(state.started == 3, "every queued refresh must start")
        #expect(state.completed == 3, "no queued refresh may be dropped")
        #expect(state.startOrder == [1, 2, 3])
        #expect(state.completionOrder == [1, 2, 3],
                "read 2 started before read 1 finished — execution is not FIFO")
    }
}
