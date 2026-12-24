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
        // Exactly the shape the previous build wrote: no `records` key at all.
        let legacy = """
        [{"id":"a","kind":"assignment","title":"Report","course":"CS101",\
        "date":\(days(0).timeIntervalSinceReferenceDate)}]
        """

        let items = try JSONDecoder().decode([CalendarItem].self, from: Data(legacy.utf8))

        #expect(items.count == 1)
        #expect(items.first?.title == "Report")
        #expect(items.first?.course == "CS101")
        #expect(items.first?.records.isEmpty == true)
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

    @Test("The summary counts each outcome and keeps only the newest five")
    func recordSummary() {
        var items: [CalendarItem] = []
        for index in 0..<6 {
            var item = CalendarItem(
                id: "i\(index)",
                kind: .assignment,
                title: "Task \(index)",
                date: days(-index)
            )
            let outcome: CalendarRecord.Outcome = index.isMultiple(of: 2) ? .done : .skipped
            item.setRecord(
                CalendarRecord(outcome: outcome, occurrence: days(-index), recordedAt: days(-index)),
                for: days(-index)
            )
            items.append(item)
        }

        let summary = CalendarRecordSummary(items: items)

        #expect(summary.done == 3)
        #expect(summary.skipped == 3)
        #expect(summary.recent.count == 5, "five at most, however many were recorded")
        #expect(summary.recent.first?.itemID == "i0", "newest decision first")
        #expect(!summary.isEmpty)
        #expect(CalendarRecordSummary(items: []).isEmpty)
    }

    @Test("A record survives a round trip through the file store")
    func recordsSurviveTheFileStore() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("calendar-record-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        var item = CalendarItem(id: "a", kind: .assignment, title: "Report", date: days(-1))
        item.setRecord(
            CalendarRecord(outcome: .skipped, occurrence: days(-1), recordedAt: now),
            for: days(-1)
        )
        try await FileCalendarItemStore(directory: directory).add(item)

        let read = try await FileCalendarItemStore(directory: directory).all()
        #expect(read.first?.skippedCount == 1)
        #expect(read.first?.record(for: days(-1)) == item.record(for: days(-1)))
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
}
