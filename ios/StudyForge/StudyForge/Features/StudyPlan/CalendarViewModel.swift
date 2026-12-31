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
    /// The moment this row stands for: a class's lesson on the selected day, or a one-off's date.
    let date: Date
    /// `nil` for a date that belongs to the study plan: it is changed there, not here.
    let item: CalendarItem?
    /// What the student recorded for THIS row, when there is anything. `nil` for plan dates, which
    /// are read-only.
    let record: CalendarRecord?
    /// An unrecorded occurrence that has already started: the date AND the time are behind us, so
    /// the decision is no longer merely upcoming. It stays on screen — Done and Skip are still the
    /// student's to take, and the record card counts it.
    let isMissed: Bool

    var isFromPlan: Bool { item == nil }
}

@MainActor
@Observable
final class CalendarViewModel {

    private(set) var items: [CalendarItem] = []
    private(set) var planEntries: [CalendarEntry] = []
    /// The plan as it was last read, kept so the calendar can also show what the PLAN itself puts on
    /// a day — its sessions and its weekly blocks — without copying any of it into the item store.
    private(set) var plan: StudyPlan?
    private(set) var preferences: NotificationPreferences = .default
    private(set) var error: AppError?
    /// True once the store has answered at least once, so a card can say "nothing coming up"
    /// instead of showing a spinner that never resolves.
    private(set) var hasLoaded = false

    /// `nil` shows every kind.
    var filter: CalendarItem.Kind?
    var selectedDay: Date
    private(set) var month: Date

    private let store: any CalendarItemStore
    private let planStore: any StudyPlanStore
    private let now: () -> Date
    let calendar: Calendar

    /// The items still on the calendar.
    ///
    /// `items` keeps everything the store returned, deleted ones included, because the record card
    /// counts what the student finished even after they took the row away. Every surface this view
    /// model feeds — dots, lists, the home card, the reminder sync — reads this instead, so a
    /// deleted item is invisible AND quiet.
    private var activeItems: [CalendarItem] { items.filter { !$0.isDeleted } }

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

    // MARK: Adding

    /// The moment the add sheet should offer for `day`.
    ///
    /// 17:00 on the later of `day` and today, which is the default the design asks for. But a
    /// default in the PAST is not a default: once 17:00 has gone by, an item saved with it would be
    /// on screen as Missed the instant it was created. So a suggestion that has already passed
    /// becomes the start of the next whole hour instead — ahead of the clock, and inside the date
    /// picker's range.
    func suggestedDate(for day: Date) -> Date {
        let start = max(calendar.startOfDay(for: day), today)
        let five = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: start) ?? start
        // `>` rather than `>=`: 17:00 exactly is already behind the next tap, so it is no safer
        // than 16:59 was.
        return five > now() ? five : nextWholeHour(after: now())
    }

    /// The start of the first whole hour after `moment`: 20:15 → 21:00.
    private func nextWholeHour(after moment: Date) -> Date {
        let hour = calendar.dateInterval(of: .hour, for: moment)?.start ?? moment
        return calendar.date(byAdding: .hour, value: 1, to: hour) ?? moment
    }

    // MARK: Loading and changes

    func load() async {
        do {
            items = try await store.all()
            let plan = try await planStore.all().first
            self.plan = plan
            planEntries = Self.entries(from: plan)
            if let reminderStore {
                preferences = await reminderStore.calendarPreferences()
                // Deleted items are not in this list, and the sync drops every pending reminder it
                // was not asked to keep — which is exactly how a deleted item's reminders go quiet.
                await reminderStore.syncCalendarReminders(for: activeItems)
            }
            error = nil
        } catch {
            self.error = .server(reference: "calendar-load")
        }
        hasLoaded = true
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

    /// Takes the item off the calendar. The item itself is NOT removed from the store: its done
    /// count and its history are the student's record, so it is marked deleted and every surface
    /// hides it. Its pending reminders go on the next sync, because the sync only keeps what the
    /// active items still ask for.
    func delete(_ entry: CalendarEntry) async {
        guard let item = entry.item else { return }
        var updated = currentCopy(of: item)
        updated.markDeleted(at: now(), occurrence: entry.date)
        do {
            try await store.add(updated)
        } catch {
            self.error = .server(reference: "calendar-delete")
            return
        }
        await load()
    }

    // MARK: Recording

    /// Whether this row may be recorded now. A plan date is read-only; a weekly lesson waits for its
    /// own day; a one-off may be recorded before its date.
    ///
    /// A MISSED row is still recordable. The student may have done the work and only be telling the
    /// app now, and refusing the tap for that reason would leave them with no way to correct it.
    func canRecord(_ entry: CalendarEntry) -> Bool {
        guard let item = entry.item else { return false }
        return item.canRecord(on: entry.date, now: now(), calendar: calendar)
    }

    func markDone(_ entry: CalendarEntry) async {
        await setRecord(.done, for: entry)
    }

    func markSkipped(_ entry: CalendarEntry) async {
        await setRecord(.skipped, for: entry)
    }

    func undo(_ entry: CalendarEntry) async {
        await setRecord(nil, for: entry)
    }

    /// Writes the outcome onto the item and persists it. Undo is always allowed; setting one is not,
    /// for a future date.
    ///
    /// Every one of the three appends an event, so the record card can show the undo and not just
    /// the outcome that survived it.
    private func setRecord(_ outcome: CalendarRecord.Outcome?, for entry: CalendarEntry) async {
        guard let item = entry.item else { return }
        if outcome != nil, !item.canRecord(on: entry.date, now: now(), calendar: calendar) {
            return
        }
        var updated = currentCopy(of: item)
        let moment = now()
        if let outcome {
            updated.markRecord(
                outcome,
                for: entry.date,
                at: moment,
                calendar: calendar
            )
        } else {
            updated.clearRecord(for: entry.date, at: moment, calendar: calendar)
        }
        do {
            try await store.add(updated)
        } catch {
            self.error = .server(reference: "calendar-record")
            return
        }
        await load()
    }

    /// The freshest copy of `item` this view model holds.
    ///
    /// A row carries the item it was drawn from, and a second tap can arrive before the view has
    /// been redrawn with the reloaded item. Writing from that stale copy would drop the event the
    /// first tap appended, so every write starts from the stored item instead.
    private func currentCopy(of item: CalendarItem) -> CalendarItem {
        items.first { $0.id == item.id } ?? item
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
                item: nil,
                record: nil,
                isMissed: false
            )
        }
        if let deadline = plan.input.deadline {
            entries.append(CalendarEntry(
                id: "plan-project",
                kind: .project,
                title: L10n.planDatesProject.string,
                course: "",
                date: deadline,
                item: nil,
                record: nil,
                isMissed: false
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

    /// The kinds that have something on `day`, in the order the screen lists them. Deleted items
    /// leave no dot behind.
    func kinds(on day: Date) -> [CalendarItem.Kind] {
        CalendarItem.Kind.allCases.filter { kind in
            planEntries.contains { $0.kind == kind && calendar.isDate($0.date, inSameDayAs: day) }
                || activeItems.contains { $0.kind == kind && $0.falls(on: day, calendar: calendar) }
        }
    }

    // MARK: The plan's own day

    /// One row the STUDY PLAN contributes to a day: a dated session, or a weekly block.
    ///
    /// A value of its own rather than a `CalendarEntry`, because a `CalendarEntry` is answerable —
    /// it carries Done, Skip and a trash button — and the plan's rows are none of those. They are
    /// READ here and changed in Study plan, which owns them.
    struct PlanDayEntry: Identifiable, Equatable {
        let id: String
        /// When it starts on the day being shown. A block's wall-clock time is turned into a real
        /// instant here, so one list can sort and format both kinds the same way.
        let date: Date
        let title: String
        let minutes: Int
        /// The session's state, or `nil` for a weekly block: a block is geometry, not a record, so
        /// there is nothing about it to be done or missed.
        let status: DerivedStudySessionStatus?
        /// Whether the session has STARTED and has not been finished.
        ///
        /// `.upcoming` cannot answer this on its own: it is also what a session that has not begun
        /// reads, which is how the calendar came to call a session the student was in the middle of
        /// "Upcoming". This carries `StudySession.isInProgress` onto the row so the word below does
        /// not have to re-derive it — and so a test can assert it.
        let isInProgress: Bool
        /// A weekly CLASS rather than a self-study block. The row's symbol uses it.
        let isClass: Bool

        /// The word the row prints: "In progress" while the session runs, and the calendar's own
        /// words otherwise.
        ///
        /// WHY THE WORD LIVES HERE
        /// -----------------------
        /// The same reasoning `StudyPlanViewModel.DayRow` records: "a session under way is in
        /// progress" is a RULE, and a rule buried inside `some View` cannot be asserted. A block has
        /// no state, so it has no word either.
        var statusText: String? {
            guard let status else { return nil }
            if isInProgress { return L10n.planInProgress.string }
            switch status {
            case .completed: return L10n.calendarStatusDone.string
            case .skipped: return L10n.calendarStatusSkipped.string
            case .missed: return L10n.calendarStatusMissed.string
            case .upcoming: return L10n.calendarStudyPlanUpcoming.string
            }
        }
    }

    /// The plan's own content for `day`, in time order.
    ///
    /// READ-ONLY, and deliberately NOT copied into `CalendarItemStore`: the plan owns these rows,
    /// they are edited in Study plan, and a copy would be a second truth that drifts the moment
    /// either side changes. It is also why they get no `CalendarItem.Kind` — a kind would put them
    /// in the added-items sections and give them buttons that do not belong to them.
    ///
    /// A session is a fact about ONE date, so it stays on its own day whatever that day is; its
    /// status (done / skipped / missed / upcoming) says what happened to it. A weekly block is
    /// geometry that only exists going forward — nobody had a block last Tuesday — so a past day
    /// shows none, and today onwards shows the blocks whose weekday matches.
    func planEntries(on day: Date) -> [PlanDayEntry] {
        let start = calendar.startOfDay(for: day)
        var entries: [PlanDayEntry] = []

        for session in plan?.sessions ?? [] where calendar.isDate(session.scheduledAt, inSameDayAs: start) {
            entries.append(PlanDayEntry(
                id: "plan-session-" + session.id,
                date: session.scheduledAt,
                title: session.subject,
                minutes: session.estimatedMinutes,
                status: session.derivedStatus(at: now()),
                isInProgress: session.isInProgress,
                isClass: false
            ))
        }

        if start >= today {
            let weekday = calendar.component(.weekday, from: start)
            for block in plan?.input.blocks ?? [] where block.weekday == weekday {
                entries.append(PlanDayEntry(
                    id: "plan-block-" + block.id,
                    date: date(on: start, minute: block.startMinute),
                    title: block.title,
                    minutes: block.durationMinutes,
                    status: nil,
                    // A block is geometry, not a session: nothing about it can be under way.
                    isInProgress: false,
                    isClass: block.kind == .class
                ))
            }
        }

        return entries.sorted { $0.date < $1.date }
    }

    /// Whether `day` has anything from the plan at all — the month grid's extra dot, and the word
    /// the day's announcement adds.
    func hasPlanEntries(on day: Date) -> Bool {
        !planEntries(on: day).isEmpty
    }

    /// `minute` past midnight on `day`.
    private func date(on day: Date, minute: Int) -> Date {
        calendar.date(byAdding: .minute, value: minute, to: day) ?? day
    }

    // MARK: Sections

    var visibleKinds: [CalendarItem.Kind] {
        filter.map { [$0] } ?? CalendarItem.Kind.allCases
    }

    /// Classes: the lesson that falls on the selected day. Every other kind: everything the student
    /// put there — upcoming, missed while unrecorded, and recorded so it can be undone. Plan dates
    /// stay read-only and only appear while they are still ahead. A deleted item is in no list.
    func entries(for kind: CalendarItem.Kind) -> [CalendarEntry] {
        let own = activeItems.filter { $0.kind == kind }.compactMap { item -> CalendarEntry? in
            if item.repeatsWeekly {
                guard item.falls(on: selectedDay, calendar: calendar) else { return nil }
                return entry(for: item, occurrence: lessonDate(of: item, on: selectedDay))
            }
            return entry(for: item, occurrence: item.date)
        }
        let fromPlan = planEntries.filter {
            $0.kind == kind && calendar.startOfDay(for: $0.date) >= today
        }

        return (own + fromPlan).sorted { left, right in
            kind == .classSession
                ? clock(left.date) < clock(right.date)
                : left.date < right.date
        }
    }

    /// How far ahead a weekly class is searched for a lesson the student has not recorded. Bounded,
    /// so a class whose every foreseeable lesson is done drops off the card instead of being
    /// searched for ever.
    private static let nextLessonSearch = 8

    /// The soonest rows still worth showing on the home card: not yet recorded, today or later.
    ///
    /// A weekly class contributes the next lesson it has NOT recorded. Recording today's lesson
    /// must not remove the class from the card while next week's lesson is still ahead. A deleted
    /// item is on no card at all.
    func nextEntries(limit: Int = 3) -> [CalendarEntry] {
        let own = activeItems.compactMap { item -> CalendarEntry? in
            let occurrence = item.repeatsWeekly
                ? item.occurrences(from: today, count: Self.nextLessonSearch, calendar: calendar)
                    .first { item.record(for: $0, calendar: calendar) == nil }
                : item.date
            guard let occurrence,
                  calendar.startOfDay(for: occurrence) >= today,
                  item.record(for: occurrence, calendar: calendar) == nil
            else { return nil }
            return entry(for: item, occurrence: occurrence)
        }
        let fromPlan = planEntries.filter { calendar.startOfDay(for: $0.date) >= today }
        return Array((own + fromPlan).sorted { $0.date < $1.date }.prefix(max(0, limit)))
    }

    /// One row for one occurrence: the record it carries and whether it has been missed.
    ///
    /// Missed comes from `CalendarItem.isMissed(_:now:calendar:)` — the same rule the record card
    /// counts — so a row and the card can never disagree. That includes the class added AFTER
    /// today's lesson time: its earlier lesson is not missed on the row either. A record settles the
    /// row in both directions, and a missed row keeps its Done and Skip buttons so the student can
    /// still answer it.
    private func entry(for item: CalendarItem, occurrence: Date) -> CalendarEntry {
        let record = item.record(for: occurrence, calendar: calendar)
        let isMissed = item.isMissed(occurrence, now: now(), calendar: calendar)
        return CalendarEntry(
            id: item.id + "#" + CalendarItem.dayKey(for: occurrence, calendar: calendar),
            kind: item.kind,
            title: item.title,
            course: item.course,
            date: occurrence,
            item: item,
            record: record,
            isMissed: isMissed
        )
    }

    /// The lesson of `item` that falls on `day`, keeping the class's own time of day.
    private func lessonDate(of item: CalendarItem, on day: Date) -> Date {
        let time = calendar.dateComponents([.hour, .minute], from: item.date)
        return calendar.date(
            bySettingHour: time.hour ?? 0,
            minute: time.minute ?? 0,
            second: 0,
            of: day
        ) ?? day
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
