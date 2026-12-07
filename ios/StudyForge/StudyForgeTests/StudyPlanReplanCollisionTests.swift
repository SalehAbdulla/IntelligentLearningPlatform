//
//  StudyPlanReplanCollisionTests.swift
//  StudyForgeTests
//
//  F06-E — a re-plan must not double-book, against history OR against itself.
//
//  WHY A SEPARATE SUITE
//  --------------------
//  `StudyPlanReplanHistoryTests` (M5's file, unchanged here) proves the count invariant, the
//  preservation of ids/statuses and that a refusal writes nothing. It checks fresh-versus-PRESERVED
//  collisions. It never checked fresh-versus-FRESH, because until 2 Dec 2026 the planner was assumed
//  to produce a collision-free pool — an assumption that was false. This suite closes that gap
//  without editing a file outside this feature's write access.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Re-plan collision safety (F06 E)")
@MainActor
struct StudyPlanReplanCollisionTests {

    /// Pinned instants — never `Date.now`.
    private let t0 = Date(timeIntervalSince1970: 1_772_971_200)
    private let t1 = Date(timeIntervalSince1970: 1_772_974_800)

    private func makeInput(weeklyHours: Int = 8) -> StudyPlanInput {
        StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: weeklyHours,
            examDates: [],
            intensity: .light          // 30-minute sessions
        )
    }

    private func plan(completed: [Int] = [], skipped: [Int] = []) -> StudyPlan {
        var sessions = StudyPlanner.schedule(makeInput(), now: t0)
        for index in completed where index < sessions.count { sessions[index].status = .completed }
        for index in skipped where index < sessions.count { sessions[index].status = .skipped }
        return StudyPlan(id: "plan-1", input: makeInput(), sessions: sessions, createdAt: t0, updatedAt: t0)
    }

    private func viewModel(_ plan: StudyPlan) -> (StudyPlanViewModel, InMemoryStudyPlanStore) {
        let store = InMemoryStudyPlanStore(seededWith: [plan])
        let clock = t1
        return (StudyPlanViewModel(store: store, now: { clock }), store)
    }

    // MARK: The invariant

    @Test("A re-plan never leaves two sessions overlapping — against history or against itself")
    func replanIsCollisionFree() async throws {
        // History sits in the middle of the pool, so fresh placements must route around it AND pack
        // around each other; that is exactly the pair of conditions the old code got wrong.
        let seeded = plan(completed: [2, 7], skipped: [11])
        let (vm, store) = viewModel(seeded)

        await vm.load()
        await vm.replan()

        #expect(vm.lastReplanOutcome == .saved, "a feasible re-plan must save")
        let saved = try #require(try await store.all().first)

        let report = SessionCollisions.report(saved.sessions, calendar: .current)
        #expect(report.isComplete, "every saved session is expressible inside one day")
        #expect(
            report.overlappingPairs.isEmpty,
            "overlapping pairs after re-plan: \(report.overlappingPairs)"
        )

        // Fresh-vs-fresh specifically: the preserved sessions cannot be the cause of an overlap
        // among sessions that were placed by this run.
        let preservedIDs = Set(
            seeded.sessions.filter { $0.status != .pending }.map(\.id)
        )
        let placed = saved.sessions.filter { !preservedIDs.contains($0.id) }
        #expect(placed.count == saved.sessions.count - preservedIDs.count)
        let placedOnly = SessionCollisions.report(placed, calendar: .current)
        #expect(placedOnly.overlappingPairs.isEmpty,
                "fresh placements overlap each other: \(placedOnly.overlappingPairs)")
    }

    @Test("History keeps its exact times and statuses through a re-plan")
    func historyIsUntouched() async throws {
        let seeded = plan(completed: [2], skipped: [5])
        let history = seeded.sessions.filter { $0.status != .pending }
        let (vm, store) = viewModel(seeded)

        await vm.load()
        await vm.replan()

        let saved = try #require(try await store.all().first)
        for original in history {
            let after = try #require(saved.sessions.first { $0.id == original.id })
            #expect(after.scheduledAt == original.scheduledAt, "a saved session never moves")
            #expect(after.status == original.status, "a saved session never changes state")
        }
    }
}
