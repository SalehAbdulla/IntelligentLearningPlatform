//
//  ProgressCalculatorTests.swift
//  StudyForgeTests
//
//  Tests for the derived progress metrics.
//
//  The load-bearing ones are `streakSurvivesAnEmptyToday` — a student who studied yesterday must not
//  lose the streak they earned just because they have not opened the app yet — and
//  `masteryIgnoresAnUnusedFeature`, because averaging a zero in for a feature nobody has used is how
//  a dashboard demotivates the person it is for.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress calculator")
struct ProgressCalculatorTests {

    private let calendar = Calendar.current
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func days(_ offsets: [Int: Int]) -> [Date: ProgressCalculator.DayTotals] {
        var result: [Date: ProgressCalculator.DayTotals] = [:]
        for (offset, minutes) in offsets {
            let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
            result[day] = ProgressCalculator.DayTotals(minutes: minutes, items: 1)
        }
        return result
    }

    // MARK: Streak

    @Test("No activity means no streak")
    func noActivityNoStreak() {
        #expect(ProgressCalculator.streak(days: [:], calendar: calendar, now: now) == 0)
    }

    @Test("An unbroken run of days counts from today backwards")
    func streakCountsRun() {
        let totals = days([0: 30, -1: 45, -2: 20])
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 3)
    }

    @Test("A day missed yesterday but studied today still counts")
    func streakResetsAfterAGap() {
        let totals = days([0: 30, -2: 45, -3: 20])
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 1)
    }

    @Test("Studying yesterday but not today keeps the streak the student earned")
    func streakSurvivesAnEmptyToday() {
        let totals = days([-1: 45, -2: 20])
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 2)
    }

    @Test("A streak older than yesterday is broken")
    func staleStreakIsZero() {
        let totals = days([-2: 45, -3: 20])
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 0)
    }

    // MARK: Mastery

    @Test("With only one feature used, that feature's mastery IS the headline")
    func masteryIgnoresAnUnusedFeature() {
        #expect(
            ProgressCalculator.masteryPercent(
                cardMasteryFraction: 0.8, quizAccuracyFraction: 0,
                hasCards: true, hasQuizzes: false
            ) == 80
        )
        #expect(
            ProgressCalculator.masteryPercent(
                cardMasteryFraction: 0, quizAccuracyFraction: 0.5,
                hasCards: false, hasQuizzes: true
            ) == 50
        )
    }

    @Test("With both features used, the headline blends them")
    func masteryBlendsWhenBothExist() {
        #expect(
            ProgressCalculator.masteryPercent(
                cardMasteryFraction: 1.0, quizAccuracyFraction: 0.5,
                hasCards: true, hasQuizzes: true
            ) == 75
        )
    }

    // MARK: Weekly activity

    @Test("The week always has seven days, even with no activity")
    func weekIsAlwaysSevenDays() {
        #expect(ProgressCalculator.currentWeek(days: [:], calendar: calendar, now: now).count == 7)
    }

    @Test("Only the current week's minutes are totalled")
    func minutesCountTheCurrentWeekOnly() {
        // Today is in this week; 30 days ago is not.
        let totals = days([0: 45, -30: 90])
        #expect(ProgressCalculator.minutesInCurrentWeek(days: totals, calendar: calendar, now: now) == 45)
    }

    // MARK: Plan completion

    /// A plan holding exactly these sessions.
    ///
    /// `scheduledAt` is what decides missed vs upcoming for a `.pending` session, so the helpers
    /// below always pass it explicitly — a session due "now" is still ahead of the student.
    private func plan(_ sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
            sessions: sessions
        )
    }

    private func session(_ status: StudySessionStatus, at date: Date) -> StudySession {
        StudySession(subject: "Maths", estimatedMinutes: 45, scheduledAt: date, status: status)
    }

    /// A session the student STARTED, so it is running rather than waiting.
    private func running(at date: Date, startedAt: Date) -> StudySession {
        StudySession(
            subject: "Maths", estimatedMinutes: 45, scheduledAt: date, startedAt: startedAt
        )
    }

    @Test("No plan means no completion to report, not zero percent")
    func noPlanIsNil() {
        #expect(ProgressCalculator.planCompletion(nil, now: now) == nil)
    }

    @Test("A plan with no sessions means no completion to report, not zero percent")
    func emptyPlanIsNil() {
        #expect(ProgressCalculator.planCompletion(plan([]), now: now) == nil)
    }

    @Test("A plan whose sessions are all done is 100 percent")
    func allCompletedIsFullPercent() {
        let completion = ProgressCalculator.planCompletion(
            plan([
                session(.completed, at: now),
                session(.completed, at: now.addingTimeInterval(-60 * 60)),
            ]),
            now: now
        )

        #expect(completion?.done == 2)
        #expect(completion?.total == 2)
        #expect(completion?.percent == 100)
    }

    @Test("A pending session inside its window is upcoming; only a passed end is missed")
    func sessionAtTheBoundaryIsUpcoming() {
        // The boundary favours the student: the moment has arrived, not passed — and a session
        // INSIDE its window is still upcoming, however long the slot has been running.
        let completion = ProgressCalculator.planCompletion(
            plan([
                session(.pending, at: now),
                session(.pending, at: now.addingTimeInterval(-1)),
                session(.pending, at: now.addingTimeInterval(-60 * 60)),
            ]),
            now: now
        )

        #expect(completion?.upcoming == 2, "scheduled exactly now, and one still inside its window")
        #expect(completion?.missed == 1, "only the session whose 45 minutes have gone")
    }

    @Test("Seven done of twenty-two is 32 percent, with the four counts adding up")
    func mixedPlanCountsEveryStatus() {
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let future = now.addingTimeInterval(60 * 60 * 24)

        let sessions =
            Array(repeating: session(.completed, at: past), count: 7) +
            Array(repeating: session(.skipped, at: past), count: 2) +
            Array(repeating: session(.pending, at: past), count: 4) +
            Array(repeating: session(.pending, at: future), count: 9)

        let completion = ProgressCalculator.planCompletion(plan(sessions), now: now)

        #expect(completion?.done == 7)
        #expect(completion?.skipped == 2)
        #expect(completion?.missed == 4)
        #expect(completion?.upcoming == 9)
        #expect(completion?.total == 22)
        #expect(completion?.percent == 32, "7 / 22 rounds to 32")
    }

    // MARK: Shared bucket rule

    @Test("The plan ring and the subject rows use ONE bucket rule: exactly now is upcoming")
    func bucketRuleIsShared() {
        #expect(ProgressCalculator.sessionBucket(session(.completed, at: now), now: now) == .done)
        #expect(ProgressCalculator.sessionBucket(session(.skipped, at: now), now: now) == .skipped)
        #expect(
            ProgressCalculator.sessionBucket(session(.pending, at: now), now: now) == .upcoming,
            "the moment has arrived, not passed"
        )
        #expect(
            ProgressCalculator.sessionBucket(
                session(.pending, at: now.addingTimeInterval(-1)), now: now
            ) == .upcoming,
            "a minute into its own window is NOT a miss: the student still has the time"
        )
        #expect(
            ProgressCalculator.sessionBucket(
                session(.pending, at: now.addingTimeInterval(-60 * 60)), now: now
            ) == .missed,
            "the 45 minutes have gone and nobody started it"
        )
        #expect(
            ProgressCalculator.sessionBucket(
                running(at: now.addingTimeInterval(-60 * 60), startedAt: now.addingTimeInterval(-60 * 60)),
                now: now
            ) == .upcoming,
            "a started session is never missed, however late the clock has moved"
        )
    }

    @Test("A subject's four counts add up to its total, and only done sessions give minutes")
    func subjectCountsAddUp() {
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let future = now.addingTimeInterval(60 * 60 * 24)

        let subjects = ProgressCalculator.subjectProgress(
            StudyPlan(
                input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
                sessions: [
                    session(.completed, at: past),
                    session(.skipped, at: past),
                    session(.pending, at: past),
                    session(.pending, at: future),
                ]
            ),
            now: now
        )

        #expect(subjects.count == 1)
        let maths = subjects.first
        #expect(maths?.doneSessions == 1)
        #expect(maths?.skippedSessions == 1)
        #expect(maths?.missedSessions == 1)
        #expect(maths?.upcomingSessions == 1)
        #expect(maths?.totalSessions == 4)
        #expect(maths?.percent == 25)
        #expect(maths?.minutesStudied == 45, "only DONE sessions contribute minutes")
    }

    // MARK: Subjects with nothing scheduled (the board's "Progress, empty")

    /// A plan naming `subjects`, holding exactly `sessions`.
    ///
    /// The separate helper exists because the empty-subject case is ABOUT the two lists disagreeing:
    /// the input names subjects the planner gave no session.
    private func plan(subjects: [String], sessions: [StudySession] = []) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: subjects, weeklyHours: 4, intensity: .balanced),
            sessions: sessions
        )
    }

    @Test("A subject the plan never scheduled keeps its row, with no sessions to be a percentage of")
    func emptySubjectKeepsItsRow() {
        let subjects = ProgressCalculator.subjectProgress(
            plan(subjects: ["Databases", "Maths"]),
            now: now
        )

        #expect(subjects.map(\.subject) == ["Databases", "Maths"], "named subjects are not dropped")
        for subject in subjects {
            #expect(subject.hasSessions == false, "this is the board's empty row")
            #expect(subject.totalSessions == 0)
            #expect(subject.percent == 0, "the number is zero, but the row must not print it")
            #expect(subject.minutesStudied == 0)
        }

        // The ring is untouched by this: a plan with no sessions still has no completion to report,
        // so "No plan data yet" stays the ring's answer while the subject rows say "No sessions yet".
        #expect(ProgressCalculator.planCompletion(plan(subjects: ["Databases"]), now: now) == nil)
    }

    @Test("One planned session is tracked, not empty: 0 of 1, and 0% is a real answer there")
    func onePlannedSessionIsNotTheNoSessionsState() {
        let subjects = ProgressCalculator.subjectProgress(
            plan(
                subjects: ["Maths"],
                sessions: [session(.pending, at: now.addingTimeInterval(60 * 60))]
            ),
            now: now
        )

        let maths = subjects.first
        #expect(maths?.hasSessions == true, "there IS a session, so the row is a real 0%")
        #expect(maths?.totalSessions == 1)
        #expect(maths?.doneSessions == 0)
        #expect(maths?.upcomingSessions == 1)
        #expect(maths?.percent == 0)
        #expect(maths?.minutesStudied == 0)
    }

    @Test("Subjects with sessions keep their counts, and a session-only subject is still listed")
    func trackedSubjectRowsAreUnchanged() {
        let past = now.addingTimeInterval(-60 * 60 * 24)
        let future = now.addingTimeInterval(60 * 60 * 24)

        let subjects = ProgressCalculator.subjectProgress(
            plan(
                subjects: ["Maths"],
                sessions: [
                    session(.completed, at: past),
                    session(.skipped, at: past),
                    session(.pending, at: past),
                    session(.pending, at: future),
                    // A session naming a subject the input no longer lists. The row list is the
                    // union, so this one does not vanish when the plan is edited.
                    StudySession(subject: "Physics", estimatedMinutes: 60, scheduledAt: future),
                ]
            ),
            now: now
        )

        #expect(subjects.map(\.subject) == ["Maths", "Physics"], "both, alphabetically")
        let maths = subjects.first { $0.subject == "Maths" }
        #expect(maths?.hasSessions == true)
        #expect(maths?.doneSessions == 1)
        #expect(maths?.skippedSessions == 1)
        #expect(maths?.missedSessions == 1)
        #expect(maths?.upcomingSessions == 1)
        #expect(maths?.totalSessions == 4)
        #expect(maths?.percent == 25)
        #expect(maths?.minutesStudied == 45, "only DONE sessions contribute minutes")
    }
}