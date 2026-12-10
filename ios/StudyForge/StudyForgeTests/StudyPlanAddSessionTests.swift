//
//  StudyPlanAddSessionTests.swift
//  StudyForgeTests
//
//  F06 S05 (`748:2`) — adding a session by hand, from the screen's own model.
//
//  WHAT THESE PIN
//  --------------
//  The validator and the pure form are covered by the executable harness. These cover the WRITE: that a
//  saved session reaches the store once, that a refusal reaches nothing, that a failed write leaves the
//  previous plan whole, and that two saves of the same slot cannot both land — the last of which is the
//  only defence left if a double tap ever slips past the button.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan add session (F06 S05)")
@MainActor
struct StudyPlanAddSessionTests {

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

    /// Thursday 3 December 2026 — inside the week on screen, and a day this fixture never blocks.
    private var targetDay: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 3))!
    }

    /// 18:00–20:00 selected on the target weekday, so an 18:00 start has somewhere to go.
    private var input: StudyPlanInput {
        let weekday = calendar.component(.weekday, from: targetDay)
        return StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            deadline: calendar.date(from: DateComponents(year: 2026, month: 12, day: 12)),
            intensity: .balanced,
            timeBlocks: [
                TimeSlot(weekday: weekday, startMinute: 18 * 60),
                TimeSlot(weekday: weekday, startMinute: 19 * 60),
            ]
        )
    }

    private func draft(
        startMinute: Int = 18 * 60,
        minutes: Int = 45,
        subject: String = "Maths"
    ) -> ManualSessionDraft {
        ManualSessionDraft(
            subject: subject,
            day: targetDay,
            startMinute: startMinute,
            durationMinutes: minutes
        )
    }

    private func makeViewModel(store: any StudyPlanStore) -> StudyPlanViewModel {
        StudyPlanViewModel(store: store, now: { [now] in now }, calendar: calendar)
    }

    private func seededStore(_ sessions: [StudySession] = []) -> InMemoryStudyPlanStore {
        InMemoryStudyPlanStore(seededWith: [
            StudyPlan(id: "p1", input: input, sessions: sessions),
        ])
    }

    @Test("A valid session is saved once and the calendar moves to it")
    func savesValidSession() async {
        let store = seededStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        // Move the strip away first, so "the calendar follows the new session" is observable.
        viewModel.advanceWeek(by: 2)

        let commit = await viewModel.addManualSession(draft())

        #expect(commit == .saved)
        let stored = await store.all().first
        #expect(stored?.sessions.count == 1)
        #expect(stored?.sessions.first?.subject == "Maths")
        #expect(stored?.sessions.first?.estimatedMinutes == 45)

        // The session the store holds is the session the student described, to the minute.
        let expectedInstant = calendar.date(byAdding: .minute, value: 18 * 60, to: targetDay)
        #expect(stored?.sessions.first?.scheduledAt == expectedInstant)

        #expect(
            viewModel.displayedWeekStart
                == StudyWeekProjector.startOfWeek(containing: targetDay, calendar: calendar),
            "the strip moved to the week the session landed in"
        )
        #expect(viewModel.selectedDate == calendar.startOfDay(for: targetDay))
    }

    @Test("A refused draft writes nothing at all")
    func refusalWritesNothing() async {
        // The same plan, but with the target weekday blocked.
        let blockedWeekday = calendar.component(.weekday, from: targetDay)
        let blockedInput = StudyPlanInput(
            subjects: ["Maths"],
            weeklyHours: 4,
            intensity: .balanced,
            blockedDays: [blockedWeekday],
            timeBlocks: input.timeBlocks
        )
        let store = InMemoryStudyPlanStore(seededWith: [
            StudyPlan(id: "p1", input: blockedInput, sessions: []),
        ])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let commit = await viewModel.addManualSession(draft())

        guard case .rejected(let validation) = commit else {
            Issue.record("expected .rejected, got \(commit)")
            return
        }
        #expect(validation.issues.contains(.blockedDay))
        #expect(await store.all().first?.sessions.isEmpty == true, "the store was never touched")
    }

    @Test("A failed write leaves the previous plan exactly as it was")
    func failedWriteKeepsPlan() async {
        let existing = StudySession(
            id: "existing",
            subject: "Physics",
            estimatedMinutes: 45,
            scheduledAt: calendar.date(byAdding: .minute, value: 12 * 60, to: targetDay)!
        )
        let store = seededStore([existing])
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        await store.forceFailure(.storageFailed)

        let commit = await viewModel.addManualSession(draft())

        guard case .failed = commit else {
            Issue.record("expected .failed, got \(commit)")
            return
        }

        await store.forceFailure(nil)
        let stored = await store.all().first
        #expect(stored?.sessions.map(\.id) == ["existing"], "the original row is still the only row")
        #expect(viewModel.plan?.sessions.map(\.id) == ["existing"], "and nothing was added in memory either")
    }

    @Test("The same slot cannot be added twice, even if the button is somehow tapped twice")
    func duplicateSaveIsRejected() async {
        let store = seededStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let first = await viewModel.addManualSession(draft())
        let second = await viewModel.addManualSession(draft())

        #expect(first == .saved)
        guard case .rejected(let validation) = second else {
            Issue.record("expected the second save to be rejected, got \(second)")
            return
        }
        #expect(validation.issues.contains(.overlapsExisting))
        #expect(await store.all().first?.sessions.count == 1, "exactly one session exists")
    }

    @Test("An adjacent session is refused when selected blocks require a break")
    func adjacentSessionRequiresBreak() async {
        let store = seededStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        let first = await viewModel.addManualSession(draft(startMinute: 18 * 60, minutes: 45))
        // 18:45 is inside the 18:00–19:00 block and begins exactly where the first ends.
        let second = await viewModel.addManualSession(draft(startMinute: 18 * 60 + 45, minutes: 15))

        #expect(first == .saved)
        guard case .rejected(let validation) = second else {
            Issue.record("Expected the missing break to refuse placement")
            return
        }
        #expect(validation.issues.contains(.overlapsExisting))
        #expect(await store.all().first?.sessions.count == 1)
    }

    @Test("With no plan loaded there is nothing to add to, and nothing is invented")
    func noPlanWritesNothing() async {
        let store = InMemoryStudyPlanStore()
        let viewModel = makeViewModel(store: store)

        let commit = await viewModel.addManualSession(draft())

        guard case .rejected = commit else {
            Issue.record("expected .rejected, got \(commit)")
            return
        }
        #expect(await store.all().isEmpty)
    }

    @Test("A save validates against the STORE, so a write from elsewhere is not overwritten")
    func concurrentWriteIsRespected() async {
        let store = seededStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        // Another surface puts a session exactly where the sheet is about to. The screen's own copy
        // does not contain it, so only a re-read can notice.
        guard var foreign = await store.all().first else {
            Issue.record("the seeded store is empty")
            return
        }
        foreign.sessions.append(StudySession(
            id: "foreign",
            subject: "Physics",
            estimatedMinutes: 45,
            scheduledAt: calendar.date(byAdding: .minute, value: 18 * 60, to: targetDay)!
        ))
        foreign.updatedAt = now.addingTimeInterval(120)
        try? await store.add(foreign)

        let commit = await viewModel.addManualSession(draft(startMinute: 18 * 60))

        guard case .rejected(let validation) = commit else {
            Issue.record("expected .rejected, got \(commit)")
            return
        }
        #expect(validation.issues.contains(.overlapsExisting),
                "the slot is taken in the STORE, which the screen had not seen")
        #expect(await store.all().first?.sessions.count == 1, "and the foreign session is untouched")
    }

    @Test("An unreadable store refuses the save instead of appending blind")
    func unreadableStoreRefusesSave() async {
        let store = seededStore()
        let viewModel = makeViewModel(store: store)
        await viewModel.load()

        await store.forceFailure(.storageFailed)
        let commit = await viewModel.addManualSession(draft())

        guard case .failed = commit else {
            Issue.record("expected .failed, got \(commit)")
            return
        }
        await store.forceFailure(nil)
        #expect(await store.all().first?.sessions.isEmpty == true, "nothing was appended")
    }
}
