//
//  StudySessionDerivedStatusTests.swift
//  StudyForgeTests
//
//  F06 — the DERIVED session status (completed / skipped / missed / upcoming) that F07's plan ring
//  and this branch's session sheet read.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests`, `StudyPlanStoreTests` and `StudyPlanWizardViewModelTests` are existing
//  suites this change must not edit: `tools/check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite as OUT OF LANE. So the
//  new cases live here, beside `StudySessionFinishTests`, for the same reason that file records.
//
//  WHY EVERY CASE PASSES ITS OWN INSTANT
//  -------------------------------------
//  The whole rule is about what a session looks like at a GIVEN moment, and `Date.now` would make
//  each expectation depend on when the suite happened to run (house rule, CONTRIBUTING §7). Every
//  date below is explicit, and the fixed instant is far from any real "now".
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 derived session status")
struct StudySessionDerivedStatusTests {

    /// 2001-09-09 01:46:40 UTC — a fixed instant, so no expectation can drift with the clock.
    private let day = Date(timeIntervalSince1970: 1_000_000_000)

    private func session(
        minutes: Int = 45,
        scheduledAt: Date? = nil,
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: scheduledAt ?? day,
            status: status,
            startedAt: startedAt
        )
    }

    // MARK: The four outcomes

    @Test("A pending session that has not begun yet is upcoming")
    func pendingInTheFutureIsUpcoming() {
        let session = session()
        #expect(session.derivedStatus(at: day.addingTimeInterval(-60)) == .upcoming, "one minute before it starts")
        #expect(session.derivedStatus(at: day.addingTimeInterval(-24 * 60 * 60)) == .upcoming,
                "a day before it starts")
    }

    @Test("A pending session whose end has passed, never started, is missed")
    func pendingInThePastNeverStartedIsMissed() {
        let session = session(minutes: 45)
        #expect(session.derivedStatus(at: day.addingTimeInterval(45 * 60 + 1)) == .missed,
                "just after the end")
        #expect(session.derivedStatus(at: day.addingTimeInterval(7 * 24 * 60 * 60)) == .missed,
                "a week later is still missed")
    }

    @Test("A session that was started is never missed, however late it is")
    func startedSessionIsNeverMissed() {
        let session = session(minutes: 45, startedAt: day.addingTimeInterval(5 * 60))
        #expect(session.isInProgress, "pending with a start time is in progress")
        #expect(session.derivedStatus(at: day.addingTimeInterval(3 * 60 * 60)) == .upcoming,
                "an in-progress session keeps the student's own label whatever the clock says")
    }

    @Test("Completed and skipped win over the clock")
    func historyWinsOverTheClock() {
        let past = day.addingTimeInterval(24 * 60 * 60)
        #expect(session(status: .completed).derivedStatus(at: past) == .completed)
        #expect(session(status: .skipped).derivedStatus(at: past) == .skipped)

        // History is a STORED fact: a finished session reads completed even before the moment it was
        // scheduled for, because only `.pending` is ever split by the clock.
        #expect(session(status: .completed).derivedStatus(at: day.addingTimeInterval(-60)) == .completed)
        #expect(session(status: .skipped).derivedStatus(at: day.addingTimeInterval(-60)) == .skipped)
    }

    // MARK: Boundaries

    @Test("A session starting exactly now is upcoming, not missed")
    func startExactlyNowIsUpcoming() {
        let session = session(minutes: 45)
        #expect(session.derivedStatus(at: day) == .upcoming, "the boundary favours the student")
    }

    @Test("A session ending exactly now is still upcoming: only a PASSED end is missed")
    func endExactlyNowIsUpcoming() {
        let session = session(minutes: 45)
        #expect(session.derivedStatus(at: day.addingTimeInterval(45 * 60)) == .upcoming)
        #expect(session.derivedStatus(at: day.addingTimeInterval(45 * 60 + 1)) == .missed)
    }

    @Test("The end is the start plus the estimate, in minutes")
    func endIsStartPlusEstimate() {
        let short = session(minutes: 10)
        #expect(short.derivedStatus(at: day.addingTimeInterval(10 * 60 - 1)) == .upcoming)
        #expect(short.derivedStatus(at: day.addingTimeInterval(10 * 60 + 1)) == .missed)

        let long = session(minutes: 120)
        #expect(long.derivedStatus(at: day.addingTimeInterval(119 * 60)) == .upcoming)
        #expect(long.derivedStatus(at: day.addingTimeInterval(121 * 60)) == .missed)
    }

    @Test("A zero-minute estimate ends the moment it starts")
    func zeroMinuteEstimateEndsImmediately() {
        let session = session(minutes: 0)
        #expect(session.derivedStatus(at: day) == .upcoming, "not yet PAST its end")
        #expect(session.derivedStatus(at: day.addingTimeInterval(1)) == .missed)
    }
}
