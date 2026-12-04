//
//  StudyPlanRescheduleTests.swift
//  StudyForgeTests
//
//  G06's drag-to-reschedule and the two write-path corrections that came with it (2 Dec 2026).
//
//  WHAT THESE CASES ADD THAT THE HARNESS CANNOT
//  -------------------------------------------
//  `tools/tests/f06/run.sh` proves `SessionRescheduler` is pure and correct — twelve cases, executed on
//  Windows. What it cannot reach is the VIEW MODEL: the read of the plan ON DISK, the single write, the
//  refusal path leaving the store untouched, and the wizard's duration gate. Those need a store and an
//  actor hop, so they live here and run on the macOS runner.
//
//  Every case is clock-pinned (CONTRIBUTING §7) and asserts observable state — what the view model
//  exposes and what the store holds — never a private detail.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Reschedule: a drag never rewrites what it did not validate (G06)")
@MainActor
struct StudyPlanRescheduleTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private var calendar: Calendar { .current }
    private var baseDay: Date { calendar.startOfDay(for: now) }
    private var tomorrow: Date { calendar.date(byAdding: .day, value: 1, to: baseDay) ?? baseDay }

    private func at(_ hour: Int, on day: Date, minutes: Int = 60, subject: String = "Maths",
                    status: StudySessionStatus = .pending, id: String) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day,
            status: status
        )
    }

    /// A plan whose declared availability is 17:00–20:00 on tomorrow's weekday, so a drag between those
    /// hours is legal and a drag outside them is not.
    private func plan(sessions: [StudySession]) -> StudyPlan {
        let weekday = calendar.component(.weekday, from: tomorrow)
        let input = StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            intensity: .light,
            timeBlocks: [17, 18, 19].map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
        )
        return StudyPlan(input: input, sessions: sessions)
    }

    private func makeViewModel(seededWith plan: StudyPlan) async -> (StudyPlanViewModel, InMemoryStudyPlanStore) {
        let store = InMemoryStudyPlanStore(seededWith: [plan])
        let pinned = now
        let viewModel = StudyPlanViewModel(store: store, now: { pinned }, calendar: calendar)
        await viewModel.load()
        return (viewModel, store)
    }

    // MARK: The accepted drop

    @Test("A legal drop writes once, and the store holds the new time")
    func legalDropWritesOnce() async throws {
        let session = at(18, on: tomorrow, id: "s-1")
        let (viewModel, store) = await makeViewModel(seededWith: plan(sessions: [session]))

        let outcome = await viewModel.moveSession(id: "s-1", toDay: tomorrow, startMinute: 19 * 60)

        guard case .moved = outcome else {
            Issue.record("a legal drop must move: got \(outcome)")
            return
        }
        #expect(viewModel.lastMoveIssues.isEmpty, "no rule objected")
        #expect(viewModel.lastMoveRefusal == nil, "and nothing was refused outright")

        let stored = await store.all()
        #expect(stored.count == 1, "one plan, still")
        let movedSession = try #require(stored.first?.sessions.first)
        #expect(movedSession.id == "s-1", "the identity survived, so the detail sheet still resolves it")
        #expect(calendar.component(.hour, from: movedSession.scheduledAt) == 19, "it is where it was dropped")
    }

    @Test("The drop selects the day it landed on, so the moved block is the one that is marked")
    func dropSelectsItsDay() async throws {
        let session = at(18, on: tomorrow, id: "s-1")
        let (viewModel, _) = await makeViewModel(seededWith: plan(sessions: [session]))

        await viewModel.moveSession(id: "s-1", toDay: tomorrow, startMinute: 19 * 60)

        #expect(viewModel.selectedDate == calendar.startOfDay(for: tomorrow))
    }

    // MARK: The refused drop

    @Test("A drop onto another session writes NOTHING, and the store still holds the original time")
    func refusedDropWritesNothing() async throws {
        let first = at(17, on: tomorrow, id: "s-1")
        let second = at(18, on: tomorrow, subject: "Physics", id: "s-2")
        let (viewModel, store) = await makeViewModel(seededWith: plan(sessions: [first, second]))

        let outcome = await viewModel.moveSession(id: "s-1", toDay: tomorrow, startMinute: 18 * 60)

        guard case .rejected(let validation) = outcome else {
            Issue.record("an overlap must be rejected: got \(outcome)")
            return
        }
        #expect(validation.issues.contains(.overlapsExisting))
        #expect(viewModel.lastMoveIssues.contains(.overlapsExisting), "and the screen can say why")

        // THE PROPERTY THAT MATTERS: the document on disk was not touched.
        let stored = await store.all()
        let original = try #require(stored.first?.sessions.first { $0.id == "s-1" })
        #expect(calendar.component(.hour, from: original.scheduledAt) == 17, "the block did not move")
        #expect(stored.first?.sessions.count == 2, "and nothing was added or removed")
    }

    @Test("A drop on a session that no longer exists is refused, and the plan is untouched")
    func vanishedSessionIsRefused() async throws {
        let (viewModel, store) = await makeViewModel(seededWith: plan(sessions: [at(18, on: tomorrow, id: "s-1")]))

        let outcome = await viewModel.moveSession(id: "gone", toDay: tomorrow, startMinute: 19 * 60)

        #expect(outcome == .refused(.sessionNotFound))
        #expect(viewModel.lastMoveRefusal == .sessionNotFound)
        let stored = await store.all()
        #expect(stored.first?.sessions.count == 1, "the plan is untouched")
    }

    // MARK: The live document

    @Test("A drop applies to the plan ON DISK: a session added meanwhile survives it")
    func dropPreservesAConcurrentAddition() async throws {
        let session = at(18, on: tomorrow, id: "s-1")
        let seeded = plan(sessions: [session])
        let (viewModel, store) = await makeViewModel(seededWith: seeded)

        // ANOTHER WRITER between load and drop — the interleaving the re-plan flow was corrected for.
        var concurrent = seeded
        concurrent.sessions.append(at(17, on: tomorrow, subject: "Physics", id: "s-new"))
        try await store.add(concurrent)

        // Drop s-1 from 18:00 to 19:00. The other writer's 17:00 session must not be erased by the drag.
        let outcome = await viewModel.moveSession(id: "s-1", toDay: tomorrow, startMinute: 19 * 60)
        guard case .moved = outcome else {
            Issue.record("the move must succeed: got \(outcome)")
            return
        }

        let stored = await store.all()
        let ids = Set((stored.first?.sessions ?? []).map(\.id))
        #expect(ids == Set(["s-1", "s-new"]), "the other writer's session survived the drag")
    }
}

@Suite("Manual session: one tap, one write (S05)")
@MainActor
struct StudyPlanManualSaveTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private var calendar: Calendar { .current }
    private var tomorrow: Date {
        calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
    }

    private func makeViewModel() async -> (StudyPlanViewModel, InMemoryStudyPlanStore) {
        let weekday = calendar.component(.weekday, from: tomorrow)
        let input = StudyPlanInput(
            subjects: ["Maths"],
            weeklyHours: 4,
            intensity: .light,
            timeBlocks: [17, 18, 19].map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
        )
        let store = InMemoryStudyPlanStore(seededWith: [StudyPlan(input: input, sessions: [])])
        let pinned = now
        let viewModel = StudyPlanViewModel(store: store, now: { pinned }, calendar: calendar)
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("Saving twice in the same turn writes once, and the second attempt is refused")
    func duplicateSaveWritesOnce() async throws {
        let (viewModel, store) = await makeViewModel()
        let draft = ManualSessionDraft(subject: "Maths", day: tomorrow, startMinute: 18 * 60, durationMinutes: 60)

        // The second call is issued while the first is still awaiting the store. Before the guard existed,
        // both validated against the same on-disk plan and both wrote — two transitions, so an F14 reminder
        // decorator wrapping the store would have scheduled twice.
        //
        // Both tasks inherit this suite's `@MainActor` isolation, so they interleave at the `await` inside
        // `addManualSession` — which is exactly the duplicate the guard has to survive.
        let first = Task { await viewModel.addManualSession(draft) }
        let second = Task { await viewModel.addManualSession(draft) }
        let results = await [first.value, second.value]

        let savedCount = results.filter { if case .saved = $0 { return true }; return false }.count
        #expect(savedCount == 1, "exactly one save may succeed: \(results)")

        let stored = await store.all()
        #expect(stored.first?.sessions.count == 1, "one session on the stored plan, not two")
    }
}

@Suite("Wizard: an unusable session length never becomes the intensity's (G04)")
@MainActor
struct StudyPlanDurationGateTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private var calendar: Calendar { .current }
    private var today: Date { calendar.startOfDay(for: now) }

    private func makeWizard() -> (StudyPlanWizardViewModel, InMemoryStudyPlanStore) {
        let store = InMemoryStudyPlanStore()
        let pinned = now
        let viewModel = StudyPlanWizardViewModel(store: store, now: { pinned })
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        viewModel.weeklyHours = 2
        viewModel.intensity = .light                     // 30-minute sessions
        let weekday = calendar.component(.weekday, from: today)
        viewModel.setSelection([
            TimeSlot(weekday: weekday, startMinute: 18 * 60),
            TimeSlot(weekday: weekday, startMinute: 19 * 60)
        ])
        return (viewModel, store)
    }

    @Test("An out-of-step length does NOT generate a plan at the intensity's length")
    func invalidLengthRefusesToGenerate() async throws {
        let (viewModel, store) = makeWizard()
        viewModel.sessionMinutes = 7                     // the control cannot produce this

        #expect(viewModel.sessionDurationIsValid == false, "the form knows it is unusable")

        await viewModel.generate()

        let stored = await store.all()
        #expect(stored.isEmpty, "nothing may be written from a length the student asked for and cannot have")
        #expect(viewModel.error != nil, "and the refusal is REPORTED, not a dead button")
    }

    @Test("A length of nil still generates at the intensity — the legacy path is untouched")
    func noLengthKeepsLegacyBehaviour() async throws {
        let (viewModel, store) = makeWizard()
        viewModel.sessionMinutes = nil

        #expect(viewModel.sessionDurationIsValid, "no choice is valid by definition")
        await viewModel.generate()

        let storedPlans = await store.all()
        let saved = try #require(storedPlans.first)
        #expect(saved.input.sessionMinutes == nil, "the document records that nothing was chosen")
        #expect(saved.sessions.allSatisfy { $0.estimatedMinutes == StudyIntensity.light.sessionMinutes },
                "and every session is the intensity's own length")
    }

    @Test("A usable explicit length is honoured, and travels with the plan")
    func explicitLengthIsHonoured() async throws {
        let (viewModel, store) = makeWizard()
        viewModel.sessionMinutes = 60

        #expect(viewModel.sessionDurationIsValid)
        await viewModel.generate()

        let storedPlans = await store.all()
        let saved = try #require(storedPlans.first)
        #expect(saved.input.sessionMinutes == 60, "the choice is on the document, not just on screen")
        #expect(saved.sessions.allSatisfy { $0.estimatedMinutes == 60 }, "and the planner used it")
    }
}
