//
//  StudyPlanFinalMinuteTests.swift
//  StudyForgeTests
//
//  F06 (G08) — the final-minute card on the session sheet: the rule that decides whether it is
//  shown, at the four moments the countdown can be in, and the copy it carries.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanCountdownTests` is an existing suite and `check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing suite as OUT OF LANE —
//  the same reason `StudyPlanCountdownTests` itself is its own file.
//
//  WHY EVERY CASE PASSES ITS OWN INSTANT
//  -------------------------------------
//  `showsFinalMinuteNotice(for:at:)` is a pure function of the session and a `Date`, so each case
//  stands at an exact second — a minute and a second before the end, a minute before it, on it —
//  and nothing reads `Date.now` (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 final-minute card")
@MainActor
struct StudyPlanFinalMinuteTests {

    /// 2001-09-09 01:46:40 UTC — the session's start, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)

    /// The planned length every case uses.
    private let minutes = 45

    /// `scheduledAt` plus the estimate — the planned end an UNSTARTED session is judged by.
    private var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }

    /// The running session's own end: it began five minutes in, so its 45 minutes run to 50 past the
    /// slot — the window the last-minute card counts down to.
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

    /// The sheet's view model with the clock pinned. The rule takes its own instant, but the model
    /// must still be constructible without a real clock.
    private func viewModel() -> StudyPlanViewModel {
        let fixed = start
        return StudyPlanViewModel(store: InMemoryStudyPlanStore(), now: { fixed })
    }

    // MARK: When the card is not shown

    @Test("A session that was never started shows no card")
    func notStartedShowsNothing() {
        let model = viewModel()

        #expect(!model.showsFinalMinuteNotice(for: session(), at: start), "still pending")
        #expect(
            !model.showsFinalMinuteNotice(for: session(), at: end.addingTimeInterval(-30)),
            "a pending session in its last minute is not RUNNING, so there is no window to explain"
        )
        #expect(!model.showsFinalMinuteNotice(for: session(status: .completed), at: end))
        #expect(!model.showsFinalMinuteNotice(for: session(status: .skipped), at: end))
    }

    @Test("More than a minute left shows no card")
    func moreThanAMinuteShowsNothing() {
        let model = viewModel()

        #expect(!model.showsFinalMinuteNotice(for: running, at: start), "the session has just begun")
        #expect(
            !model.showsFinalMinuteNotice(for: running, at: runningEnd.addingTimeInterval(-61)),
            "61 seconds is still running: the last minute begins AT a minute"
        )
    }

    @Test("Time up shows no card — the window has closed and the outcome takes over")
    func timeUpShowsNothing() {
        let model = viewModel()

        #expect(!model.showsFinalMinuteNotice(for: running, at: runningEnd))
        #expect(!model.showsFinalMinuteNotice(for: running, at: runningEnd.addingTimeInterval(60 * 60)))
    }

    // MARK: When the card is shown

    @Test("A minute or less left shows the card, up to the very last second")
    func finalMinuteShowsTheCard() {
        let model = viewModel()

        #expect(
            model.showsFinalMinuteNotice(for: running, at: runningEnd.addingTimeInterval(-60)),
            "exactly a minute is the last minute"
        )
        #expect(model.showsFinalMinuteNotice(for: running, at: runningEnd.addingTimeInterval(-1)))
        #expect(
            model.showsFinalMinuteNotice(for: running, at: runningEnd.addingTimeInterval(-30)),
            "halfway through the last minute"
        )
    }

    // MARK: The card's copy

    @Test("The card names the session's end with the sheet's own time formatter")
    func bodyNamesTheEndTime() {
        let model = viewModel()

        #expect(
            model.finalMinuteBody(for: running)
                == L10n.planFinalMinuteBody.string(runningEnd.formatted(date: .omitted, time: .shortened)),
            "the same formatter the Ends row uses, so the two cannot quote different minutes"
        )
        #expect(model.finalMinuteBody(for: running).contains("study activity"))
        #expect(model.finalMinuteTitle == "If you do nothing")
        #expect(model.keepGoingTitle == "Keep going")
    }
}
