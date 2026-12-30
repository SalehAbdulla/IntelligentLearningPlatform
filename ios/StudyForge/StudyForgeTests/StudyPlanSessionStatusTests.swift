//
//  StudyPlanSessionStatusTests.swift
//  StudyForgeTests
//
//  F06 (G08) — the Session sheet's DERIVED status, its new `Ends` row, and the actions a missed
//  session is offered.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests` and `StudySessionFinishTests` are existing suites. `tools/check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite
//  as OUT OF LANE, so the cases for this change live here rather than widening either of those.
//
//  WHY THE CLOCK IS INJECTED
//  -------------------------
//  Every expectation below is about a MOMENT: the same session is "Not started" before it begins,
//  "In progress" while it runs and "Missed" once its end has passed. A `TestClock` moves between
//  those moments, so nothing reads `Date.now` (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

/// A clock the tests can move forward — the same shape `StudySessionFinishTests` uses.
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
    func advance(minutes: Int) { now = now.addingTimeInterval(TimeInterval(minutes) * 60) }
}

@Suite("F06 session sheet status")
@MainActor
struct StudyPlanSessionStatusTests {

    /// 2001-09-09 01:46:40 UTC — a fixed start, so no expectation can drift with the clock.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)

    private func session(startedAt: Date? = nil) -> StudySession {
        StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: start,
            startedAt: startedAt
        )
    }

    private func viewModel(_ session: StudySession, clock: TestClock) -> StudyPlanViewModel {
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: [session]
        )
        return StudyPlanViewModel(store: InMemoryStudyPlanStore(seededWith: [plan]), now: { clock.now })
    }

    // MARK: Status title

    @Test("Before its start the sheet reads Not started")
    func upcomingReadsNotStarted() async {
        let clock = TestClock(start.addingTimeInterval(-60))
        let model = viewModel(session(), clock: clock)
        await model.load()

        #expect(model.statusTitle(for: session()) == model.statusTitle(.pending))
        #expect(model.badgeTitle(for: session()) == nil, "only running and missed sessions carry a badge")
        #expect(model.sessionActions(for: session()).canStart)
    }

    @Test("A started session inside its window reads In progress")
    func runningReadsInProgress() async {
        let started = session(startedAt: start.addingTimeInterval(5 * 60))
        let clock = TestClock(start.addingTimeInterval(20 * 60))
        let model = viewModel(started, clock: clock)
        await model.load()

        #expect(model.statusTitle(for: started) == model.inProgressTitle)
        #expect(model.badgeTitle(for: started) == model.inProgressTitle)
        #expect(model.sessionActions(for: started).canFinish)
        #expect(!model.sessionActions(for: started).canStart, "it has already been started")
        #expect(
            !model.sessionActions(for: started).canMarkDone,
            "a running session finishes from Finish session, not from a second look-alike finish"
        )
    }

    @Test("Past its end and never started, a session reads Missed")
    func missedReadsMissed() async {
        let clock = TestClock(start.addingTimeInterval(46 * 60))
        let model = viewModel(session(), clock: clock)
        await model.load()

        #expect(model.statusTitle(for: session()) == model.missedTitle)
        #expect(model.statusTitle(for: session()) != model.statusTitle(.pending),
                "a passed end is not still Not started")
        #expect(model.badgeTitle(for: session()) == model.missedTitle)
    }

    @Test("A session started and still running past its end keeps In progress")
    func startedPastEndStaysInProgress() async {
        let started = session(startedAt: start.addingTimeInterval(5 * 60))
        let clock = TestClock(start.addingTimeInterval(120 * 60))
        let model = viewModel(started, clock: clock)
        await model.load()

        #expect(model.statusTitle(for: started) == model.inProgressTitle, "a start is never missed")
        #expect(model.badgeTitle(for: started) == model.inProgressTitle)
        #expect(model.sessionActions(for: started).canFinish)
        #expect(!model.sessionActions(for: started).canMarkDone,
                "Finish session is the one finish while it runs, however late the clock is")
        #expect(model.sessionActions(for: started).canReschedule)
        #expect(model.sessionActions(for: started).canSkip)
    }

    // MARK: Ends row

    @Test("The Ends row follows Scheduled and names the start plus the estimate")
    func endsRowShowsThePlannedFinish() async {
        let clock = TestClock(start.addingTimeInterval(-60))
        let model = viewModel(session(), clock: clock)
        await model.load()

        let rows = model.detailRows(for: session())
        let ids = rows.map(\.id)
        #expect(ids == ["duration", "scheduled", "ends", "status"],
                "Ends sits right after Scheduled, got \(ids)")

        let ends = rows.first { $0.id == "ends" }
        #expect(ends?.label == model.endsLabel)
        #expect(
            ends?.value == start.addingTimeInterval(45 * 60).formatted(date: .omitted, time: .shortened),
            "the value is the END time, not the start"
        )
    }

    @Test("The model's end is the start plus the estimate, in minutes")
    func modelEndMatchesTheEstimate() {
        #expect(session().end == start.addingTimeInterval(45 * 60))

        let long = StudySession(id: "s2", subject: "Databases", estimatedMinutes: 120, scheduledAt: start)
        #expect(long.end == start.addingTimeInterval(120 * 60))
    }

    // MARK: Actions

    @Test("A missed session offers Reschedule and Skip, never Start now or Mark done")
    func missedOffersOnlyRecoveryActions() async {
        let clock = TestClock(start.addingTimeInterval(46 * 60))
        let model = viewModel(session(), clock: clock)
        await model.load()

        let actions = model.sessionActions(for: session())
        #expect(actions.canReschedule)
        #expect(actions.canSkip)
        #expect(!actions.canStart, "the window it named has closed")
        #expect(!actions.canMarkDone, "done is not a synonym for missed")
        #expect(!actions.canFinish)
    }

    @Test("Every other state keeps the actions the sheet already offered")
    func otherStatesKeepTodaysActions() async {
        let clock = TestClock(start.addingTimeInterval(-60))
        let model = viewModel(session(), clock: clock)
        await model.load()

        let upcoming = model.sessionActions(for: session())
        #expect(upcoming.canStart && upcoming.canMarkDone && upcoming.canReschedule && upcoming.canSkip)

        let done = StudySession(
            id: "s2",
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: start,
            status: .completed
        )
        let doneActions = model.sessionActions(for: done)
        #expect(!doneActions.canStart && doneActions.canMarkDone
            && doneActions.canReschedule && doneActions.canSkip)
    }

    // MARK: The window follows the start

    @Test("Started late, the Ends row names the start plus the estimate, not the slot's end")
    func endsRowFollowsALateStart() async {
        let late = start.addingTimeInterval(10 * 60)
        let lateSession = session(startedAt: late)
        let model = viewModel(lateSession, clock: TestClock(late))
        await model.load()

        let expected = late.addingTimeInterval(45 * 60)
        #expect(lateSession.end == expected)
        #expect(
            model.detailRows(for: lateSession).first { $0.id == "ends" }?.value
                == expected.formatted(date: .omitted, time: .shortened),
            "the row the countdown also counts to"
        )
        #expect(model.statusTitle(for: lateSession) == model.inProgressTitle)
    }
}
