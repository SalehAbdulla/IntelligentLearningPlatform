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

/// One thing that happened to one occurrence, kept as an audit trail.
///
/// `records` says what is true NOW — one outcome per occurrence, replaced on every change.
/// `history` says how it got there: a lesson that was done and then undone leaves two events, and a
/// deleted item leaves its whole trail plus the deletion. The card reads this, not the records, so
/// "Undone" and "Deleted" are visible instead of silently absent.
struct CalendarEvent: Codable, Equatable, Sendable {

    enum Action: String, Codable, CaseIterable, Sendable {
        case done
        case skipped
        case undone
        case deleted
    }

    let action: Action

    /// The moment the decision belongs to: a class's lesson start, or a one-off's date.
    let occurrence: Date

    /// When the student did it.
    let at: Date
}

/// One event, flattened with the item it belongs to, for the record card.
struct CalendarRecordEntry: Identifiable, Equatable, Sendable {

    let itemID: String
    let title: String
    /// The calendar item's kind — or `nil` for a study-plan session, which is not a calendar item
    /// and has no kind to claim. The card prints the title and the action, never the kind, so a
    /// session reads like any other recorded moment.
    let kind: CalendarItem.Kind?
    let event: CalendarEvent

    /// Two events can share a moment — a done and its undo in the same second — so the action and
    /// the item are part of the identity as well.
    var id: String {
        itemID + "#" + event.action.rawValue + "#" + "\(event.at.timeIntervalSince1970)"
    }
}

/// The counts and the newest events across every item — all the progress card needs.
struct CalendarRecordSummary: Equatable, Sendable {

    /// How many events the card keeps. A ceiling, not a promise that everything is listed.
    static let historyLimit = 8

    /// Occurrences recorded done. A deleted item still counts: the student did the work, and
    /// taking the row off the calendar does not undo it.
    private(set) var done: Int = 0
    /// Occurrences recorded skipped, among items still on the calendar.
    private(set) var skipped: Int = 0
    /// Occurrences that started and were never recorded, among items still on the calendar.
    ///
    /// Computed for the moment it is asked about, never stored — so the number is right every time
    /// the card is drawn, including for the lesson that turned into a miss while the app was shut.
    private(set) var missed: Int = 0
    /// The newest events, newest first.
    private(set) var history: [CalendarRecordEntry] = []

    init(
        items: [CalendarItem],
        plans: [StudyPlan] = [],
        now: Date = .now,
        limit: Int = CalendarRecordSummary.historyLimit,
        calendar: Calendar = .current
    ) {
        var entries: [CalendarRecordEntry] = []
        for item in items {
            done += item.doneCount
            // A deleted item keeps its events — that is what makes the deletion visible — but it is
            // no longer a decision still to be taken, so it adds no skipped and no missed.
            if !item.isDeleted {
                skipped += item.skippedCount
                missed += item.missedCount(now: now, calendar: calendar)
            }
            entries += item.history.map {
                CalendarRecordEntry(itemID: item.id, title: item.title, kind: item.kind, event: $0)
            }
        }

        // THE STUDY PLAN IS PART OF THE RECORD TOO.
        //
        // Counting only what was typed onto the calendar let this card say "nothing recorded" beside
        // a plan the student had already half finished: the week's sessions are where most of a
        // student's work happens, and Progress is the screen that has to own that. So each session is
        // read through the same lens as an item — done, skipped or missed, with its moment in the
        // history — and NOTHING is written back: the calendar store is never touched, and a plan keeps
        // the format it was saved in.
        //
        // De-duplicated by session id across every plan: a re-plan carries unstarted sessions over,
        // and the same session must not be counted twice because two plans hold it. `plans` arrives
        // newest-first from `StudyPlanStore.all()`, and the NEWEST plan is the current one — the only
        // one whose unrecorded sessions can be missed, because an older plan's pending session was
        // replaced by the plan that came after it, not missed by the student.
        let ordered = plans.sorted { $0.updatedAt > $1.updatedAt }
        let currentPlanID = ordered.first?.id
        var seen = Set<String>()
        for plan in ordered {
            for session in plan.sessions where seen.insert(session.id).inserted {
                switch session.status {
                case .completed:
                    done += 1
                    // When it was FINISHED, falling back to its slot for a session finished before
                    // `completedAt` existed — the moment the work belongs to either way.
                    let at = session.completedAt ?? session.scheduledAt
                    entries.append(CalendarRecordEntry(
                        itemID: session.id,
                        title: session.subject,
                        kind: nil,
                        event: CalendarEvent(action: .done, occurrence: at, at: at)
                    ))
                case .skipped:
                    skipped += 1
                    entries.append(CalendarRecordEntry(
                        itemID: session.id,
                        title: session.subject,
                        kind: nil,
                        event: CalendarEvent(
                            action: .skipped,
                            occurrence: session.scheduledAt,
                            at: session.scheduledAt
                        )
                    ))
                case .pending:
                    // Missed is the same rule the session sheet applies (`derivedStatus`): nobody
                    // started it and its planned window has gone. A running session is never missed,
                    // however far past its slot the clock has moved.
                    guard plan.id == currentPlanID, session.derivedStatus(at: now) == .missed else {
                        continue
                    }
                    missed += 1
                }
            }
        }

        history = Array(entries
            .sorted { left, right in
                (left.event.at, left.id) > (right.event.at, right.id)
            }
            .prefix(max(0, limit)))
    }

    var isEmpty: Bool { done == 0 && skipped == 0 && missed == 0 }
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

    /// Every decision the student took on this item, oldest first. Appended by `markRecord`,
    /// `clearRecord` and `markDeleted`; never rewritten, so the record card can say what happened
    /// and not only what is true now. Absent from a file written by an earlier build.
    var history: [CalendarEvent]

    /// When the item was added to the calendar.
    ///
    /// A weekly class needs it: a class the student added today must not be reported as having
    /// missed the lessons that ran before it existed. `nil` in a file written before this field
    /// existed, and the first lesson is then the earliest a miss can be counted from.
    var createdAt: Date?

    /// When the student took the item off the calendar.
    ///
    /// A deleted item stays on disk — its done count and its history are the student's record —
    /// while every screen hides it. `nil` means it is still on the calendar.
    var deletedAt: Date?

    init(
        id: String = UUID().uuidString,
        kind: Kind,
        title: String,
        course: String = "",
        date: Date,
        records: [String: CalendarRecord] = [:],
        history: [CalendarEvent] = [],
        createdAt: Date? = Date(),
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.course = course
        self.date = date
        self.records = records
        self.history = history
        self.createdAt = createdAt
        self.deletedAt = deletedAt
    }

    // MARK: Coding (an older file has no `records`, `history`, `createdAt` or `deletedAt`)

    private enum CodingKeys: String, CodingKey {
        case id, kind, title, course, date, records, history, createdAt, deletedAt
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
        history = try container.decodeIfPresent([CalendarEvent].self, forKey: .history) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        deletedAt = try container.decodeIfPresent(Date.self, forKey: .deletedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(kind, forKey: .kind)
        try container.encode(title, forKey: .title)
        try container.encode(course, forKey: .course)
        try container.encode(date, forKey: .date)
        try container.encode(records, forKey: .records)
        try container.encode(history, forKey: .history)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(deletedAt, forKey: .deletedAt)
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

    // MARK: History

    /// Records one outcome and appends it to the history in the same step, so the two can never
    /// disagree: `records` is what is true now, `history` is how it got there.
    mutating func markRecord(
        _ outcome: CalendarRecord.Outcome,
        for occurrence: Date,
        at moment: Date,
        calendar: Calendar = .current
    ) {
        setRecord(
            CalendarRecord(outcome: outcome, occurrence: occurrence, recordedAt: moment),
            for: occurrence,
            calendar: calendar
        )
        history.append(CalendarEvent(
            action: outcome == .done ? .done : .skipped,
            occurrence: occurrence,
            at: moment
        ))
    }

    /// Clears one occurrence's outcome and appends the undo. The decision goes; the trace stays, so
    /// the card can show that the student changed their mind.
    mutating func clearRecord(
        for occurrence: Date,
        at moment: Date,
        calendar: Calendar = .current
    ) {
        setRecord(nil, for: occurrence, calendar: calendar)
        history.append(CalendarEvent(action: .undone, occurrence: occurrence, at: moment))
    }

    /// Takes the item off the calendar without deleting it: its done count and history survive,
    /// which is what makes the record card a record rather than a snapshot of today.
    mutating func markDeleted(at moment: Date, occurrence: Date) {
        deletedAt = moment
        history.append(CalendarEvent(action: .deleted, occurrence: occurrence, at: moment))
    }

    var isDeleted: Bool { deletedAt != nil }

    // MARK: Missed

    /// Whether this ONE occurrence has been missed as of `now` — the single rule the row and the
    /// record card both ask, so they can never disagree about the same lesson.
    ///
    /// Three things make an occurrence missed: it has no record, its own moment is behind us (date
    /// AND time — the report due at 09:00 is missed at 09:01, not when the day flips), and it was
    /// already on the calendar when it ran. That last condition matters for a weekly class: a class
    /// the student added today at 15:00 must not be reported as having missed today's 09:00 lesson,
    /// which started before the class existed. A one-off is not bounded this way — it is a single
    /// decision, and the student may legitimately record it after the fact.
    ///
    /// A deleted item is never missed: the student took it off the calendar, so there is no decision
    /// left to take.
    func isMissed(_ occurrence: Date, now: Date, calendar: Calendar = .current) -> Bool {
        guard !isDeleted else { return false }
        guard record(for: occurrence, calendar: calendar) == nil else { return false }
        guard occurrence < now else { return false }
        if repeatsWeekly, let createdAt {
            return occurrence >= createdAt
        }
        return true
    }

    /// The occurrences that started and carry no record — computed, never stored.
    ///
    /// A one-off has at most one: its own date. A weekly class is judged lesson by lesson, searched
    /// from the LATER of its first lesson and `createdAt` — a class the student added today must not
    /// be reported as having missed the four lessons that ran before they ever put it on the
    /// calendar. An item read from a file written before `createdAt` existed has no such moment, so
    /// its first lesson is the earliest a miss can be counted from.
    ///
    /// Every candidate goes through `isMissed(_:now:calendar:)`, which is the same rule the calendar
    /// row uses.
    func missedOccurrences(now: Date, calendar: Calendar = .current) -> [Date] {
        guard !isDeleted else { return [] }

        guard repeatsWeekly else {
            return isMissed(date, now: now, calendar: calendar) ? [date] : []
        }

        let start = max(date, createdAt ?? date)
        guard start < now else { return [] }

        // Counted arithmetically rather than by scanning backwards: a class from a year ago has
        // one lesson a week, and asking for exactly that many is both cheaper and bounded.
        let elapsed = calendar.dateComponents([.day], from: start, to: now).day ?? 0
        let lessons = elapsed / 7 + 1
        return occurrences(from: start, count: lessons, calendar: calendar)
            .filter { isMissed($0, now: now, calendar: calendar) }
    }

    /// How many occurrences were missed as of `now`.
    func missedCount(now: Date, calendar: Calendar = .current) -> Int {
        missedOccurrences(now: now, calendar: calendar).count
    }
}
