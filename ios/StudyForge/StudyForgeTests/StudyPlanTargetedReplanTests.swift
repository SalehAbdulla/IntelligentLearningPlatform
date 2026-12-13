//
//  StudyPlanTargetedReplanTests.swift
//  StudyForgeTests
//
//  F06 G09 + F07 → F06 — a re-plan that names WHAT to move, and nothing else moves.
//
//  WHAT THIS SUITE ADDS TO THE PURE HARNESS
//  ----------------------------------------
//  `ReplanRequest` and `ReplanProposer` are pure and their arithmetic is executed by
//  `tools/tests/f06`. What only the view model can show is the ORDER G09 promises: propose writes
//  nothing, a stale proposal is dropped rather than applied, and exactly ONE plan is written when the
//  student confirms — the plan they were shown.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Targeted study plan re-plan (F06 G09, F07 → F06)")
@MainActor
struct StudyPlanTargetedReplanTests {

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

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private var input: StudyPlanInput {
        StudyPlanInput(subjects: ["Maths", "Physics"], weeklyHours: 8, intensity: .light)
    }

    /// A plan whose day-1 sessions sit at a non-canonical hour, so a re-plan of that day has work to
    /// do. Every other day is exactly what the planner produced.
    private func planWithDisturbedSecondDay(id: String = "p1") -> StudyPlan {
        var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
        if let index = sessions.firstIndex(where: { calendar.startOfDay(for: $0.scheduledAt) == day(1) }) {
            sessions[index].scheduledAt = calendar.date(
                bySettingHour: 20, minute: 0, second: 0, of: day(1)
            ) ?? sessions[index].scheduledAt
        }
        return StudyPlan(id: id, input: input, sessions: sessions)
    }

    private func makeViewModel(store: any StudyPlanStore) -> StudyPlanViewModel {
        StudyPlanViewModel(store: store, now: { [now] in now }, calendar: calendar)
    }

    private func seededStore(_ plan: StudyPlan) -> InMemoryStudyPlanStore {
        InMemoryStudyPlanStore(seededWith: [plan])

    // MARK: Proposing

    @Test("A targeted re-plan writes nothing until it is confirmed")
    func proposingWritesNothing() async {
        let plan = planWithDisturbedSecondDay()
        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))

        #expect(viewModel.replanProposal != nil)
        let stored = try? await store.all()
        #expect(stored?.first?.sessions == plan.sessions)
        #expect(stored?.first?.updatedAt == plan.updatedAt)
    }

    @Test("A targeted proposal offers only the days the student named")
    func proposalScopeIsTheRequest() async {
        let plan = planWithDisturbedSecondDay()
        let viewModel = makeViewModel(store: seededStore(plan))
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))
        let proposal = viewModel.replanProposal

        #expect(proposal?.request == ReplanRequest.days([day(1)], calendar: calendar))
        #expect(proposal?.targetedCount ?? 0 > 0)

        let outsideBefore = plan.sessions.filter {
            calendar.startOfDay(for: $0.scheduledAt) != day(1)
        }
        let outsideAfter = (proposal?.proposedSessions ?? []).filter {
            calendar.startOfDay(for: $0.scheduledAt) != day(1)
        }
        #expect(outsideBefore == outsideAfter)
    }

    @Test("Confirming writes exactly one plan, and it is the one that was previewed")
    func confirmingWritesOnce() async {
        let plan = planWithDisturbedSecondDay()
        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))
        let previewed = viewModel.replanProposal
        await viewModel.confirmReplan()

        #expect(viewModel.replanPreview == .idle)
        #expect(viewModel.lastReplanOutcome == .saved)

        let plans = (try? await store.all()) ?? []
        #expect(plans.count == 1)
        #expect(plans.first?.sessions == previewed?.proposedSessions)
    }

    @Test("Cancelling leaves the plan byte-for-byte as it was")
    func cancellingWritesNothing() async {
        let plan = planWithDisturbedSecondDay()
        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))
        viewModel.cancelReplan()

        let stored = try? await store.all()
        #expect(stored?.first?.sessions == plan.sessions)
        #expect(stored?.first?.updatedAt == plan.updatedAt)
    }

    @Test("A plan that moved after the preview is refused, not applied")
    func staleProposalIsRefused() async throws {
        let plan = planWithDisturbedSecondDay()
        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))

        // Another surface completes a session while the preview is on screen.
        var changed = plan
        changed.sessions[0].status = .completed
        changed.updatedAt = plan.updatedAt.addingTimeInterval(30)
        try await store.add(changed)

        await viewModel.confirmReplan()

        #expect(viewModel.replanStaleRejected)
        let stored = try #require(try await store.all()).first
        #expect(stored?.sessions.first?.status == .completed)
        #expect(stored?.updatedAt == changed.updatedAt)
    }

    @Test("An empty scope offers nothing to confirm, and never re-plans the week")
    func emptyScopeIsUnchanged() async {
        let plan = planWithDisturbedSecondDay()
        let viewModel = makeViewModel(store: seededStore(plan))
        await viewModel.load()

        viewModel.beginReplan(.subjects([]))

        if case .unchanged = viewModel.replanPreview {
            #expect(!viewModel.replanCanAccept)
        } else {
            Issue.record("an empty scope must report .unchanged, got \(viewModel.replanPreview)")
        }
    }

    @Test("History inside the scope is preserved when the request is confirmed")
    func historyInsideScopeSurvives() async throws {
        var plan = planWithDisturbedSecondDay()
        guard let index = plan.sessions.firstIndex(where: {
            calendar.startOfDay(for: $0.scheduledAt) == day(1)
        }) else {
            Issue.record("fixture must place a session on day 1")
            return
        }
        plan.sessions[index].status = .completed
        let done = plan.sessions[index]

        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.days([day(1)], calendar: calendar))
        if viewModel.replanCanAccept {
            await viewModel.confirmReplan()
        }

        let stored = try #require(try await store.all()).first
        let kept = stored?.sessions.first { $0.id == done.id }
        #expect(kept?.status == .completed)
        #expect(kept?.scheduledAt == done.scheduledAt)
    }

    @Test("Targeting one subject leaves the other subject's sessions untouched")
    func subjectScopePreservesTheOtherSubject() async throws {
        let plan = planWithDisturbedSecondDay()
        let store = seededStore(plan)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan(.subjects(["maths"]))
        await viewModel.confirmReplan()

        let stored = try #require(try await store.all()).first
        let physicsBefore = plan.sessions.filter { $0.subject == "Physics" }
        let physicsAfter = (stored?.sessions ?? []).filter { $0.subject == "Physics" }
        #expect(physicsBefore == physicsAfter)
    }
}

    }
