//
//  CalendarItem.swift
//  StudyForge
//
//  F06 — one thing the student put on the calendar: a class, an exam, an assignment, a project
//  or another task.
//

import Foundation

/// What the student did with one occurrence of a calendar item.
///
/// The occurrence is stored WITH the record rather than looked up again, so a saved file can say
/// "this lesson was skipped" without re-deriving the weekly rule — and the record survives an edit
/// to the item's date.
struct CalendarRecord: Codable, Equatable, Sendable {

    enum Outcome: String, Codable, CaseIterable, Sendable {
        case done
        case skipped
    }

    let outcome: Outcome

    /// The moment this record belongs to: a class's lesson start, or a one-off's date.
    let occurrence: Date

    /// When the student recorded it.
    let recordedAt: Date
}

/// One recorded outcome, flattened with the item it belongs to, for the progress card.
struct CalendarRecordEntry: Identifiable, Equatable, Sendable {

    let itemID: String
    let title: String
    let kind: CalendarItem.Kind
    let record: CalendarRecord

    var id: String { itemID + "#" + "\(record.occurrence.timeIntervalSince1970)" }
}

/// The counts and the newest records across every item — all the progress card needs.
struct CalendarRecordSummary: Equatable, Sendable {

    private(set) var done: Int = 0
    private(set) var skipped: Int = 0
    private(set) var recent: [CalendarRecordEntry] = []

    init(items: [CalendarItem], limit: Int = 5) {
        var entries: [CalendarRecordEntry] = []
        for item in items {
            for record in item.records.values {
                entries.append(CalendarRecordEntry(
                    itemID: item.id,
                    title: item.title,
                    kind: item.kind,
                    record: record
                ))
                switch record.outcome {
                case .done: done += 1
                case .skipped: skipped += 1
                }
            }
        }
        recent = Array(entries
            .sorted { left, right in
                (left.record.recordedAt, left.id) > (right.record.recordedAt, right.id)
            }
            .prefix(max(0, limit)))
    }

    var isEmpty: Bool { done == 0 && skipped == 0 }
}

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

    /// Outcomes, keyed by the DAY of the occurrence (`dayKey(for:)`).
    ///
    /// A weekly class is recorded lesson by lesson, so the key is the lesson's day rather than the
    /// item's id; a one-off keeps exactly one key. The field is absent from a `calendar-items.json`
    /// written by an earlier build, which is why `init(from:)` reads it with `decodeIfPresent` —
    /// that call IS the migration, and an old file loads unchanged.
    var records: [String: CalendarRecord]

    init(
        id: String = UUID().uuidString,
        kind: Kind,
        title: String,
        course: String = "",
        date: Date,
        records: [String: CalendarRecord] = [:]
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.course = course
        self.date = date
        self.records = records
    }

    // MARK: Coding (an older file has no `records`)

    private enum CodingKeys: String, CodingKey {
        case id, kind, title, course, date, records
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        kind = try container.decode(Kind.self, forKey: .kind)
        title = try container.decode(String.self, forKey: .title)
        course = try container.decodeIfPresent(String.self, forKey: .course) ?? ""
        date = try container.decode(Date.self, forKey: .date)
        records = try container.decodeIfPresent(
            [String: CalendarRecord].self, forKey: .records
        ) ?? [:]
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(title, forKey: .title)
        try container.encode(course, forKey: .course)
        try container.encode(date, forKey: .date)
        try container.encode(records, forKey: .records)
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

    // MARK: Records

    /// The key a record is stored under: the year, month and day of `date`.
    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    func record(for occurrence: Date, calendar: Calendar = .current) -> CalendarRecord? {
        records[Self.dayKey(for: occurrence, calendar: calendar)]
    }

    mutating func setRecord(
        _ record: CalendarRecord?,
        for occurrence: Date,
        calendar: Calendar = .current
    ) {
        records[Self.dayKey(for: occurrence, calendar: calendar)] = record
    }

    /// Whether this occurrence may be recorded yet.
    ///
    /// Only a WEEKLY CLASS is restricted. It repeats, so marking a future lesson done would
    /// pre-answer a lesson the student has not sat — those wait for their own day (and a lesson
    /// later today is still today). Everything else is one decision the student may take early:
    /// "I already handed this in" is a real answer before the deadline.
    func canRecord(on occurrence: Date, now: Date, calendar: Calendar = .current) -> Bool {
        guard repeatsWeekly else { return true }
        return calendar.startOfDay(for: occurrence) <= calendar.startOfDay(for: now)
    }

    var doneCount: Int { records.values.filter { $0.outcome == .done }.count }

    var skippedCount: Int { records.values.filter { $0.outcome == .skipped }.count }
}
