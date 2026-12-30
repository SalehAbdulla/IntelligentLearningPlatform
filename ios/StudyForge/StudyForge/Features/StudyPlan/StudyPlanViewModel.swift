//
//  StudyPlanViewModel.swift
//  StudyForge
//
//  Presentation logic for F06's week view — the latest plan, its sessions grouped by day, and the
//  mark-done / skip / re-plan actions.
//

import Foundation

@MainActor
@Observable
final class StudyPlanViewModel {

    private(set) var state: LoadState<StudyPlan> = .idle

    private let store: any StudyPlanStore

    /// The re-plan clock. Injected so tests can pin time instead of reading the machine clock —
    /// the house rule: never assert on `Date.now` (CONTRIBUTING §7).
    private let now: () -> Date

    /// Where "did the student study inside this window?" comes from (stage 5a).
    ///
    /// Defaulted to `NoStudyActivitySource`, so EVERY existing call site — the week screen, Home,
    /// previews and every test written before this stage — compiles and behaves exactly as before.
    /// The feature is switched on at the composition root, not implied by a store being reachable.
    private let activity: any StudyActivitySource

    /// The notification choices the sheet's "Reminders" list is derived from.
    ///
    /// WHY THIS IS INJECTED RATHER THAN READ HERE
    /// ------------------------------------------
    /// The reminder rules take this value, so the rows can only match what the scheduler does if
    /// they are given the same one. The defaults are the ones a student who never opened the
    /// notification settings has (reminders on, quiet hours off) — and the list is then EXACTLY the
    /// three moments the rules produce. A caller that knows the student's real choices can pass
    /// them; nothing in this view model invents a value. The store stays the authority: if the
    /// student turns reminders off, the store schedules nothing and the next reconcile cancels what
    /// was pending.
    private let reminderPreferences: NotificationPreferences

    init(
        store: any StudyPlanStore,
        now: @escaping () -> Date = { .now },
        activity: any StudyActivitySource = NoStudyActivitySource(),
        reminderPreferences: NotificationPreferences = .default
    ) {
        self.store = store
        self.now = now
        self.activity = activity
        self.reminderPreferences = reminderPreferences
        // The chips select today when the screen opens: the week is where the student is standing.
        self.selectedDay = Calendar.current.startOfDay(for: now())
    }

    // MARK: Re-plan outcome (G09)

    /// What the most recent re-plan did.
    ///
    /// `insufficientCapacity` means NOTHING was saved: the plan on disk is byte-for-byte what it
    /// was, and the view shows the existing error banner (`.server(reference:
    /// "replan-insufficient-capacity")`) rather than a silently reduced schedule.
    enum ReplanOutcome: Equatable {
        case saved
        case insufficientCapacity
    }

    private(set) var lastReplanOutcome: ReplanOutcome?

    /// The session this app run has just finished, or `nil` — board 17's trigger.
    ///
    /// SET ONLY BY A SUCCESSFUL `markDone`/`finish`, and CLEARED when the celebration is dismissed.
    /// It is deliberately NOT derived from `status == .completed`: opening a session the student
    /// finished last week must show the session, not throw it a party. One id is enough — one
    /// celebration at a time, and it dies with the view model.
    private(set) var celebratedSessionId: String?

    // MARK: Derived

    var plan: StudyPlan? { state.value }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    /// Sessions grouped by day, ascending, each group ordered by start time.
    var sessionsByDay: [(day: Date, sessions: [StudySession])] {
        guard let plan else { return [] }
        let grouped = Dictionary(grouping: plan.sessions) {
            Calendar.current.startOfDay(for: $0.scheduledAt)
        }
        return grouped.keys.sorted().map { day in
            (day, (grouped[day] ?? []).sorted { $0.scheduledAt < $1.scheduledAt })
        }
    }

    /// The next seven days from today, then every other day the plan holds — what the week screen
    /// draws as rows.
    ///
    /// `sessionsByDay` above stays the one place that groups and orders sessions; this only
    /// partitions it against the clock, so the two cannot disagree about which day a session is on.
    /// The clock is the injected one, so a pinned test sees the week a student would.
    var weekList: StudyWeekList.Projection {
        StudyWeekList.project(
            days: sessionsByDay.map { StudyWeekList.Day(date: $0.day, sessions: $0.sessions) },
            now: now(),
            calendar: .current
        )
    }

    // MARK: The week view (G06)
    //
    // Everything the redesigned screen draws is decided HERE, so the view only lays out values and a
    // test can assert the words and figures without a screen. The shapes below are deliberately
    // values rather than `@ViewBuilder`s: "which session is next", "what a chip says" and "how many
    // hours of this week are done" are RULES, and a rule inside `some View` cannot be checked.

    /// The day whose sessions the list under the chips shows. Today when the screen opens, then
    /// wherever the student taps.
    private(set) var selectedDay: Date

    /// Moves the list to `day`. Always a start-of-day, so two taps on one day cannot disagree.
    func selectDay(_ day: Date) {
        selectedDay = Calendar.current.startOfDay(for: day)
    }

    /// The Saturday that begins the week today sits in — this screen's Sat–Fri week.
    ///
    /// `Calendar` numbers weekdays Sunday = 1 … Saturday = 7, so `weekday % 7` is exactly the days
    /// since Saturday: 0 on Saturday, 6 on Friday. Read from the injected clock, so a pinned test
    /// sees the week a student would.
    var weekStart: Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now())
        let daysSinceSaturday = calendar.component(.weekday, from: today) % 7
        return calendar.date(byAdding: .day, value: -daysSinceSaturday, to: today) ?? today
    }

    /// That week's seven days, Saturday first — what the chips are.
    var weekDays: [Date] {
        let calendar = Calendar.current
        let start = weekStart
        return (0..<StudyWeekList.dayCount).compactMap {
            calendar.date(byAdding: .day, value: $0, to: start)
        }
    }

    /// The hours this week planned, and the ones it has earned.
    ///
    /// THE TWO SIDES ARE DIFFERENT MEASUREMENTS. "Planned" is the plan's own estimate: the whole
    /// length every session in the week was given. "Done" is `creditedMinutes` — what the finished
    /// sessions actually earned, capped at their planned length — so a week whose sessions ran short
    /// says so instead of borrowing the promise. A session outside this Saturday–Friday week is in
    /// neither figure: the header is about the week the chips below it show, not the whole plan.
    private func weekMinutes() -> (done: Int, planned: Int) {
        let calendar = Calendar.current
        let start = weekStart
        guard let end = calendar.date(byAdding: .day, value: StudyWeekList.dayCount, to: start) else {
            return (0, 0)
        }
        let sessions = (plan?.sessions ?? []).filter { $0.scheduledAt >= start && $0.scheduledAt < end }
        return (
            done: sessions.filter { $0.status == .completed }.reduce(0) { $0 + $1.creditedMinutes },
            planned: sessions.reduce(0) { $0 + $1.estimatedMinutes }
        )
    }

    /// "9h of 12h done" — the header's figure, over the current week.
    var weekHoursText: String {
        let minutes = weekMinutes()
        return L10n.planWeekHoursDone.string(durationText(minutes.done), durationText(minutes.planned))
    }

    /// The header bar's fraction, 0…1. Zero when the week plans nothing: a bar over a zero
    /// denominator would claim a week the plan does not know about.
    var weekProgressFraction: Double {
        let minutes = weekMinutes()
        guard minutes.planned > 0 else { return 0 }
        return min(1, Double(minutes.done) / Double(minutes.planned))
    }

    /// The exam card: the soonest exam still ahead, and the hours of ITS subject before it.
    struct ExamCard: Equatable {
        let subject: String
        /// "Algorithms exam in 5 days"
        let title: String
        /// "9h of 12h done for this exam"
        let progressText: String
        let fraction: Double
    }

    /// `nil` when no exam is ahead — the card is not drawn rather than drawn empty.
    ///
    /// The hours are taken by SUBJECT and by DATE: what the student has to do to be ready is the
    /// work planned for that subject before the paper, not the whole plan.
    var examCard: ExamCard? {
        guard let plan else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now())

        let upcoming = plan.input.examDates
            .filter { calendar.startOfDay(for: $0.date) >= today }
            .sorted { $0.date < $1.date }
        guard let exam = upcoming.first else { return nil }

        let sessions = plan.sessions.filter { $0.subject == exam.subject && $0.scheduledAt < exam.date }
        let planned = sessions.reduce(0) { $0 + $1.estimatedMinutes }
        // Done is the STUDY time those finished sessions earned, never the hours they were merely
        // given: the card is a readiness figure, and crediting the plan's own promise would let a
        // half-done afternoon read as a finished one.
        let done = sessions.filter { $0.status == .completed }.reduce(0) { $0 + $1.creditedMinutes }
        let days = calendar.dateComponents(
            [.day], from: today, to: calendar.startOfDay(for: exam.date)
        ).day ?? 0

        return ExamCard(
            subject: exam.subject,
            title: L10n.planExamCardTitle.string(
                L10n.planDatesExam.string(exam.subject),
                distanceText(days)
            ),
            progressText: L10n.planExamCardHours.string(durationText(done), durationText(planned)),
            fraction: planned > 0 ? min(1, Double(done) / Double(planned)) : 0
        )
    }

    /// The session the screen points at, with the words its card prints.
    struct NextUp: Identifiable, Equatable {
        let session: StudySession
        /// "NEXT · TODAY 19:00"
        let eyebrow: String
        /// "45 min"
        let minutesText: String
        /// "Start session" or "Continue session"
        let buttonTitle: String
        var id: String { session.id }
    }

    /// The session under way, or the soonest one that has not ended.
    ///
    /// A pending session whose END has passed is NOT next — it is missed, and the day rows say so.
    /// A session that has been STARTED is next whatever the clock says: the student is (or was) in
    /// it, and "Continue session" is the honest offer. `nil` when there is nothing left to start.
    var nextUp: NextUp? {
        guard let plan else { return nil }
        let pending = plan.sessions.filter { $0.status == .pending }

        let running = pending
            .filter(\.isInProgress)
            .min { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        let soonest = pending
            .filter { $0.end >= now() }
            .min { $0.scheduledAt < $1.scheduledAt }
        guard let session = running ?? soonest else { return nil }

        return NextUp(
            session: session,
            eyebrow: L10n.planNextEyebrow.string(
                dayWord(for: session.scheduledAt).uppercased(),
                clockText(for: session.scheduledAt)
            ),
            minutesText: durationTitle(session.estimatedMinutes),
            buttonTitle: session.isInProgress ? L10n.planNextContinue.string : L10n.planNextStart.string
        )
    }

    /// TODAY / TOMORROW / the weekday — the words the plan's own date rows already use.
    private func dayWord(for date: Date) -> String {
        let calendar = Calendar.current
        let distance = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now()),
            to: calendar.startOfDay(for: date)
        ).day ?? 0
        switch distance {
        case 0: return L10n.planDatesToday.string
        case 1: return L10n.planDatesTomorrow.string
        default: return date.formatted(.dateTime.weekday(.wide))
        }
    }

    /// One chip: the day, and the one figure it can honestly show.
    struct DayChip: Identifiable, Equatable {
        let date: Date
        /// "Sat"
        let weekdayText: String
        /// "15"
        let dayText: String
        /// "✓ 2", "3h" or "–"
        let text: String
        let isSelected: Bool
        let isToday: Bool
        let hasSessions: Bool
        var id: Date { date }
    }

    /// The seven chips, Saturday first.
    ///
    /// The text is the day's own summary, in the order the design asks: every session finished →
    /// "✓ n" (n = the sessions it took); sessions but not all finished → the day's planned hours;
    /// nothing → a dash. A day whose sessions were all SKIPPED is not a tick — nothing was done
    /// there — so it falls through to the hours, which is what it still asks of the student.
    var dayChips: [DayChip] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now())
        let sessions = plan?.sessions ?? []

        return weekDays.map { day in
            let daySessions = sessions.filter { calendar.isDate($0.scheduledAt, inSameDayAs: day) }
            let allDone = !daySessions.isEmpty && daySessions.allSatisfy { $0.status == .completed }

            let text: String
            if allDone {
                text = L10n.planWeekDayDone.string(daySessions.count)
            } else if !daySessions.isEmpty {
                text = durationText(daySessions.reduce(0) { $0 + $1.estimatedMinutes })
            } else {
                text = L10n.planWeekDayNone.string
            }

            return DayChip(
                date: day,
                weekdayText: day.formatted(.dateTime.weekday(.abbreviated)),
                dayText: String(calendar.component(.day, from: day)),
                text: text,
                isSelected: calendar.isDate(day, inSameDayAs: selectedDay),
                isToday: calendar.isDate(day, inSameDayAs: today),
                hasSessions: !daySessions.isEmpty
            )
        }
    }

    /// One row under the chips: the moment, the subject, and what state the session is in.
    struct DayRow: Identifiable, Equatable {
        let session: StudySession
        /// "19:00"
        let timeText: String
        let subject: String
        /// Done / Missed / Planned / Skipped (or In progress).
        let statusText: String
        let isMissed: Bool
        let isStruckThrough: Bool
        let isDimmed: Bool
        var id: String { session.id }
    }

    /// The selected day's sessions, earliest first.
    var selectedDayRows: [DayRow] {
        let calendar = Calendar.current
        return (plan?.sessions ?? [])
            .filter { calendar.isDate($0.scheduledAt, inSameDayAs: selectedDay) }
            .sorted { $0.scheduledAt < $1.scheduledAt }
            .map { session in
                let status = derivedStatus(for: session)
                return DayRow(
                    session: session,
                    timeText: clockText(for: session.scheduledAt),
                    subject: session.subject,
                    statusText: dayStatusText(for: session),
                    isMissed: status == .missed,
                    isStruckThrough: status == .completed,
                    isDimmed: status == .skipped
                )
            }
    }

    /// The word a day row prints: Done / Missed / Planned / Skipped, and "In progress" while the
    /// session is under way.
    ///
    /// "Planned" rather than the sheet's "Not started": on this list the session is something AHEAD,
    /// and nothing about a session that has not happened has gone wrong.
    func dayStatusText(for session: StudySession) -> String {
        switch derivedStatus(for: session) {
        case .completed: return statusTitle(.completed)
        case .skipped: return statusTitle(.skipped)
        case .missed: return missedTitle
        case .upcoming: return session.isInProgress ? inProgressTitle : L10n.planWeekStatusPlanned.string
        }
    }

    /// "19:00" — the 24-hour form the design prints.
    ///
    /// ONE formatter for the screen: the rows under the chips, the NEXT card and the session chips
    /// all read the clock through here, so a session cannot print one time in two places.
    func clockText(for date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return StudyBlock.clockText(minute: (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
    }

    /// The plan's days AFTER this Saturday–Friday week — the "Coming up" list.
    ///
    /// Taken from the same projection the week list uses, NOT from `remainingDays` alone: that list
    /// excludes the next seven days, so a session on the Sunday just after this week would be in
    /// neither place and would fall off the screen. The chips only reach Friday, so everything from
    /// the following Saturday on belongs here. Free days are dropped: "Coming up" lists what is
    /// coming up, and a heading with nothing under it would make the student look for something.
    var laterDays: [StudyWeekList.Day] {
        let calendar = Calendar.current
        guard let weekEnd = calendar.date(
            byAdding: .day, value: StudyWeekList.dayCount, to: weekStart
        ) else { return [] }
        return (weekList.days + weekList.remainingDays)
            .filter { $0.date >= weekEnd && !$0.isFree }
            .sorted { $0.date < $1.date }
    }

    /// The plan's days BEFORE this week: history a re-plan or a reschedule kept. Separate from
    /// "Coming up" because a day that has gone is not coming up.
    var earlierDays: [StudyWeekList.Day] {
        let start = weekStart
        return weekList.remainingDays
            .filter { $0.date < start }
            .sorted { $0.date < $1.date }
    }

    // MARK: Copy

    var title: String { L10n.planTitle.string }
    var emptyTitle: String { L10n.planEmptyTitle.string }
    var emptyBody: String { L10n.planEmptyBody.string }
    var newPlanTitle: String { L10n.planNewPlan.string }
    var weekHeading: String { L10n.planWeekHeading.string }
    var noSessionsTitle: String { L10n.planNoSessions.string }

    /// The word a day with nothing planned shows on the week screen.
    var freeDayTitle: String { L10n.planWeekFree.string }

    /// The heading for the plan's days AFTER this week, and for the ones before it. Two headings
    /// rather than one: a day kept from last week is reachable, but calling it "coming up" would be
    /// a plain untruth.
    var comingUpTitle: String { L10n.planComingUp.string }
    var earlierDaysTitle: String { L10n.planEarlier.string }

    // MARK: Week summary (F06 — the study window and the capacity card)

    /// "Study window 17:00 - 21:00" — the window this plan was laid out inside.
    ///
    /// Read from the plan's own input rather than from its sessions: `partStartHour` is where a
    /// day may begin and `partHours` how wide the window is. A plan written before the wizard
    /// asked for a part decodes to `nil`, and the planner starts such a plan at
    /// `StudyPlanner.defaultPartStartHour` — naming that same value here is what keeps the line
    /// and the schedule from disagreeing. A plan with no width has no end to name, so the line
    /// prints the start alone: inventing four hours would claim a window the student never chose,
    /// which is the whole reason the two fields are stored separately.
    ///
    /// `nil` when there is no plan to describe.
    var studyWindowTitle: String? {
        guard let input = plan?.input else { return nil }
        let startHour = input.partStartHour ?? StudyPlanner.defaultPartStartHour

        let range: String
        if let hours = input.partHours {
            // The wizard refuses an invalid window, so a pair that runs past midnight can only
            // come from a hand-edited file: clamp the end to 24:00 rather than print "41:00".
            let lastHour = WeeklyAvailabilityGrid.dayEndMinute / 60
            let width = min(hours, lastHour - startHour)
            range = AvailabilityWindow(startHour: startHour, hours: max(1, width)).rangeText
        } else {
            return L10n.planWeekStartsAt.string(AvailabilityWindow.clockText(hour: startHour))
        }
        return L10n.planWeekStudyWindow.string(range)
    }

    /// The capacity card's copy and figures, built here so the view only draws it — the same split
    /// the session sheet's detail rows use.
    struct CapacityReadout: Equatable {

        /// Whether the week holds the whole request: the card's icon, tint and wording.
        let fits: Bool

        let title: String
        let body: String

        /// "Requested: 12h" and "Schedulable: 4h" — the shortfall card's two figures. Empty when
        /// everything fits, because there is no second figure to compare.
        let figures: [String]
    }

    /// `nil` when the plan asks for nothing — no subjects, or no hours. A card headed "Everything
    /// fits" over an empty request would claim more than the plan knows.
    var capacityReadout: CapacityReadout? {
        guard let input = plan?.input else { return nil }
        let capacity = StudyPlanner.capacity(for: input, now: now())
        guard capacity.requestedMinutes > 0 else { return nil }

        let requested = durationText(capacity.requestedMinutes)
        let schedulable = durationText(capacity.schedulableMinutes)

        if capacity.fits {
            return CapacityReadout(
                fits: true,
                title: L10n.planWeekCapacityFitsTitle.string,
                body: L10n.planWeekCapacityFitsBody.string(schedulable, requested),
                figures: []
            )
        }

        // The shortfall state reuses the catalogue keys written for it (title and the two figures)
        // and its OWN explanation: the wizard's body offers to "continue with a partial plan", an
        // action this read-only screen cannot offer.
        return CapacityReadout(
            fits: false,
            title: L10n.planAvailabilityInsufficientTitle.string,
            body: L10n.planShortfallBody.string,
            figures: [
                L10n.planRequestedDuration.string(requested),
                L10n.planSchedulableDuration.string(schedulable),
            ]
        )
    }

    /// "9h" or "7h 30m" — one figure for the capacity card.
    ///
    /// A `Duration` unit format rather than a number plus a literal "h": the unit is a word, so it
    /// belongs to the device's language, not to this file. `.narrow` is the compact form the
    /// design draws, and it stays correct in Arabic.
    private func durationText(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    var markDoneTitle: String { L10n.planMarkDone.string }
    var skipTitle: String { L10n.planSkip.string }
    var replanTitle: String { L10n.planReplan.string }

    // MARK: Session detail (G08)

    var sessionDetailTitle: String { L10n.planSessionDetail.string }
    var durationLabel: String { L10n.planDuration.string }
    var scheduledLabel: String { L10n.planScheduledFor.string }
    var statusLabel: String { L10n.planStatusLabel.string }
    var startedLabel: String { L10n.planStarted.string }
    var startNowTitle: String { L10n.planStartNow.string }
    var rescheduleTitle: String { L10n.planReschedule.string }
    var inProgressTitle: String { L10n.planInProgress.string }

    /// The Status row's value for a session whose end has passed without it ever being started.
    ///
    /// A computed COPY of a status, not a fourth `StudySessionStatus` case: "missed" is a fact about
    /// the clock, so storing it would go stale the moment the app sat closed over the session's end,
    /// and a stored case would fail to decode on any build that predates it. `derivedStatus` decides.
    var missedTitle: String { L10n.planStatusMissed.string }

    /// The `Ends` row's label — the planned finish the Scheduled row's start implies.
    var endsLabel: String { L10n.planEnds.string }

    /// The sheet's primary action once the session has been started, replacing `Start now`.
    var finishSessionTitle: String { L10n.planFinishSession.string }

    /// The two rows a FINISHED session adds: when it ended, and how long the student actually
    /// studied. The second one is labelled "Study time" now that the same words name the same fact
    /// on the celebration — "Actual" named the provenance of a number rather than the number.
    var finishedLabel: String { L10n.planSessionFinished.string }
    var actualLabel: String { L10n.planSessionActual.string }

    // MARK: Reminders the rules actually schedule (design match, board 15)

    /// "Reminders" — the heading of the sheet's reminder list.
    var remindersHeading: String { L10n.planRemindersHeading.string }

    /// The note a RUNNING session carries. The app watches the session's window, so a student who
    /// forgets to finish it loses nothing — and saying so is the only way that is not a surprise.
    /// It says "finish the session", not "Mark done", because Mark done is not on the sheet while
    /// the session runs: `Finish session` is.
    var sessionActivityNote: String { L10n.planSessionActivityNote.string }

    /// One row of the week screen's "Exams and project" card.
    struct UpcomingDate: Identifiable, Equatable {
        let id: String
        let title: String
        /// The day and how far away it is.
        let whenText: String
        /// When the reminder fires, or why there is none.
        let reminderText: String
        let isProject: Bool
    }

    var upcomingDatesHeading: String { L10n.planDatesHeading.string }

    /// The plan's exam dates and project deadline from today on, soonest first.
    var upcomingDates: [UpcomingDate] {
        guard let plan else { return [] }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now())

        var entries = plan.input.examDates.map { exam in
            (
                id: "exam-" + exam.subject,
                title: L10n.planDatesExam.string(exam.subject),
                date: exam.date,
                isProject: false
            )
        }
        if let deadline = plan.input.deadline {
            entries.append((
                id: "project",
                title: L10n.planDatesProject.string,
                date: deadline,
                isProject: true
            ))
        }

        return entries
            .filter { calendar.startOfDay(for: $0.date) >= today }
            .sorted { $0.date < $1.date }
            .map { entry in
                let day = calendar.startOfDay(for: entry.date)
                let distance = calendar.dateComponents([.day], from: today, to: day).day ?? 0
                return UpcomingDate(
                    id: entry.id,
                    title: entry.title,
                    whenText: L10n.planDatesWhen.string(
                        entry.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                        distanceText(distance)
                    ),
                    reminderText: dateReminderText(for: entry.date, isProject: entry.isProject),
                    isProject: entry.isProject
                )
            }
    }

    private func distanceText(_ days: Int) -> String {
        switch days {
        case 0: L10n.planDatesToday.string
        case 1: L10n.planDatesTomorrow.string
        default: L10n.planDatesInDays.string(days)
        }
    }

    private func dateReminderText(for date: Date, isProject: Bool) -> String {
        guard reminderPreferences.studyReminders else { return L10n.planDatesRemindersOff.string }
        let lead = isProject
            ? ReminderSyncingStudyPlanStore.projectLeadDays
            : ReminderSyncingStudyPlanStore.examLeadDays
        guard let fireAt = ReminderSyncingStudyPlanStore.dateReminderFire(
            for: date, daysBefore: lead, preferences: reminderPreferences
        ), fireAt > now() else { return L10n.planDatesReminderPassed.string }
        let when = fireAt.formatted(
            .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()
        )
        return isProject
            ? L10n.planDatesProjectReminder.string(when)
            : L10n.planDatesExamReminder.string(when)
    }

    /// The reminders this session actually gets, as detail rows.
    ///
    /// `[]` whenever the rules schedule none — a completed or skipped session, a pending one whose
    /// moment has passed, or reminders the student turned off — which is what makes the section
    /// disappear instead of promising a banner that will never arrive. The list itself comes from
    /// `ReminderSyncingStudyPlanStore.scheduledReminders`, which runs the SAME two rule functions
    /// the reconciler runs: no arithmetic is repeated here, so the sheet and the scheduler cannot
    /// drift apart.
    func reminderRows(for session: StudySession) -> [DetailRow] {
        guard let plan else { return [] }
        return ReminderSyncingStudyPlanStore
            .scheduledReminders(
                for: session,
                in: plan,
                preferences: reminderPreferences,
                now: now()
            )
            .map { reminder in
                DetailRow(
                    id: "reminder-\(reminder.kind.rawValue)",
                    label: reminderLabel(reminder.kind),
                    value: timeText(reminder.fireAt)
                )
            }
    }

    /// One reminder moment's label. The two session-end moments borrow the countdown's words on
    /// purpose: it is the same banner, and a second copy of "Time is up" would be a second place to
    /// fix a typo.
    private func reminderLabel(
        _ kind: ReminderSyncingStudyPlanStore.ScheduledReminder.Kind
    ) -> String {
        switch kind {
        case .beforeStart: L10n.planRemindersBeforeStart.string
        case .finalMinute: L10n.planCountdownFinalMinute.string
        case .timeUp: L10n.planCountdownTimeUp.string
        }
    }

    /// A clock time, formatted ONE way for the whole sheet: the `Ends` row, the missed sentence and
    /// every reminder row go through here, so the same moment can never be printed two ways.
    private func timeText(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    // Board 17 — the celebration. The studied figure is a LABEL with the duration as its value, the
    // same shape every other row uses ("Study time … 25 min"), so the label lives here and the value
    // is the catalogue's one duration string (`plan.minutes`).
    var completeTitle: String { L10n.planOutcomeCompleteTitle.string }
    var backToPlanTitle: String { L10n.planOutcomeBackToPlan.string }
    /// The MEASURED minutes' label, and the same words the sheet's `Actual`-derived row now uses:
    /// one name for "how long the student actually studied" wherever the app prints it.
    var timeStudiedLabel: String { L10n.planOutcomeTimeStudied.string }

    /// The celebration's one ALWAYS-present line — "Added to Progress: 45 min" — built from the same
    /// duration text every other row uses, so the figure cannot be worded two ways. The argument is
    /// the CREDITED length (`StudySession.creditedMinutes`), not the plan's estimate.
    func addedToProgressText(_ creditedMinutes: String) -> String {
        L10n.planOutcomeAddedToProgress.string(creditedMinutes)
    }

    // Board 18 — the missed explanation. Its two buttons keep their own words here ("Try again",
    // "Skip this session") rather than reusing the generic action titles, because they are the
    // board's copy; the ACTIONS are the existing Reschedule and Skip.
    var missedSessionTitle: String { L10n.planOutcomeMissedTitle.string }
    var tryAgainTitle: String { L10n.planOutcomeTryAgain.string }
    var skipThisSessionTitle: String { L10n.planOutcomeSkipThisSession.string }

    /// The missed explanation for a session: "<subject> ended at <time> and we found no study
    /// activity."
    ///
    /// Both arguments are already on the session, and the time goes through `timeText` — the same
    /// formatter the `Ends` row uses — so the sentence cannot quote a different time from the row
    /// directly above it.
    func missedSessionBody(for session: StudySession) -> String {
        L10n.planOutcomeMissedBody.string(session.subject, timeText(session.end))
    }

    /// The chip's words when the app, not the student, recorded the finish (stage 5a).
    var recordedAutomaticallyTitle: String { L10n.planRecordedAutomatically.string }

    func statusTitle(_ status: StudySessionStatus) -> String {
        switch status {
        case .pending: L10n.planStatusPending.string
        case .completed: L10n.planStatusCompleted.string
        case .skipped: L10n.planStatusSkipped.string
        }
    }

    func durationTitle(_ minutes: Int) -> String { L10n.planMinutes.string(minutes) }

    /// The Status row's value — the SAME derivation the header badge uses.
    ///
    /// `session.status` alone is not enough for TWO reasons now. A started session is still
    /// `.pending`, so the row read "Pending" while the badge beside it read "In progress"; and a
    /// session whose planned end has passed without a start is `.pending` on disk yet MISSED in the
    /// world. Both facts come from `derivedStatus` at the injected clock, so the sheet cannot
    /// describe one session two ways and a test can stand at any moment.
    func statusTitle(for session: StudySession) -> String {
        switch derivedStatus(for: session) {
        case .completed: return statusTitle(.completed)
        case .skipped: return statusTitle(.skipped)
        case .missed: return missedTitle
        // `.upcoming` is the state the clock has nothing more to say about: a session already begun
        // is "In progress", and one that has not is still "Not started".
        case .upcoming: return session.isInProgress ? inProgressTitle : statusTitle(.pending)
        }
    }

    /// The session's display status at the injected clock.
    ///
    /// The ONE derivation the badge, the Status row and the action set read, so the three cannot
    /// disagree about the same session. The rule itself lives on `StudySession`; this exists only to
    /// supply the clock, which belongs to the view model (and is injectable, so tests pin time).
    func derivedStatus(for session: StudySession) -> DerivedStudySessionStatus {
        session.derivedStatus(at: now())
    }

    /// What the sheet's header badge says, or `nil` when it shows no badge.
    ///
    /// Only the two states the student needs to NOTICE carry a badge — a session under way, and one
    /// they have missed. "Not started", "Done" and "Skipped" are the Status row's job already, and a
    /// second copy beside the subject would be noise.
    func badgeTitle(for session: StudySession) -> String? {
        switch derivedStatus(for: session) {
        case .upcoming: return session.isInProgress ? inProgressTitle : nil
        case .missed: return missedTitle
        case .completed, .skipped: return nil
        }
    }

    /// What the sheet may offer for one session, as a value the view renders and a test can assert.
    ///
    /// WHY THIS IS A VALUE AND NOT FIVE BOOLEANS IN THE VIEW
    /// -----------------------------------------------------
    /// "A missed session offers Reschedule and Skip, never Start now or Mark done" is a RULE. A rule
    /// that exists only inside `some View` cannot be asserted, and this sheet has already grown one
    /// state that offered the wrong action (a started session still offering "Start now" beside its
    /// own "In progress" badge). The view draws; this decides.
    struct SessionActions: Equatable {
        let canStart: Bool
        let canFinish: Bool
        let canMarkDone: Bool
        let canReschedule: Bool
        let canSkip: Bool
    }

    func sessionActions(for session: StudySession) -> SessionActions {
        let status = derivedStatus(for: session)
        return SessionActions(
            // `Start now` is for a session that has not begun AND still can: a missed one is behind
            // the student, and starting it would record a start for a window that has already closed.
            canStart: session.status == .pending && !session.isInProgress && status != .missed,
            canFinish: session.isInProgress,
            // Mark done is for a session that has NOT begun. Once it is under way the honest finish
            // is "Finish session", which records the same finish while the sheet shows the measured
            // length; offering both invited the student to take the button that skips the record.
            // A missed session's only honest decisions are to move it (Reschedule) or let it go
            // (Skip), so it does not offer Mark done either.
            canMarkDone: status != .missed && !session.isInProgress,
            // Both recovery actions stay available in every state, exactly as they are today.
            canReschedule: true,
            canSkip: true
        )
    }

    /// What one session looks like in the week list and on Home — decided once for both screens.
    ///
    /// WHY A VALUE AND NOT TWO VIEWS READING `session.status`
    /// ------------------------------------------------------
    /// That is exactly how the two screens drifted: the week chip and the Home row tested the raw
    /// enum while the sheet derived from the clock, so one session could read "Not started" on one
    /// screen and "Missed" in another. The rule lived in `StudySession.derivedStatus(at:)` all along;
    /// this hands both surfaces the same answer.
    ///
    /// WHAT IS DELIBERATELY NOT HERE
    /// -----------------------------
    /// No fonts, spacing or symbol names. The chip and the row are drawn differently (and should
    /// stay that way), so this carries only the facts they have to agree on: the status WORD, and
    /// the three visual states that already existed (struck through, dimmed, play glyph) plus the one
    /// new fact — whether the session is missed, which takes the distinct colour.
    struct SessionChip: Equatable {

        /// The status word — "Missed", "In progress", "Done", "Skipped" or "Not started".
        let statusText: String

        /// Completed: struck through, exactly as the chip and the row always did.
        let isStruckThrough: Bool

        /// Skipped: dimmed. A MISSED session is not dimmed — it carries a colour instead, so it reads
        /// as something to notice rather than as something faded out.
        let isDimmed: Bool

        /// Under way: the week chip's play glyph. Home draws no glyph today, so it ignores this and
        /// keeps its own look.
        let showsPlayGlyph: Bool

        /// Missed: the one state that takes a distinct colour.
        let isMissed: Bool
    }

    func sessionChip(for session: StudySession) -> SessionChip {
        let status = derivedStatus(for: session)
        return SessionChip(
            statusText: statusTitle(for: session),
            isStruckThrough: status == .completed,
            isDimmed: status == .skipped,
            showsPlayGlyph: session.isInProgress,
            isMissed: status == .missed
        )
    }

    // MARK: Outcome (boards 17 and 18)

    /// What the sheet ADDS to a session's detail: the celebration a finish earns, or the explanation
    /// a missed session gets. `nil` is the ordinary case, and stays ordinary.
    enum SessionOutcome: Equatable {

        /// Board 17 — finished in THIS app run.
        ///
        /// `creditedText` is what the finish ADDED to Progress: `StudySession.creditedMinutes` — the
        /// length actually studied, capped at the length the plan granted, at least a minute, and the
        /// plan's length when nothing was measured. It is always shown: finishing the session earned
        /// a figure either way.
        ///
        /// `minutesText` is the MEASURED length, or `nil` when there is nothing to measure: a session
        /// marked done without ever being started, or one finished inside its first minute. There is
        /// no measurement then, and filling the row with the estimate would pass a plan off as a fact.
        /// No percentages, no quiz counts — an outcome counts only what this sheet actually knows.
        case celebration(creditedText: String, minutesText: String?)

        /// Board 18 — its planned end passed and it was never started.
        case missed
    }

    func outcome(for session: StudySession) -> SessionOutcome? {
        // The LIVE session, when the plan holds it: `actualMinutes` needs the `completedAt` the
        // finish just wrote, and the caller may still be holding the copy it read before the write.
        let live = self.session(id: session.id) ?? session

        // Celebration first: a session finished in this run is never missed, and this order makes
        // that explicit rather than incidental.
        if live.id == celebratedSessionId {
            // A whole minute is the smallest length worth printing: "Study time … 0 min" would be a
            // measurement of a session that had not visibly begun.
            let measured = live.actualMinutes.flatMap { $0 >= 1 ? durationTitle($0) : nil }
            return .celebration(
                creditedText: durationTitle(live.creditedMinutes),
                minutesText: measured
            )
        }
        if live.derivedStatus(at: now()) == .missed {
            return .missed
        }
        return nil
    }

    /// Whether the sheet should show the "Recorded automatically" chip.
    ///
    /// TRUE ONLY FOR A FINISHED, AUTOMATICALLY RECORDED SESSION. The flag alone is not enough: it is a
    /// fact about a FINISH, so it must never be shown on a session that is pending or skipped, nor on
    /// one a person has since taken over (their finish clears it). Reading the LIVE session — the same
    /// way `outcome(for:)` does — keeps a stale copy from claiming provenance the store no longer
    /// holds.
    func showsRecordedAutomatically(for session: StudySession) -> Bool {
        let live = self.session(id: session.id) ?? session
        return live.status == .completed && live.recordedAutomatically == true
    }

    /// Ends the celebration. The sheet calls this from "Back to my plan" and whenever it goes away, so
    /// reopening a finished session cannot replay a party it has already had.
    func dismissCelebration() {
        celebratedSessionId = nil
    }

    /// Whole minutes since the session was started, or `nil` when it is not running.
    ///
    /// Read from the injected clock rather than `Date.now`, so a test can assert the figure instead
    /// of approximating it. Floored at zero: a device clock that moved backwards must not print a
    /// negative elapsed time.
    func elapsedMinutes(_ session: StudySession) -> Int? {
        guard session.isInProgress, let started = session.startedAt else { return nil }
        return max(0, Int(now().timeIntervalSince(started) / 60))
    }

    /// The live countdown a RUNNING session shows, or `nil` for every other state.
    ///
    /// WHY `now` IS A PARAMETER RATHER THAN THE INJECTED CLOCK
    /// ------------------------------------------------------
    /// The sheet redraws once a second, and each redraw carries the instant `TimelineView` supplies.
    /// Reading the injected clock here instead would give the sheet two clocks — one to redraw on and
    /// one to compute from — so the figure on screen could disagree with the tick that produced it.
    /// Passing the instant in keeps this a PURE function of (session, instant): a test can assert any
    /// second of the session without a timeline, and the only live clock is the one that asked.
    ///
    /// WHY IT COUNTS TO `session.end`
    /// ------------------------------
    /// The sheet already prints `Ends` from that same derived instant, so counting to a different one
    /// (say `startedAt` plus the estimate) could show a ring and a row that disagree. A session that
    /// was started late therefore has less time left — the truth the student is living in — and a
    /// started session past its end is `timeUp`, never `missed` and never hidden, because the start
    /// is a recorded fact.
    struct SessionCountdown: Equatable {

        /// What the ring and its caption say, derived from the same remaining seconds.
        enum Phase: Equatable {
            /// More than a minute to go.
            case running
            /// A minute or less, but not yet zero.
            case finalMinute
            /// The planned end has been reached or passed.
            case timeUp
        }

        /// Seconds still to come, floored at zero: a device clock that moved backwards must not print
        /// a negative countdown.
        let remainingSeconds: Int

        /// The session's planned length in seconds, so `fraction` has a denominator of its own.
        let totalSeconds: Int

        let phase: Phase

        /// "5:00", "59:59", or "1:05:00" once an hour or more is left.
        let clockText: String

        /// How much of the planned window is left, 0…1 — the ring's trim.
        ///
        /// Zero when `totalSeconds` is zero: a session the planner cannot produce but a hand-edited
        /// file can, so the division is guarded rather than assumed.
        var fraction: Double {
            guard totalSeconds > 0 else { return 0 }
            return min(1, max(0, Double(remainingSeconds) / Double(totalSeconds)))
        }

        /// Whole minutes left, rounded UP: "2 minutes left" is true from 1:01 to 2:00, and rounding
        /// down would tell a student with 61 seconds that they have one minute.
        var minutesLeft: Int {
            remainingSeconds == 0 ? 0 : Int((Double(remainingSeconds) / 60).rounded(.up))
        }
    }

    func countdown(for session: StudySession, at now: Date) -> SessionCountdown? {
        guard session.isInProgress else { return nil }

        // Rounded UP, so the clock reaches 0:00 exactly at the end rather than up to a second early.
        let remaining = max(0, Int(session.end.timeIntervalSince(now).rounded(.up)))
        let phase: SessionCountdown.Phase =
            remaining == 0 ? .timeUp : (remaining <= 60 ? .finalMinute : .running)

        return SessionCountdown(
            remainingSeconds: remaining,
            totalSeconds: max(0, session.estimatedMinutes * 60),
            phase: phase,
            clockText: Self.clockText(remainingSeconds: remaining)
        )
    }

    /// "5:00", "59:59", and "1:05:00" once an hour or more is left.
    ///
    /// Minutes are unpadded below an hour and padded at or above it, so "1:05:00" cannot be misread
    /// as one hour and five minutes after a colon-less "105".
    static func clockText(remainingSeconds: Int) -> String {
        let seconds = max(0, remainingSeconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, secs)
            : String(format: "%d:%02d", minutes, secs)
    }

    /// The caption under the ring.
    ///
    /// The running caption names the session's PLANNED length, not the time still to come: board 15
    /// draws "38:12" inside the ring and "left of 45 min" under it, so the number under the ring is
    /// the plan's own figure and does not change as the clock runs down. `minutesLeft` is for the
    /// announcement, where "25 minutes" is the fact a student needs to hear.
    func countdownCaption(_ countdown: SessionCountdown) -> String {
        switch countdown.phase {
        case .timeUp: return L10n.planCountdownTimeUp.string
        case .finalMinute: return L10n.planCountdownFinalMinute.string
        case .running: return L10n.planCountdownLeftOf.string(countdown.totalSeconds / 60)
        }
    }

    /// The ring's ONE announcement: minutes, never seconds, so VoiceOver does not chatter once a
    /// second at a student who is trying to concentrate.
    ///
    /// The unit is a `Duration` formatted by Foundation — not a bare "%d minutes" — so the word agrees
    /// with the number ("1 minute", never "1 minutes") WITHOUT a plural key in the catalogue, which
    /// this English-only change must not add: `tools/check-strings.py` requires every key in both
    /// languages, and Arabic is deliberately untouched here.
    func countdownAccessibilityLabel(_ countdown: SessionCountdown) -> String {
        guard countdown.phase != .timeUp else { return L10n.planCountdownTimeUp.string }
        let unit = Duration.seconds(countdown.minutesLeft * 60)
            .formatted(.units(allowed: [.minutes], width: .wide))
        return L10n.planCountdownAccessibility.string(unit)
    }

    /// Whether the sheet owes the student the final-minute card at `now`.
    ///
    /// Exactly the countdown's `.finalMinute` phase: the session has STARTED, a minute or less is
    /// left, and the planned end has not been reached. Written through `countdown(for:at:)` rather
    /// than a second threshold, so the ring and the card cannot disagree about where the last minute
    /// begins — and the three states that get no card (never started, more than a minute left, time
    /// up) fall out of the same rule the ring already uses.
    func showsFinalMinuteNotice(for session: StudySession, at now: Date) -> Bool {
        countdown(for: session, at: now)?.phase == .finalMinute
    }

    /// The final-minute card's heading and its button.
    var finalMinuteTitle: String { L10n.planFinalMinuteTitle.string }
    var keepGoingTitle: String { L10n.planFinalMinuteKeepGoing.string }

    /// "After <end time>, …". The time goes through `timeText`, the ONE formatter the `Ends` row
    /// uses, so the sentence cannot quote a minute the row above it does not.
    func finalMinuteBody(for session: StudySession) -> String {
        L10n.planFinalMinuteBody.string(timeText(session.end))
    }

    /// One session by id, re-read from the plan so the sheet reflects live state after an action.
    func session(id: String) -> StudySession? {
        plan?.sessions.first { $0.id == id }
    }

    /// The detail sheet's summary lines, built here so the view only draws them — the same split
    /// `SFDetailRow` documents.
    func detailRows(for session: StudySession) -> [DetailRow] {
        var rows: [DetailRow] = [
            DetailRow(id: "duration", label: durationLabel, value: durationTitle(session.estimatedMinutes)),
            DetailRow(
                id: "scheduled",
                label: scheduledLabel,
                value: session.scheduledAt.formatted(date: .abbreviated, time: .shortened)
            ),
            // What the start plus the estimate comes to — the window a missed session has passed.
            // Time only, like the Started and Finished rows; the date is already on the row above.
            DetailRow(
                id: "ends",
                label: endsLabel,
                value: timeText(session.end)
            ),
            // The value comes from `statusTitle(for:)`, not from `status` — see that method.
            DetailRow(id: "status", label: statusLabel, value: statusTitle(for: session)),
        ]
        if let started = session.startedAt {
            rows.append(DetailRow(id: "started", label: startedLabel, value: startedValue(session, started)))
        }
        if let finished = session.completedAt {
            rows.append(DetailRow(
                id: "finished",
                label: finishedLabel,
                value: finished.formatted(date: .omitted, time: .shortened)
            ))
        }
        // Only when the pair was actually measured. A session marked done without ever being started
        // has no actual length, and the estimate is already the row above.
        if let actual = session.actualMinutes {
            rows.append(DetailRow(id: "actual", label: actualLabel, value: durationTitle(actual)))
        }
        return rows
    }

    /// The started row's value: the clock time, plus the elapsed minutes while it is still running.
    ///
    /// A finished or skipped session keeps the bare time: "elapsed" is a statement about a session
    /// that has not ended, and once it has, the `actual` row carries the measured length instead.
    private func startedValue(_ session: StudySession, _ started: Date) -> String {
        let time = started.formatted(date: .omitted, time: .shortened)
        guard let elapsed = elapsedMinutes(session) else { return time }
        return L10n.planSessionRunning.string(time, elapsed)
    }

    // MARK: Actions

    /// Loads the most recently updated plan.
    /// Loads the most recently updated plan — and records any session the student's activity has
    /// already earned, BEFORE the first frame is published.
    ///
    /// WHY THE ORDER MATTERS
    /// ---------------------
    /// `state` is what the screens draw. Publishing `.loaded(storedPlan)` first and reconciling after
    /// would flash "Missed" (or "Not started") on a session that is about to become Done, and the
    /// student would watch the app change its mind. So the reconciliation runs on the freshly read
    /// plan, the store is written, and only then is the state set: the first thing drawn is already
    /// the recorded truth. A failed save keeps the app's existing error banner rather than claiming
    /// success.
    func load() async {
        state = .loading
        do {
            let plans = try await store.all()
            var plan = plans.first
            if let recorded = await recordedPlan(in: plan) {
                plan = recorded
                await persist(recorded)
                // `persist` publishes `.failed` on a rejected save; overwriting that with the
                // un-recorded plan would hide the failure and draw a stale week.
                if case .failed = state { return }
            }
            state = plan.map { .loaded($0) } ?? .empty
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    // MARK: Automatic Done (stage 5a)

    /// Records every session the student's own study activity has already earned.
    ///
    /// THE RULE, AND DELIBERATELY NARROW
    /// ---------------------------------
    /// - only a session whose planned END has passed and which is still `.pending` is a candidate;
    /// - it becomes Done only when there is recorded activity inside [scheduledAt, end];
    /// - activity before the start or after the end does not count;
    /// - NO activity means nothing changes: a never-started session stays Missed, and a started one
    ///   stays In progress (time up at most) — the app must not declare a session over that the
    ///   student is still in, nor finish one they never began;
    /// - `.completed` and `.skipped` are never touched, so a second call changes nothing.
    ///
    /// SILENT BY DESIGN: no `celebratedSessionId`, no haptic. Nobody pressed anything, so there is no
    /// moment to celebrate — only a chip on the sheet that says where the finish came from.
    ///
    /// ONE write for all changed sessions, through the same `persist` every other mutation uses, so
    /// the reminder decorator sees it exactly like a manual finish and drops the stale reminder.
    func reconcileActivity() async {
        // RE-READ immediately before applying the rule. Home and the plan screen each own a view model
        // over the same store, so this one's `plan` can already be stale; reconciling a stale copy and
        // writing it back would undo whatever the other screen saved in between. `all()` returns the
        // most recently updated plan first, so `first` is the freshest truth available.
        guard let plans = try? await store.all(), let current = plans.first else { return }
        guard let recorded = await recordedPlan(in: current) else { return }
        await persist(recorded)
    }

    /// The plan with the automatic-Done rule applied, or `nil` when nothing changes.
    ///
    /// `nil` rather than the unchanged plan is what makes the rule idempotent AND cheap: the caller
    /// writes only when there is something to write.
    private func recordedPlan(in plan: StudyPlan?) async -> StudyPlan? {
        guard var plan else { return nil }
        var changed = false

        for index in plan.sessions.indices {
            var session = plan.sessions[index]

            // Candidates: pending and already ended. History is out of reach, and a session inside
            // its own window is still the student's to finish.
            guard session.status == .pending, session.end < now() else { continue }

            // The window activity can sit in: from the moment it was due — or the moment the student
            // actually started it, whichever is EARLIER — to `end`. Starting early is a real thing to
            // do (the sheet offers "Start now" whenever the session is pending), and `DateInterval`
            // demands `end >= start`: without the `min` an early start made the interval invalid, and
            // the reconcile trapped instead of counting the study.
            let began = session.startedAt ?? session.scheduledAt
            let windowStart = min(session.scheduledAt, began)
            let window = DateInterval(start: windowStart, end: max(windowStart, session.end))
            guard let latest = await activity.latestActivity(in: window) else { continue }

            session.status = .completed
            session.recordedAutomatically = true
            // The finish time is the LAST thing the student actually did, clamped to the session's
            // own window — never `now()`, which is only when the app happened to open. `startedAt` is
            // left alone, so a started session keeps a measured `actualMinutes` and an unstarted one
            // keeps `nil`, exactly as before.
            session.completedAt = min(max(latest, window.start), window.end)
            plan.sessions[index] = session
            changed = true
        }

        guard changed else { return nil }
        plan.updatedAt = now()
        return plan
    }

    /// Marks a session done and records WHEN it was done, so the sheet can say "Finished 19:52"
    /// and report the length it actually took. The write is identical to `finish`; whether the sheet
    /// stays open is the view's decision.
    ///
    /// - Parameter celebrate: whether THIS call may raise board 17. The sheet leaves it `true`; the
    ///   week chip's long-press menu passes `false`, because a student clearing a row while looking at
    ///   a list is not opening a celebration — and the sheet is not even on screen to show one.
    func markDone(_ session: StudySession, celebrate: Bool = true) async {
        await complete(session, celebrate: celebrate)
    }

    /// Ends a session that is under way — the sheet's primary action once `Start now` has run.
    ///
    /// Deliberately the same write as `markDone`: the two buttons answer the same question, and
    /// differ only in whether the sheet stays open to show the result. `startedAt` is KEPT, because
    /// the pair of timestamps is the only record of how long the session took.
    func finish(_ session: StudySession) async {
        await complete(session)
    }

    /// Records the finish: status done, plus the moment it happened.
    ///
    /// First finish wins, so a second tap cannot move the time — the same rule `start` follows for a
    /// second start, and the reason `completedAt` is written only when it is `nil`.
    ///
    /// `celebrate` is the caller's promise that this finish should raise board 17. It is only honoured
    /// once the store has accepted the write; a defaulted parameter keeps every existing call site —
    /// and every existing test — compiling exactly as before.
    private func complete(_ session: StudySession, celebrate: Bool = true) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        plan.sessions[index].status = .completed
        if plan.sessions[index].completedAt == nil {
            plan.sessions[index].completedAt = now()
        }
        // A person pressing Mark done / Finish now OWNS this finish, so any provenance recorded
        // earlier — the app deciding the session was done from activity — stops being true here.
        plan.sessions[index].recordedAutomatically = nil
        plan.updatedAt = now()
        await persist(plan)
        // The celebration is claimed only after the store ACCEPTED the write — the same rule `replan`
        // follows for `.saved`. A write that failed must not be celebrated: the student would be
        // congratulated for a session the app could not save.
        if case .loaded = state, celebrate {
            celebratedSessionId = session.id
        }
    }

    // MARK: Blocks (F06 "Plan your day")

    /// The current plan's blocks, for the Blocks screen.
    var blocks: [StudyBlock] { plan?.input.blocks ?? [] }

    /// Replaces the plan's blocks and rewrites it through the store.
    ///
    /// The SESSIONS are deliberately left alone: a block edit is not a re-plan. Rewriting the
    /// schedule here would move sessions the student may already have done, and `replan()` exists
    /// for exactly that decision. The new blocks take effect on the next Re-plan — which is what
    /// the Blocks screen's own copy tells the student.
    func updateBlocks(_ blocks: [StudyBlock]) async {
        guard var plan else { return }
        plan.input = StudyPlanInput(
            subjects: plan.input.subjects,
            weeklyHours: plan.input.weeklyHours,
            deadline: plan.input.deadline,
            examDates: plan.input.examDates,
            intensity: plan.input.intensity,
            blockedDays: plan.input.blockedDays,
            timeBlocks: plan.input.timeBlocks,
            partStartHour: plan.input.partStartHour,
            partHours: plan.input.partHours,
            blocks: blocks
        )
        plan.updatedAt = .now
        await persist(plan)
    }

    func skip(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        plan.sessions[index].status = .skipped
        // No finish time: a skipped session was not finished, so one recorded earlier is cleared
        // rather than left describing an ending that did not happen. The same goes for its
        // provenance: "recorded automatically" cannot outlive the finish it described.
        plan.sessions[index].completedAt = nil
        plan.sessions[index].recordedAutomatically = nil
        plan.updatedAt = now()
        await persist(plan)
    }

    /// Marks a session as begun.
    ///
    /// A separate fact from `status`: the student has started, and has not yet said they finished.
    /// Idempotent — starting an already-started session leaves the original time alone rather than
    /// resetting the clock every time the sheet is opened.
    func start(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        guard plan.sessions[index].startedAt == nil else { return }
        plan.sessions[index].startedAt = now()
        plan.updatedAt = now()
        await persist(plan)
    }

    /// Moves a session to the same time the next day, back to pending.
    ///
    /// A deterministic one-day push rather than a re-solve: the design's Reschedule is a
    /// per-session nudge, and re-solving the week would move sessions the student did not ask to
    /// move — that is what Re-plan is for. The started marker is cleared, because a session moved
    /// to another day has not been started on the new one.
    func reschedule(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        plan.sessions[index].scheduledAt = Calendar.current
            .date(byAdding: .day, value: 1, to: session.scheduledAt) ?? session.scheduledAt
        plan.sessions[index].status = .pending
        plan.sessions[index].startedAt = nil
        // A session moved to another day has neither been started nor finished on the new one — and
        // the provenance goes with the finish it described rather than riding along to the new day.
        plan.sessions[index].completedAt = nil
        plan.sessions[index].recordedAutomatically = nil
        plan.updatedAt = now()
        await persist(plan)
    }

    /// "Try again" on a MISSED session — board 18's primary action.
    ///
    /// WHY THIS IS NOT `reschedule`
    /// ----------------------------
    /// `reschedule` adds one day to the ORIGINAL time, which is right for a nudge and wrong here: a
    /// session missed three days ago would move to two days ago and stay missed. This moves the
    /// session to the earliest moment STRICTLY AFTER the injected clock that repeats the original
    /// hour and minute — today if that slot is still ahead, otherwise tomorrow. Nothing else about the
    /// session changes: same subject, same planned length.
    ///
    /// THE REMINDERS SEE IT EXACTLY AS THEY SEE A RESCHEDULE: the write goes through `persist`, and in
    /// production that store is `ReminderSyncingStudyPlanStore`, whose `add` persists first and then
    /// reconciles the pending `reminder-<id>` requests against the new `scheduledAt` (fire time =
    /// start − 30 min, pending and not started, fire time in the future). Moving the session forward
    /// therefore schedules a fresh reminder and drops the stale one under the same identifier.
    ///
    /// WHY NOT `Date.now`: the clock is injected, so a test can stand three days after a missed slot
    /// and assert exactly where the session lands (house rule, CONTRIBUTING §7).
    func tryAgain(_ session: StudySession) async {
        guard var plan, let index = plan.sessions.firstIndex(where: { $0.id == session.id }) else { return }
        plan.sessions[index].scheduledAt = nextOccurrence(of: session.scheduledAt, after: now())
        plan.sessions[index].status = .pending
        // A session moved to a future day has neither been started nor finished on the new one — and
        // the provenance goes with the finish it described rather than riding along to the new day.
        plan.sessions[index].startedAt = nil
        plan.sessions[index].completedAt = nil
        plan.sessions[index].recordedAutomatically = nil
        plan.updatedAt = now()
        await persist(plan)
    }

    /// The earliest moment STRICTLY AFTER `now` whose clock time is `time`'s hour and minute.
    ///
    /// Seconds are zeroed, because the planner's slots are on the minute and carrying a leftover 40
    /// seconds would put the session at 01:46:40 — a time the grid never offers. "Still ahead" is
    /// strict: a slot that is exactly `now` belongs to tomorrow, so the returned date can always be
    /// counted down to.
    func nextOccurrence(of time: Date, after now: Date) -> Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute], from: time)
        guard let today = calendar.date(
            bySettingHour: parts.hour ?? 0,
            minute: parts.minute ?? 0,
            second: 0,
            of: now
        ) else { return now }

        return today > now
            ? today
            : calendar.date(byAdding: .day, value: 1, to: today) ?? today
    }
    ///
    /// HISTORY-FREE PLANS KEEP THE PRE-G09 CONTRACT (Option A): when the stored plan has nothing
    /// to protect — no completed, no skipped, no in-progress session, only never-started
    /// placeholders — the re-plan regenerates the WHOLE week from `StudyPlanner.schedule`, exactly
    /// as every re-plan did before G09. There is no history to erase, so the preservation rules
    /// below (written solely to protect history) do not apply, and a stale placeholder count is
    /// corrected back to the planner's full schedule — one placeholder in, a whole week out. Pinned
    /// by `replanRegenerates` (StudyPlanViewModelTests) and by test #13 of this change's suite.
    ///
    /// THREE GROUPS, ONE INVARIANT — plans that carry history:
    /// - `completed` and `skipped` sessions are history — ids, times and statuses stay untouched;
    /// - an in-progress session (`.pending` with `startedAt`) is the student's live state — kept too;
    /// - only pending, NEVER-started sessions are re-placed, so the total count can neither grow
    ///   nor shrink (`preserved + target == sessions.count`).
    ///
    /// WHY TWO PASSES AND AN EXACT-COUNT GUARD
    /// `StudyPlanner.schedule` returns a pool sized from weeklyHours, and preserved sessions can sit
    /// exactly where that pool wants to place new ones (two subjects share a slot; exam clamping
    /// moves sessions off the plain grid). Pass 1 fills the target from a normal pool. If too many
    /// candidates collide, ONE bounded second pass uses a pool sized `target + 2×preserved` — enough
    /// for every app-generated schedule, deliberately NOT claimed as a proof for all inputs. If even
    /// that cannot yield the exact target, nothing is saved: a reduced plan must never be written
    /// silently. The student sees the app's existing error banner and the store keeps the original
    /// plan; tapping "Try again" reloads it unchanged.
    func replan() async {
        guard var plan else { return }

        let preserved = plan.sessions.filter { $0.status != .pending || $0.startedAt != nil }

        // Option A (approved compatibility carve-out): no history anywhere → the pre-G09
        // contract. Regenerate the entire week from a fresh planner run; nothing is "erased"
        // because nothing here was ever done, and a stale placeholder count (one leftover
        // session where the planner wants a full week) is corrected rather than preserved.
        // Outcome follows the same rule as every other exit path: `.saved` is claimed only
        // after the store accepted the write.
        if preserved.isEmpty {
            let clock = now()
            plan.sessions = StudyPlanner.schedule(plan.input, now: planningDate(for: plan.input, now: clock))
            plan.updatedAt = clock
            lastReplanOutcome = nil
            await persist(plan)
            if case .loaded = state { lastReplanOutcome = .saved }
            return
        }

        let target = plan.sessions.count - preserved.count

        // Nothing left to re-place: the plan is all history (completed/skipped) or live
        // (in-progress). Still save, exactly as re-plan always did, so the action has an effect.
        if target == 0 {
            plan.updatedAt = now()
            // Success is only claimed once the store accepted the write: `persist` reports
            // failures through state, so a stale `.saved` must never survive a rejected save.
            lastReplanOutcome = nil
            await persist(plan)
            if case .loaded = state { lastReplanOutcome = .saved }
            return
        }

        let clock = now()
        var eligible = candidates(
            from: StudyPlanner.schedule(plan.input, now: planningDate(for: plan.input, now: clock)),
            avoiding: preserved
        )

        if eligible.count < target {
            // The single bounded second pass: size the pool for the worst observed collision
            // pattern (each preserved session may claim up to two candidate slots).
            let minutes = plan.input.intensity.sessionMinutes
            let requiredPool = target + 2 * preserved.count
            var expanded = plan.input
            expanded.weeklyHours = (requiredPool * minutes + 59) / 60   // ceil to whole hours
            eligible = candidates(
                from: StudyPlanner.schedule(expanded, now: planningDate(for: plan.input, now: clock)),
                avoiding: preserved
            )
        }

        guard eligible.count >= target else {
            // Exact count unachievable → fail VISIBLY and save NOTHING. The store is not
            // touched, so every original session, id, status, timestamp and `updatedAt`
            // survive exactly as they were.
            lastReplanOutcome = .insufficientCapacity
            state = .failed(.server(reference: "replan-insufficient-capacity"))
            return
        }

        plan.sessions = preserved + Array(eligible.prefix(target))
        plan.updatedAt = clock
        // Same rule as the no-op path above: `.saved` only after the store accepted the write.
        lastReplanOutcome = nil
        await persist(plan)
        if case .loaded = state { lastReplanOutcome = .saved }
    }

    /// Re-plan must never place a session in the past. If today's start time has already gone,
    /// the new week begins tomorrow.
    private func planningDate(for input: StudyPlanInput, now: Date) -> Date {
        let calendar = Calendar.current
        let startHour = input.partStartHour ?? StudyPlanner.defaultPartStartHour
        guard let firstSlot = calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: now),
              firstSlot <= now,
              let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        else { return now }
        return tomorrow
    }

    /// Fresh candidates that do not collide with preserved history.
    private func candidates(from fresh: [StudySession], avoiding preserved: [StudySession]) -> [StudySession] {
        fresh.filter { candidate in
            !preserved.contains { collides($0, candidate) }
        }
    }

    /// True when two sessions' half-open [start, start + estimatedMinutes) intervals intersect —
    /// a session ends exactly where the next one may begin, so adjacency is allowed. Minutes are
    /// converted to seconds for `Date` arithmetic.
    private func collides(_ a: StudySession, _ b: StudySession) -> Bool {
        let aEnd = a.scheduledAt.addingTimeInterval(TimeInterval(a.estimatedMinutes) * 60)
        let bEnd = b.scheduledAt.addingTimeInterval(TimeInterval(b.estimatedMinutes) * 60)
        return a.scheduledAt < bEnd && b.scheduledAt < aEnd
    }

    private func persist(_ plan: StudyPlan) async {
        do {
            try await store.add(plan)
            state = .loaded(plan)
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}
