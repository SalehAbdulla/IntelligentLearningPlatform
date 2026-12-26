//
//  CalendarTests.swift
//  StudyForgeTests
//
//  F06 — calendar items, their storage and their reminders. The clock is pinned.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F06 calendar")
struct CalendarTests {

    /// 2023-11-14T22:13:20Z.
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func days(_ count: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: count, to: now)!
    }

    /// A local wall-clock moment, so the assertions do not depend on the machine's time zone: both
    /// the item and the "now" it is judged against are built from the same calendar.
    private func moment(hour: Int, minute: Int = 0, dayOffset: Int = 0) -> Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: dayOffset, to: now)!
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
    }

    /// The calendar screen as the add sheet sees it: an empty store, the pinned clock.
    @MainActor
    private func addSheetViewModel(at moment: Date) -> CalendarViewModel {
        CalendarViewModel(
            store: InMemoryCalendarItemStore(),
            planStore: InMemoryStudyPlanStore(),
            now: { moment }
        )
    }

    // MARK: The add sheet's suggested date

    @Test("Before 17:00 the add sheet offers 17:00 on the selected day")
    @MainActor
    func suggestedDateIsFiveInTheAfternoon() {
        let viewModel = addSheetViewModel(at: moment(hour: 9))

        #expect(viewModel.suggestedDate(for: viewModel.selectedDay) == moment(hour: 17))
    }

    @Test("After 17:00 the add sheet offers the next whole hour, so an item is not born Missed")
    @MainActor
    func suggestedDateMovesPastTheClock() {
        let evening = addSheetViewModel(at: moment(hour: 20, minute: 15))
        #expect(evening.suggestedDate(for: evening.selectedDay) == moment(hour: 21))
        #expect(
            evening.suggestedDate(for: evening.selectedDay) > moment(hour: 20, minute: 15),
            "a suggestion behind the clock would be saved as a Missed row"
        )

        // 17:00 exactly has already gone: the item would be written behind the clock, so the whole
        // hour after it is offered instead.
        let five = addSheetViewModel(at: moment(hour: 17))
        #expect(five.suggestedDate(for: five.selectedDay) == moment(hour: 18))
    }

    @Test("A later day keeps 17:00, and a day that has gone is pulled forward to today")
    @MainActor
    func suggestedDateForAnotherDay() {
        let viewModel = addSheetViewModel(at: moment(hour: 9))

        #expect(
            viewModel.suggestedDate(for: moment(hour: 0, dayOffset: 3)) == moment(hour: 17, dayOffset: 3),
            "a future day keeps the design's 17:00"
        )
        #expect(
            viewModel.suggestedDate(for: moment(hour: 0, dayOffset: -3)) == moment(hour: 17),
            "a day that has gone cannot be offered, so today's 17:00 stands in"
        )
    }

    @Test("A class repeats on the same weekday")
    func classRepeatsWeekly() {
        let lesson = CalendarItem(kind: .classSession, title: "IT8108", date: days(1))

        #expect(lesson.falls(on: days(8)))
        #expect(!lesson.falls(on: days(9)))
        #expect(!lesson.falls(on: days(-6)))
        #expect(lesson.occurrences(from: days(2), count: 2) == [days(8), days(15)])
    }

    @Test("A one-off item has one occurrence, and none once it has passed")
    func oneOffOccurrence() {
        let task = CalendarItem(kind: .other, title: "Team meeting", date: days(2))

        #expect(task.occurrences(from: now, count: 4) == [days(2)])
        #expect(task.occurrences(from: days(3), count: 4).isEmpty)
    }

    @Test("Each kind has its own lead time")
    func leadTimes() {
        #expect(CalendarItem.Kind.exam.reminderLeadDays == 7)
        #expect(CalendarItem.Kind.project.reminderLeadDays == 3)
        #expect(CalendarItem.Kind.assignment.reminderLeadDays == 1)
        #expect(CalendarItem.Kind.classSession.reminderLeadDays == nil)
        #expect(CalendarItem.Kind.other.reminderLeadDays == nil)
    }

    @Test("A class schedules its coming lessons; reminders off schedules nothing")
    func requests() {
        let lesson = CalendarItem(id: "c", kind: .classSession, title: "IT8108", date: days(1))

        let requests = ReminderSyncingStudyPlanStore.calendarRequests(
            for: [lesson], preferences: .default, now: now
        )
        #expect(requests.count == ReminderSyncingStudyPlanStore.calendarOccurrences)
        #expect(requests.first?.fireAt == days(1).addingTimeInterval(-CalendarItem.startLead))
        #expect(Set(requests.map(\.id)).count == requests.count)

        var off = NotificationPreferences.default
        off.studyReminders = false
        #expect(ReminderSyncingStudyPlanStore.calendarRequests(
            for: [lesson], preferences: off, now: now
        ).isEmpty)
    }

    @Test("A saved item can be read back and deleted")
    func fileStore() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("calendar-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let item = CalendarItem(id: "a", kind: .assignment, title: "Report", date: days(3))

        try await FileCalendarItemStore(directory: directory).add(item)
        let reader = FileCalendarItemStore(directory: directory)
        #expect(try await reader.all() == [item])

        try await reader.delete(id: "a")
        #expect(try await reader.all().isEmpty)
    }

    // MARK: Recording

    @Test("A calendar-items.json written without records still loads")
    func olderFileLoadsWithoutRecords() throws {
        // Exactly the shape the previous build wrote: no `records` key at all — and no `history`,
        // `createdAt` or `deletedAt` either.
        let legacy = """
        [{"id":"a","kind":"assignment","title":"Report","course":"CS101",\
        "date":\(days(0).timeIntervalSinceReferenceDate)}]
        """

        let items = try JSONDecoder().decode([CalendarItem].self, from: Data(legacy.utf8))

        #expect(items.count == 1)
        #expect(items.first?.title == "Report")
        #expect(items.first?.course == "CS101")
        #expect(items.first?.records.isEmpty == true)
        #expect(items.first?.history.isEmpty == true, "an older file has no events yet")
        #expect(items.first?.createdAt == nil, "and no creation moment to bound a miss")
        #expect(items.first?.deletedAt == nil, "so it is on the calendar")
        #expect(items.first?.isDeleted == false)
    }

    @Test("A weekly class is recorded lesson by lesson, not once for the class")
    func weeklyLessonsRecordSeparately() {
        var lesson = CalendarItem(id: "c", kind: .classSession, title: "IT8108", date: days(-7))
        let record = CalendarRecord(outcome: .done, occurrence: days(-7), recordedAt: now)
        lesson.setRecord(record, for: days(-7))

        #expect(lesson.record(for: days(-7)) == record)
        #expect(lesson.record(for: days(0)) == nil, "this week's lesson is still open")
        #expect(lesson.doneCount == 1)
    }

    @Test("Only a weekly class refuses a future lesson; a one-off can be recorded early")
    func futureDatesAreNotRecordable() {
        // A one-off is a single decision the student may take before its date: marking the report
        // done the day before it is due is the normal case, not an error.
        let task = CalendarItem(kind: .assignment, title: "Report", date: days(3))
        #expect(task.canRecord(on: days(3), now: now))
        #expect(task.canRecord(on: days(30), now: now))

        // A weekly class repeats, so a lesson that has not happened cannot be answered — otherwise
        // one tap today would pre-mark next week.
        let lesson = CalendarItem(kind: .classSession, title: "IT8108", date: days(-7))
        #expect(!lesson.canRecord(on: days(7), now: now), "next week's lesson is not today's decision")
        #expect(lesson.canRecord(on: now, now: now))
        #expect(lesson.canRecord(on: days(-7), now: now))
    }

    @Test("A recorded item schedules no reminders")
    func recordedItemsAreNotReminded() {
        var task = CalendarItem(id: "a", kind: .assignment, title: "Report", date: days(3))
        #expect(!ReminderSyncingStudyPlanStore.calendarRequests(
            for: [task], preferences: .default, now: now
        ).isEmpty)

        task.setRecord(
            CalendarRecord(outcome: .done, occurrence: days(3), recordedAt: now),
            for: days(3)
        )
        #expect(ReminderSyncingStudyPlanStore.calendarRequests(
            for: [task], preferences: .default, now: now
        ).isEmpty)
    }

    @Test("The summary counts each outcome, computes missed, and keeps the newest eight events")
    func recordSummary() {
        // Every one of these occurrences started at 09:00; the summary is asked at 15:00.
        let afternoon = moment(hour: 15)
        var items: [CalendarItem] = []
        for index in 0..<10 {
            var item = CalendarItem(
                id: "i\(index)",
                kind: .assignment,
                title: "Task \(index)",
                date: moment(hour: 9, dayOffset: index - 9)
            )
            let outcome: CalendarRecord.Outcome = index.isMultiple(of: 2) ? .done : .skipped
            item.markRecord(outcome, for: item.date, at: moment(hour: 10, dayOffset: index - 9))
            items.append(item)
        }

        let summary = CalendarRecordSummary(items: items, now: afternoon)

        #expect(summary.done == 5)
        #expect(summary.skipped == 5)
        #expect(summary.missed == 0, "every occurrence has a record")
        #expect(summary.history.count == CalendarRecordSummary.historyLimit, "eight at most")
        #expect(summary.history.first?.itemID == "i9", "newest event first")
        #expect(summary.history.first?.event.action == .skipped, "and it carries the action that was taken")
        #expect(!summary.isEmpty)
        #expect(CalendarRecordSummary(items: [], now: afternoon).isEmpty)
    }

    // MARK: The study plan is part of the record

    /// A plan whose sessions are the three outcomes, on one day, at the hours named.
    private func plan(
        id: String = "p1",
        sessions: [StudySession],
        updatedAt: Date
    ) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 4, intensity: .balanced),
            sessions: sessions,
            createdAt: updatedAt,
            updatedAt: updatedAt
        )
    }

    @Test("The record counts the plan's sessions beside the calendar's items")
    func recordSummaryIncludesPlanSessions() {
        // The summary is asked at 15:00; every session below is on today's date.
        let afternoon = moment(hour: 15)
        let sessions = [
            // Done: the history moment is when it was FINISHED, not when it was due.
            StudySession(
                id: "s-done", subject: "Databases", estimatedMinutes: 45,
                scheduledAt: moment(hour: 9), status: .completed,
                startedAt: moment(hour: 9), completedAt: moment(hour: 10)
            ),
            // Skipped: the history moment is the slot it was given.
            StudySession(
                id: "s-skipped", subject: "Databases", estimatedMinutes: 45,
                scheduledAt: moment(hour: 11), status: .skipped
            ),
            // Pending, never started, its slot long gone: missed — and missed is not a history event.
            StudySession(
                id: "s-missed", subject: "Databases", estimatedMinutes: 45,
                scheduledAt: moment(hour: 8)
            )
        ]
        let summary = CalendarRecordSummary(
            items: [],
            plans: [plan(sessions: sessions, updatedAt: moment(hour: 1))],
            now: afternoon
        )

        #expect(summary.done == 1)
        #expect(summary.skipped == 1)
        #expect(summary.missed == 1)
        #expect(summary.history.count == 2, "done and skipped are events; missed is a state")
        #expect(summary.history.first?.event.action == .skipped, "newest moment first")
        #expect(summary.history.first?.event.at == moment(hour: 11), "a skipped session keeps its slot")
        #expect(summary.history.last?.event.at == moment(hour: 10), "a done one keeps its finish")
        #expect(summary.history.allSatisfy { $0.kind == nil }, "a session is not a calendar item")
        #expect(summary.history.allSatisfy { $0.title == "Databases" })
        #expect(!summary.isEmpty)
    }

    @Test("A session is counted once, and only the current plan's unstarted sessions can be missed")
    func recordSummaryDeduplicatesAndScopesMissed() {
        let afternoon = moment(hour: 15)

        // The same session carried into the newer plan by a re-plan: one row, not two.
        let carried = StudySession(
            id: "s1", subject: "Databases", estimatedMinutes: 45, scheduledAt: moment(hour: 8)
        )
        // Started and still running past its slot: a start is never missed.
        let running = StudySession(
            id: "s2", subject: "Databases", estimatedMinutes: 45,
            scheduledAt: moment(hour: 14), startedAt: moment(hour: 14)
        )
        let older = plan(
            id: "old", sessions: [carried], updatedAt: moment(hour: 1, dayOffset: -1)
        )
        let current = plan(
            id: "new", sessions: [carried, running], updatedAt: moment(hour: 1)
        )

        let summary = CalendarRecordSummary(items: [], plans: [current, older], now: afternoon)

        #expect(summary.missed == 1, "one unstarted session, counted once however many plans hold it")
        #expect(summary.history.isEmpty, "neither a miss nor a running session is a recorded moment")
    }

    @Test("A record survives a round trip through the file store")
    func recordsSurviveTheFileStore() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("calendar-record-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var item = CalendarItem(id: "a", kind: .assignment, title: "Report", date: days(-1))
        item.markRecord(.skipped, for: days(-1), at: now)
        try await FileCalendarItemStore(directory: directory).add(item)

        let read = try await FileCalendarItemStore(directory: directory).all()
        #expect(read.first?.skippedCount == 1)
        #expect(read.first?.record(for: days(-1)) == item.record(for: days(-1)))
        #expect(read.first?.history == item.history, "the event trail survives the file too")
    }

    // MARK: Home card

    @Test("The home card shows a class's next unrecorded lesson, not a hole")
    @MainActor
    func homeCardSkipsTheRecordedLesson() async throws {
        let fixedNow = now

        // A weekly class whose lesson TODAY has already been recorded.
        var lesson = CalendarItem(id: "c", kind: .classSession, title: "IT8108", date: days(-7))
        lesson.setRecord(
            CalendarRecord(outcome: .done, occurrence: fixedNow, recordedAt: fixedNow),
            for: fixedNow
        )

        let viewModel = CalendarViewModel(
            store: InMemoryCalendarItemStore(items: [lesson]),
            planStore: InMemoryStudyPlanStore(),
            now: { fixedNow }
        )
        await viewModel.load()

        let next = viewModel.nextEntries(limit: 3)
        let first = try #require(next.first)

        #expect(next.count == 1, "the class stays on the card after today's lesson is recorded")
        #expect(
            Calendar.current.isDate(first.date, inSameDayAs: days(7)),
            "and the row is next week's lesson, not the recorded one"
        )
    }

    // MARK: Missed

    @Test("Missed follows the clock, not the day")
    func missedUsesTheTimeOfDay() {
        let nine = moment(hour: 9)
        let afternoon = moment(hour: 15)
        let task = CalendarItem(id: "a", kind: .assignment, title: "Report", date: nine)

        #expect(
            task.missedOccurrences(now: moment(hour: 8)).isEmpty,
            "09:00 has not arrived at 08:00, even though it is the same day"
        )
        #expect(
            task.missedOccurrences(now: afternoon) == [nine],
            "at 15:00 the same day it has been missed"
        )
        #expect(task.missedCount(now: afternoon) == 1)
        #expect(task.canRecord(on: nine, now: afternoon), "a missed row is still answerable")

        var done = task
        done.markRecord(.done, for: nine, at: afternoon)
        #expect(done.missedOccurrences(now: afternoon).isEmpty, "a decision settles it either way")

        var skipped = task
        skipped.markRecord(.skipped, for: nine, at: afternoon)
        #expect(skipped.missedOccurrences(now: afternoon).isEmpty)

        let tomorrow = CalendarItem(kind: .exam, title: "Final", date: moment(hour: 9, dayOffset: 1))
        #expect(tomorrow.missedOccurrences(now: moment(hour: 23)).isEmpty, "tomorrow is not today")
    }

    @Test("A class is missed from the later of its first lesson and the day it was added")
    func missedClassLessonsStartAtCreation() {
        let afternoon = moment(hour: 15)

        // First lesson four weeks ago; the student only put the class on the calendar two weeks ago,
        // at 08:00 — before that day's 09:00 lesson.
        let added = CalendarItem(
            id: "c",
            kind: .classSession,
            title: "IT8108",
            date: moment(hour: 9, dayOffset: -28),
            createdAt: moment(hour: 8, dayOffset: -14)
        )

        #expect(
            added.missedOccurrences(now: afternoon) == [
                moment(hour: 9, dayOffset: -14),
                moment(hour: 9, dayOffset: -7),
                moment(hour: 9),
            ],
            "the two lessons that ran before the class existed are not the student's to answer for"
        )

        var recorded = added
        recorded.markRecord(.done, for: moment(hour: 9, dayOffset: -7), at: afternoon)
        #expect(recorded.missedCount(now: afternoon) == 2, "one lesson recorded, two left missed")

        // An item read from a file written before `createdAt` existed: its first lesson is the anchor.
        var legacy = added
        legacy.createdAt = nil
        #expect(legacy.missedCount(now: afternoon) == 5)

        // A lesson later today that has not started yet is not missed until its own time.
        let todaysClass = CalendarItem(
            id: "d",
            kind: .classSession,
            title: "IT8108",
            date: moment(hour: 9),
            createdAt: moment(hour: 8)
        )
        #expect(
            todaysClass.missedOccurrences(now: moment(hour: 8, minute: 30)).isEmpty,
            "09:00 is still ahead at 08:30"
        )
        #expect(todaysClass.missedCount(now: afternoon) == 1)
        #expect(
            todaysClass.canRecord(on: moment(hour: 9), now: afternoon),
            "a missed lesson keeps Done and Skip"
        )
    }

    @Test("A class added after its lesson time is not missed for that lesson, on the row or in the count")
    @MainActor
    func missedRowAgreesWithTheCount() async throws {
        // A 09:00 class the student only put on the calendar at 15:00 today.
        let lesson = moment(hour: 9)
        let addedAt = moment(hour: 15)
        let item = CalendarItem(
            id: "c",
            kind: .classSession,
            title: "IT8108",
            date: lesson,
            createdAt: addedAt
        )
        let store = InMemoryCalendarItemStore(items: [item])

        let today = CalendarViewModel(
            store: store,
            planStore: InMemoryStudyPlanStore(),
            now: { addedAt }
        )
        await today.load()

        let todayRow = try #require(today.entries(for: .classSession).first)
        #expect(!todayRow.isMissed, "the lesson ran before the class existed, so the row is not missed")
        #expect(item.missedCount(now: addedAt) == 0)

        // Next week's lesson, once its own 09:00 has passed: the row and the count agree again.
        let nextAfternoon = moment(hour: 15, dayOffset: 7)
        let nextWeek = CalendarViewModel(
            store: store,
            planStore: InMemoryStudyPlanStore(),
            now: { nextAfternoon }
        )
        await nextWeek.load()

        let nextRow = try #require(nextWeek.entries(for: .classSession).first)
        #expect(nextRow.isMissed, "this lesson started after the class was added and has gone by")
        #expect(item.missedCount(now: nextAfternoon) == 1)
    }

    @Test("A deleted item is never missed, however long ago it was")
    func deletedItemsAreNotMissed() {
        var task = CalendarItem(id: "a", kind: .assignment, title: "Report", date: moment(hour: 9))
        #expect(task.missedCount(now: moment(hour: 15)) == 1)

        let occurrence = task.date
        task.markDeleted(at: moment(hour: 16), occurrence: occurrence)
        #expect(task.missedOccurrences(now: moment(hour: 23)).isEmpty)
    }

    // MARK: History

    @Test("Done, Skip and Undo each leave an event behind")
    @MainActor
    func undoKeepsTheHistory() async throws {
        let fixedNow = moment(hour: 15)
        let item = CalendarItem(id: "a", kind: .assignment, title: "Report", date: moment(hour: 9))
        let store = InMemoryCalendarItemStore(items: [item])
        let viewModel = CalendarViewModel(
            store: store,
            planStore: InMemoryStudyPlanStore(),
            now: { fixedNow }
        )
        await viewModel.load()

        let entry = try #require(viewModel.entries(for: .assignment).first)
        await viewModel.markDone(entry)
        await viewModel.undo(entry)
        await viewModel.markSkipped(entry)

        let storedItems = try await store.all()
        let stored = try #require(storedItems.first)
        #expect(stored.record(for: item.date)?.outcome == .skipped, "the last decision is the live one")
        #expect(stored.history.map(\.action) == [.done, .undone, .skipped], "and the trail keeps all three")
        #expect(stored.history.allSatisfy { $0.occurrence == item.date })
        #expect(stored.history.allSatisfy { $0.at == fixedNow })
    }

    @Test("Delete hides the item, keeps its done count, and drops its skipped and missed")
    @MainActor
    func deleteKeepsDoneButHidesTheItem() async throws {
        let fixedNow = moment(hour: 15)
        let yesterday = moment(hour: 9, dayOffset: -1)

        let items = [
            CalendarItem(id: "done", kind: .assignment, title: "Report", date: yesterday),
            CalendarItem(id: "skipped", kind: .assignment, title: "Slides", date: yesterday),
            CalendarItem(id: "missed", kind: .assignment, title: "Essay", date: yesterday),
            CalendarItem(id: "future", kind: .assignment, title: "Lab", date: moment(hour: 9, dayOffset: 1)),
        ]
        let store = InMemoryCalendarItemStore(items: items)
        let viewModel = CalendarViewModel(
            store: store,
            planStore: InMemoryStudyPlanStore(),
            now: { fixedNow }
        )
        await viewModel.load()

        let doneEntry = try #require(
            viewModel.entries(for: .assignment).first { $0.item?.id == "done" }
        )
        await viewModel.markDone(doneEntry)
        let skippedEntry = try #require(
            viewModel.entries(for: .assignment).first { $0.item?.id == "skipped" }
        )
        await viewModel.markSkipped(skippedEntry)

        let storedBefore = try await store.all()
        let before = CalendarRecordSummary(items: storedBefore, now: fixedNow)
        #expect(before.done == 1)
        #expect(before.skipped == 1)
        #expect(before.missed == 1, "the essay was never answered")

        for id in ["done", "skipped", "missed"] {
            let entry = try #require(
                viewModel.entries(for: .assignment).first { $0.item?.id == id },
                "\(id) is still listed until it is deleted"
            )
            await viewModel.delete(entry)
        }

        let saved = try await store.all()
        #expect(saved.count == 4, "a deleted item stays on disk; only the screens hide it")
        let deletedDone = try #require(saved.first { $0.id == "done" })
        #expect(deletedDone.deletedAt == fixedNow)
        #expect(deletedDone.record(for: yesterday)?.outcome == .done, "the decision survives")
        #expect(deletedDone.history.last?.action == .deleted)

        let after = CalendarRecordSummary(items: saved, now: fixedNow)
        #expect(after.done == 1, "done outlives the row")
        #expect(after.skipped == 0, "a hidden item is no longer a decision to take")
        #expect(after.missed == 0)
        #expect(
            after.history.contains { $0.event.action == .deleted },
            "and the deletion itself is part of the record"
        )

        #expect(
            viewModel.entries(for: .assignment).map { $0.item?.id } == ["future"],
            "the deleted rows are in no list"
        )
        #expect(viewModel.kinds(on: yesterday).isEmpty, "and they leave no dot on the month")
        #expect(
            viewModel.nextEntries(limit: 3).map { $0.item?.id } == ["future"],
            "the home card does not show them either"
        )
    }

    @Test("A deleted item's pending reminder is cancelled")
    @MainActor
    func deleteCancelsTheReminder() async throws {
        let fixedNow = moment(hour: 15)
        let scheduler = InMemoryStudyReminderScheduler(now: { fixedNow })
        let planStore = ReminderSyncingStudyPlanStore(
            inner: InMemoryStudyPlanStore(),
            notifications: InMemoryNotificationStore(),
            authorizer: InMemoryNotificationAuthorizer(status: .granted),
            reminderScheduler: scheduler,
            now: { fixedNow }
        )
        // An `other` item is reminded 30 minutes before it starts, so tomorrow's reminder is ahead.
        let item = CalendarItem(
            id: "a",
            kind: .other,
            title: "Team meeting",
            date: moment(hour: 9, dayOffset: 1)
        )
        let viewModel = CalendarViewModel(
            store: InMemoryCalendarItemStore(items: [item]),
            planStore: planStore,
            now: { fixedNow }
        )
        await viewModel.load()

        #expect(
            scheduler.pendingRequests.map(\.id) == [ReminderSyncingStudyPlanStore.calendarPrefix + "a"],
            "a live item carries its reminder"
        )

        let entry = try #require(viewModel.entries(for: .other).first)
        await viewModel.delete(entry)

        let pending = try await scheduler.pendingIdentifiers()
        #expect(pending.isEmpty, "the deleted item goes quiet")
    }
}
