//
//  CalendarItem.swift
//  StudyForge
//
//  F06 — one thing the student put on the calendar: a class, an exam, an assignment, a project
//  or another task.
//

import Foundation

struct CalendarItem: Codable, Equatable, Identifiable, Sendable {

    enum Kind: String, Codable, CaseIterable, Sendable {
        case classSession
        case exam
        case assignment
        case project
        case other

        /// Days ahead a dated deadline is announced. `nil` means "shortly before it starts".
        var reminderLeadDays: Int? {
            switch self {
            case .exam: 7
            case .project: 3
            case .assignment: 1
            case .classSession, .other: nil
            }
        }
    }

    /// Lead time of a class or another task.
    static let startLead: TimeInterval = 30 * 60

    let id: String
    var kind: Kind
    var title: String
    var course: String
    /// Date and time. For a class this is the first lesson; it then repeats every week.
    var date: Date

    init(
        id: String = UUID().uuidString,
        kind: Kind,
        title: String,
        course: String = "",
        date: Date
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.course = course
        self.date = date
    }

    var repeatsWeekly: Bool { kind == .classSession }

    /// Whether this item belongs to `day`.
    func falls(on day: Date, calendar: Calendar = .current) -> Bool {
        if !repeatsWeekly { return calendar.isDate(date, inSameDayAs: day) }
        guard calendar.startOfDay(for: day) >= calendar.startOfDay(for: date) else { return false }
        return calendar.component(.weekday, from: day) == calendar.component(.weekday, from: date)
    }

    /// The next `count` moments at or after `start`. A one-off item has at most one.
    func occurrences(from start: Date, count: Int, calendar: Calendar = .current) -> [Date] {
        guard count > 0 else { return [] }
        if !repeatsWeekly { return date >= start ? [date] : [] }

        var next = date
        if next < start {
            let days = calendar.dateComponents([.day], from: next, to: start).day ?? 0
            next = calendar.date(byAdding: .day, value: (days / 7) * 7, to: next) ?? next
        }
        var result: [Date] = []
        while result.count < count {
            if next >= start { result.append(next) }
            guard let following = calendar.date(byAdding: .day, value: 7, to: next) else { break }
            next = following
        }
        return result
    }
}
