//
//  StudySessionFinishTests.swift
//  StudyForgeTests
//
//  F06 (G08) — the session sheet's finish state, and the two availability-copy rules on the
//  wizard's second step.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests`, `StudyPlanStoreTests` and `StudyPlanWizardViewModelTests` are
//  already changed on this branch by earlier work, and none of them is in M3's test lane:
//  `tools/check-lane.sh` admits a NEW file under `StudyForgeTests/` ("new (yours)") but flags an
//  edit to those existing suites as OUT OF LANE. So the new cases live here, which keeps the
//  existing suites — and the golden `StudyPlannerTests` — untouched and green.
//

import Foundation
import Testing
@testable import StudyForge

/// A clock the tests can move forward.
///
/// `startedAt`, `completedAt`, `updatedAt` and the elapsed/actual minutes all read the injected
/// clock, so every figure below is asserted exactly instead of approximated from `Date.now`
/// (house rule, CONTRIBUTING §7).
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
    func advance(minutes: Int) { now = now.addingTimeInterval(TimeInterval(minutes) * 60) }
}

@Suite("F06 session finish (G08)")
@MainActor
struct StudySessionFinishTests {

    private let day = Date(timeIntervalSince1970: 1_000_000)

    private func session(id: String = "s1") -> StudySession {
        StudySession(id: id, subject: "Maths", estimatedMinutes: 45, scheduledAt: day)
    }

    private func plan(sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions
        )
    }

    // MARK: Model

    @Test("actualMinutes measures start to finish, and only when both are known")
    func actualMinutesMeasuresThePair() {
        var session = session()

        #expect(session.actualMinutes == nil, "not started at all")

        session.startedAt = day
        #expect(session.actualMinutes == nil, "started but not finished")

        session.completedAt = day.addingTimeInterval(45 * 60)
        #expect(session.actualMinutes == 45)

        session.completedAt = day.addingTimeInterval(30 * 60)
        #expect(session.actualMinutes == 30, "the pair decides, not the estimate")

        session.completedAt = day.addingTimeInterval(-60)
        #expect(session.actualMinutes == nil, "a finish before the start is not a length")
    }

    @Test("A session saved before completedAt existed still decodes, with no measured length")
    func legacySessionWithoutCompletedAtDecodes() throws {
        // Exactly the shape `FileStudyPlanStore` wrote before the field existed: no `completedAt`
        // key at all. A synthesised decoder reads an Optional with `decodeIfPresent`, so this must
        // NOT throw — throwing would reach the student as `storageFailed` and lose the plan they
        // already had in order to gain a field they never asked for.
        let json = """
        {
          "id": "s1",
          "subject": "Maths",
          "estimatedMinutes": 45,
          "scheduledAt": 0,
          "status": "completed"
        }
        """
        let decoded = try JSONDecoder().decode(StudySession.self, from: Data(json.utf8))

        #expect(decoded.status == .completed)
        #expect(decoded.completedAt == nil)
        #expect(decoded.actualMinutes == nil, "no finish time, so nothing was measured")

        var finished = decoded
        finished.startedAt = day
        finished.completedAt = day.addingTimeInterval(10 * 60)
        let again = try JSONDecoder().decode(StudySession.self, from: JSONEncoder().encode(finished))
        #expect(again.completedAt == finished.completedAt, "the new field round-trips")
    }

    // MARK: Finish

    @Test("Finishing a started session records the finish time and the length it took")
    func finishRecordsTimeAndActualLength() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        await viewModel.start(try #require(viewModel.session(id: "s1")))
        clock.advance(minutes: 12)
        #expect(viewModel.elapsedMinutes(try #require(viewModel.session(id: "s1"))) == 12)

        clock.advance(minutes: 33)
        await viewModel.finish(try #require(viewModel.session(id: "s1")))

        let finished = try #require(viewModel.session(id: "s1"))
        #expect(finished.status == .completed)
        #expect(finished.completedAt == clock.now)
        #expect(finished.actualMinutes == 45)
        #expect(finished.isInProgress == false, "a finished session is no longer in progress")
        #expect(
            try await store.plan(id: "p1")?.sessions.first?.completedAt == clock.now,
            "the finish time is persisted, not only held in the view model"
        )
    }

    @Test("The Status row and the badge agree before and after a finish")
    func statusRowMatchesTheBadge() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        let pending = try #require(viewModel.session(id: "s1"))
        #expect(viewModel.statusTitle(for: pending) == viewModel.statusTitle(.pending))

        await viewModel.start(pending)
        let running = try #require(viewModel.session(id: "s1"))
        #expect(running.isInProgress)
        #expect(viewModel.statusTitle(for: running) == viewModel.inProgressTitle)
        #expect(
            viewModel.statusTitle(for: running) != L10n.planStatusPending.string,
            "the row used to say Not started beside an In progress badge"
        )
        let runningRow = try #require(viewModel.detailRows(for: running).first { $0.id == "status" })
        #expect(runningRow.value == viewModel.inProgressTitle)

        await viewModel.finish(running)
        let finished = try #require(viewModel.session(id: "s1"))
        #expect(viewModel.statusTitle(for: finished) == L10n.planStatusCompleted.string)
        let finishedRow = try #require(viewModel.detailRows(for: finished).first { $0.id == "status" })
        #expect(finishedRow.value == L10n.planStatusCompleted.string)
    }

    @Test("The started row counts the elapsed minutes, then Finished and Study time appear")
    func detailRowsTellTheFinish() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        await viewModel.start(try #require(viewModel.session(id: "s1")))
        clock.advance(minutes: 12)

        let running = try #require(viewModel.session(id: "s1"))
        let startedRow = try #require(viewModel.detailRows(for: running).first { $0.id == "started" })
        let timeText = try #require(running.startedAt).formatted(date: .omitted, time: .shortened)
        #expect(startedRow.value == L10n.planSessionRunning.string(timeText, 12))

        clock.advance(minutes: 33)
        await viewModel.finish(running)

        let finished = try #require(viewModel.session(id: "s1"))
        let rows = viewModel.detailRows(for: finished)
        #expect(rows.map(\.id) == ["duration", "scheduled", "ends", "status", "started", "finished", "actual"])

        let finishedRow = try #require(rows.first { $0.id == "finished" })
        #expect(finishedRow.value == clock.now.formatted(date: .omitted, time: .shortened))
        let actualRow = try #require(rows.first { $0.id == "actual" })
        #expect(actualRow.value == L10n.planMinutes.string(45))

        let startedAfterFinish = try #require(rows.first { $0.id == "started" })
        #expect(startedAfterFinish.value == timeText, "elapsed is a fact about a running session only")
    }

    @Test("Mark done records the finish time too, and a second finish cannot move it")
    func markDoneRecordsTheFinishTime() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        await viewModel.markDone(try #require(viewModel.session(id: "s1")))
        let done = try #require(viewModel.session(id: "s1"))
        #expect(done.status == .completed)
        #expect(done.completedAt == clock.now)
        #expect(done.actualMinutes == nil, "never started, so nothing was measured")

        clock.advance(minutes: 20)
        await viewModel.markDone(done)
        #expect(viewModel.session(id: "s1")?.completedAt == day, "first finish wins")
    }

    @Test("Rescheduling after a finish clears the finish time")
    func rescheduleClearsTheFinishTime() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        await viewModel.start(try #require(viewModel.session(id: "s1")))
        clock.advance(minutes: 45)
        await viewModel.finish(try #require(viewModel.session(id: "s1")))
        #expect(viewModel.session(id: "s1")?.completedAt != nil)

        await viewModel.reschedule(try #require(viewModel.session(id: "s1")))

        let moved = try #require(viewModel.session(id: "s1"))
        #expect(moved.status == .pending)
        #expect(moved.startedAt == nil)
        #expect(moved.completedAt == nil, "a session moved to another day was not finished on it")
        #expect(moved.actualMinutes == nil)
    }

    @Test("Skipping after a finish clears the finish time, so nothing claims both")
    func skipClearsTheFinishTime() async throws {
        let clock = TestClock(day)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session()])])
        let viewModel = StudyPlanViewModel(store: store, now: { clock.now })
        await viewModel.load()

        await viewModel.start(try #require(viewModel.session(id: "s1")))
        clock.advance(minutes: 10)
        await viewModel.finish(try #require(viewModel.session(id: "s1")))

        await viewModel.skip(try #require(viewModel.session(id: "s1")))

        let skipped = try #require(viewModel.session(id: "s1"))
        #expect(skipped.status == .skipped, "Skip still works")
        #expect(skipped.completedAt == nil)
    }
}

@Suite("F06 availability copy (step 2)")
@MainActor
struct StudyPlanAvailabilityCopyTests {

    private func wizard() -> StudyPlanWizardViewModel {
        StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())
    }

    private func selectEveryDay(_ viewModel: StudyPlanWizardViewModel) {
        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
    }

    @Test("The past-midnight message shows only while Custom hours is the chosen option")
    func customHoursMessageIsGatedOnSelection() {
        let viewModel = wizard()
        selectEveryDay(viewModel)
        viewModel.selectCustomHours()
        viewModel.customStartHour = 22
        viewModel.customHourCount = 6

        #expect(viewModel.customWindowIsInvalid, "22:00 plus six hours does not fit")
        #expect(viewModel.showsCustomHoursInvalidMessage)
        #expect(viewModel.customHoursDetail == L10n.planAvailabilityCustomInvalid.string)

        // Switching to a part leaves those numbers behind in the pickers. The reason must go with
        // the selection, or the row reports an error about a window that is not in force.
        viewModel.select(.evening)
        #expect(viewModel.customWindowIsInvalid, "the stale draft still does not fit")
        #expect(viewModel.showsCustomHoursInvalidMessage == false)
        #expect(viewModel.customHoursDetail.isEmpty, "an unchosen option names no window")
        #expect(viewModel.isPartSelected(.evening))

        // And a draft that DOES fit still reads as a window while it is the chosen option.
        viewModel.selectCustomHours()
        viewModel.customStartHour = 9
        viewModel.customHourCount = 2
        #expect(viewModel.showsCustomHoursInvalidMessage == false)
        #expect(viewModel.customHoursDetail == AvailabilityWindow(startHour: 9, hours: 2).rangeText)
    }

    @Test("With no day chosen, the part heading asks for a day first")
    func partHeadingAsksForADayFirst() {
        let viewModel = wizard()
        #expect(viewModel.selectedDays.isEmpty)
        #expect(viewModel.availabilityPartHeading == L10n.planAvailabilityPartHeadingNoDays.string)
        #expect(
            viewModel.availabilityPartHeading != L10n.planAvailabilityNoDays.string,
            "the parenthetical used to read (applies to no days)"
        )

        viewModel.toggleBlockedDay(2)
        #expect(
            viewModel.availabilityPartHeading
                == L10n.planAvailabilityPartHeading.string(viewModel.selectedDaysText)
        )
    }
}
