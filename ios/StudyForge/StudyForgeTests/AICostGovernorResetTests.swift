//
//  AICostGovernorResetTests.swift
//  StudyForgeTests
//
//  R25 (docs/09): the AI budget reset is pinned to the CALENDAR MONTH the injected clock reports —
//  never to when the last generation happened, and never to an elapsed-time window.
//
//  WHY THIS LIVES IN ITS OWN FILE
//  -----------------------------
//  `AICostGovernorTests.swift` appeared in NO member's TOUCH list in tools/check-lane.sh for a long
//  time, so this pin lands here rather than asking the owner to widen a lane for one test. Every
//  member may ADD files under `StudyForgeTests/`.
//
//  WHAT IT PROTECTS
//  ----------------
//  The free-tier claim rests on the counter refilling exactly once per local CALENDAR MONTH, on the
//  1st (`AICostGovernor.resetIfMonthChanged` reads `countedMonth` against the injected clock). A
//  reset tied to "time since the last request" would either refill mid-month — spending the month's
//  budget twice — or fail to refill after a quiet month end. The behaviour is correct today; this
//  test makes sure it stays that way and fails the moment the reset is re-tied to a request
//  timestamp.
//
//  NOTE ON TEST DIRECTION
//  ----------------------
//  This is a regression PIN, not a bug fix: it passes against the current implementation by design,
//  and its failure mode is any future change that makes the reset depend on when the last generation
//  was recorded.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI cost governor — monthly reset semantics")
struct AICostGovernorResetTests {

    /// A controllable clock, so crossing the 1st does not require waiting for it.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    @Test("The monthly reset reads the clock, not the date of the last request")
    func budgetResetIgnoresLastRequestDate() {
        // Late on the last evening of the month: the last generation of the month has just happened,
        // so "time since the last request" is as small as it can be while the calendar month is
        // about to change. An elapsed-time-based reset would refuse to refill here.
        let monthStart = AIUsageMonth.start(of: Date())
        let lastEvening = AIUsageMonth.nextStart(after: monthStart).addingTimeInterval(-3_600)
        let clock = TestClock(lastEvening)
        let governor = AICostGovernor(plan: .free, clock: { clock.now })

        governor.seed(usedThisMonth: governor.limit)
        #expect(governor.hasBudget == false, "the month ends with the budget spent")

        // One second past the NEXT month's start. Elapsed since the last request: one hour — a
        // threshold-based reset would not have fired, but the calendar month has changed, so the
        // allowance must return.
        let nextMonthStart = AIUsageMonth.nextStart(after: monthStart)
        clock.now = nextMonthStart.addingTimeInterval(1)               // 00:00:01 on the 1st

        #expect(governor.hasBudget,
                "a new calendar month restores the allowance, however recent the last request")
        #expect(governor.usedThisMonth == 0)
        #expect(governor.remaining == governor.limit)
        #expect(governor.renewsAt > clock.now, "the screen can say when the NEXT renewal is")

        // The same proof from the other side, inside one test so the pair cannot drift apart: a
        // day later in the SAME month, with a request just recorded, elapsed time alone must not
        // refill anything.
        clock.now = nextMonthStart.addingTimeInterval(25 * 3_600)       // the 2nd, 01:00
        governor.seed(usedThisMonth: governor.limit)
        clock.now = nextMonthStart.addingTimeInterval(26 * 3_600)       // an hour later, same month

        #expect(governor.hasBudget == false,
                "elapsed time within one calendar month must never restore the allowance")
    }
}
