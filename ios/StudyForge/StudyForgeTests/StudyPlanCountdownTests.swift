//
//  StudyPlanCountdownTests.swift
//  StudyForgeTests
//
//  F06 (G08) — the live countdown a RUNNING session shows: remaining seconds, the ring's fraction,
//  the three phases, and the clock text.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests` and `StudyPlanSessionStatusTests` are existing suites; `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite
//  as OUT OF LANE.
//
//  WHY EVERY CASE PASSES ITS OWN INSTANT
//  -------------------------------------
//  `countdown(for:at:)` is a pure function of the session and a `Date`, so each case stands at an
//  exact second — just before the end, on it, an hour after it — and nothing reads `Date.now`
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

@Suite("F06 session countdown")
@MainActor
struct StudyPlanCountdownTests {

    /// 2001-09-09 01:46:40 UTC — the session's start, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)

    /// The planned length every case uses.
    private let minutes = 45

    /// `scheduledAt` plus the estimate — the instant an UNSTARTED session's `Ends` row prints.
    private var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }

    /// A STARTED session's end: it began five minutes in, so the full 45 minutes run to 50 past the
    /// slot. Starting late does not shorten the session the plan granted.
    private var runningEnd: Date { start.addingTimeInterval(TimeInterval((5 + minutes) * 60)) }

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

    /// A session under way, started five minutes in.
    private var running: StudySession { session(startedAt: start.addingTimeInterval(5 * 60)) }

    private func viewModel(clock: TestClock) -> StudyPlanViewModel {
        StudyPlanViewModel(store: InMemoryStudyPlanStore(), now: { clock.now })
    }

    // MARK: When there is no countdown at all

    @Test("No countdown exists for a session that is not running")
    func noCountdownUnlessRunning() {
        let clock = TestClock(start)
        let model = viewModel(clock: clock)

        #expect(model.countdown(for: session(), at: clock.now) == nil, "not started yet")
        #expect(model.countdown(for: session(status: .completed), at: clock.now) == nil, "done")
        #expect(model.countdown(for: session(status: .skipped), at: clock.now) == nil, "skipped")

        #expect(model.countdown(for: running, at: clock.now) != nil, "a started session counts down")
    }

    // MARK: The numbers

    @Test("Halfway through, half the window is left and the clock reads mm:ss")
    func midwayRemainingAndFraction() {
        // 22.5 minutes after the SESSION's start (five minutes in): exactly half of its 45
        // minutes remain, because the start plus the estimate is the window.
        let clock = TestClock(start.addingTimeInterval((5 + 22.5) * 60))
        let countdown = viewModel(clock: clock).countdown(for: running, at: clock.now)

        #expect(countdown?.remainingSeconds == 1350)
        #expect(countdown?.totalSeconds == 2700)
        #expect(countdown?.fraction == 0.5)
        #expect(countdown?.phase == .running)
        #expect(countdown?.clockText == "22:30")
        #expect(countdown?.minutesLeft == 23, "half a minute rounds up: at most 23 minutes remain")
    }

    @Test("Exactly a minute left is the final minute")
    func exactlyOneMinuteIsTheFinalMinute() {
        let clock = TestClock(runningEnd.addingTimeInterval(-60))
        let countdown = viewModel(clock: clock).countdown(for: running, at: clock.now)

        #expect(countdown?.remainingSeconds == 60)
        #expect(countdown?.phase == .finalMinute)
        #expect(countdown?.minutesLeft == 1)
    }

    @Test("Sixty-one seconds left is still running")
    func sixtyOneSecondsIsStillRunning() {
        let clock = TestClock(runningEnd.addingTimeInterval(-61))
        let countdown = viewModel(clock: clock).countdown(for: running, at: clock.now)

        #expect(countdown?.remainingSeconds == 61)
        #expect(countdown?.phase == .running, "the final minute begins AT a minute, not before it")
    }

    @Test("The end itself is time up, with nothing left")
    func theEndIsTimeUp() {
        let clock = TestClock(runningEnd)
        let countdown = viewModel(clock: clock).countdown(for: running, at: clock.now)

        #expect(countdown?.remainingSeconds == 0)
        #expect(countdown?.phase == .timeUp)
        #expect(countdown?.clockText == "0:00")
        #expect(countdown?.fraction == 0)
    }

    @Test("A session still open past its end is time up — not hidden, and not missed")
    func startedPastEndIsTimeUp() {
        let clock = TestClock(runningEnd.addingTimeInterval(60 * 60))
        let model = viewModel(clock: clock)
        let countdown = model.countdown(for: running, at: clock.now)

        #expect(countdown != nil, "a started session keeps its ring")
        #expect(countdown?.phase == .timeUp)
        #expect(model.statusTitle(for: running) == model.inProgressTitle,
                "the status stays In progress: only a NEVER-started session can be missed")
    }

    // MARK: The clock text

    @Test("The clock pads seconds, and only adds hours at an hour or more")
    func clockTextFormatting() {
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 3599) == "59:59")
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 300) == "5:00")
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 3900) == "1:05:00")
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 60) == "1:00")
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 3600) == "1:00:00")
        #expect(StudyPlanViewModel.clockText(remainingSeconds: 0) == "0:00")
    }

    @Test("Remaining time never goes negative, however far past the end the clock is")
    func remainingNeverGoesNegative() {
        let clock = TestClock(runningEnd.addingTimeInterval(24 * 60 * 60))
        let countdown = viewModel(clock: clock).countdown(for: running, at: clock.now)

        #expect(countdown?.remainingSeconds == 0)
        #expect(countdown?.fraction == 0, "the ring cannot be trimmed below empty")
        #expect(countdown?.minutesLeft == 0)
        #expect(StudyPlanViewModel.clockText(remainingSeconds: -5) == "0:00",
                "a device clock that moved backwards still prints 0:00")
    }

    // MARK: What the ring says

    @Test("Each phase has its own caption, and the announcement is minutes, not seconds")
    func captionsFollowThePhase() {
        let model = viewModel(clock: TestClock(start))

        let runningCountdown = model.countdown(for: running, at: start.addingTimeInterval(20 * 60))
        #expect(model.countdownCaption(runningCountdown!) == L10n.planCountdownLeftOf.string(45),
                "the caption is the session's PLANNED minutes, not the 25 still to come")
        #expect(!model.countdownAccessibilityLabel(runningCountdown!).contains(":"),
                "the announcement must not tick seconds at VoiceOver")

        // Ten minutes later the number must NOT have moved: it is the plan's own figure, not a clock.
        let laterCountdown = model.countdown(for: running, at: start.addingTimeInterval(40 * 60))
        #expect(model.countdownCaption(laterCountdown!) == L10n.planCountdownLeftOf.string(45),
                "the planned minutes are fixed for the session")

        let finalMinute = model.countdown(for: running, at: runningEnd.addingTimeInterval(-60))
        #expect(model.countdownCaption(finalMinute!) == L10n.planCountdownFinalMinute.string)
        #expect(!model.countdownAccessibilityLabel(finalMinute!).contains(":"),
                "even the last minute is announced in minutes")

        let timeUp = model.countdown(for: running, at: runningEnd)
        #expect(model.countdownCaption(timeUp!) == L10n.planCountdownTimeUp.string)
        #expect(model.countdownAccessibilityLabel(timeUp!) == L10n.planCountdownTimeUp.string)
    }
}
