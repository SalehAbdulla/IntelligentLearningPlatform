//
//  StudyPlanner.swift
//  StudyForge
//
//  The deterministic scheduler that turns the wizard's input into a week of sessions.
//
//  WHY THIS IS HAND-WRITTEN AND PURE
//  ---------------------------------
//  Like the SM-2 engine, the scheduler is the one piece of maths the plan depends on, and it must
//  be testable without a device or a clock. A pure function over `StudyPlanInput` + `now` is
//  exactly that: same input in, same schedule out, every time (docs/10 §4's "hand-written code on
//  the parts that matter").
//
//  THE RULE IN ONE PARAGRAPH
//  -------------------------
//  Split the weekly hours into sessions of the intensity's length, spread them round-robin across
//  the days from today until the deadline (or a week when there is none), and cycle the subjects
//  evenly. It is deliberately simple rather than clever — a student should be able to look at the
//  calendar and see WHY a session is where it is.
//
//  WHEN A SUBJECT HAS AN EXAM (F06)
//  --------------------------------
//  That subject gets a horizon of its own: the days from today up to its exam, never the whole
//  week. Its sessions spread over THOSE days instead, so the nearer the exam the more of them
//  share a day — that is what weighting a near exam harder means in practice — and nothing can
//  land on or after the exam day. A subject with no exam keeps the ordinary horizon, so a plan
//  with no exam dates lays out exactly as it did before this existed.
//
//  WHEN DAYS ARE BLOCKED (F06 · G02)
//  ----------------------------------
//  A blocked weekday removes its offset from the day list a subject may spread over, so a
//  session never lands there. The list is computed from the same bounded loop — there is no
//  search-for-another-day retry that could spin. With nothing blocked the list is `0..<span`
//  in order, which is byte-for-byte the arithmetic above. All seven days blocked returns an
//  empty schedule rather than quietly ignoring the student's restriction.
//
//  THE SAME-START DEFECT, AND WHY THE SLOT IS NOW COUNTED PER DAY (corrected 2 Dec 2026)
//  ------------------------------------------------------------------------------------
//  The time-of-day used to be `occurrence / allowedDayCount` — a number counted **per subject**.
//  Two subjects therefore received the SAME start minute for the same occurrence, so a two-subject
//  plan came out with every session overlapping its twin. Measured before the fix by compiling
//  these sources on Windows: **8 overlapping pairs for two subjects, 15 for three**. The old
//  `StudyPlanAvailabilityTests.noBlockedDaysKeepsLegacySchedule` pinned that output, which is why
//  PR #152 recorded it as a "known limitation" rather than a bug.
//
//  The slot is now counted **per calendar day, across every subject**. The DAY an occurrence falls
//  on is unchanged (still `allowed[occurrence % allowed.count]`), so exam horizons, blocked days
//  and the round-robin a student sees are preserved; only the start minute is allocated from one
//  per-day counter. With a single subject the arithmetic is identical to the old formula, so
//  one-subject plans are byte-for-byte what they were.
//
//  WHEN THE STUDENT PAINTED TIME BLOCKS (F06-D)
//  --------------------------------------------
//  A non-empty `timeBlocks` switches to `scheduleInsideBlocks`: a session may only start where a
//  WHOLE session fits inside one contiguous run of selected cells, so it can never span an hour the
//  student did not select. A plan with no blocks takes the weekday path and is unchanged.
//

import Foundation

enum StudyPlanner {

    /// Builds a week of sessions for `input`, anchored at `now`.
    ///
    /// Deterministic: the same `input` and `now` always yield the same sessions.
    ///
    /// - Parameter calendar: the calendar the plan is expressed in. Defaults to `.current` — the
    ///   production behaviour — and is injectable so a test can pin a zone with a DST transition and
    ///   assert that a 17:00 session stays 17:00 on the wall clock. Without the seam, "DST-safe"
    ///   could only be claimed, never checked.
    static func schedule(
        _ input: StudyPlanInput,
        now: Date,
        calendar: Calendar = .current
    ) -> [StudySession] {
        guard !input.subjects.isEmpty, input.weeklyHours > 0 else { return [] }

        // G04: the student's chosen length wins; with no choice, the intensity's own length applies,
        // which is what every plan written before G04 means and keeps them byte-identical.
        //
        // READ THROUGH `effectiveSessionMinutes`, NOT `sessionMinutes` (corrected 2 Dec 2026). The raw
        // property now preserves an unacceptable value so it can be reported, and reading it directly
        // would let 0 or 7 reach the division below — a divide-by-zero or a plan whose sessions are
        // seven minutes long. The named decision collapses `.intensity` and `.refused` to the intensity
        // in ONE place, and it is also where a future approved policy for `.refused` would land.
        let sessionMinutes = input.effectiveSessionMinutes
        let wholeSessions = input.weeklyHours * 60 / sessionMinutes
        let sessionCount = input.timeBlocks.isEmpty ? max(1, wholeSessions) : wholeSessions

        // The plan runs until the deadline, or a week when there is none.
        let end = input.deadline ?? now.addingTimeInterval(7 * 86_400)
        let daySpan = calendar.dateComponents([.day], from: now, to: end).day ?? 7
        let days = input.timeBlocks.isEmpty
            ? max(1, daySpan)
            : blockWindowDays(now: now, deadline: input.deadline, calendar: calendar)
        guard days > 0 else { return [] }

        let baseDay = calendar.startOfDay(for: now)
        let blocked = Set(input.blockedDays)

        // All seven weekdays blocked → nothing may be scheduled. One obvious `return []`, not
        // an emergent property of the loop: the student's restriction is never quietly ignored.
        // Membership, not a count: a set that CONTAINS every weekday 1...7 is the whole week
        // off-limits, however the list was produced.
        if (1...7).allSatisfy({ blocked.contains($0) }) { return [] }

        let plan = Plan(
            subjects: input.subjects,
            sessionMinutes: sessionMinutes,
            sessionCount: sessionCount,
            days: days,
            baseDay: baseDay,
            blocked: blocked,
            horizons: horizons(for: input, days: days, baseDay: baseDay, calendar: calendar),
            calendar: calendar,
            earliestStart: now,
            deadline: input.deadline,
            examCutoffs: Dictionary(input.examDates.map { ($0.subject, calendar.startOfDay(for: $0.date)) },
                                    uniquingKeysWith: min)
        )

        // The ONLY branch on blocks. An input without blocks cannot reach the new code at all,
        // which is what makes "a legacy plan is unchanged" checkable rather than hopeful.
        return input.timeBlocks.isEmpty
            ? scheduleOnWeekdayGrid(plan)
            : scheduleInsideBlocks(plan, blocks: input.timeBlocks)
    }

    static func blockWindowDays(now: Date, deadline: Date?, calendar: Calendar = .current) -> Int {
        guard let deadline else { return 7 }
        guard deadline > now else { return 0 }
        let firstDay = calendar.startOfDay(for: now)
        let lastDay = calendar.startOfDay(for: deadline)
        let dayOffset = calendar.dateComponents([.day], from: firstDay, to: lastDay).day ?? 0
        return dayOffset + (deadline > lastDay ? 1 : 0)
    }

    /// The fixed inputs both paths share. A value, so neither path can mutate the other's view.
    private struct Plan {
        let subjects: [String]
        let sessionMinutes: Int
        let sessionCount: Int
        let days: Int
        let baseDay: Date
        let blocked: Set<Int>
        let horizons: [String: Horizon]
        let calendar: Calendar
        let earliestStart: Date
        let deadline: Date?
        let examCutoffs: [String: Date]
    }

    // MARK: Legacy weekday grid (no blocks)

    /// The pre-F06-D schedule: sessions stacked from 17:00 on the days the horizon allows.
    ///
    /// A plan with no blocks is laid out on the same weekday rhythm it always was. The only change
    /// is that the start minute comes from a per-day counter, so two subjects on one day occupy two
    /// different minutes instead of the same one.
    private static func scheduleOnWeekdayGrid(_ plan: Plan) -> [StudySession] {
        var sessions: [StudySession] = []
        sessions.reserveCapacity(plan.sessionCount)

        /// How many sessions are already on each calendar day — every subject counted together.
        /// Keyed by the day's start so a DST shift cannot produce two keys for one day.
        var placedOnDay: [Date: Int] = [:]

        let subjectCount = plan.subjects.count

        for index in 0..<plan.sessionCount {
            let subject = plan.subjects[index % subjectCount]

            // `occurrence` is which session this is FOR THIS SUBJECT, counted from zero, rather
            // than where it sits in the whole week. Spreading by the subject's own count is what
            // lets each subject cover its horizon evenly: with the global index and two subjects,
            // a four-day horizon puts every even index on days {0, 2} only, so two usable days
            // before the exam would go unused. With no exam the horizon is the same `days` as
            // before, so an ordinary plan is spread exactly as it always was.
            let occurrence = index / subjectCount
            let horizon = plan.horizons[subject] ?? Horizon(span: plan.days, lastDay: nil)

            // The offsets this subject may actually use: every day of its horizon when nothing is
            // blocked, minus blocked weekdays when something is. No legal day → skip this
            // occurrence rather than place a session where the student said they cannot study; the
            // loop stays bounded by `sessionCount`, so scarcity can never spin.
            let allowed = allowedDayOffsets(
                span: horizon.span, blocked: plan.blocked, baseDay: plan.baseDay, calendar: plan.calendar
            )
            guard !allowed.isEmpty else { continue }

            let dayOffset = allowed[occurrence % allowed.count]
            guard let intendedDay = plan.calendar.date(byAdding: .day, value: dayOffset, to: plan.baseDay)
            else { continue }

            // THE FIX. `slot` counts every session already placed on THIS DAY, whoever it belongs
            // to, so the second subject on a day starts after the first instead of on top of it.
            // With one subject this is arithmetically identical to the old
            // `occurrence / allowed.count`, which is why single-subject plans are byte-identical.
            let slot = placedOnDay[intendedDay, default: 0]
            placedOnDay[intendedDay] = slot + 1

            let minuteOfDay = StudyDay.startMinute + slot * plan.sessionMinutes
            var scheduled = StudyDay.instant(
                minuteOfDay: minuteOfDay, on: intendedDay, calendar: plan.calendar
            )

            // The time-of-day wraps inside the intended day when a scarce week stacks more
            // sessions than a day holds, so a session never lands on the NEXT day — which could be
            // one the student blocked (P01-B5).
            //
            // A session must also never land on or after its subject's exam day. `allowed` already
            // bounds the day, so this is a guard rather than a mechanism — kept because an exam
            // boundary is the one line this planner must never cross silently.
            if let lastDay = horizon.lastDay {
                scheduled = StudyDay.pinOnOrBefore(scheduled, lastDay: lastDay, calendar: plan.calendar)
            }

            sessions.append(
                StudySession(subject: subject, estimatedMinutes: plan.sessionMinutes, scheduledAt: scheduled)
            )
        }

        return sessions
    }

    // MARK: Placement inside selected blocks (F06-D)

    /// Schedules only inside contiguous runs of the student's selected cells.
    ///
    /// THREE INVARIANTS, EACH STRUCTURAL RATHER THAN CHECKED AFTERWARDS:
    /// 1. a session's whole `[start, start + duration)` lies inside ONE run, so it can never span an
    ///    hour the student did not select;
    /// 2. a candidate is rejected when it overlaps an interval already booked **on the same day** —
    ///    one `booked` list shared by every subject, so fresh-vs-fresh overlap is impossible;
    /// 3. a session that fits nowhere is **skipped**, never moved outside the selection. The wizard
    ///    warns about the shortfall (`AvailabilityCapacity`); the planner does not invent time.
    ///
    /// Determinism: sessions in the same global order as the legacy path, days in ascending offset
    /// order, candidates in ascending start minute.
    private static func scheduleInsideBlocks(_ plan: Plan, blocks: [TimeSlot]) -> [StudySession] {
        var sessions: [StudySession] = []
        sessions.reserveCapacity(plan.sessionCount)

        let byWeekday = AvailabilityMinutes.slotsByWeekday(blocks)
        /// Everything already booked, per day offset — the only thing that can make a candidate
        /// collide, and shared across subjects on purpose.
        var booked: [Int: [StudyInterval]] = [:]

        let subjectCount = plan.subjects.count

        for index in 0..<plan.sessionCount {
            let subject = plan.subjects[index % subjectCount]
            let horizon = plan.horizons[subject] ?? Horizon(span: plan.days, lastDay: nil)

            let allowed = allowedDayOffsets(
                span: horizon.span, blocked: plan.blocked, baseDay: plan.baseDay, calendar: plan.calendar
            )

            var didPlace = false
            for dayOffset in allowed where !didPlace {
                guard let day = plan.calendar.date(byAdding: .day, value: dayOffset, to: plan.baseDay)
                else { continue }

                // Never on or after this subject's exam — checked on the DATE, because the blocks
                // are a weekly pattern while the exam is a calendar fact.
                if let lastDay = horizon.lastDay, day > lastDay { continue }

                let weekday = plan.calendar.component(.weekday, from: day)
                let daySlots = byWeekday[weekday] ?? []
                guard !daySlots.isEmpty else { continue }

                for start in BlockPlacement.candidateStarts(
                    on: weekday, in: daySlots, sessionMinutes: plan.sessionMinutes
                ) {
                    // A span that would run past the end of the day cannot be expressed as an
                    // interval and is not offered: the grid stops at 24:00.
                    guard let candidate = StudyInterval(
                        weekday: weekday,
                        startMinute: start,
                        endMinute: start + plan.sessionMinutes
                    ) else { continue }

                    let taken = booked[dayOffset] ?? []
                    guard !taken.contains(where: { $0.overlaps(candidate) }) else { continue }

                    let instant = StudyDay.instant(
                        minuteOfDay: start, on: day, calendar: plan.calendar
                    )

                    let end = instant.addingTimeInterval(TimeInterval(plan.sessionMinutes * 60))
                    guard instant >= plan.earliestStart,
                          plan.calendar.startOfDay(for: instant) == day,
                          plan.calendar.startOfDay(for: end.addingTimeInterval(-1)) == day,
                          plan.deadline.map({ end <= $0 }) ?? true,
                          plan.examCutoffs[subject].map({ end <= $0 }) ?? true
                    else { continue }

                    sessions.append(
                        StudySession(
                            subject: subject,
                            estimatedMinutes: plan.sessionMinutes,
                            scheduledAt: instant
                        )
                    )
                    booked[dayOffset, default: []].append(candidate)
                    didPlace = true
                    break
                }
            }
        }

        return sessions
    }

    // MARK: Clock arithmetic

    /// Wall-clock arithmetic for the weekday grid, in one place so no call site re-derives it.
    ///
    /// WHY NOT `date(bySettingHour:minute:second:of:)`
    /// ----------------------------------------------
    /// That initialiser rejects a `minute` above 59 and returns `nil`, and the previous code turned
    /// that `nil` into `?? now` — so a deeply stacked day silently collapsed every overflowing
    /// session onto the SAME instant (`now`), piling identical timestamps on top of each other.
    /// Measured on the pre-fix sources: a 20-hour plan with an exam in two days produced eleven
    /// sessions sharing one timestamp. Rounding the minute-of-day into the day ourselves removes
    /// the failure mode: the result is either a real instant on the intended day, or the day itself.
    private enum StudyDay {

        /// 17:00 — the hour the weekday grid has always started at, kept so an ordinary plan looks
        /// exactly as it did before this change.
        static let startMinute = 17 * 60

        /// Minutes in a nominal day. A time-of-day past this wraps inside the same day.
        private static let dayMinutes = 24 * 60

        /// The instant `minuteOfDay` minutes after the start of `day`, wrapping inside that day.
        ///
        /// WALL CLOCK, NOT ELAPSED MINUTES — and this was a real defect, caught by the DST check in
        /// `tools/tests/f06` on the first implementation. `calendar.date(byAdding: .minute, …)` adds
        /// ELAPSED time, so on a spring-forward day midnight + 1080 minutes is 19:00 on the wall, not
        /// 18:00: the hour that never happened is silently skipped. The session the student asked for
        /// at 18:00 moved to 19:00 once a year, and the weekly grid stopped matching their selection.
        ///
        /// Setting the components explicitly keeps the wall clock. If the local time does not exist
        /// (02:30 on a spring-forward morning) the initialiser returns `nil` and the elapsed fallback
        /// takes over, so nothing is ever dropped.
        static func instant(minuteOfDay: Int, on day: Date, calendar: Calendar) -> Date {
            let wrapped = ((minuteOfDay % dayMinutes) + dayMinutes) % dayMinutes
            let hour = wrapped / 60
            let minute = wrapped % 60
            if let wallClock = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) {
                return wallClock
            }
            return calendar.date(byAdding: .minute, value: wrapped, to: day) ?? day
        }

        /// Moves `date` onto `lastDay` when it has slipped past it, keeping its time of day.
        static func pinOnOrBefore(_ date: Date, lastDay: Date, calendar: Calendar) -> Date {
            guard calendar.startOfDay(for: date) > lastDay else { return date }
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            return calendar.date(
                bySettingHour: parts.hour ?? 0,
                minute: parts.minute ?? 0,
                second: 0,
                of: lastDay
            ) ?? lastDay
        }
    }

    // MARK: Additive planning (F06 G09 · F07 → F06)

    /// The days a subject may be scheduled on, ascending — the SAME window, blocked-day and
    /// exam-horizon rules `schedule` uses, returned as dates instead of sessions.
    ///
    /// WHY THIS EXISTS RATHER THAN A COPY OF THE RULES
    /// -----------------------------------------------
    /// "Add extra study time" needs the planner's window and horizon arithmetic but must not
    /// regenerate the week. Re-deriving that arithmetic elsewhere would let the two drift, and the
    /// drift would be invisible until a student with an exam on Thursday was offered a slot on
    /// Friday. This reads the private helpers `schedule` already calls, so there is exactly ONE
    /// definition of "the days this subject may use" and a change to it reaches both paths.
    ///
    /// Pure: no clock read, no store, no scheduling. Returns `[]` for an input the planner itself
    /// would refuse (no subjects, no requested hours, every weekday blocked).
    static func availableDays(
        for subject: String,
        in input: StudyPlanInput,
        now: Date,
        calendar: Calendar = .current
    ) -> [Date] {
        guard !input.subjects.isEmpty, input.weeklyHours > 0 else { return [] }

        let end = input.deadline ?? now.addingTimeInterval(7 * 86_400)
        let daySpan = calendar.dateComponents([.day], from: now, to: end).day ?? 7
        let days = max(1, daySpan)
        let baseDay = calendar.startOfDay(for: now)
        let blocked = Set(input.blockedDays)

        if (1...7).allSatisfy({ blocked.contains($0) }) { return [] }

        let horizon = horizons(for: input, days: days, baseDay: baseDay, calendar: calendar)[subject]
            ?? Horizon(span: days, lastDay: nil)
        let offsets = allowedDayOffsets(
            span: horizon.span, blocked: blocked, baseDay: baseDay, calendar: calendar
        )

        return offsets.compactMap { offset -> Date? in
            guard let day = calendar.date(byAdding: .day, value: offset, to: baseDay) else {
                return nil
            }
            // The exam clamp, applied to the DATE rather than to an offset index — the same rule the
            // scheduling loops apply with `if let lastDay, day > lastDay { continue }`.
            if let lastDay = horizon.lastDay, day > lastDay { return nil }
            return day
        }
    }

    // MARK: Exam horizons

    /// How far one subject's sessions may be spread.
    private struct Horizon {
        /// Whole days available to the subject, always at least 1. The schedule spreads over this.
        var span: Int
        /// Start of the last day a session for this subject may occupy, or `nil` when the subject
        /// has no exam ahead of it and so carries no constraint of its own.
        var lastDay: Date?
    }

    /// Each subject's horizon, derived from its own exam date. Subjects without an exam are
    /// absent from the result, which is precisely what keeps the ordinary path untouched.
    ///
    /// AN EXAM THAT HAS ALREADY ARRIVED IS IGNORED
    /// -------------------------------------------
    /// A date in the past must not shrink the plan. The whole reason exam dates moved off the
    /// profile (docs/09 Q11) is that a date nothing ever clears keeps constraining behaviour
    /// after it has passed — so a reached exam constrains nothing, and that subject is scheduled
    /// as if it had none.
    private static func horizons(
        for input: StudyPlanInput,
        days: Int,
        baseDay: Date,
        calendar: Calendar
    ) -> [String: Horizon] {
        var result: [String: Horizon] = [:]

        for exam in input.examDates {
            let examDay = calendar.startOfDay(for: exam.date)
            guard examDay > baseDay else { continue }

            // Never longer than the plan's own window: an exam three weeks out does not stretch a
            // one-week plan, and `days` is already the horizon every other subject is given.
            let untilExam = calendar.dateComponents([.day], from: baseDay, to: examDay).day ?? days
            let span = min(max(1, untilExam), days)

            result[exam.subject] = Horizon(
                span: span,
                lastDay: calendar.date(byAdding: .day, value: span - 1, to: baseDay)
            )
        }

        return result
    }

    // MARK: Blocked days (G02)

    /// The day-offsets (0 = `baseDay`) that are not blocked, ascending.
    ///
    /// With nothing blocked this is `Array(0..<span)` — exactly the sequence the scheduler has
    /// always indexed with `occurrence % span`, so an ordinary plan is unchanged. With days
    /// blocked the offsets are filtered by their weekday; an offset whose date cannot be
    /// computed is DROPPED rather than trusted, because scheduling onto a day we could not
    /// verify is precisely the bypass this rule exists to prevent.
    private static func allowedDayOffsets(
        span: Int,
        blocked: Set<Int>,
        baseDay: Date,
        calendar: Calendar
    ) -> [Int] {
        if blocked.isEmpty { return Array(0..<span) }
        return (0..<span).filter { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: baseDay) else {
                return false
            }
            return !blocked.contains(calendar.component(.weekday, from: day))
        }
    }
}
