//
//  StudyPlanWeekStatusTests.swift
//  StudyForgeTests
//
//  F06 — the week chip's (and Home row's) shared status value: one session must never read
//  "Not started" on one screen and "Missed" on another.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests` and `StudyPlanSessionStatusTests` are existing suites; `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite
//  as OUT OF LANE.
//
//  WHY THE CLOCK IS INJECTED
//  -------------------------
//  The chip's status is a fact about a MOMENT, so every case moves a `TestClock` to the instant it is
//  about and asserts the value — nothing reads `Date.now` (house rule, CONTRIBUTING §7).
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

@Suite("F06 week chip status")
@MainActor
struct StudyPlanWeekStatusTests {

    /// 2001-09-09 01:46:40 UTC — a fixed start, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)
    private let minutes = 45
    private var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }

    private func session(
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: start,
            status: status,
            startedAt: startedAt
        )
    }

    private var running: StudySession { session(startedAt: start.addingTimeInterval(5 * 60)) }

    private func viewModel(clock: TestClock) -> StudyPlanViewModel {
        StudyPlanViewModel(store: InMemoryStudyPlanStore(), now: { clock.now })
    }

    // MARK: The five states

    @Test("Before its start the chip is plain, and reads the same word the sheet does")
    func upcomingChip() {
        let clock = TestClock(start.addingTimeInterval(-60))
        let model = viewModel(clock: clock)

        let chip = model.sessionChip(for: session())
        #expect(chip.statusText == model.statusTitle(for: session()), "one word, both screens")
        #expect(chip.statusText == model.statusTitle(.pending))
        #expect(!chip.isStruckThrough)
        #expect(!chip.isDimmed, "an upcoming session is not faded")
        #expect(!chip.showsPlayGlyph)
        #expect(!chip.isMissed)
    }

    @Test("A started session keeps its play glyph and reads In progress")
    func runningChip() {
        let clock = TestClock(start.addingTimeInterval(20 * 60))
        let model = viewModel(clock: clock)

        let chip = model.sessionChip(for: running)
        #expect(chip.showsPlayGlyph)
        #expect(chip.statusText == model.inProgressTitle)
        #expect(chip.statusText == model.statusTitle(for: running))
        #expect(!chip.isMissed)
        #expect(!chip.isStruckThrough)
        #expect(!chip.isDimmed)
    }

    @Test("Past its end and never started, the chip says Missed and takes the distinct colour")
    func missedChip() {
        let clock = TestClock(end.addingTimeInterval(60))
        let model = viewModel(clock: clock)

        let chip = model.sessionChip(for: session())
        #expect(chip.isMissed)
        #expect(chip.statusText == model.missedTitle)
        #expect(chip.statusText == model.statusTitle(for: session()), "the sheet says the same word")
        #expect(!chip.isStruckThrough)
        #expect(!chip.isDimmed, "a missed session is coloured, not faded")
        #expect(!chip.showsPlayGlyph)
    }

    @Test("Done is struck through and Skipped is dimmed, exactly as before")
    func historyKeepsItsLook() {
        let clock = TestClock(start.addingTimeInterval(24 * 60 * 60))
        let model = viewModel(clock: clock)

        let done = model.sessionChip(for: session(status: .completed))
        #expect(done.isStruckThrough)
        #expect(!done.isDimmed)
        #expect(!done.isMissed)
        #expect(done.statusText == model.statusTitle(.completed))

        let skipped = model.sessionChip(for: session(status: .skipped))
        #expect(skipped.isDimmed)
        #expect(!skipped.isStruckThrough)
        #expect(!skipped.isMissed)
        #expect(skipped.statusText == model.statusTitle(.skipped))
    }

    // MARK: The boundary

    @Test("The chip turns Missed one second AFTER the planned end, and not before")
    func chipFlipsAtTheEnd() {
        let clock = TestClock(end.addingTimeInterval(-1))
        let model = viewModel(clock: clock)

        #expect(!model.sessionChip(for: session()).isMissed, "one second before the end")
        #expect(model.sessionChip(for: session()).statusText == model.statusTitle(.pending))

        clock.advance(seconds: 1)                       // exactly the end: still the student's moment
        #expect(!model.sessionChip(for: session()).isMissed)

        clock.advance(seconds: 1)                       // one second past it: missed
        #expect(model.sessionChip(for: session()).isMissed)
    }

    // MARK: The long-press menu

    @Test("A missed chip's menu drops Mark done and keeps Skip; an upcoming chip keeps both")
    func missedMenuDropsMarkDone() {
        // The chip's menu reads exactly these two values, so this is the rule it shows.
        let missedModel = viewModel(clock: TestClock(end.addingTimeInterval(60)))
        let missed = missedModel.sessionActions(for: session())
        #expect(missed.canMarkDone == false, "the sheet hides Mark done for a missed session")
        #expect(missed.canSkip, "Skip stays available")

        let upcomingModel = viewModel(clock: TestClock(end.addingTimeInterval(-60)))
        let upcoming = upcomingModel.sessionActions(for: session())
        #expect(upcoming.canMarkDone, "an upcoming session still offers Mark done")
        #expect(upcoming.canSkip)
    }
}
