//
//  StudyPlanCreditedMinutesTests.swift
//  StudyForgeTests
//
//  F06/F07 — the minutes a FINISHED session credits, and every figure that adds them up.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `ProgressCalculatorTests` and `StudyPlanWeekViewTests` are existing suites, and `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing
//  suite as OUT OF LANE — the same reason `ProgressCompletionDateTests` and `StudyPlanCountdownTests`
//  are their own files.
//
//  WHAT THESE CASES PIN
//  --------------------
//  ONE rule on the model, `StudySession.creditedMinutes`, and the screens that read it instead of
//  summing `estimatedMinutes` themselves: Progress's daily minutes, Progress's per-subject
//  `minutesStudied`, the week header's "done" hours and the exam card's. "Planned" totals stay
//  `estimatedMinutes` — a plan is a promise, and a promise is not a measurement.
//
//  A session studied 70 minutes of a 45-minute plan credits 45 (the plan is the ceiling); one
//  studied 30 credits 30; one marked done without a start credits the plan; one finished twenty
//  seconds in credits ONE minute, because the student did sit down and finish it.
//
//  The clock is pinned (`now` below); no case reads `Date.now` (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 credited minutes")
@MainActor
struct StudyPlanCreditedMinutesTests {

    /// The pinned clock: 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private var calendar: Calendar { Calendar.current }

    /// Local midnight today.
    private var today: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    private func moment(hour: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    /// The same compact duration the screens print ("9h", "45m"), rebuilt here so the expectation
    /// cannot drift with the machine's locale.
    private func duration(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    private func session(
        id: String = "s1",
        subject: String = "Databases",
        minutes: Int = 45,
        at when: Date? = nil,
        status: StudySessionStatus = .completed,
        startedAt: Date? = nil,
        completedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: when ?? moment(hour: 10, on: today),
            status: status,
            startedAt: startedAt,
            completedAt: completedAt
        )
    }

    private func plan(_ sessions: [StudySession], exams: [CourseExam] = []) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(
                subjects: ["Databases"],
                weeklyHours: 8,
                examDates: exams,
                intensity: .balanced
            ),
            sessions: sessions
        )
    }

    private func viewModel(
        sessions: [StudySession],
        exams: [CourseExam] = []
    ) async -> StudyPlanViewModel {
        let model = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions, exams: exams)]),
            now: { self.now }
        )
        await model.load()
        return model
    }

    // MARK: 1 — the rule, on the model

    @Test("A measured session credits what it measured")
    func measuredSessionCreditsWhatItMeasured() {
        let start = moment(hour: 10, on: today)
        let measured = session(startedAt: start, completedAt: start.addingTimeInterval(30 * 60))

        #expect(measured.actualMinutes == 30)
        #expect(measured.creditedMinutes == 30, "half of the plan's 45 is 30 credits, not 45")
    }

    @Test("A session studied past its planned length credits only the plan")
    func overrunCreditsThePlannedLength() {
        let start = moment(hour: 10, on: today)
        let overrun = session(startedAt: start, completedAt: start.addingTimeInterval(70 * 60))

        #expect(overrun.actualMinutes == 70, "the stopwatch is not capped")
        #expect(overrun.creditedMinutes == 45, "Progress takes the plan's 45")
    }

    @Test("A session marked done without a start credits the planned length")
    func unstartedSessionCreditsThePlan() {
        let unstarted = session(completedAt: moment(hour: 10, on: today))

        #expect(unstarted.actualMinutes == nil, "nothing was measured")
        #expect(unstarted.creditedMinutes == 45, "finishing the work is worth what the plan said")
    }

    @Test("A session finished inside the first minute credits one minute, not the full length")
    func subMinuteSessionCreditsOneMinute() {
        let start = moment(hour: 10, on: today)
        let barelyStarted = session(startedAt: start, completedAt: start.addingTimeInterval(20))

        #expect(barelyStarted.actualMinutes == 0, "twenty seconds rounds to no whole minute")
        #expect(barelyStarted.creditedMinutes == 1, "but the student did study, so it is never zero")
    }

    @Test("The ceiling is the session's own length, so a short plan cannot over-credit")
    func shortPlanCapsTheCredit() {
        let start = moment(hour: 10, on: today)
        let tiny = session(
            minutes: 10,
            startedAt: start,
            completedAt: start.addingTimeInterval(25 * 60)
        )
        #expect(tiny.creditedMinutes == 10, "25 minutes studied of a 10-minute plan credit 10")
    }

    @Test("An unfinished session reads the planned length, so no reader has to special-case nil")
    func unfinishedSessionStillReadsThePlan() {
        #expect(session(status: .pending).creditedMinutes == 45)
    }

    // MARK: 2 — Progress: the day's minutes

    @Test("Progress counts the CREDITED minutes, on the day the session was finished")
    func dailyMinutesAreCredited() {
        let ten = moment(hour: 10, on: today)
        let two = moment(hour: 14, on: today)
        let input = ProgressInput(
            plan: plan([
                // 70 minutes studied of a 45-minute plan: credits 45.
                session(id: "overrun", startedAt: ten, completedAt: ten.addingTimeInterval(70 * 60)),
                // 20 minutes studied of a 45-minute plan: credits 20.
                session(
                    id: "short",
                    at: two,
                    startedAt: two,
                    completedAt: two.addingTimeInterval(20 * 60)
                ),
            ]),
            now: now
        )

        let days = ProgressCalculator.activityDays(input, calendar: calendar)

        #expect(days[today]?.minutes == 65, "45 credited for the overrun, 20 for the short session")
        #expect(days[today]?.items == 2, "both sessions still count as done work")
        #expect(
            ProgressCalculator.minutesInCurrentWeek(days: days, calendar: calendar, now: now) == 65,
            "the week's headline figure is the same sum"
        )
    }

    @Test("A subject's studied minutes are credited; its percentage stays a session ratio")
    func subjectMinutesStudiedAreCredited() {
        let start = moment(hour: 10, on: today)
        let subject = ProgressCalculator.subjectProgress(plan([
            session(id: "done", startedAt: start, completedAt: start.addingTimeInterval(70 * 60)),
            session(id: "open", at: moment(hour: 14, on: today), status: .pending),
        ]), now: now).first { $0.subject == "Databases" }

        #expect(subject?.minutesStudied == 45, "70 minutes studied credit the plan's 45")
        #expect(subject?.completedSessions == 1)
        #expect(subject?.totalSessions == 2)
        #expect(subject?.percent == 50, "one of two sessions is half the subject, whatever the minutes")
    }

    // MARK: 3 — the week header and the exam card

    @Test("The week header's done hours are credited; its planned hours stay the estimate")
    func weekHoursUseCreditedMinutes() async {
        let ten = moment(hour: 10, on: today)
        let twelve = moment(hour: 12, on: today)
        let model = await viewModel(sessions: [
            // 30 of 60 minutes studied: credits 30.
            session(
                id: "short",
                minutes: 60,
                startedAt: ten,
                completedAt: ten.addingTimeInterval(30 * 60)
            ),
            // 90 minutes studied of a 60-minute plan: credits 60.
            session(
                id: "overrun",
                minutes: 60,
                at: twelve,
                startedAt: twelve,
                completedAt: twelve.addingTimeInterval(90 * 60)
            ),
            // Still ahead: planned, never credited.
            session(id: "open", minutes: 60, at: moment(hour: 20, on: today), status: .pending),
        ])

        #expect(
            model.weekHoursText == L10n.planWeekHoursDone.string(duration(90), duration(180)),
            "90 credited of the week's 180 planned — not the 120 the stopwatch adds up to"
        )
        #expect(model.weekProgressFraction == 0.5, "90 of 180 minutes")
    }

    @Test("The exam card's done hours are credited; its planned hours stay the estimate")
    func examHoursUseCreditedMinutes() async {
        let ten = moment(hour: 10, on: today)
        let twelve = moment(hour: 12, on: today)
        let model = await viewModel(
            sessions: [
                session(
                    id: "short",
                    minutes: 60,
                    startedAt: ten,
                    completedAt: ten.addingTimeInterval(30 * 60)
                ),
                session(
                    id: "overrun",
                    minutes: 60,
                    at: twelve,
                    startedAt: twelve,
                    completedAt: twelve.addingTimeInterval(90 * 60)
                ),
                session(id: "open", minutes: 60, at: moment(hour: 20, on: today), status: .pending),
            ],
            exams: [CourseExam(subject: "Databases", date: moment(hour: 9, on: day(5)))]
        )

        let card = model.examCard
        #expect(
            card?.progressText == L10n.planExamCardHours.string(duration(90), duration(180)),
            "the same credited 90 as the week header, against the same planned 180"
        )
        #expect(card?.fraction == 0.5)
    }
}
