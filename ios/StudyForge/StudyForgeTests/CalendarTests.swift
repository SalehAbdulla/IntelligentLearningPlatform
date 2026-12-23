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
}
