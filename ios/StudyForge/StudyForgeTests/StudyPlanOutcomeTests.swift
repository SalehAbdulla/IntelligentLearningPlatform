//
//  StudyPlanOutcomeTests.swift
//  StudyForgeTests
//
//  F06 — boards 17 and 18: the celebration a finish earns, and the state a missed session reports.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests` and the earlier session suites are existing files; `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite
//  as OUT OF LANE.
//
//  WHY THE CLOCK IS INJECTED
//  -------------------------
//  A finish stamps `completedAt` and a miss is a fact about the clock, so every case moves a
//  `TestClock` to the instant it is about and asserts the value — nothing reads `Date.now`
//  (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

/// A clock the tests can move — the same shape `StudySessionFinishTests` uses.
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
    func advance(seconds: Int) { now = now.addingTimeInterval(TimeInterval(seconds)) }
}

@Suite("F06 session outcome")
@MainActor
struct StudyPlanOutcomeTests {

    /// 2001-09-09 01:46:40 UTC — the session's start, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)
    private let minutes = 45
    private var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }

    private func session(
        scheduledAt: Date? = nil,
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil,
        completedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: scheduledAt ?? start,
            status: status,
            startedAt: startedAt,
            completedAt: completedAt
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

    // MARK: Board 17 — the celebration

    @Test("Finishing a started session celebrates with the minutes it actually took")
    func finishCelebratesWithTheMeasuredMinutes() async {
        let started = start.addingTimeInterval(5 * 60)
        let running = session(startedAt: started)
        // 30 minutes after the start: started 5 in, finished 35 in.
        let model = viewModel(running, clock: TestClock(start.addingTimeInterval(35 * 60)))
        await model.load()

        await model.finish(running)

        #expect(
            model.outcome(for: running)
                == .celebration(
                    creditedText: model.durationTitle(30),
                    minutesText: model.durationTitle(30)
                ),
            "30 minutes studied inside a 45-minute plan are 30 minutes added to Progress"
        )
    }

    @Test("Marking done a session that was never started celebrates with no measured minutes")
    func markDoneWithoutAStartHasNoMinutes() async {
        let neverStarted = session()
        let model = viewModel(neverStarted, clock: TestClock(start))
        await model.load()

        await model.markDone(neverStarted)

        #expect(
            model.outcome(for: neverStarted)
                == .celebration(creditedText: model.durationTitle(45), minutesText: nil),
            "the planned length stands in for a measurement that never ran; the Study time row stays empty"
        )
    }

    @Test("Studying past the planned length adds only the planned length to Progress")
    func overrunIsCappedAtThePlannedLength() async {
        // Started on time and finished 70 minutes later on a 45-minute session.
        let overrun = session(startedAt: start)
        let model = viewModel(overrun, clock: TestClock(start.addingTimeInterval(70 * 60)))
        await model.load()

        await model.finish(overrun)

        #expect(
            model.outcome(for: overrun)
                == .celebration(
                    creditedText: model.durationTitle(45),
                    minutesText: model.durationTitle(70)
                ),
            "the stopwatch says 70, but the plan granted 45 — and the measured row is not capped"
        )
    }

    @Test("Reopening a session finished in an earlier run does not celebrate")
    func completedBeforeThisRunDoesNotCelebrate() async {
        let finishedEarlier = session(
            status: .completed,
            startedAt: start.addingTimeInterval(5 * 60),
            completedAt: start.addingTimeInterval(35 * 60)
        )
        let model = viewModel(finishedEarlier, clock: TestClock(start.addingTimeInterval(120 * 60)))
        await model.load()

        #expect(model.outcome(for: finishedEarlier) == nil,
                "history is not news: only a finish in THIS run celebrates")
    }

    @Test("Dismissing the celebration clears it, so it cannot replay")
    func dismissingClearsTheCelebration() async {
        let running = session(startedAt: start.addingTimeInterval(5 * 60))
        let model = viewModel(running, clock: TestClock(start.addingTimeInterval(35 * 60)))
        await model.load()

        await model.finish(running)
        #expect(model.outcome(for: running) != nil, "the finish celebrates")

        model.dismissCelebration()
        #expect(model.outcome(for: running) == nil, "and one dismissal ends it")
    }

    // MARK: Board 18 — missed

    @Test("A session whose end has passed, never started, reports missed")
    func missedSessionReportsMissed() async {
        let model = viewModel(session(), clock: TestClock(end.addingTimeInterval(60)))
        await model.load()

        #expect(model.outcome(for: session()) == .missed)
    }

    @Test("An upcoming session and a running one report no outcome at all")
    func ordinaryStatesHaveNoOutcome() async {
        let upcoming = viewModel(session(), clock: TestClock(start.addingTimeInterval(-60)))
        await upcoming.load()
        #expect(upcoming.outcome(for: session()) == nil, "not started yet")

        let runningSession = session(startedAt: start.addingTimeInterval(5 * 60))
        let running = viewModel(runningSession, clock: TestClock(start.addingTimeInterval(20 * 60)))
        await running.load()
        #expect(running.outcome(for: runningSession) == nil, "under way is not an outcome")
    }

    // MARK: Try again — it has to LEAVE the past

    @Test("Try again moves a session missed three days ago into the future, at its own hour and minute")
    func tryAgainLeavesThePast() async {
        let slot = start.addingTimeInterval(-3 * 24 * 60 * 60)
        let missed = session(scheduledAt: slot)
        // The clock stands three days after the slot, which is exactly the case `reschedule` cannot fix.
        let clock = TestClock(start)
        let model = viewModel(missed, clock: clock)
        await model.load()

        #expect(model.outcome(for: missed) == .missed, "it is missed to begin with")

        await model.tryAgain(missed)

        let moved = model.session(id: "s1")
        let newSlot = moved?.scheduledAt ?? start
        #expect(newSlot > clock.now, "it must land in the FUTURE, not two days ago")
        #expect(model.outcome(for: missed) != .missed, "so it is not missed any more")

        let calendar = Calendar.current
        let original = calendar.dateComponents([.hour, .minute], from: slot)
        let landed = calendar.dateComponents([.hour, .minute], from: newSlot)
        #expect(landed.hour == original.hour && landed.minute == original.minute,
                "the same clock time as before, on a later day")
    }

    @Test("Try again uses TODAY when today's slot is still ahead")
    func tryAgainUsesTodayWhenTheSlotIsStillAhead() async {
        // The slot's clock time is 01:46; the clock stands at 00:16 the SAME day, so today's 01:46
        // has not happened yet and is the earliest moment worth offering.
        let slot = start
        let now = start.addingTimeInterval(-90 * 60)
        let model = viewModel(session(scheduledAt: slot), clock: TestClock(now))
        await model.load()

        await model.tryAgain(session(scheduledAt: slot))

        let moved = model.session(id: "s1")?.scheduledAt
        #expect(moved != nil)
        #expect(moved ?? now > now, "still ahead of the clock")
        #expect(Calendar.current.isDate(moved ?? now, inSameDayAs: now),
                "today's slot is used while it is still ahead, not tomorrow's")
    }

    @Test("Try again keeps the planned length and clears the start and finish marks")
    func tryAgainKeepsTheEstimateAndClearsTheMarks() async {
        let slot = start.addingTimeInterval(-3 * 24 * 60 * 60)
        let stale = session(
            scheduledAt: slot,
            status: .skipped,
            startedAt: slot.addingTimeInterval(5 * 60),
            completedAt: slot.addingTimeInterval(30 * 60)
        )
        let model = viewModel(stale, clock: TestClock(start))
        await model.load()

        await model.tryAgain(stale)

        let moved = model.session(id: "s1")
        #expect(moved?.estimatedMinutes == minutes, "the length the plan gave it is untouched")
        #expect(moved?.status == .pending)
        #expect(moved?.startedAt == nil)
        #expect(moved?.completedAt == nil)
    }

    // MARK: The celebration switch

    @Test("Marking done from the week list does not celebrate")
    func markDoneFromTheListDoesNotCelebrate() async {
        let listed = session()
        let model = viewModel(listed, clock: TestClock(start))
        await model.load()

        await model.markDone(listed, celebrate: false)

        #expect(model.outcome(for: listed) == nil, "clearing a list row is not a celebration")
    }

    @Test("The sheet's Mark done still celebrates")
    func sheetMarkDoneCelebrates() async {
        let sheetSession = session(startedAt: start.addingTimeInterval(5 * 60))
        let model = viewModel(sheetSession, clock: TestClock(start.addingTimeInterval(35 * 60)))
        await model.load()

        await model.markDone(sheetSession)   // default: celebrate

        #expect(
            model.outcome(for: sheetSession)
                == .celebration(creditedText: model.durationTitle(30), minutesText: model.durationTitle(30))
        )
    }

    // MARK: Starting early, and starting late

    @Test("Starting a day early still gives the full planned length")
    func earlyStartKeepsTheFullLength() {
        let day = 24 * 60 * 60
        let early = start.addingTimeInterval(TimeInterval(-day))
        let earlySession = session(startedAt: early)
        let model = viewModel(earlySession, clock: TestClock(start))

        #expect(
            earlySession.end == early.addingTimeInterval(TimeInterval(minutes * 60)),
            "the window runs from the START, not from the slot it was given"
        )
        #expect(
            model.countdown(for: earlySession, at: early.addingTimeInterval(60))?.remainingSeconds
                == (minutes - 1) * 60,
            "a minute in, the rest of the planned length is still there"
        )
        #expect(
            model.detailRows(for: earlySession).first { $0.id == "ends" }?.value
                == earlySession.end.formatted(date: .omitted, time: .shortened),
            "and the Ends row prints that same instant"
        )
    }

    @Test("Starting late gives the full planned length from the late start")
    func lateStartKeepsTheFullLength() {
        let late = start.addingTimeInterval(10 * 60)
        let lateSession = session(startedAt: late)
        let model = viewModel(lateSession, clock: TestClock(late))

        #expect(lateSession.end == late.addingTimeInterval(TimeInterval(minutes * 60)))
        #expect(
            lateSession.end > end,
            "the SLOT's end is not the session's end: ten minutes late is ten minutes of runway"
        )
        #expect(
            model.countdown(for: lateSession, at: late)?.remainingSeconds == minutes * 60,
            "the student still has all 45 minutes"
        )
        #expect(
            model.showsFinalMinuteNotice(for: lateSession, at: lateSession.end.addingTimeInterval(-30)),
            "the last minute follows the session's own end"
        )
        #expect(model.statusTitle(for: lateSession) == model.inProgressTitle)
    }

    @Test("A finish inside the first minute credits one minute, and shows no Study time")
    func finishInsideTheFirstMinuteCreditsAMinute() async {
        let barelyStarted = session(startedAt: start)
        let model = viewModel(barelyStarted, clock: TestClock(start.addingTimeInterval(20)))
        await model.load()

        await model.finish(barelyStarted)

        #expect(
            model.outcome(for: barelyStarted)
                == .celebration(creditedText: model.durationTitle(1), minutesText: nil),
            "twenty seconds is not a whole minute to report as a measurement, but the student did "
                + "study — so it credits one minute, not the plan's 45"
        )
    }
}
