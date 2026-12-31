//
//  CalendarStudyPlanTests.swift
//  StudyForgeTests
//
//  F06 — the study plan's own rows on the calendar: the sessions it dated, and the weekly blocks it
//  repeats.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `CalendarTests` is an existing suite and `check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") while flagging an edit to an existing suite as OUT OF LANE —
//  the same reason `StudyPlanCountdownTests` and `StudyPlanFinalMinuteTests` are their own files.
//
//  WHAT THESE CASES PIN
//  --------------------
//  The calendar shows plan content WITHOUT copying it: nothing here is written to
//  `CalendarItemStore` and no `CalendarItem.Kind` was invented. The two shapes behave differently on
//  purpose — a session is a fact about ONE date and stays on it forever, while a weekly block is
//  geometry that only exists from today onwards — and both of those are asserted, along with the
//  status a session carries.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 calendar — the study plan's day")
@MainActor
struct CalendarStudyPlanTests {

    /// The pinned clock every case reads: 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private var calendar: Calendar { Calendar.current }

    /// Local midnight today, which is what "today onwards" is measured from.
    private var today: Date { calendar.startOfDay(for: now) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    private func weekday(of day: Date) -> Int {
        calendar.component(.weekday, from: day)
    }

    private func moment(hour: Int, on day: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    private func session(
        id: String = "s1",
        at when: Date,
        status: StudySessionStatus = .pending
    ) -> StudySession {
        StudySession(
            id: id,
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: when,
            status: status
        )
    }

    /// A calendar over one plan, built the way the app builds it: the same stores, the pinned clock.
    private func viewModel(
        sessions: [StudySession] = [],
        blocks: [StudyBlock] = []
    ) -> CalendarViewModel {
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(
                subjects: ["Databases"],
                weeklyHours: 8,
                intensity: .balanced,
                blocks: blocks
            ),
            sessions: sessions
        )
        return CalendarViewModel(
            store: InMemoryCalendarItemStore(),
            planStore: InMemoryStudyPlanStore(seededWith: [plan]),
            now: { self.now }
        )
    }

    @Test("A session appears on its own day, and on no other")
    func sessionAppearsOnItsDayOnly() async {
        let model = viewModel(sessions: [session(at: moment(hour: 10, on: today))])
        await model.load()

        #expect(model.planEntries(on: today).map(\.id) == ["plan-session-s1"])
        #expect(model.planEntries(on: day(1)).isEmpty, "tomorrow is not this session's day")
        #expect(model.planEntries(on: day(-1)).isEmpty, "nor is yesterday")
        #expect(model.hasPlanEntries(on: today))
        #expect(model.hasPlanEntries(on: day(1)) == false)
    }

    @Test("A block appears on its weekday, in time order with the day's sessions")
    func blockAppearsOnItsWeekday() async {
        // A 09:00 block and a 10:00 session on the SAME day: the row that starts first comes first.
        let target = day(2)
        let model = viewModel(
            sessions: [session(at: moment(hour: 10, on: target))],
            blocks: [StudyBlock(
                id: "b1",
                weekday: weekday(of: target),
                startMinute: 9 * 60,
                durationMinutes: 60,
                title: "Algorithms"
            )]
        )
        await model.load()

        #expect(
            model.planEntries(on: target).map(\.title) == ["Algorithms", "Databases"],
            "the block starts at 09:00, the session at 10:00"
        )
        #expect(model.planEntries(on: day(3)).isEmpty, "another weekday is another day's business")
    }

    @Test("A past date shows no block: the week repeats forward, not backward")
    func pastDateShowsNoBlock() async {
        let threeDaysAgo = day(-3)
        let model = viewModel(blocks: [StudyBlock(
            id: "b1",
            weekday: weekday(of: threeDaysAgo),
            startMinute: 9 * 60,
            durationMinutes: 60,
            title: "Algorithms"
        )])
        await model.load()

        #expect(model.planEntries(on: threeDaysAgo).isEmpty, "nobody had this block last week")
        #expect(model.hasPlanEntries(on: threeDaysAgo) == false)
        #expect(
            model.planEntries(on: day(4)).map(\.title) == ["Algorithms"],
            "the same weekday next week does carry it"
        )
    }

    @Test("A skipped session shows as skipped, not as upcoming or missed")
    func skippedSessionShowsAsSkipped() async {
        let model = viewModel(sessions: [
            session(id: "done", at: moment(hour: 8, on: today), status: .completed),
            session(id: "skipped", at: moment(hour: 9, on: today), status: .skipped),
            // Started, never finished: `.upcoming` whatever the clock says, because a session that
            // has begun cannot be missed.
            StudySession(
                id: "open",
                subject: "Databases",
                estimatedMinutes: 45,
                scheduledAt: moment(hour: 10, on: today),
                startedAt: now
            ),
        ])
        await model.load()

        let entries = model.planEntries(on: today)
        #expect(entries.map(\.id) == [
            "plan-session-done", "plan-session-skipped", "plan-session-open",
        ], "in start-time order")
        #expect(entries.first?.status == .completed)
        #expect(entries.dropFirst().first?.status == .skipped, "a skipped session says skipped")
        #expect(entries.last?.status == .upcoming)
    }

    @Test("A started session reads In progress, not Upcoming")
    func startedSessionReadsInProgress() async {
        // 22:13 is the pinned clock, so the 10:00 session is under way and the 23:00 one is still
        // ahead — both on the same day, which is the day being asked about.
        let running = StudySession(
            id: "running",
            subject: "Databases",
            estimatedMinutes: 45,
            scheduledAt: moment(hour: 10, on: today),
            startedAt: moment(hour: 10, on: today)
        )
        let model = viewModel(sessions: [
            running,
            session(id: "ahead", at: moment(hour: 23, on: today)),
        ])
        await model.load()

        let entries = model.planEntries(on: today)
        let inProgress = entries.first { $0.id == "plan-session-running" }
        let ahead = entries.first { $0.id == "plan-session-ahead" }

        // The derivation cannot tell the two apart — a started session is `.upcoming` too — which is
        // exactly why the row carries `isInProgress` and words the state from it.
        #expect(inProgress?.status == .upcoming)
        #expect(inProgress?.isInProgress == true)
        #expect(inProgress?.statusText == L10n.planInProgress.string, "a session under way says In progress")
        #expect(ahead?.isInProgress == false)
        #expect(
            ahead?.statusText == L10n.calendarStudyPlanUpcoming.string,
            "one that has not begun still says Upcoming"
        )
    }
}
