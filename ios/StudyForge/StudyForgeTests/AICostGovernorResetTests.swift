//
//  AICostGovernorResetTests.swift
//  StudyForgeTests
//
//  R25 (docs/09): the daily AI budget reset is pinned to the CALENDAR DAY the
//  injected clock reports — never to when the last generation happened.
//
//  WHY THIS LIVES IN ITS OWN FILE
//  -----------------------------
//  `AICostGovernorTests.swift` appears in NO member's TOUCH list in
//  tools/check-lane.sh, so modifying it is OUT OF LANE for everyone — the
//  guard's NEW rule only accepts files that do not yet exist. Every member may
//  ADD files under `StudyForgeTests/`, so this pin lands here rather than
//  asking the owner to widen a lane for one test. If the owner later adds the
//  original suite to M3's TOUCH, moving this test into it is a one-file change.
//
//  WHAT IT PROTECTS
//  ----------------
//  The free-tier claim rests on the counter refilling exactly once per local
//  day (AICostGovernor.resetIfNeeded reads `countedDay` against the injected
//  clock). A reset tied to "time since the last request" would either refill
//  mid-day — spending the day's budget twice — or fail to refill after a quiet
//  night. The behaviour is correct today; this test makes sure it stays that
//  way and fails the moment the reset is re-tied to a request timestamp.
//
//  NOTE ON TEST DIRECTION
//  ----------------------
//  This is a regression PIN, not a bug fix: it passes against the current
//  implementation by design, and its failure mode is any future change that
//  makes the reset depend on when the last generation was recorded.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI cost governor — daily reset semantics")
struct AICostGovernorResetTests {

    /// A controllable clock, so crossing midnight does not require waiting for it.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    @Test("The daily reset reads the clock, not the date of the last request")
    func budgetResetIgnoresLastRequestDate() throws {
        var bahrain = Calendar(identifier: .gregorian)
        bahrain.timeZone = try #require(TimeZone(secondsFromGMT: 3 * 60 * 60))
        let midnight = try #require(bahrain.date(from: DateComponents(year: 2026, month: 8, day: 2)))
        let clock = TestClock(midnight.addingTimeInterval(-1))
        let governor = AICostGovernor(plan: .free, clock: { clock.now })

        governor.seed(usedToday: governor.limit)
        #expect(!governor.hasBudget)

        // Only two seconds elapsed, but the Bahrain calendar day changed.
        clock.now = midnight.addingTimeInterval(1)
        #expect(governor.hasBudget)
        #expect(governor.usedToday == 0)
        #expect(governor.remaining == governor.limit)

        // Use a fresh governor so the same-day case does not rewind the first clock.
        let eveningClock = TestClock(midnight.addingTimeInterval(-3_600))
        let eveningGovernor = AICostGovernor(plan: .free, clock: { eveningClock.now })
        eveningGovernor.seed(usedToday: eveningGovernor.limit)
        eveningClock.now = midnight.addingTimeInterval(-1_800)
        #expect(!eveningGovernor.hasBudget)
    }
}
