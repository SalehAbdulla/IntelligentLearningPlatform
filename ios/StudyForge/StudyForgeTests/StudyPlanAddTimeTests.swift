//
//  StudyPlanAddTimeTests.swift
//  StudyForgeTests
//
//  F06 G09 · F07 → F06 — asking for MORE study time, through the screen's own flow.
//
//  WHAT THIS SUITE ADDS TO THE EXECUTABLE HARNESS
//  ----------------------------------------------
//  `tools/tests/f06` (§20) proves the arithmetic on Windows: that 60 requested minutes produce 60
//  more minutes, that a full week refuses, and that history survives. What it cannot compile is
//  `StudyPlanViewModel`, so it cannot show the ORDER the sheet enforces — that proposing writes
//  nothing, that a stale proposal is dropped rather than applied, that a refused write leaves the
//  stored plan alone, and that confirmation performs exactly ONE write.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Add study time to a subject (F06 G09, F07 → F06)")
@MainActor
struct StudyPlanAddTimeTests {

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

    /// Blocks are expressed on the real weekday of the day the fixture uses.
    private var tomorrow: Int { calendar.component(.weekday, from: day(1)) }

    /// A plan whose only availability is 17:00–20:00 tomorrow, at 30-minute sessions.
    private func plan(
        blockHours: [Int] = [17, 18, 19],
        sessions: [StudySession] = []
    ) -> StudyPlan {
        let blocks = blockHours.map { TimeSlot(weekday: tomorrow, startMinute: $0 * 60) }
        let input = StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            intensity: .light,
            timeBlocks: blocks
        )
        return StudyPlan(id: "p1", input: input, sessions: sessions)
    }

    private func session(
        at hour: Int, minutes: Int = 30, id: String, subject: String = "Maths"
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day(1))!
        )
    }

    private func minutes(_ sessions: [StudySession]) -> Int {
        sessions.reduce(0) { $0 + $1.estimatedMinutes }
    }

    private func makeViewModel(store: any StudyPlanStore) -> StudyPlanViewModel {
        StudyPlanViewModel(store: store, now: { [now] in now }, calendar: calendar)
    }

    // MARK: Proposing

    @Test("Requesting extra time writes nothing until it is confirmed")
    func proposingWritesNothing() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 60))

        #expect(viewModel.addTimeProposal != nil)
        let stored = try? await store.all()
        #expect(stored?.first?.sessions == seeded.sessions)
        #expect(stored?.first?.updatedAt == seeded.updatedAt)
    }

    @Test("The preview measures GROWTH, not movement")
    func previewReportsGrowth() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let viewModel = makeViewModel(store: InMemoryStudyPlanStore(seededWith: [seeded]))
        await viewModel.load()

        viewModel.beginAddStudyTime(
            AddStudyTimeRequest(subject: "Maths", extraMinutes: 60, topic: "Fractions")
        )
        let proposal = viewModel.addTimeProposal

        #expect(proposal?.addedMinutes == 60)
        #expect(proposal?.request.topic == "Fractions")
        #expect(proposal.map { minutes($0.proposedSessions) } == minutes(seeded.sessions) + 60)
    }

    // MARK: Confirming

    @Test("Confirming writes exactly one plan, and the plan is 60 minutes longer")
    func confirmingGrowsTheStoredPlan() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 60))
        await viewModel.confirmAddStudyTime()

        #expect(viewModel.addTimePhase == .idle)
        let plans = (try? await store.all()) ?? []
        #expect(plans.count == 1)
        #expect(minutes(plans.first?.sessions ?? []) == minutes(seeded.sessions) + 60)
        #expect(plans.first?.sessions.contains { $0.id == "m-1" } == true)
    }

    @Test("Cancelling leaves the stored plan byte-for-byte as it was")
    func cancellingWritesNothing() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 60))
        viewModel.cancelAddStudyTime()

        let stored = try? await store.all()
        #expect(viewModel.addTimePhase == .idle)
        #expect(stored?.first?.sessions == seeded.sessions)
        #expect(stored?.first?.updatedAt == seeded.updatedAt)
    }


    @Test("A plan that moved after the preview is refused, not applied")
    func staleProposalIsRefused() async throws {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 60))

        // Another surface completes the session while the sheet is open.
        var changed = seeded
        changed.sessions[0].status = .completed
        changed.updatedAt = seeded.updatedAt.addingTimeInterval(30)
        try await store.add(changed)

        await viewModel.confirmAddStudyTime()

        #expect(viewModel.addTimeStaleRejected)
        let stored = try #require(try await store.all()).first
        #expect(stored?.sessions.first?.status == .completed)
        #expect(minutes(stored?.sessions ?? []) == minutes(seeded.sessions))
    }

    @Test("A refused write leaves the stored plan alone and keeps the sheet open")
    func failedPersistencePreservesThePlan() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 60))
        await store.forceFailure(.storageFailed)
        await viewModel.confirmAddStudyTime()

        #expect(viewModel.addTimeError != nil)
        #expect(viewModel.addTimeCanAccept, "the sheet stays open so the student can retry")

        await store.forceFailure(nil)
        let stored = try? await store.all()
        #expect(stored?.first?.sessions == seeded.sessions, "nothing was written")
        #expect(minutes(stored?.first?.sessions ?? []) == minutes(seeded.sessions))
    }

    @Test("An unknown subject never opens a confirmable sheet")
    func unknownSubjectIsRefused() async {
        let seeded = plan(sessions: [session(at: 17, id: "m-1")])
        let viewModel = makeViewModel(store: InMemoryStudyPlanStore(seededWith: [seeded]))
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Chemistry", extraMinutes: 30))

        #expect(viewModel.addTimeRefusal == .unknownSubject("Chemistry"))
        #expect(!viewModel.addTimeCanAccept)
    }

    @Test("A week with no room offers no Accept")
    func insufficientCapacityOffersNoAccept() async {
        // One hour of availability, already full.
        let seeded = plan(
            blockHours: [17],
            sessions: [
                session(at: 17, id: "a"),
                session(at: 17, minutes: 30, id: "b", subject: "Physics"),
            ]
        )
        let viewModel = makeViewModel(store: InMemoryStudyPlanStore(seededWith: [seeded]))
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 30))

        guard case .insufficientCapacity(let proposal) = viewModel.addTimePhase else {
            Issue.record("expected insufficientCapacity, got \(viewModel.addTimePhase)")
            return
        }
        #expect(!viewModel.addTimeCanAccept)
        #expect(proposal.shortfallMinutes == 30)
    }

    @Test("The added sessions are appended, and no existing session is touched")
    func existingSessionsArePreserved() async {
        var done = session(at: 17, id: "done-1")
        done.status = .completed
        let seeded = plan(sessions: [done])
        let store = InMemoryStudyPlanStore(seededWith: [seeded])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        viewModel.beginAddStudyTime(AddStudyTimeRequest(subject: "Maths", extraMinutes: 30))
        await viewModel.confirmAddStudyTime()

        let stored = try? await store.all()
        let sessions = stored?.first?.sessions ?? []
        #expect(sessions.first == done, "the completed session is byte-identical and still first")
        #expect(sessions.count == 2)
        #expect(!AddStudyTimePlanner.hasOverlap(sessions))
    }
}

