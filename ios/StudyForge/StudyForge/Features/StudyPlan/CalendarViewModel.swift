//
//  CalendarViewModel.swift
//  StudyForge
//
//  F06 — the calendar screen's logic. The student's own items come from `CalendarItemStore`;
//  exam dates and the project deadline also come from the latest study plan (read only).
//

import Foundation

/// One row of the calendar.
struct CalendarEntry: Equatable, Identifiable, Sendable {
    let id: String
    let kind: CalendarItem.Kind
    let title: String
    let course: String
    let date: Date
    /// `nil` for a date that belongs to the study plan: it is changed there, not here.
    let item: CalendarItem?
}

@MainActor
@Observable
final class CalendarViewModel {

    private(set) var items: [CalendarItem] = []
    private(set) var planEntries: [CalendarEntry] = []
    private(set) var preferences: NotificationPreferences = .default
    private(set) var error: AppError?

    /// `nil` shows every kind.
    var filter: CalendarItem.Kind?
    var selectedDay: Date
    private(set) var month: Date

    private let store: any CalendarItemStore
    private let planStore: any StudyPlanStore
    private let now: () -> Date
    let calendar: Calendar

    init(
        store: any CalendarItemStore,
        planStore: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.store = store
        self.planStore = planStore
        self.now = now
        self.calendar = calendar
        let today = calendar.startOfDay(for: now())
        self.selectedDay = today
        self.month = calendar.dateInterval(of: .month, for: today)?.start ?? today
    }

    private var reminderStore: ReminderSyncingStudyPlanStore? {
        planStore as? ReminderSyncingStudyPlanStore
    }

    var today: Date { calendar.startOfDay(for: now()) }

    // MARK: Loading and changes

    func load() async {
        do {
            items = try await store.all()
            planEntries = try await Self.entries(from: planStore.all().first)
            if let reminderStore {
                preferences = await reminderStore.calendarPreferences()
                await reminderStore.syncCalendarReminders(for: items)
            }
            error = nil
        } catch {
            self.error = .server(reference: "calendar-load")
        }
    }

    /// Saves and reloads. Returns `false` when the item could not be saved.
    func add(_ item: CalendarItem) async -> Bool {
        do {
            try await store.add(item)
        } catch {
            self.error = .server(reference: "calendar-save")
            return false
        }
        await load()
        return true
    }

    func delete(_ entry: CalendarEntry) async {
        guard let item = entry.item else { return }
        do {
            try await store.delete(id: item.id)
            await load()
        } catch {
            self.error = .server(reference: "calendar-delete")
        }
    }

    private static func entries(from plan: StudyPlan?) -> [CalendarEntry] {
        guard let plan else { return [] }
        var entries = plan.input.examDates.map { exam in
            CalendarEntry(
                id: "plan-exam-" + exam.subject,
                kind: .exam,
                title: exam.subject,
                course: exam.subject,
                date: exam.date,
                item: nil
            )
        }
        if let deadline = plan.input.deadline {
            entries.append(CalendarEntry(
                id: "plan-project",
                kind: .project,
                title: L10n.planDatesProject.string,
                course: "",
                date: deadline,
                item: nil
            ))
        }
        return entries
    }

    // MARK: Month grid

    func showMonth(offset: Int) {
        guard let next = calendar.date(byAdding: .month, value: offset, to: month) else { return }
        month = next
    }

    /// The month's days with `nil` padding, in weeks that start on Saturday.
    var monthCells: [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let lead = calendar.component(.weekday, from: month) % 7   // Saturday (7) → 0
        var cells: [Date?] = Array(repeating: nil, count: lead)
        cells += range.map { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    /// Short weekday names, Saturday first.
    var weekdayNames: [String] {
        let names = calendar.shortWeekdaySymbols
        guard names.count == 7 else { return names }
        return [names[6]] + names[0..<6]
    }

    /// The kinds that have something on `day`, in the order the screen lists them.
    func kinds(on day: Date) -> [CalendarItem.Kind] {
        CalendarItem.Kind.allCases.filter { kind in
            planEntries.contains { $0.kind == kind && calendar.isDate($0.date, inSameDayAs: day) }
                || items.contains { $0.kind == kind && $0.falls(on: day, calendar: calendar) }
        }
    }

    // MARK: Sections

    var visibleKinds: [CalendarItem.Kind] {
        filter.map { [$0] } ?? CalendarItem.Kind.allCases
    }

    /// Classes: the lessons of the selected day. Every other kind: what is still ahead.
    func entries(for kind: CalendarItem.Kind) -> [CalendarEntry] {
        let own = items.filter { item in
            guard item.kind == kind else { return false }
            return item.repeatsWeekly
                ? item.falls(on: selectedDay, calendar: calendar)
                : item.date >= today
        }
        .map { item in
            CalendarEntry(
                id: item.id,
                kind: item.kind,
                title: item.title,
                course: item.course,
                date: item.date,
                item: item
            )
        }
        let fromPlan = planEntries.filter { $0.kind == kind && $0.date >= today }

        return (own + fromPlan).sorted { left, right in
            kind == .classSession
                ? clock(left.date) < clock(right.date)
                : left.date < right.date
        }
    }

    private func clock(_ date: Date) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    func daysLeft(until date: Date) -> Int {
        calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day ?? 0
    }

    func daysLeftText(until date: Date) -> String {
        switch daysLeft(until: date) {
        case 0: L10n.planDatesToday.string
        case 1: L10n.planDatesTomorrow.string
        case let days: L10n.planDatesInDays.string(days)
        }
    }

    /// What the add sheet says about the reminder of an item that is not saved yet.
    func reminderText(kind: CalendarItem.Kind, date: Date) -> String {
        guard preferences.studyReminders else { return L10n.planDatesRemindersOff.string }
        let item = CalendarItem(kind: kind, title: "", date: date)
        guard let next = item.occurrences(from: now(), count: 2, calendar: calendar)
            .compactMap({
                ReminderSyncingStudyPlanStore.calendarFire(
                    for: $0, kind: kind, preferences: preferences, calendar: calendar
                )
            })
            .first(where: { $0 > now() })
        else { return L10n.planDatesReminderPassed.string }
        return L10n.calendarReminderAt.string(
            next.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
        )
    }
}
