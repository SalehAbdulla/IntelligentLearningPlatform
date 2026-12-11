//
//  StudyPlanViewModelTests.swift
//  StudyForgeTests
//
//  Tests for F06's week view: loading the plan, grouping sessions by day, and the actions.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan week view (F06)")
@MainActor
struct StudyPlanViewModelTests {

    private let day = Date(timeIntervalSince1970: 1_000_000)

    private func session(
        id: String,
        day: Date,
        hour: Int = 17,
        status: StudySessionStatus = .pending
    ) -> StudySession {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        return StudySession(id: id, subject: "Maths", estimatedMinutes: 45, scheduledAt: date, status: status)
    }

    private func plan(sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions
        )
    }

    @Test("An empty store shows the empty state")
    func emptyStore() async {
        let viewModel = StudyPlanViewModel(store: InMemoryStudyPlanStore())
        await viewModel.load()
        #expect(viewModel.isEmpty)
        #expect(viewModel.plan == nil)
    }

    @Test("Sessions are grouped by day, each group ordered by time")
    func sessionsGroupByDay() async {
        let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? day
        let store = InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [
                session(id: "s2", day: day, hour: 19),
                session(id: "s1", day: day, hour: 17),
                session(id: "s3", day: nextDay, hour: 17),
            ])
        ])
        let viewModel = StudyPlanViewModel(store: store)

        await viewModel.load()

        let groups = viewModel.sessionsByDay
        #expect(groups.count == 2)
        #expect(groups.first?.sessions.map(\.id) == ["s1", "s2"], "same day, earliest first")
    }

    @Test("Marking a session done persists the new status")
    func markDonePersists() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        await viewModel.markDone(session(id: "s1", day: day))

        #expect(viewModel.plan?.sessions.first?.status == .completed)
        #expect(try await store.plan(id: "p1")?.sessions.first?.status == .completed)
    }

    @Test("Skipping a session persists the new status")
    func skipPersists() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        await viewModel.skip(session(id: "s1", day: day))

        #expect(viewModel.plan?.sessions.first?.status == .skipped)
    }

    @Test("Re-planning regenerates the sessions from the same input")
    func replanRegenerates() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        await viewModel.replan()

        // The input has 8 weekly hours at balanced (45 min) → 10 sessions, so the single old session
        // is replaced by a full week.
        #expect(viewModel.plan?.sessions.count == 10)
    }

    @Test("Starting a session marks it in progress, and starting again does not reset the clock")
    func startMarksInProgress() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        await viewModel.start(session(id: "s1", day: day))

        let started = try #require(viewModel.plan?.sessions.first)
        #expect(started.isInProgress)
        #expect(started.startedAt != nil)

        await viewModel.start(session(id: "s1", day: day))
        #expect(viewModel.plan?.sessions.first?.startedAt == started.startedAt, "a second start is a no-op")
    }

    @Test("Rescheduling pushes the session one day and returns it to pending")
    func reschedulePushesADay() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [session(id: "s1", day: day, status: .completed)])
        ])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        let original = try #require(viewModel.plan?.sessions.first)
        let expected = try #require(Calendar.current.date(byAdding: .day, value: 1, to: original.scheduledAt))

        await viewModel.reschedule(original)

        let moved = try #require(viewModel.plan?.sessions.first)
        #expect(moved.scheduledAt == expected)
        #expect(moved.status == .pending)
        #expect(moved.startedAt == nil, "a session moved to another day has not been started on it")
    }

    @Test("The detail rows describe the session, adding a started line once begun")
    func detailRows() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        #expect(viewModel.detailRows(for: target).map(\.id) == ["duration", "scheduled", "status"])

        await viewModel.start(target)

        let begun = try #require(viewModel.session(id: "s1"))
        #expect(viewModel.detailRows(for: begun).map(\.id) == ["duration", "scheduled", "status", "started"])
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = StudyPlanViewModel(store: InMemoryStudyPlanStore())

        #expect(viewModel.title == L10n.planTitle.string)
        #expect(viewModel.emptyTitle == L10n.planEmptyTitle.string)
        #expect(viewModel.weekHeading == L10n.planWeekHeading.string)
        #expect(viewModel.markDoneTitle == L10n.planMarkDone.string)
        #expect(viewModel.skipTitle == L10n.planSkip.string)
        #expect(viewModel.replanTitle == L10n.planReplan.string)
        #expect(viewModel.sessionDetailTitle == L10n.planSessionDetail.string)
        #expect(viewModel.statusTitle(.completed) == L10n.planStatusCompleted.string)
        #expect(viewModel.durationTitle(45) == L10n.planMinutes.string(45))
    }

    // MARK: - Partial load (FIX-06)

    /// A store whose load result the test can change between calls.
    ///
    /// NEEDED FOR THE CLEARING RULE: a notice is only proven to be per-load if the SAME view model
    /// stops warning after a good read. One store with two results is the smallest honest way to show
    /// that, and it keeps the assertion deterministic (no second view model, no re-construction).
    private final class SwitchableLoadStore: StudyPlanStore, @unchecked Sendable {
        private let lock = NSLock()
        private var result: StudyPlanLoadResult

        init(_ result: StudyPlanLoadResult) { self.result = result }

        func set(_ result: StudyPlanLoadResult) { lock.withLock { self.result = result } }

        func all() async throws -> [StudyPlan] { lock.withLock { result }.plans }
        func plan(id: String) async throws -> StudyPlan? {
            lock.withLock { result }.plans.first { $0.id == id }
        }
        @discardableResult
        func add(_ plan: StudyPlan) async throws -> StudyPlan { plan }
        func delete(id: String) async throws {}
        func loadAll() async throws -> StudyPlanLoadResult { lock.withLock { result } }
    }

    @Test("A load that could not read a plan says so, and does not present the week as complete")
    func partialLoadIsReported() async {
        let store = SwitchableLoadStore(StudyPlanLoadResult(
            plans: [plan(sessions: [session(id: "s1", day: day)])],
            issues: [
                StudyPlanLoadIssue(id: "plan-broken", reason: "input is not a map", kind: .plan),
                StudyPlanLoadIssue(id: "session-broken", reason: "scheduledAt is not a number", kind: .session),
            ]
        ))
        let viewModel = StudyPlanViewModel(store: store)

        await viewModel.load()

        // The readable plan is still shown — a corrupt sibling must not hide it (FIX-06) ...
        #expect(viewModel.plan?.id == "p1")
        // ... but the screen is TOLD, and told which kind of gap it has.
        #expect(viewModel.loadNotice.unreadablePlanIDs == ["plan-broken"])
        #expect(viewModel.loadNotice.unreadableSessionIDs == ["session-broken"])
        #expect(viewModel.isLoadIncomplete)
        #expect(!viewModel.loadNoticeMessage.isEmpty)
    }

    @Test("A clean load leaves no notice behind")
    func cleanLoadHasNoNotice() async {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session(id: "s1", day: day)])])
        let viewModel = StudyPlanViewModel(store: store)

        await viewModel.load()

        #expect(viewModel.plan?.id == "p1")
        #expect(viewModel.loadNotice.isEmpty)
        #expect(!viewModel.isLoadIncomplete)
        #expect(viewModel.loadNoticeMessage.isEmpty)
    }

    @Test("A partial-load notice does not outlive the load that replaced it")
    func noticeIsClearedByNextLoad() async {
        let repaired = plan(sessions: [session(id: "s1", day: day)])
        let store = SwitchableLoadStore(StudyPlanLoadResult(
            plans: [repaired],
            issues: [StudyPlanLoadIssue(id: "plan-broken", reason: "unreadable", kind: .plan)]
        ))
        let viewModel = StudyPlanViewModel(store: store)

        await viewModel.load()
        #expect(viewModel.isLoadIncomplete)

        // The plan is readable again (another device, a repaired document). The next read must stop
        // warning: a notice that outlives its load warns about a plan the student no longer has.
        store.set(StudyPlanLoadResult(plans: [repaired], issues: []))
        await viewModel.load()

        #expect(viewModel.loadNotice.isEmpty)
        #expect(!viewModel.isLoadIncomplete)
        #expect(viewModel.loadNoticeMessage.isEmpty)
    }
}
