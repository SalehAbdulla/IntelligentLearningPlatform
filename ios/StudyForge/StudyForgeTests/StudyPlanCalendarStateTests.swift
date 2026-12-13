//
//  StudyPlanCalendarStateTests.swift
//  StudyForgeTests
//
//  F06 G06 (`85:2175`) — the week the calendar is showing, and the day the student picked.
//
//  WHY THESE ARE SEPARATE FROM StudyPlanViewModelTests
//  --------------------------------------------------
//  That suite owns the plan's CONTENT (grouping, statuses, the actions). This one owns the calendar's
//  POSITION — which week is on screen, which day is selected, and whether the two can disagree. They are
//  different failure modes: a wrong grouping shows the wrong sessions, a wrong position shows the right
//  sessions under the wrong dates.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan calendar state (F06 G06)")
@MainActor
struct StudyPlanCalendarStateTests {

    /// A pinned zone and a pinned clock, so a boundary test means the same thing on every machine
    /// (CONTRIBUTING §7: never assert on `Date.now`).
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 3)!
        calendar.firstWeekday = 2          // Monday, as the frame's strip starts
        return calendar
    }

    /// Wednesday 2 December 2026, 10:00 local.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 10))!
    }

    private func makeViewModel(
        sessions: [StudySession] = []
    ) -> StudyPlanViewModel {
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 4, intensity: .balanced),
            sessions: sessions
        )
        return StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan]),
            now: { [now] in now },
            calendar: calendar
        )
    }

    @Test("The calendar opens on the week containing today, with nothing selected")
    func opensOnCurrentWeek() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let expected = StudyWeekProjector.startOfWeek(containing: now, calendar: calendar)
        #expect(viewModel.displayedWeekStart == expected)
        #expect(viewModel.selectedDate == nil, "nothing is pre-selected — today is highlighted, not chosen")
        #expect(viewModel.isShowingCurrentWeek)
        #expect(viewModel.week.days.count == 7)
    }

    @Test("Today is marked exactly once, and no day is marked selected until one is tapped")
    func todayIsMarkedOnce() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let todayMarks = viewModel.week.days.filter(\.isToday)
        #expect(todayMarks.count == 1)
        #expect(viewModel.week.days.allSatisfy { !$0.isSelected })

        viewModel.selectDate(now)
        #expect(viewModel.week.days.filter(\.isSelected).count == 1)
        #expect(viewModel.week.days.filter(\.isSelected).first?.isToday == true)
    }

    @Test("Stepping by a week moves exactly seven days, forwards and back")
    func weekStepping() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let start = viewModel.displayedWeekStart
        viewModel.advanceWeek(by: 1)
        #expect(viewModel.displayedWeekStart == StudyWeekProjector.weekStart(byAdding: 1, to: start, calendar: calendar))
        #expect(!viewModel.isShowingCurrentWeek)

        viewModel.advanceWeek(by: -1)
        #expect(viewModel.displayedWeekStart == start)
        #expect(viewModel.isShowingCurrentWeek)
    }

    @Test("Returning to this week restores the position and keeps the selection")
    func returnToThisWeek() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let selected = calendar.date(byAdding: .day, value: 1, to: now)!
        viewModel.selectDate(selected)
        viewModel.advanceWeek(by: 3)
        viewModel.returnToThisWeek()

        #expect(viewModel.displayedWeekStart == StudyWeekProjector.startOfWeek(containing: now, calendar: calendar))
        #expect(viewModel.selectedDate == calendar.startOfDay(for: selected),
                "moving the strip is not the same as clearing the day the student chose")
    }

    @Test("Sessions are projected into the week that holds them, and not into any other")
    func sessionsLandInTheirWeek() async {
        let instant = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 18))!
        let session = StudySession(id: "s1", subject: "Maths", estimatedMinutes: 45, scheduledAt: instant)
        let viewModel = makeViewModel(sessions: [session])
        await viewModel.load()

        #expect(viewModel.week.hasSessions)
        #expect(viewModel.week.days.flatMap(\.blocks).map(\.sessionID) == ["s1"])

        viewModel.advanceWeek(by: 1)
        #expect(!viewModel.week.hasSessions, "the same plan, the following week: nothing scheduled")
    }

    @Test("A selected day survives a week step, so the choice is the student's and not the strip's")
    func selectionSurvivesStepping() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let chosen = calendar.date(byAdding: .day, value: 2, to: now)!
        viewModel.selectDate(chosen)
        viewModel.advanceWeek(by: 1)

        #expect(viewModel.selectedDate == calendar.startOfDay(for: chosen))
        #expect(!viewModel.week.days.contains { $0.isSelected },
                "and the strip honestly shows that the chosen day is not in this week")
    }

    // MARK: The G06 ⇄ G07 shared selection (2 Dec 2026)

    @Test("Selecting a day in another week moves the strip to that week")
    func selectingMovesTheWeek() async {
        // The integration defect this closes: G07's month grid may name a day that is not in the week the
        // strip is showing. Before this rule, the day was marked as selected while the strip stayed on a
        // week that did not contain it — one tap, two answers.
        let viewModel = makeViewModel()
        await viewModel.load()

        let farAway = calendar.date(byAdding: .day, value: 21, to: now)!
        viewModel.selectDate(farAway)

        #expect(viewModel.selectedDate == calendar.startOfDay(for: farAway), "the day the student tapped")
        #expect(viewModel.displayedWeekStart == StudyWeekProjector.startOfWeek(containing: farAway, calendar: calendar),
                "and the week that contains it")
        #expect(viewModel.week.days.contains { $0.isSelected },
                "so exactly one day is marked in the week on screen")
    }

    @Test("Selecting a day in the SAME week does not move the strip")
    func selectingWithinTheWeekIsStable() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        let before = viewModel.displayedWeekStart
        let sameWeek = calendar.date(byAdding: .day, value: 1, to: now)!
        viewModel.selectDate(sameWeek)

        #expect(viewModel.displayedWeekStart == before, "no needless jump for a day already on screen")
        #expect(viewModel.week.days.filter { $0.isSelected }.count == 1, "and still exactly one marked day")
    }
}
