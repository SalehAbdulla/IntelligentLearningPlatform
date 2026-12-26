//
//  StudyPlanWeekViewTests.swift
//  StudyForgeTests
//
//  F06 (G06) — the redesigned week view's RULES: the hours in the header, which session is "next",
//  what a day chip says, and how much of an exam's work is done.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudyPlanViewModelTests` and `StudyWeekListTests` are existing suites, and `check-lane.sh`
//  admits a NEW file under `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing
//  suite as OUT OF LANE — the same reason `StudyPlanCountdownTests` and
//  `StudyPlanFinalMinuteTests` are their own files.
//
//  WHY THE EXPECTED COPY IS REBUILT HERE
//  -------------------------------------
//  The hours on screen come from `Duration`'s compact unit format ("9h", "1h 30m"), not from a
//  hard-coded word, so an expectation can only be honest if it runs the SAME formatter. Nothing
//  here reads `Date.now`: every case stands at the pinned instant below.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 week view")
@MainActor
struct StudyPlanWeekViewTests {

    /// The pinned clock: 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private var calendar: Calendar { Calendar.current }

    /// Local midnight today — what "today" means on every screen.
    private var today: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    /// A local wall-clock moment, built from the same calendar the model uses.
    private func moment(hour: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    /// The same compact duration the screen prints ("9h", "45m"), rebuilt so the expectation
    /// cannot drift with the machine's locale.
    private func duration(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    /// A day of the current Saturday–Friday week that is NOT today: Saturday + 1, unless today IS
    /// Saturday. Computed with the model's own rule (`weekday % 7` days since Saturday), so a chip
    /// test cannot accidentally land outside the week it is asserting about.
    private var anotherWeekDay: Date {
        let daysSinceSaturday = calendar.component(.weekday, from: today) % 7
        let saturday = calendar.date(byAdding: .day, value: -daysSinceSaturday, to: today)!
        return calendar.date(byAdding: .day, value: daysSinceSaturday == 0 ? 1 : 0, to: saturday)!
    }

    private func session(
        id: String,
        subject: String = "Databases",
        at when: Date,
        minutes: Int = 60,
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: when,
            status: status,
            startedAt: startedAt
        )
    }

    private func viewModel(
        sessions: [StudySession] = [],
        exams: [CourseExam] = []
    ) async -> StudyPlanViewModel {
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(
                subjects: ["Databases", "Algorithms"],
                weeklyHours: 8,
                examDates: exams,
                intensity: .balanced
            ),
            sessions: sessions
        )
        let model = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan]),
            now: { self.now }
        )
        await model.load()
        return model
    }

    // MARK: The header's hours

    @Test("The header counts this week's hours: what the week planned, and what is done")
    func weekHours() async {
        let model = await viewModel(sessions: [
            session(id: "done", at: moment(hour: 10, on: today), minutes: 60, status: .completed),
            session(id: "open", at: moment(hour: 12, on: today), minutes: 90),
            // Two weeks out: in the plan, but not in the week the header measures.
            session(id: "later", at: moment(hour: 10, on: day(14)), minutes: 120),
        ])

        #expect(model.weekDays.count == 7, "the week is always seven chips")
        #expect(
            model.weekHoursText == L10n.planWeekHoursDone.string(duration(60), duration(150)),
            "60 of the week's 150 planned minutes, and the day two weeks out is not counted"
        )
        #expect(model.weekProgressFraction == 0.4, "60 of 150 minutes")
    }

    // MARK: NEXT

    @Test("NEXT is the soonest session that has not ended")
    func nextIsTheSoonestOpenSession() async throws {
        let model = await viewModel(sessions: [
            session(id: "missed", at: moment(hour: 10, on: day(-1))),
            session(id: "soonest", at: moment(hour: 10, on: day(1))),
            session(id: "after", at: moment(hour: 10, on: day(2))),
        ])

        let next = try #require(model.nextUp)
        #expect(next.session.id == "soonest", "yesterday's session has ended; it is not next")
        #expect(next.buttonTitle == L10n.planNextStart.string)
        #expect(next.eyebrow == L10n.planNextEyebrow.string("TOMORROW", "10:00"))
        #expect(next.minutesText == L10n.planMinutes.string(60))
    }

    @Test("The session under way outranks a later one, and offers Continue")
    func runningSessionIsNext() async throws {
        let model = await viewModel(sessions: [
            session(id: "later", at: moment(hour: 9, on: day(1))),
            // Started, so it is in progress whatever the clock says — its window has passed.
            session(id: "running", at: moment(hour: 10, on: day(-1)), startedAt: now),
        ])

        let next = try #require(model.nextUp)
        #expect(next.session.id == "running", "the student is IN this session")
        #expect(next.buttonTitle == L10n.planNextContinue.string)
    }

    @Test("With nothing left to start there is no NEXT card")
    func noNextWhenNothingIsOpen() async {
        let model = await viewModel(sessions: [
            session(id: "done", at: moment(hour: 10, on: day(1)), status: .completed),
            session(id: "skipped", at: moment(hour: 11, on: day(1)), status: .skipped),
        ])

        #expect(model.nextUp == nil)
    }

    // MARK: The chips

    @Test("A day chip says ✓ n when the day is finished, its hours when it is not, a dash when empty")
    func dayChipText() async throws {
        let model = await viewModel(sessions: [
            session(id: "a", at: moment(hour: 9, on: today), minutes: 60, status: .completed),
            session(id: "b", at: moment(hour: 11, on: today), minutes: 30, status: .completed),
            session(id: "c", at: moment(hour: 10, on: anotherWeekDay), minutes: 45),
        ])

        let chips = model.dayChips
        #expect(chips.count == 7)

        let todayChip = try #require(chips.first { calendar.isDate($0.date, inSameDayAs: today) })
        #expect(todayChip.text == L10n.planWeekDayDone.string(2), "two sessions, both done")
        #expect(todayChip.isSelected, "today is the day the screen opens on")
        #expect(todayChip.isToday)

        let openChip = try #require(chips.first {
            calendar.isDate($0.date, inSameDayAs: anotherWeekDay)
        })
        #expect(openChip.text == duration(45), "not all done, so the day prints what it still asks")
        #expect(openChip.hasSessions)
        #expect(openChip.isSelected == false)

        let emptyChip = try #require(chips.first { !$0.hasSessions })
        #expect(emptyChip.text == L10n.planWeekDayNone.string)
    }

    @Test("A day whose sessions were all skipped is not ticked: it still asks for the time")
    func skippedDayIsNotTicked() async throws {
        let model = await viewModel(sessions: [
            session(id: "a", at: moment(hour: 9, on: anotherWeekDay), minutes: 60, status: .skipped),
        ])

        let chip = try #require(model.dayChips.first {
            calendar.isDate($0.date, inSameDayAs: anotherWeekDay)
        })
        #expect(chip.text == duration(60), "skipping is not doing: the hours stand")
    }

    // MARK: The exam card

    @Test("The exam card counts only that subject's hours planned before the paper")
    func examProgress() async throws {
        let model = await viewModel(
            sessions: [
                session(id: "done", subject: "Algorithms", at: moment(hour: 10, on: day(1)), status: .completed),
                session(id: "open", subject: "Algorithms", at: moment(hour: 10, on: day(2))),
                session(id: "other-subject", subject: "Databases", at: moment(hour: 10, on: day(3))),
                session(id: "after-the-exam", subject: "Algorithms", at: moment(hour: 10, on: day(6))),
            ],
            exams: [CourseExam(subject: "Algorithms", date: moment(hour: 9, on: day(5)))]
        )

        let card = try #require(model.examCard)
        #expect(card.subject == "Algorithms")
        #expect(card.title == L10n.planExamCardTitle.string(
            L10n.planDatesExam.string("Algorithms"),
            L10n.planDatesInDays.string(5)
        ))
        #expect(
            card.progressText == L10n.planExamCardHours.string(duration(60), duration(120)),
            "one of the subject's two hours is done; the other subject is not this exam's work"
        )
        #expect(card.fraction == 0.5)
    }

    @Test("An exam that has already happened is not an upcoming exam")
    func pastExamHasNoCard() async {
        let model = await viewModel(
            sessions: [],
            exams: [CourseExam(subject: "Algorithms", date: moment(hour: 9, on: day(-1)))]
        )

        #expect(model.examCard == nil)
    }

    // MARK: The days outside this week

    @Test("\"Coming up\" lists only days that have something on them")
    func laterDaysSkipFreeDays() async {
        let model = await viewModel(sessions: [
            // Ten days out: past this Saturday–Friday week whatever day today is.
            session(id: "far", at: moment(hour: 10, on: day(10))),
        ])

        let later = model.laterDays
        #expect(later.contains { day in day.sessions.contains { $0.id == "far" } })
        #expect(
            later.allSatisfy { !$0.isFree },
            "a free day under the heading would be an empty row the student has to read"
        )
    }
}


