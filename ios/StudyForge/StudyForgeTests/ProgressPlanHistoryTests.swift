//
//  ProgressPlanHistoryTests.swift
//  StudyForgeTests
//
//  F07 — Progress must keep the history of every plan, not just the newest one.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `ProgressCalculatorTests` and `ProgressSnapshotTests` are existing suites, and `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing
//  suite as OUT OF LANE — the same reason `StudyPlanCountdownTests` and
//  `ProgressCompletionDateTests` are their own files.
//
//  WHAT THESE CASES PIN
//  --------------------
//  A student who re-plans has still done the work they did. Reading only the newest plan erased it:
//  the minutes, the streak and each subject's done count all fell. The older plans are stored, so
//  `ProgressInput.pastPlans` hands them to the calculator, and `recordedSessions` decides what they
//  still contribute:
//
//  - done / skipped → always counted;
//  - pending BEFORE the newer plan was created → missed (nothing recorded it, and the newer plan had
//    already taken over);
//  - pending at or after that moment → replaced, so it counts nowhere;
//  - the plan RING is the current plan alone: it describes the plan being followed now.
//
//  The clock is pinned below; no case reads `Date.now` (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress — plan history")
struct ProgressPlanHistoryTests {

    private let calendar = Calendar.current

    /// The pinned clock: 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    /// Local midnight today — the key `activityDays` files a day under.
    private var today: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    private func moment(hour: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    private func plan(
        id: String,
        subjects: [String],
        created: Date,
        sessions: [StudySession]
    ) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: subjects, weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            createdAt: created
        )
    }

    private func session(
        id: String,
        subject: String,
        at when: Date,
        minutes: Int = 45,
        status: StudySessionStatus
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: when,
            status: status
        )
    }

    private func input(current: StudyPlan, past: [StudyPlan]) -> ProgressInput {
        ProgressInput(plan: current, pastPlans: past, now: now)
    }

    private func snapshot(current: StudyPlan, past: [StudyPlan]) -> ProgressSnapshot {
        ProgressCalculator.snapshot(input(current: current, past: past))
    }

    // MARK: (a) minutes and streak

    @Test("A session done under an old plan still counts in the minutes and the streak")
    func doneSessionInAPastPlanStillCounts() {
        let old = plan(
            id: "old",
            subjects: ["Databases"],
            created: day(-10),
            sessions: [
                session(id: "yesterday", subject: "Databases", at: moment(hour: 19, on: day(-1)), status: .completed),
            ]
        )
        let current = plan(
            id: "new",
            subjects: ["Databases"],
            created: day(-1),
            sessions: [
                session(id: "today", subject: "Databases", at: moment(hour: 19, on: today), minutes: 30, status: .completed),
            ]
        )

        let progress = snapshot(current: current, past: [old])

        let byDay = Dictionary(uniqueKeysWithValues: progress.history.map { ($0.day, $0) })
        #expect(byDay[day(-1)]?.minutes == 45, "the old plan's session is still 45 minutes of work")
        #expect(byDay[today]?.minutes == 30)
        #expect(progress.streakDays == 2, "yesterday's work is what makes today's streak two days")
    }

    // MARK: (b) subjects

    @Test("A subject the student has since dropped keeps its done count")
    func pastSubjectKeepsItsDoneCount() {
        let old = plan(
            id: "old",
            subjects: ["Databases"],
            created: day(-10),
            sessions: [
                session(id: "a", subject: "Databases", at: moment(hour: 19, on: day(-3)), status: .completed),
                session(id: "b", subject: "Databases", at: moment(hour: 19, on: day(-2)), status: .completed),
            ]
        )
        let current = plan(
            id: "new",
            subjects: ["Algorithms"],
            created: day(-1),
            sessions: [
                session(id: "c", subject: "Algorithms", at: moment(hour: 19, on: day(1)), status: .pending),
            ]
        )

        let subjects = snapshot(current: current, past: [old]).subjects
        let databases = subjects.first { $0.subject == "Databases" }
        #expect(databases?.completedSessions == 2, "the finished module is still the student's work")
        #expect(databases?.totalSessions == 2)
        #expect(subjects.contains { $0.subject == "Algorithms" })
    }

    // MARK: (c) a replaced pending session

    @Test("An old pending session scheduled after the newer plan was created counts nowhere")
    func replacedPendingSessionDoesNotCount() {
        let old = plan(
            id: "old",
            subjects: ["Networks"],
            created: day(-5),
            sessions: [
                // After the current plan existed: the newer plan replaced this scheduling.
                session(id: "replaced", subject: "Networks", at: moment(hour: 19, on: day(3)), status: .pending),
            ]
        )
        let current = plan(id: "new", subjects: ["Databases"], created: day(-1), sessions: [])

        let progress = snapshot(current: current, past: [old])
        let kept = ProgressCalculator.recordedSessions(input(current: current, past: [old]))

        #expect(!kept.map(\.id).contains("replaced"))
        #expect(
            progress.subjects.first { $0.subject == "Networks" } == nil,
            "an old plan must not leave an empty row for a subject with nothing recorded"
        )
        #expect(progress.itemsCompleted == 0)
    }

    // MARK: (d) a genuinely missed pending session

    @Test("An old pending session scheduled before the newer plan was created counts as missed")
    func pendingSessionBeforeTheReplanCountsAsMissed() {
        let old = plan(
            id: "old",
            subjects: ["Networks"],
            created: day(-12),
            sessions: [
                // Ten days ago, and the current plan did not exist until yesterday: the student had
                // every chance to do it, so it is a miss rather than a replaced plan.
                session(id: "missed", subject: "Networks", at: moment(hour: 19, on: day(-10)), status: .pending),
            ]
        )
        let current = plan(id: "new", subjects: ["Databases"], created: day(-1), sessions: [])

        let progress = snapshot(current: current, past: [old])
        let kept = ProgressCalculator.recordedSessions(input(current: current, past: [old]))
            .first { $0.id == "missed" }

        #expect(kept != nil, "it happened on the calendar and was never done")
        #expect(kept.map { ProgressCalculator.sessionBucket($0, now: now) } == .missed)
        #expect(progress.subjects.first { $0.subject == "Networks" }?.missedSessions == 1)
    }

    // MARK: (e) the plan ring

    @Test("The plan ring counts the current plan only")
    func planRingIsTheCurrentPlanOnly() {
        let old = plan(
            id: "old",
            subjects: ["Databases"],
            created: day(-10),
            sessions: [
                session(id: "a", subject: "Databases", at: moment(hour: 19, on: day(-4)), status: .completed),
                session(id: "b", subject: "Databases", at: moment(hour: 19, on: day(-3)), status: .completed),
                session(id: "c", subject: "Databases", at: moment(hour: 19, on: day(-2)), status: .completed),
            ]
        )
        let current = plan(
            id: "new",
            subjects: ["Algorithms"],
            created: day(-1),
            sessions: [
                session(id: "done", subject: "Algorithms", at: moment(hour: 19, on: today), status: .completed),
                session(id: "ahead", subject: "Algorithms", at: moment(hour: 19, on: day(2)), status: .pending),
            ]
        )

        let ring = snapshot(current: current, past: [old]).planCompletion
        #expect(ring?.total == 2, "the plan being followed now has two sessions")
        #expect(ring?.done == 1)
        #expect(ring?.upcoming == 1)
    }
}

