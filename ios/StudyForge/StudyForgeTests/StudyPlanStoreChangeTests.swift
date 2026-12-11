//
//  StudyPlanStoreChangeTests.swift
//  StudyForgeTests
//
//  F06-N5 — the store-change contract, and the decorator defect it was hiding.
//
//  WHY THESE EXIST ON TOP OF THE EXECUTABLE HARNESS
//  -------------------------------------------------
//  `tools/tests/f06` already runs the real stores and observes real notifications on Windows, which
//  is where the DELIVERY behaviour is proven. What it cannot do is compile `StudyPlanViewModel`, so it
//  cannot show that the SCREEN reacts correctly: that it accepts its own store's event, refuses
//  another store's, and resolves a decorator to the store that actually writes.
//
//  The centrepiece is `decoratedStoreMatchesTheReaderHoldingTheDecorator`. `AppContainer` hands every
//  screen a `ReminderSyncingStudyPlanStore`, while the notification is posted by the
//  `FileStudyPlanStore` inside it. Comparing the event against the object the screen holds is FALSE in
//  that shape — so the screen would never refresh in production while every test passed. This suite
//  pins the comparison that can be true.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan store change notifications (F06-N5)")
@MainActor
struct StudyPlanStoreChangeTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 3)!
        calendar.firstWeekday = 2
        return calendar
    }

    /// Wednesday 2 December 2026, 10:00 local.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 10))!
    }

    private var input: StudyPlanInput {
        StudyPlanInput(subjects: ["Maths"], weeklyHours: 2, intensity: .light)
    }

    private func aPlan(id: String = "p1") -> StudyPlan {
        StudyPlan(
            id: id,
            input: input,
            sessions: StudyPlanner.schedule(input, now: now, calendar: calendar)
        )
    }

    /// Stands in for `ReminderSyncingStudyPlanStore`'s identity behaviour without needing the
    /// notification services that decorator also requires.
    private final class ForwardingStore: StudyPlanStore, StudyPlanChangeForwarding, @unchecked Sendable {
        let inner: any StudyPlanStore
        init(inner: any StudyPlanStore) { self.inner = inner }
        func all() async throws -> [StudyPlan] { try await inner.all() }
        func plan(id: String) async throws -> StudyPlan? { try await inner.plan(id: id) }
        @discardableResult
        func add(_ plan: StudyPlan) async throws -> StudyPlan { try await inner.add(plan) }
        func delete(id: String) async throws { try await inner.delete(id: id) }
        var changeSource: AnyObject { inner as AnyObject }
    }

    /// Holds one delivered notification. A class rather than a captured `var` because the
    /// `addObserver` block is `@Sendable` under strict concurrency.
    private final class Sink: @unchecked Sendable {
        private let lock = NSLock()
        private var stored: Notification?
        func record(_ notification: Notification) {
            lock.lock()
            stored = notification
            lock.unlock()
        }
        var event: Notification? {
            lock.lock()
            defer { lock.unlock() }
            return stored
        }
    }

    /// Performs `body` with an observer installed and returns the first event it saw.
    private func firstEvent(_ body: () async -> Void) async -> Notification? {
        let sink = Sink()
        let token = NotificationCenter.default.addObserver(
            forName: .studyPlanStoreDidChange, object: nil, queue: nil
        ) { sink.record($0) }
        await body()
        NotificationCenter.default.removeObserver(token)
        return sink.event
    }


    // MARK: The identity contract

    @Test("A plain store is its own announcement identity")
    func plainStoreIdentityIsItself() {
        let store = InMemoryStudyPlanStore()
        #expect(StudyPlanChangeScope.identity(of: store) === (store as AnyObject))
    }

    @Test("A decorator resolves to the store that actually writes")
    func decoratorResolvesToInnerStore() {
        let inner = InMemoryStudyPlanStore()
        let decorator = ForwardingStore(inner: inner)

        #expect(StudyPlanChangeScope.identity(of: decorator) === (inner as AnyObject))
        #expect(StudyPlanChangeScope.identity(of: decorator) !== (decorator as AnyObject))
    }

    @Test("Nested decorators still resolve to one identity")
    func nestedDecoratorsResolveToOneIdentity() {
        let inner = InMemoryStudyPlanStore()
        let once = ForwardingStore(inner: inner)
        let twice = ForwardingStore(inner: once)

        #expect(StudyPlanChangeScope.identity(of: twice) === StudyPlanChangeScope.identity(of: inner))
    }

    // MARK: The screen's reaction

    @Test("The screen accepts the event its DECORATED store raises")
    func decoratedStoreMatchesTheReaderHoldingTheDecorator() async throws {
        let inner = InMemoryStudyPlanStore()
        let decorator = ForwardingStore(inner: inner)
        let viewModel = StudyPlanViewModel(
            store: decorator, now: { [now] in now }, calendar: calendar
        )
        await viewModel.load()

        let event = try #require(await firstEvent { try? await decorator.add(aPlan()) })

        #expect(viewModel.acceptsStoreChange(event))
        #expect(viewModel.handleStoreChange(event))
    }

    @Test("The screen refuses another store's event, so one account cannot repaint another")
    func foreignStoreEventIsRefused() async throws {
        let mine = InMemoryStudyPlanStore()
        let theirs = InMemoryStudyPlanStore()
        let viewModel = StudyPlanViewModel(store: mine, now: { [now] in now }, calendar: calendar)
        await viewModel.load()

        let event = try #require(await firstEvent { try? await theirs.add(aPlan(id: "p-theirs")) })

        #expect(!viewModel.acceptsStoreChange(event))
        #expect(!viewModel.handleStoreChange(event))
    }

    @Test("A failed write is not a change, so the screen is never told about one")
    func failedWriteAnnouncesNothing() async {
        let store = InMemoryStudyPlanStore()
        await store.forceFailure(.storageFailed)

        let event = await firstEvent { try? await store.add(aPlan()) }
        #expect(event == nil)
    }

    @Test("A notification with no object cannot be attributed, so it is refused")
    func unscopedEventIsRefused() {
        let store = InMemoryStudyPlanStore()
        let event = Notification(name: .studyPlanStoreDidChange, object: nil)
        #expect(!StudyPlanChangeScope.accepts(event, from: store))
    }

    @Test("A different notification name is never accepted")
    func foreignNameIsRefused() {
        let store = InMemoryStudyPlanStore()
        let event = Notification(name: .init("SomethingElse.didChange"), object: store)
        #expect(!StudyPlanChangeScope.accepts(event, from: store))
    }

    @Test("Handling an accepted event leaves the freshly written plan on screen")
    func handlingAnAcceptedEventShowsTheWrittenPlan() async throws {
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanViewModel(store: store, now: { [now] in now }, calendar: calendar)
        await viewModel.load()

        let written = aPlan(id: "p-live")
        let event = try #require(await firstEvent { try? await store.add(written) })
        #expect(viewModel.handleStoreChange(event))

        // The refresh is a `Task`; yield until it has landed, so the assertion is about the result
        // rather than about how fast the scheduler happened to be.
        for _ in 0..<50 where viewModel.plan?.id != written.id {
            await Task.yield()
        }
        #expect(viewModel.plan?.id == written.id)
    }
}
