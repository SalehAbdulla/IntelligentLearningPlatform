//
//  StudyPlanReplanPreviewTests.swift
//  StudyForgeTests
//
//  F06 G09 (`703:2`) — propose → preview → confirm, and every way it must refuse.
//
//  WHAT THESE PIN THAT THE DIFF TESTS DO NOT
//  -----------------------------------------
//  `StudyPlanDiff` and `ReplanProposer` are pure and already covered by the executable harness. What is
//  NOT covered there is the ORDER the screen enforces: that proposing writes nothing, that cancelling
//  changes nothing, that a second Accept cannot double-write, that a stale proposal is dropped rather
//  than applied, and that a refused write leaves the stored plan alone.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan re-plan preview (F06 G09)")
@MainActor
struct StudyPlanReplanPreviewTests {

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
        StudyPlanInput(subjects: ["Maths", "Physics"], weeklyHours: 4, intensity: .light)
    }

    private func scheduledSessions() -> [StudySession] {
        StudyPlanner.schedule(input, now: now, calendar: calendar)
    }

    private func makeViewModel(store: any StudyPlanStore) -> StudyPlanViewModel {
        StudyPlanViewModel(store: store, now: { [now] in now }, calendar: calendar)
    }

    /// A store holding ONE plan built from `sessions`, using the fixture's own input.
    private func seededStore(_ sessions: [StudySession]) -> InMemoryStudyPlanStore {
        InMemoryStudyPlanStore(seededWith: [
            StudyPlan(id: "p1", input: input, sessions: sessions),
        ])
    }

    // MARK: Proposing

    @Test("Opening the preview writes nothing and leaves the live plan untouched")
    func proposingWritesNothing() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let before = viewModel.plan
        viewModel.beginReplan()

        #expect(viewModel.plan == before, "the plan in memory is the same value")
        #expect(viewModel.isReplanPreviewPresented)
        if case .preview = viewModel.replanPreview {} else {
            Issue.record("expected a confirmable preview, got \(viewModel.replanPreview)")
        }
        #expect(await store.all().first?.sessions.count == sessions.count, "and nothing reached the store")
    }

    @Test("A week that would not change is not offered for confirmation")
    func unchangedWeekOffersNoAccept() async {
        let sessions = scheduledSessions()
        let viewModel = makeViewModel(store: seededStore(sessions))
        await viewModel.load()

        viewModel.beginReplan()

        if case .unchanged = viewModel.replanPreview {} else {
            Issue.record("expected .unchanged, got \(viewModel.replanPreview)")
        }
        #expect(!viewModel.replanCanAccept, "Accept is not offered")
        #expect(viewModel.isReplanPreviewPresented, "but the numbers are still shown")
    }

    // MARK: Cancelling

    @Test("Keeping the current plan closes the sheet and changes nothing")
    func cancelChangesNothing() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        viewModel.cancelReplan()

        #expect(viewModel.replanPreview == .idle)
        #expect(!viewModel.isReplanPreviewPresented)
        #expect(await store.all().first?.sessions.count == sessions.count)
    }

    // MARK: Confirming

    @Test("Accepting saves exactly the previewed plan and closes the sheet")
    func acceptingSaves() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        guard let proposal = viewModel.replanProposal else {
            Issue.record("no proposal to accept")
            return
        }

        await viewModel.confirmReplan()

        #expect(viewModel.replanPreview == .idle)
        #expect(viewModel.lastReplanOutcome == .saved)
        let stored = await store.all().first
        #expect(stored?.sessions.count == proposal.proposedSessions.count)
        #expect(Set(stored?.sessions.map(\.id) ?? []) == Set(proposal.proposedSessions.map(\.id)))
    }

    @Test("A second Accept cannot write twice")
    func duplicateConfirmationIsRefused() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        await viewModel.confirmReplan()
        let afterFirst = await store.all().first

        // The sheet is closed, so there is no proposal left to confirm — the phase IS the guard.
        #expect(viewModel.replanPreview == .idle)
        await viewModel.confirmReplan()
        #expect(await store.all().first == afterFirst, "the stored plan is identical after the second call")
    }

    @Test("A proposal made stale by a completion is dropped, never written over the student's work")
    func staleProposalIsRejected() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        let firstProposal = viewModel.replanProposal
        #expect(firstProposal != nil)

        // Something else changes the plan while the preview is open: the student marks a session done.
        guard let firstSession = viewModel.plan?.sessions.first else {
            Issue.record("the seeded plan has no sessions")
            return
        }
        await viewModel.markDone(firstSession)

        await viewModel.confirmReplan()

        #expect(viewModel.replanStaleRejected, "the stale proposal was refused")
        #expect(viewModel.replanProposal != firstProposal, "and a fresh comparison replaced it")
        let stored = await store.all().first
        #expect(stored?.sessions.contains { $0.id == firstSession.id && $0.status == .completed } == true,
                "the completion the student just made is still on disk")
    }

    @Test("A store that cannot be read or written keeps the sheet open and the stored plan untouched")
    func failedWriteKeepsOriginal() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        await store.forceFailure(.storageFailed)

        await viewModel.confirmReplan()

        #expect(viewModel.replanPreviewError != nil, "the reason is shown where the decision was made")
        #expect(viewModel.lastReplanOutcome != .saved, "and success is never claimed")
        if case .preview = viewModel.replanPreview {} else {
            Issue.record("the student is returned to the comparison, not thrown out of it")
        }

        await store.forceFailure(nil)
        #expect(await store.all().first?.sessions.count == sessions.count, "the original plan is intact")
    }

    @Test("Completed history is carried through the write, with its status")
    func historySurvivesConfirmation() async {
        var sessions = scheduledSessions()
        guard sessions.count >= 3 else {
            Issue.record("fixture too small")
            return
        }
        sessions[0].status = .completed
        let completedID = sessions[0].id

        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        await viewModel.confirmReplan()

        let stored = await store.all().first
        #expect(stored?.sessions.contains { $0.id == completedID && $0.status == .completed } == true,
                "the completed session is still there, still finished")
    }

    // MARK: Revalidation reads the STORE, not the screen's copy (corrected 2 Dec 2026)

    @Test("A write from another surface between propose and confirm is not overwritten")
    func concurrentWriteIsDetected() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        #expect(viewModel.replanProposal != nil)

        // A DIFFERENT writer reaches the same store directly — the other device, another screen, a
        // factory actor. The screen's in-memory copy knows nothing about it.
        guard var foreign = await store.all().first else {
            Issue.record("the seeded store is empty")
            return
        }
        guard let target = foreign.sessions.first else {
            Issue.record("the seeded plan has no sessions")
            return
        }
        foreign.sessions[0].status = .completed
        foreign.updatedAt = now.addingTimeInterval(120)
        try? await store.add(foreign)

        await viewModel.confirmReplan()

        #expect(viewModel.replanStaleRejected, "re-reading the store caught a write the screen never saw")
        // The other writer's work is intact — the whole point of refusing.
        let stored = await store.all().first
        #expect(stored?.sessions.first(where: { $0.id == target.id })?.status == .completed,
                "the foreign completion survives")
    }

    @Test("An unreadable store refuses the confirmation instead of writing blind")
    func unreadableStoreRefusesConfirmation() async {
        var sessions = scheduledSessions()
        sessions.removeLast()
        let store = seededStore(sessions)
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginReplan()
        await store.forceFailure(.storageFailed)

        await viewModel.confirmReplan()

        #expect(viewModel.replanPreviewError != nil, "the refusal is reported where the decision was made")
        #expect(viewModel.lastReplanOutcome != .saved, "and success is never claimed")
        if case .preview = viewModel.replanPreview {} else {
            Issue.record("the student stays on the comparison rather than losing it")
        }
    }
}
