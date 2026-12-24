//
//  ReminderSyncingStudyPlanStore.swift
//  StudyForge
//
//  F06 — a StudyPlanStore decorator that keeps dated session reminders in step
//  with the plan that was JUST PERSISTED (docs/03 §G, G04; docs/02 F14 failure
//  cases: duplicate notifications, permission denied, quiet hours).
//
//  WHY A DECORATOR OVER THE STORE
//  ------------------------------
//  Every F06 mutation funnels through `StudyPlanStore.add`/`delete` — the wizard's
//  `generate()`, and StudyPlanViewModel's mark-done / skip / start / reschedule /
//  re-plan / persist paths. One decorator therefore covers the whole session
//  lifecycle without editing a view model, which matters because those view
//  models belong to open PRs #151/#152/#153 and must not be disturbed.
//
//  ORDER OF OPERATIONS — THE SAFETY CONTRACT
//  -----------------------------------------
//  1. Writes go to the wrapped store FIRST. A failed write rethrows and NO
//     reminder work happens: a plan the student cannot see must not produce
//     banners (a failed persistence schedules nothing).
//  2. Only after a successful write — and on `all()` reads, for reconciliation —
//     is the desired set recomputed and diffed against the scheduler's pending
//     identifiers. Reconciliations are SERIALISED (chained): overlapping reads
//     and writes converge instead of a stale desired set cancelling a newer one.
//  3. Notification problems are swallowed. Scheduling can never corrupt or
//     discard a saved plan, and this type never writes to a plan at all:
//     history (completed / skipped / in-progress sessions) and everything F07
//     derives from it stay byte-for-byte untouched.
//
//  APPROVED PRODUCT DECISIONS ENCODED HERE
//  ---------------------------------------
//  • Fire exactly 30 minutes before `scheduledAt` (`reminderLead`).
//  • Permission is READ via F14's authorizer, never requested here — the M02
//    primer and the B09 flow own prompting. Not granted ⇒ the desired set is
//    empty, so anything already pending is cancelled (denied ⇒ nothing shows).
//  • Quiet hours SUPPRESS (never delay): the FIRE time's local hour is tested
//    against `NotificationPreferences.isQuiet(hour:)`.
//  • Started sessions (`startedAt != nil`) never carry a pending reminder.
//  • Eligible = pending + not started + fire strictly in the future + study
//    reminders enabled + fire outside quiet hours + within the per-plan cap of
//    upcoming reminders (10, mirroring `NotificationReminderPlanner.limit`).
//  • Cancellation is scoped to the identifier prefixes F06 owns (`reminder-`,
//    `sessionend-`, `sessiontimeup-`), so an unrelated F14 notification is never
//    cancelled by F06.
//
//  THE SESSION-END FAMILY (stage 6)
//  --------------------------------
//  A session the student has STARTED carries no 30-minute reminder — that moment
//  has passed — and instead two notifications that belong to the study itself:
//  "1 minute left" at `end - 60s`, and "Time is up" at `end`, where `end` is
//  `StudySession.end` (scheduledAt + estimatedMinutes). They are derived from the
//  SAME persisted plan inside the SAME reconciliation, which is what makes Finish,
//  Mark done, Skip, Reschedule, Try again and the automatic Done remove them with
//  no extra code: the next reconciliation simply no longer derives them.
//
//  TWO RULES THEY DO NOT SHARE WITH THE REMINDERS
//  • Quiet hours do NOT apply. The student is studying right now, and silencing
//    "Time is up" would remove the one moment the notification exists for.
//  • Their ids carry their OWN prefixes (`sessionend-`, `sessiontimeup-`), so no
//    diff can mistake one family's id for the other's, and the `reminder-` scheme
//    the F14 inbox row shares stays exactly as it was.
//  Everything else IS shared: permission is still only READ (never requested),
//  `studyReminders` still gates the family as a whole, and a fire time that is
//  not strictly in the future is still not scheduled — so an overdue end yields
//  "Time is up" alone, or nothing at all when both moments have passed.
//
//  WHY NOT NotificationReminderPlanner (M1, UNTOUCHED)
//  ---------------------------------------------------
//  The planner is reused for CONVENTION — its stable `reminder-<session.id>`
//  identifier scheme, subject-as-title copy, and 10-cap ordering are matched
//  exactly so F06 banners and F14 inbox rows stay two views of one session. Its
//  FILTERS are not reused because they answer different questions than the
//  approved rules: it tests quiet hours against SESSION START (not fire time),
//  includes started sessions, and treats "start in the future" as the horizon
//  (not "fire in the future"). Its `createdAt` is session start for inbox
//  day-grouping and is deliberately NOT used as a fire time anywhere here.
//

import Foundation

/// `@unchecked Sendable` + lock: the reconciliation chain below is mutable state.
/// The lock is only ever held to build or swap a task reference — never across an
/// `await` — the same discipline `InMemoryStudyReminderScheduler` uses.
final class ReminderSyncingStudyPlanStore: StudyPlanStore, @unchecked Sendable {

    /// Lead time before the session. Approved: exactly 30 minutes.
    static let reminderLead: TimeInterval = 30 * 60

    /// Identifier prefix shared with `NotificationReminderPlanner`'s inbox rows.
    /// Cancellation matches ONLY this prefix: F06 cancels only what F06 schedules.
    static let idPrefix = "reminder-"

    /// Per-plan cap on upcoming reminders, mirroring `NotificationReminderPlanner.limit`
    /// so the banner queue and the inbox queue agree on which sessions are "the next ten".
    static let limit = 10

    /// Identifier prefix of the "1 minute left" request (stage 6): `sessionend-<session.id>`.
    ///
    /// A prefix of its own, NOT `reminder-`, for two reasons: the `reminder-` string is the one
    /// F14's inbox row shares (see `StudyReminderRequest.id`), and two families with one prefix
    /// would make each other's ids look obsolete in the diff below.
    static let sessionEndPrefix = "sessionend-"

    /// Identifier prefix of the "Time is up" request (stage 6): `sessiontimeup-<session.id>`.
    static let timeUpPrefix = "sessiontimeup-"

    /// Every prefix THIS decorator owns, and therefore every id it is allowed to cancel.
    ///
    /// Before stage 6 this decision was `idPrefix` alone, written inline at the diff. A family
    /// scheduled outside the managed set is never cancelled when its session ends — the leak this
    /// constant exists to prevent — so the set is the single place that says what F06 may cancel.
    /// The property that matters: the three prefixes are disjoint, so no id is ever
    /// claimed by two families and no diff can cancel a request another family still desires.
    static let managedPrefixes = [
        idPrefix, sessionEndPrefix, timeUpPrefix, examPrefix, projectPrefix
    ]

    /// Identifier prefix of the exam reminder: `examweek-<subject>-<day>`.
    static let examPrefix = "examweek-"

    /// Identifier prefix of the project reminder: `projectdue-<day>`.
    static let projectPrefix = "projectdue-"

    /// An exam is announced one week ahead.
    static let examLeadDays = 7

    /// The project deadline is announced three days ahead.
    static let projectLeadDays = 3

    /// The hour of the day a date reminder fires. An exam and a deadline are dates, not times.
    static let dateReminderHour = 9

    /// Per-plan cap on exam and project reminders, so this family cannot crowd out the sessions.
    static let dateLimit = 10

    /// "1 minute left" fires this long before `StudySession.end`. Approved: exactly 60 seconds.
    static let sessionEndLead: TimeInterval = 60

    /// Per-plan cap on session-end requests.
    ///
    /// One in-progress session is the normal state and costs two requests. Four allows two
    /// concurrent in-progress sessions (the realistic maximum: a student who started one session
    /// and left it open while starting another), while keeping this family an order of magnitude
    /// below the system's 64-pending-request ceiling. It is deliberately SEPARATE from `limit`:
    /// widening the reminder cap must never widen this one, and vice versa.
    static let sessionEndLimit = 4

    private let inner: any StudyPlanStore
    private let notifications: any NotificationStore
    private let authorizer: any NotificationAuthorizer
    private let reminderScheduler: any StudyReminderScheduler
    private let now: @Sendable () -> Date

    /// Serialises reconciliations. Overlapping reads/writes must not interleave:
    /// a reconcile computing its desired set from stale plans could cancel a
    /// newer plan's reminders. Each entry chains onto the previous task, so runs
    /// execute strictly in enqueue order, and every run re-reads the plans afresh.
    /// RETAIN CHECK: each task captures `self` strongly, but the apparent cycle
    /// self → chain → task → self breaks the moment the task completes — the
    /// runtime releases the closure context, captures included — and the single
    /// chain slot is overwritten on every enqueue, so at most one completed task
    /// handle is ever retained. Nothing accumulates across generations, and an
    /// awaiting caller keeps `self` alive for the duration anyway.
    private let chainLock = NSLock()
    private var reconcileChain: Task<Void, Never>?

    init(
        inner: any StudyPlanStore,
        notifications: any NotificationStore,
        authorizer: any NotificationAuthorizer,
        reminderScheduler: any StudyReminderScheduler,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.inner = inner
        self.notifications = notifications
        self.authorizer = authorizer
        self.reminderScheduler = reminderScheduler
        self.now = now
    }

    // MARK: StudyPlanStore

    func all() async throws -> [StudyPlan] {
        let plans = try await inner.all()
        await enqueueReconcile()          // relaunch / screen-load reconciliation
        return plans
    }

    /// Pure read-through. Every state CHANGE flows through `add`/`delete`, and the
    /// whole-plan reconciliation on `all()` already covers screen loads.
    func plan(id: String) async throws -> StudyPlan? {
        try await inner.plan(id: id)
    }

    func add(_ plan: StudyPlan) async throws {
        try await inner.add(plan)         // persist FIRST; a failure rethrows and schedules nothing
        await enqueueReconcile()          // only after the write succeeded
    }

    func delete(id: String) async throws {
        try await inner.delete(id: id)
        await enqueueReconcile()          // the deleted plan's reminders become obsolete
    }

    // MARK: Reconciliation

    /// Recomputes the desired reminder set from every stored plan and brings the
    /// scheduler's pending set in line with it. Safe to call at any time; never
    /// throws; never writes to a plan. This is the lifecycle hook: the first
    /// `all()` after an app relaunch, a permission change, or a preferences
    /// change converges the pending set to the approved rules.
    func reconcileReminders() async {
        await enqueueReconcile()
    }

    /// Runs one reconciliation after every previously enqueued one, reading the
    /// plans afresh at its own start — so the LAST run always reflects the LAST
    /// persisted state, no matter how reads and writes overlapped.
    private func enqueueReconcile() async {
        let task = chainLock.withLock { () -> Task<Void, Never> in
            let previous = reconcileChain
            let next = Task { [self] in
                await previous?.value
                await performReconcile()
            }
            reconcileChain = next
            return next
        }
        await task.value
    }

    private func performReconcile() async {
        // Fresh read INSIDE the serialised section: a plans array captured before a
        // concurrent write could otherwise cancel that write's reminders.
        guard let plans = try? await inner.all() else { return }   // read failure: leave reminders as they are
        do {
            // Preferences first: if they cannot be read, abort WITHOUT cancelling —
            // failing toward "leave the student's pending reminders alone".
            let preferences = try await notifications.preferences()

            // READ only — requesting permission here would violate the approved
            // "F14 owns the permission flow" decision (tests assert zero prompts).
            let granted = await authorizer.currentStatus().allowsDelivery

            var desired: [StudyReminderRequest] = []
            if granted {
                // One clock reading for the whole pass: two plans must not be judged against
                // slightly different "now"s, and the two families must agree on it exactly.
                let current = now()
                for plan in plans {
                    desired.append(contentsOf: Self.desiredRequests(
                        for: plan,
                        preferences: preferences,
                        now: current
                    ))
                    // Stage 6: the two notifications a STARTED session owns. Same plan, same pass,
                    // so every write that changes the plan changes this set too — which is the
                    // whole reason Finish / Mark done / Skip / Reschedule / the automatic Done
                    // need no cancellation code of their own.
                    desired.append(contentsOf: Self.sessionEndRequests(
                        for: plan,
                        preferences: preferences,
                        now: current
                    ))
                    // Exams (one week before) and the project deadline (three days before).
                    desired.append(contentsOf: Self.dateRequests(
                        for: plan,
                        preferences: preferences,
                        now: current
                    ))
                }
            }

            let desiredIDs = Set(desired.map(\.id))
            let pending = try await reminderScheduler.pendingIdentifiers()
            // Scope to the prefixes F06 OWNS — every family it schedules, not just the reminders.
            // An id outside this set (F14's `quizDue-`, `groupActivity-`, …) is never cancelled.
            let managed = pending.filter { id in
                Self.managedPrefixes.contains { id.hasPrefix($0) }
            }
            let obsolete = managed.filter { !desiredIDs.contains($0) }
            if !obsolete.isEmpty {
                try await reminderScheduler.cancelPending(ids: obsolete)
            }
            for request in desired {
                try await reminderScheduler.schedule(request)   // same id replaces: idempotent
            }
        } catch {
            // A notification failure must never surface into the store: the plan is
            // already persisted at this point, and the next reconciliation retries.
        }
    }

    // MARK: Calendar items

    /// Identifier prefix of calendar reminders. NOT part of `managedPrefixes`: a plan
    /// reconciliation does not know the calendar, so it must never cancel these.
    static let calendarPrefix = "calendar-"

    /// Cap on calendar reminders, so the calendar cannot crowd out the study sessions.
    static let calendarLimit = 20

    /// How many coming lessons of a weekly class are scheduled.
    static let calendarOccurrences = 4

    /// The student's notification choices, so the calendar prints what will really happen.
    func calendarPreferences() async -> NotificationPreferences {
        (try? await notifications.preferences()) ?? .default
    }

    /// Brings the pending calendar reminders in line with `items`. Runs on the same chain as the
    /// plan reconciliation, never requests permission and never throws.
    func syncCalendarReminders(for items: [CalendarItem]) async {
        let task = chainLock.withLock { () -> Task<Void, Never> in
            let previous = reconcileChain
            let next = Task { [self] in
                await previous?.value
                await performCalendarSync(items)
            }
            reconcileChain = next
            return next
        }
        await task.value
    }

    private func performCalendarSync(_ items: [CalendarItem]) async {
        do {
            let preferences = try await notifications.preferences()
            let granted = await authorizer.currentStatus().allowsDelivery
            let desired = granted
                ? Self.calendarRequests(for: items, preferences: preferences, now: now())
                : []

            let desiredIDs = Set(desired.map(\.id))
            let obsolete = try await reminderScheduler.pendingIdentifiers()
                .filter { $0.hasPrefix(Self.calendarPrefix) && !desiredIDs.contains($0) }
            if !obsolete.isEmpty {
                try await reminderScheduler.cancelPending(ids: obsolete)
            }
            for request in desired {
                try await reminderScheduler.schedule(request)
            }
        } catch {
            // The item is already saved; the next sync retries.
        }
    }

    /// When one occurrence of an item is announced. `nil` when quiet hours suppress it.
    static func calendarFire(
        for occurrence: Date,
        kind: CalendarItem.Kind,
        preferences: NotificationPreferences,
        calendar: Calendar = .current
    ) -> Date? {
        if let days = kind.reminderLeadDays {
            return dateReminderFire(
                for: occurrence, daysBefore: days, preferences: preferences, calendar: calendar
            )
        }
        let fireAt = occurrence.addingTimeInterval(-CalendarItem.startLead)
        guard !preferences.isQuiet(hour: calendar.component(.hour, from: fireAt)) else { return nil }
        return fireAt
    }

    /// The reminders the calendar items imply. Pure: the only time it sees is `now`.
    static func calendarRequests(
        for items: [CalendarItem],
        preferences: NotificationPreferences,
        now: Date
    ) -> [StudyReminderRequest] {
        guard preferences.studyReminders else { return [] }

        let requests = items.flatMap { item -> [StudyReminderRequest] in
            item.occurrences(from: now, count: calendarOccurrences).compactMap { occurrence -> StudyReminderRequest? in
                // A lesson or deadline the student already recorded has nothing left to remind.
                guard item.record(for: occurrence) == nil else { return nil }
                guard let fireAt = calendarFire(
                    for: occurrence, kind: item.kind, preferences: preferences
                ), fireAt > now else { return nil }
                let suffix = item.repeatsWeekly ? "-" + dayKey(occurrence) : ""
                return StudyReminderRequest(
                    id: calendarPrefix + item.id + suffix,
                    title: item.title,
                    body: calendarBody(for: item.kind, at: occurrence),
                    fireAt: fireAt
                )
            }
        }

        return Array(requests.sorted { $0.fireAt < $1.fireAt }.prefix(calendarLimit))
    }

    private static func calendarBody(for kind: CalendarItem.Kind, at date: Date) -> String {
        switch kind {
        case .exam: L10n.notificationExamWeekBody.string(dayText(date))
        case .project: L10n.notificationProjectDueBody.string(dayText(date))
        case .assignment: L10n.calendarNotificationAssignment.string(dayText(date))
        case .classSession, .other:
            L10n.calendarNotificationStarts.string(date.formatted(date: .omitted, time: .shortened))
        }
    }

    // MARK: Desired-set computation (pure)

    /// The reminders one plan implies under the approved rules. Pure: the only
    /// time it sees is the `now` passed in, so tests can stand at a fixed moment.
    static func desiredRequests(
        for plan: StudyPlan,
        preferences: NotificationPreferences,
        now: Date
    ) -> [StudyReminderRequest] {
        guard preferences.studyReminders else { return [] }
        let calendar = Calendar.current
        return plan.sessions
            .filter { $0.status == .pending && $0.startedAt == nil }        // pending AND not started
            .compactMap { session -> StudyReminderRequest? in
                let fireAt = session.scheduledAt.addingTimeInterval(-reminderLead)
                guard fireAt > now else { return nil }                      // never in the past
                let fireHour = calendar.component(.hour, from: fireAt)
                guard !preferences.isQuiet(hour: fireHour) else { return nil }   // suppress, never delay
                return StudyReminderRequest(
                    id: idPrefix + session.id,
                    title: session.subject,
                    body: L10n.notificationReminderBody.string(
                        session.scheduledAt.formatted(date: .omitted, time: .shortened),
                        session.estimatedMinutes
                    ),
                    fireAt: fireAt
                )
            }
            .sorted { $0.fireAt < $1.fireAt }
            .prefix(limit)
            .map { $0 }
    }

    /// The two session-end notifications one plan implies (stage 6). Pure, like
    /// `desiredRequests` above: the only time it sees is the `now` passed in.
    ///
    /// ONLY A SESSION IN PROGRESS QUALIFIES — `status == .pending` AND `startedAt != nil`, i.e.
    /// exactly `StudySession.isInProgress`. A session that is pending but never started still gets
    /// its 30-minute reminder from the other family and nothing from this one; a completed,
    /// skipped, missed or automatically-recorded session is not in progress and gets neither. That
    /// single condition is why no finish path needs its own cancellation: it stops matching, and
    /// the diff in `performReconcile` cancels what is no longer desired.
    ///
    /// QUIET HOURS ARE DELIBERATELY NOT CONSULTED HERE. The reminders suppress on quiet hours
    /// because a banner may arrive while the student is asleep; these two arrive during a session
    /// the student started, and "Time is up" is the entire point of the session they are in. The
    /// master `studyReminders` switch IS still honoured: a student who turned study notifications
    /// off must not receive these either.
    ///
    /// A fire time that is not strictly in the future is skipped, one request at a time — so a
    /// session whose `end - 60s` has passed but whose `end` is still ahead gets "Time is up" only,
    /// and one that is already over gets nothing (the system is never handed an overdue request to
    /// deliver as an immediate banner).
    static func sessionEndRequests(
        for plan: StudyPlan,
        preferences: NotificationPreferences,
        now: Date
    ) -> [StudyReminderRequest] {
        guard preferences.studyReminders else { return [] }
        return plan.sessions
            .filter { $0.isInProgress }
            .flatMap { session -> [StudyReminderRequest] in
                let end = session.end
                var requests: [StudyReminderRequest] = []

                let lastMinute = end.addingTimeInterval(-sessionEndLead)
                if lastMinute > now {
                    requests.append(StudyReminderRequest(
                        id: sessionEndPrefix + session.id,
                        title: session.subject,
                        body: L10n.notificationSessionEndingBody.string,
                        fireAt: lastMinute
                    ))
                }

                if end > now {
                    requests.append(StudyReminderRequest(
                        id: timeUpPrefix + session.id,
                        title: session.subject,
                        body: L10n.notificationSessionTimeUpBody.string,
                        fireAt: end
                    ))
                }

                return requests
            }
            .sorted { $0.fireAt < $1.fireAt }
            .prefix(sessionEndLimit)
            .map { $0 }
    }

    // MARK: Exam and project dates

    /// When a date reminder fires: `daysBefore` days ahead of `date`, at `dateReminderHour`.
    /// If that hour is inside quiet hours it moves to the end of them, on the same day.
    /// The week screen calls this too, so the time it prints is the time that is scheduled.
    static func dateReminderFire(
        for date: Date,
        daysBefore: Int,
        preferences: NotificationPreferences,
        calendar: Calendar = .current
    ) -> Date? {
        let dueDay = calendar.startOfDay(for: date)
        guard let day = calendar.date(byAdding: .day, value: -daysBefore, to: dueDay) else {
            return nil
        }
        let hour = preferences.isQuiet(hour: dateReminderHour)
            ? preferences.quietEndHour
            : dateReminderHour
        return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day)
    }

    /// The exam and project reminders one plan implies. A moment that has already passed is not
    /// scheduled. The ids carry the day, so the same exam in two plans is one reminder.
    static func dateRequests(
        for plan: StudyPlan,
        preferences: NotificationPreferences,
        now: Date
    ) -> [StudyReminderRequest] {
        guard preferences.studyReminders else { return [] }

        var requests = plan.input.examDates.compactMap { exam -> StudyReminderRequest? in
            guard let fireAt = dateReminderFire(
                for: exam.date, daysBefore: examLeadDays, preferences: preferences
            ), fireAt > now else { return nil }
            return StudyReminderRequest(
                id: examPrefix + exam.subject + "-" + dayKey(exam.date),
                title: exam.subject,
                body: L10n.notificationExamWeekBody.string(dayText(exam.date)),
                fireAt: fireAt
            )
        }

        if let deadline = plan.input.deadline,
           let fireAt = dateReminderFire(
               for: deadline, daysBefore: projectLeadDays, preferences: preferences
           ),
           fireAt > now {
            requests.append(StudyReminderRequest(
                id: projectPrefix + dayKey(deadline),
                title: L10n.notificationProjectDueTitle.string,
                body: L10n.notificationProjectDueBody.string(dayText(deadline)),
                fireAt: fireAt
            ))
        }

        return Array(requests.sorted { $0.fireAt < $1.fireAt }.prefix(dateLimit))
    }

    private static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    private static func dayText(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    // MARK: What the sheet lists (display only)

    /// One reminder the seam would schedule for a session, as the session sheet lists it.
    struct ScheduledReminder: Equatable, Sendable {

        /// Which of the three moments this is — the sheet maps it to a label, so the copy lives in
        /// the catalogue and not in this type.
        enum Kind: String, Equatable, Sendable {
            /// The 30-minute reminder. Named after the moment it belongs to, not after an offset:
            /// the offset is `reminderLead` and the row shows the resulting TIME.
            case beforeStart
            case finalMinute
            case timeUp
        }

        let kind: Kind

        /// The exact instant the banner fires.
        let fireAt: Date
    }

    /// The reminders these rules would schedule for ONE session — the sheet's "Reminders" list.
    ///
    /// WHY IT CALLS THE TWO STATICS RATHER THAN RE-DERIVING THEM
    /// --------------------------------------------------------
    /// The sheet and the scheduler must not be able to disagree about a session's reminders, and
    /// arithmetic copied into a view model is exactly how they drift. Both families are per-PLAN
    /// functions (they filter, sort and cap at `limit`/`sessionEndLimit`), so the question "what
    /// does THIS session get?" is asked by running them over a plan that holds only this session —
    /// the same shape the reconciler sees, with the real preferences and the real clock. Nothing is
    /// recomputed: a change to either rule changes this list in the same commit.
    ///
    /// The consequences are therefore the rules' own, not a second opinion:
    /// • a pending session that has not started gets the 30-minute reminder, and nothing else;
    /// • a STARTED session gets "1 minute left" and "Time is up", and loses the reminder;
    /// • a completed or skipped session gets nothing (both families filter on `.pending`);
    /// • a moment that is not strictly in the future is not listed, because it is not scheduled;
    /// • quiet hours suppress the reminder but not the two session-end notifications;
    /// • `studyReminders` off silences all three.
    static func scheduledReminders(
        for session: StudySession,
        in plan: StudyPlan,
        preferences: NotificationPreferences,
        now: Date
    ) -> [ScheduledReminder] {
        let single = StudyPlan(
            id: plan.id,
            input: plan.input,
            sessions: [session],
            createdAt: plan.createdAt,
            updatedAt: plan.updatedAt
        )

        let beforeStart = desiredRequests(for: single, preferences: preferences, now: now)
            .map { ScheduledReminder(kind: .beforeStart, fireAt: $0.fireAt) }

        let ending = sessionEndRequests(for: single, preferences: preferences, now: now)
            .map { request in
                ScheduledReminder(
                    kind: request.id.hasPrefix(sessionEndPrefix) ? .finalMinute : .timeUp,
                    fireAt: request.fireAt
                )
            }

        return (beforeStart + ending).sorted { $0.fireAt < $1.fireAt }
    }
}
