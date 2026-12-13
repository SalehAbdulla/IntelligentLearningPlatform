//
//  ProgressCoreContractTests.swift
//  StudyForgeTests
//
//  F07's three contract-level fixes, pinned:
//    · the radar guard lives in the snapshot, not the view (so it is testable off-device)
//    · the dashboard reads a DETERMINISTIC plan, not `plans.first`
//    · a subject knows its next and last session (G10a), and an overdue one is not "next"
//
//  Every expectation here is also executed on Windows by `tools/tests/f07` (cases P6–P11); this suite
//  is the macOS half that runs inside the app's own test plan.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress core contracts (F07)")
struct ProgressCoreContractTests {

    private var calendar: Calendar { .current }
    private let now = Date(timeIntervalSince1970: 1_773_000_000)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private func plan(id: String, sessions: [StudySession], updatedOffset: Int = 0) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 2, intensity: .light),
            sessions: sessions,
            createdAt: day(0),
            updatedAt: day(updatedOffset)
        )
    }

    private func session(_ offset: Int, status: StudySessionStatus, minutes: Int = 45) -> StudySession {
        StudySession(
            id: "s-\(offset)-\(status.rawValue)",
            subject: "Maths",
            estimatedMinutes: minutes,
            scheduledAt: day(offset),
            status: status
        )
    }

    // MARK: Radar

    @Test("The radar needs three axes and says so itself")
    func radarNeedsThreeTopics() {
        #expect(ProgressSnapshot.canDrawRadar(topicCount: 0) == false)
        #expect(ProgressSnapshot.canDrawRadar(topicCount: 2) == false)
        #expect(ProgressSnapshot.canDrawRadar(topicCount: 3))
        #expect(ProgressSnapshot.empty.canDrawRadar == false)
    }

    // MARK: Active plan

    @Test("The most recently written plan wins, whatever order the store returns")
    func activePlanIsTheLatestWrite() {
        let older = plan(id: "a", sessions: [session(1, status: .pending)], updatedOffset: -1)
        let newer = plan(id: "b", sessions: [], updatedOffset: 0)
        #expect(ProgressCalculator.activePlan([older, newer])?.id == "b")
        #expect(ProgressCalculator.activePlan([newer, older])?.id == "b")
    }

    @Test("A tie is broken by the latest session, then by id — never by store order")
    func activePlanTieBreaksDeterministically() {
        let late = plan(id: "a", sessions: [session(5, status: .pending)])
        let early = plan(id: "b", sessions: [session(1, status: .pending)])
        #expect(ProgressCalculator.activePlan([late, early])?.id == "a")

        let x = plan(id: "a", sessions: [])
        let y = plan(id: "b", sessions: [])
        #expect(ProgressCalculator.activePlan([x, y])?.id == "a")
        #expect(ProgressCalculator.activePlan([y, x])?.id == "a")
    }

    // MARK: Subject detail (G10a)

    @Test("A subject reports its earliest upcoming session and its last completed one")
    func subjectKnowsNextAndLast() {
        let p = plan(id: "p", sessions: [
            session(-1, status: .completed),
            session(2, status: .pending),
            session(1, status: .pending)
        ])
        let subject = ProgressCalculator.subjectProgress(p, now: now).first
        #expect(subject?.nextSessionAt == day(1))
        #expect(subject?.lastCompletedAt == day(-1))
        #expect(subject?.remainingSessions == 2)
    }

    @Test("An overdue pending session is not offered as the next one")
    func overdueIsNotNext() {
        let p = plan(id: "p", sessions: [session(-2, status: .pending)])
        #expect(ProgressCalculator.subjectProgress(p, now: now).first?.nextSessionAt == nil)
    }

    // MARK: Heatmap window

    @Test("The heatmap window is twelve whole weeks ending with this one")
    func historyIsTwelveWeeks() {
        let totals = ProgressCalculator.activityDays(
            ProgressInput(materials: [Material(id: "m", createdAt: now)], now: now),
            calendar: calendar
        )
        let history = ProgressCalculator.history(days: totals, calendar: calendar, now: now)
        #expect(history.count == 84)

        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        #expect(history.first?.day == calendar.date(byAdding: .day, value: -77, to: weekStart))
        #expect(history.last?.day == calendar.date(byAdding: .day, value: 6, to: weekStart))
    }
}
