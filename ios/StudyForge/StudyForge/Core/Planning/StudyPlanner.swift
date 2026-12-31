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
//  INSIDE THE CHOSEN PART OF THE DAY (F06 step 2)
//  ----------------------------------------------
//  A plan that names a window — `partStartHour` plus `partHours` — is capped at
//  (partHours × 60 + break) ÷ (session + break) sessions per study day. The cap is on the TOTAL, so
//  the round-robin above is untouched and simply stops before a slot would run past the window's
//  end; nothing after the window, and nothing after midnight. A plan with no window has no cap,
//  but the same division over the day's own width still stops it at midnight.
//
//  A BREAK BETWEEN SESSIONS (F07 hand-off, "plan your day")
//  -------------------------------------------------------
//  Two sessions on one day are one break apart, never back to back: `breakMinutes` (10) after each
//  session's own length, so a four-hour evening holds four sessions and the student has time to
//  switch courses. The break is part of the SLOT, not the session — `estimatedMinutes` is still the
//  time actually spent studying — and it is counted everywhere a slot's minute or a window's
//  capacity is computed, `capacity(for:now:)` and the re-plan's pool included, because all of them
//  go through `sessions(inWindowOf:sessionMinutes:)` and `slotMinutes(_:)` below. Plans already
//  saved keep the times they were given: the break applies to the next schedule written, not to
//  sessions a student has already seen.
//

import Foundation

enum StudyPlanner {

    /// The hour a day's sessions begin at when the plan names no part of the day.
    ///
    /// Named once because two callers read it: the scheduler below, and the week screen's
    /// "Study window" line, which has to name the same start for a plan written before the
    /// wizard asked. A second literal `17` in the view model would be the copy that drifts.
    static let defaultPartStartHour = 17

    /// The break between two sessions on the same day, in minutes.
    ///
    /// Back-to-back sessions gave the student no time to close one course and open another, and a
    /// four-hour evening read as four hours of solid work. Ten minutes is long enough for the
    /// switch and short enough that the evening still holds four sessions.
    ///
    /// It is part of the SLOT, not of the session: `estimatedMinutes` stays the time the student
    /// actually studies, so every duration on the calendar keeps meaning study time.
    static let breakMinutes = 10

    /// Everything one slot occupies — the session plus the break that follows it.
    static func slotMinutes(_ sessionMinutes: Int) -> Int { sessionMinutes + breakMinutes }

    /// How many sessions a window of `windowMinutes` holds once the breaks are counted.
    ///
    /// `n` sessions need `n × session + (n − 1) × break` minutes, so
    /// `n ≤ (window + break) ÷ (session + break)`: rounded down, and never below one, because a
    /// window too narrow for a full session still offers the one the student asked for. The
    /// placement below then keeps that session inside the window whenever it fits at all.
    ///
    /// ONE rule, read by `schedule` (which decides what to place) and by `capacity` (which reports
    /// what fits) — a second copy of this division is how the capacity card starts disagreeing
    /// with the calendar it describes. The same call, given the day's own width, is what bounds a
    /// plan with NO window: the last session ends by midnight, never after it.
    static func sessions(inWindowOf windowMinutes: Int, sessionMinutes: Int) -> Int {
        max(1, (windowMinutes + breakMinutes) / slotMinutes(sessionMinutes))
    }

    /// Builds a week of sessions for `input`, anchored at `now`.
    ///
    /// Deterministic: the same `input` and `now` always yield the same sessions.
    ///
    /// `calendar` defaults to `.current`, so every existing caller schedules exactly as before. A
    /// caller that pins a calendar (the re-plan preview, which must agree with the week it is
    /// comparing against) gets the same day boundaries the rest of its arithmetic uses.
    static func schedule(
        _ input: StudyPlanInput,
        now: Date,
        calendar: Calendar = .current
    ) -> [StudySession] {
        guard !input.subjects.isEmpty, input.weeklyHours > 0 else { return [] }

        let sessionMinutes = input.intensity.sessionMinutes
        let requestedSessions = max(1, input.weeklyHours * 60 / sessionMinutes)

        // The plan runs until the deadline, or a week when there is none.
        let end = input.deadline ?? now.addingTimeInterval(7 * 86_400)
        let daySpan = calendar.dateComponents([.day], from: now, to: end).day ?? 7
        let days = max(1, daySpan)

        let baseDay = calendar.startOfDay(for: now)
        let subjectCount = input.subjects.count
        let subjectHorizons = horizons(for: input, days: days, baseDay: baseDay)

        // The hour a day's sessions begin at (F06 step 2). The wizard's chosen part of the day —
        // or its custom start — arrives as `partStartHour`. A plan without one (every plan
        // written before this step existed, and every caller that never chose a part) keeps
        // 17:00, byte-for-byte as the planner has always placed it.
        let startHour = input.partStartHour ?? Self.defaultPartStartHour

        let blocked = Set(input.blockedDays)

        // All seven weekdays blocked → nothing may be scheduled. One obvious `return []`, not
        // an emergent property of the loop: the student's restriction is never quietly ignored.
        // Membership, not a count: a set that CONTAINS every weekday 1...7 is the whole week
        // off-limits, however the list was produced.
        if (1...7).allSatisfy({ blocked.contains($0) }) { return [] }

        // F06 step 2 — the window's slots per day, when the student chose one.
        //
        // `nil` for a plan with no window, which is what keeps that path's LAYOUT: every limit
        // below is guarded on this, so a legacy plan keeps its legacy day/slot round-robin. The
        // only thing it gains is the break, which every plan now has between two sessions.
        let slotsPerDay = input.partHours.map {
            StudyPlanner.sessions(inWindowOf: $0 * 60, sessionMinutes: sessionMinutes)
        }

        // How much the chosen part of the day can hold for the WHOLE plan.
        //
        // The cap is on the TOTAL, not on each slot: `slot = occurrence / allowed.count` below is
        // left exactly as it was, so the round-robin still spreads sessions across the days, and it
        // simply stops before that arithmetic would stack a session past the window's end. With no
        // window (`partHours == nil`: every legacy plan, and every caller that predates this step)
        // the requested count passes through untouched, so those plans schedule exactly as before.
        let sessionCount: Int
        if let slotsPerDay {
            let studyDays = allowedDayOffsets(
                span: days, blocked: blocked, baseDay: baseDay, calendar: .current
            ).count
            sessionCount = max(1, min(requestedSessions, slotsPerDay * studyDays))
        } else {
            sessionCount = requestedSessions
        }

        // F06 Blocks — the week's appointments resolved onto day offsets, and the sessions the
        // study blocks already are. EMPTY BLOCKS MAKE ALL OF THIS INERT: no intervals, no fixed
        // sessions, and `freeSlot` below then never moves a slot. That is what keeps the golden
        // schedules byte-identical when a plan carries no blocks.
        let booked = bookedTime(for: input, days: days, baseDay: baseDay)
        var sessions: [StudySession] = booked.fixedSessions
        sessions.reserveCapacity(booked.fixedSessions.count + sessionCount)

        /// Minutes already claimed on one day (by offset) — by a block, and, when the plan names a
        /// window, by the sessions placed above. A session never lands inside one of these ranges.
        var claimed = booked.intervals

        /// Only a WINDOWED plan gives its sessions cells to claim. A plan with no window keeps the
        /// legacy arithmetic exactly: its subjects are laid out independently, which is what the
        /// golden tests pin (`movingAnExamEarlierRepullsItsSessions`,
        /// `movingAnExamLaterFreesTheOldDays`). Blocks are still avoided either way, because
        /// `claimed` starts with them.
        let claimsGeneratedCells = slotsPerDay != nil

        /// The first slot at or after `slot` on `day` that holds a session without touching a
        /// block or another session, or `nil` when the day has no such slot left.
        func freeSlot(from slot: Int, day: Int, limit: Int) -> Int? {
            var candidate = slot
            while candidate < limit {
                let start = startHour * 60 + candidate * slotMinutes(sessionMinutes)
                let range = start..<(start + sessionMinutes)
                if claimed[day, default: []].contains(where: { $0.overlaps(range) }) {
                    candidate += 1
                    continue
                }
                return candidate
            }
            return nil
        }

        for index in 0..<sessionCount {
            let subject = input.subjects[index % subjectCount]
            let horizon = subjectHorizons[subject] ?? Horizon(span: days, lastDay: nil)

            // The offsets this subject may actually use: every day of its horizon when nothing
            // is blocked, minus blocked weekdays when something is. No legal day → skip this
            // session rather than place it where the student said they cannot study; the loop
            // stays bounded by `sessionCount`, so scarcity can never spin.
            let allowed = allowedDayOffsets(
                span: horizon.span, blocked: blocked, baseDay: baseDay, calendar: .current
            )
            guard !allowed.isEmpty else { continue }

            // THE CELL COMES FROM THE GLOBAL INDEX WHEN THE PLAN NAMES A WINDOW.
            //
            // This is the fix for two sessions sharing a start time. `occurrence` is counted per
            // SUBJECT (`index / subjectCount`), so with subject rotation the first session of
            // every subject computed the same (day, slot) and the week view drew them at the same
            // minute — three subjects, three sessions at 17:40. Indexing the grid by `index` makes
            // (day, slot) a bijection over the plan's sessions, so no two can claim one cell.
            //
            // A plan with NO window keeps `occurrence`, deliberately: its subjects are placed
            // independently and the golden tests pin the resulting times exactly. The overlap
            // cannot be fixed there without moving those times, which the brief forbids — so that
            // path is left alone and the limitation is recorded in the PR instead.
            let day: Int
            let nominalSlot: Int
            if claimsGeneratedCells {
                day = allowed[index % allowed.count]
                nominalSlot = index / allowed.count
            } else if subjectCount == 1 {
                // One subject: `index` and `occurrence` are the same number.
                day = allowed[index % allowed.count]
                nominalSlot = index / allowed.count
            } else {
                let occurrence = index / subjectCount
                day = allowed[occurrence % allowed.count]
                nominalSlot = occurrence / allowed.count
            }

            // No window means the day is as long as the day — and, with the break, only as many
            // slots as still END by midnight. The same capacity rule as the window's, given the
            // day's own width (24:00 minus the first hour): nothing is placed that would run past
            // midnight, which is what a student reading a calendar would expect of it.
            let slotLimit = slotsPerDay ?? StudyPlanner.sessions(
                inWindowOf: StudyBlockRules.dayMinutes - startHour * 60,
                sessionMinutes: sessionMinutes
            )
            guard let slot = freeSlot(from: nominalSlot, day: day, limit: slotLimit) else { continue }

            // Claimed before the session is drawn, so the next one steps past it. The claim is the
            // SESSION, not the slot: a block the student typed into the break is not a conflict.
            if claimsGeneratedCells {
                let claimedStart = startHour * 60 + slot * slotMinutes(sessionMinutes)
                claimed[day, default: []].append(claimedStart..<(claimedStart + sessionMinutes))
            }

            // The day at the window's first hour, then the slot's offset in MINUTES. Adding
            // minutes rather than passing `minute: slot * …` to
            // `date(bySettingHour:minute:second:of:)` keeps this arithmetic honest on every
            // Foundation: that call returns `nil` for a minute past 59 on swift-corelibs (so the
            // `?? now` fallback used to fire on any slot after the first), while adding the
            // offset is the same instant on Darwin, where it normalises.
            let dayStart = calendar
                .date(byAdding: .day, value: day, to: baseDay)
                .flatMap { calendar.date(bySettingHour: startHour, minute: 0, second: 0, of: $0) }
            var date = dayStart?.addingTimeInterval(
                TimeInterval(slot * slotMinutes(sessionMinutes) * 60)
            ) ?? now

            // The slot limit above already keeps every session inside its own day, so this is a
            // second line of defence rather than the everyday path: if a time ever did land on the
            // next day — with days blocked, possibly one the student ruled out — pin it back onto
            // the allowed day it was computed for. Guarded on `blocked`, so a plan with no
            // restrictions never enters it.
            if !blocked.isEmpty {
                let intendedDay = calendar.date(byAdding: .day, value: day, to: baseDay)
                let sessionDay = calendar.startOfDay(for: date)
                if let intendedDay, sessionDay != intendedDay {
                    date = intendedDay.addingTimeInterval(date.timeIntervalSince(sessionDay))
                }
            }

            // The exam clamp: a subject's last day is also a ceiling on the CLOCK, so a time that
            // ever lands on the day after its exam is pulled back onto that last day, keeping the
            // time it was given. With the slot limit keeping every session inside its own day this
            // is the same second line of defence as the block clamp above. `lastDay` is nil for a
            // subject with no exam, so an ordinary plan never enters this branch at all.
            if let lastDay = horizon.lastDay {
                let sessionDay = calendar.startOfDay(for: date)
                if sessionDay > lastDay {
                    date = lastDay.addingTimeInterval(date.timeIntervalSince(sessionDay))
                }
            }

            sessions.append(
                StudySession(subject: subject, estimatedMinutes: sessionMinutes, scheduledAt: date)
            )
        }

        return sessions
    }

    // MARK: Blocks (F06 "Plan your day")

    /// The week's blocks, resolved onto day offsets: which minutes each day has already spoken
    /// for, and the sessions the study blocks already are.
    private struct BookedTime {

        /// Minutes claimed on a day (keyed by its offset from `baseDay`), from every block — a
        /// class and a study block both occupy their time.
        var intervals: [Int: [Range<Int>]]

        /// One session per study block that falls inside the plan's window. A class block
        /// contributes none: busy time is never study time.
        var fixedSessions: [StudySession]
    }

    /// Resolves `input.blocks` for the week starting at `baseDay`.
    ///
    /// A block is weekly geometry (`weekday` + minutes), so one block can land on more than one
    /// date: a seven-day plan holds exactly one instance of each weekday, a shorter one may hold
    /// none. Blocks outside the plan's window contribute nothing, which is what stops a study
    /// block from adding a session after the deadline.
    ///
    /// A block is placed even on a weekday `blockedDays` rules out: the student typed that block
    /// into that day themselves, and their explicit appointment outranks the general availability
    /// answer given earlier in the wizard.
    private static func bookedTime(
        for input: StudyPlanInput,
        days: Int,
        baseDay: Date,
        calendar: Calendar = .current
    ) -> BookedTime {
        guard !input.blocks.isEmpty else {
            return BookedTime(intervals: [:], fixedSessions: [])
        }

        var intervals: [Int: [Range<Int>]] = [:]
        var fixed: [StudySession] = []

        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: baseDay) else { continue }
            let weekday = calendar.component(.weekday, from: day)

            for block in input.blocks where block.weekday == weekday {
                intervals[offset, default: []].append(block.startMinute..<block.endMinute)

                guard block.kind == .study,
                      let date = calendar.date(
                          bySettingHour: block.startMinute / 60,
                          minute: block.startMinute % 60,
                          second: 0,
                          of: day
                      )
                else { continue }

                fixed.append(
                    StudySession(
                        subject: block.title,
                        estimatedMinutes: block.durationMinutes,
                        scheduledAt: date
                    )
                )
            }
        }

        return BookedTime(intervals: intervals, fixedSessions: fixed)
    }

    // MARK: Capacity (F06 week screen)

    /// How much of the requested week the student's own availability can hold.
    ///
    /// Minutes, not hours: a session is 30, 45 or 60 minutes, so a quarter of an hour is a real
    /// figure here and rounding it away would make a shortfall look like a fit.
    struct Capacity: Equatable, Sendable {

        /// What the student asked for, in whole sessions (see `capacity(for:now:)`).
        let requestedMinutes: Int

        /// What the chosen days and part of the day can place.
        let schedulableMinutes: Int

        /// Whether the week holds everything requested.
        ///
        /// A request of nothing does NOT fit: `capacity(for:now:)` reports 0/0 for a plan with no
        /// subjects or no hours, and a card headed "Everything fits" over an empty plan would be
        /// claiming more than it knows. The week screen hides the card in that case.
        var fits: Bool { requestedMinutes > 0 && schedulableMinutes >= requestedMinutes }
    }

    /// The requested-vs-schedulable figures for `input`, without scheduling anything.
    ///
    /// WHY A SECOND ENTRY POINT AND NOT A WIDER `schedule`
    /// ---------------------------------------------------
    /// `schedule` is pinned by golden tests that compare exact session times
    /// (`noWindowKeepsTheLegacySchedule`, `sessionsStayInsideTheChosenPart`, …). Returning a report
    /// beside the sessions would rewrite every one of them to add a readout. This helper
    /// recalculates ONLY the two caps `schedule` already applies — the plan-wide window cap and the
    /// all-days-blocked refusal — and adds no placement rule of its own.
    ///
    /// WHAT "REQUESTED" MEANS
    /// ----------------------
    /// Both figures are in whole sessions: `weeklyHours × 60 ÷ sessionMinutes`, rounded down, and
    /// then multiplied back out. That keeps the comparison honest. Eight hours at 45-minute
    /// sessions is ten sessions, 450 minutes — reporting the unrounded 480 would call a plan short
    /// by half an hour when it is exactly what the student's own intensity allows.
    ///
    /// WHAT IT DELIBERATELY DOES NOT MODEL
    /// -----------------------------------
    /// A subject's exam horizon. A near exam can leave that subject fewer days than the plan, and
    /// `schedule` then skips occurrences — but that is exam pressure, visible on the calendar, not
    /// a week too small for the request. Folding it in would tell a student their availability is
    /// the problem when it is the exam that is close.
    static func capacity(for input: StudyPlanInput, now: Date) -> Capacity {
        let sessionMinutes = input.intensity.sessionMinutes

        // Nothing to plan — the same guard that makes `schedule` return an empty list, and the
        // state the week screen answers by not drawing the card at all.
        guard !input.subjects.isEmpty, input.weeklyHours > 0 else {
            return Capacity(requestedMinutes: 0, schedulableMinutes: 0)
        }

        let requestedSessions = max(1, input.weeklyHours * 60 / sessionMinutes)
        let requestedMinutes = requestedSessions * sessionMinutes

        // The same week `schedule` lays out: until the deadline, or seven days when there is none.
        let end = input.deadline ?? now.addingTimeInterval(7 * 86_400)
        let daySpan = Calendar.current.dateComponents([.day], from: now, to: end).day ?? 7
        let days = max(1, daySpan)

        let blocked = Set(input.blockedDays)

        // All seven weekdays off is the one case `schedule` answers with `[]` outright, so it is
        // answered the same way here — and answered FIRST, because the window branch below takes
        // `max(1, …)` of the session count and would otherwise report a day of capacity on a week
        // the student said they cannot study at all.
        if (1...7).allSatisfy({ blocked.contains($0) }) {
            return Capacity(requestedMinutes: requestedMinutes, schedulableMinutes: 0)
        }

        let schedulableSessions: Int
        if let hours = input.partHours {
            let slotsPerDay = StudyPlanner.sessions(
                inWindowOf: hours * 60,
                sessionMinutes: sessionMinutes
            )
            let studyDays = allowedDayOffsets(
                span: days,
                blocked: blocked,
                baseDay: Calendar.current.startOfDay(for: now),
                calendar: .current
            ).count
            schedulableSessions = max(1, min(requestedSessions, slotsPerDay * studyDays))
        } else {
            // No window means no cap: the same pass-through `schedule` makes for a plan written
            // before the wizard asked, so a legacy plan never reads as short.
            schedulableSessions = requestedSessions
        }

        return Capacity(
            requestedMinutes: requestedMinutes,
            schedulableMinutes: schedulableSessions * sessionMinutes
        )
    }

    /// The dates a subject may still be scheduled on, from `now` to its horizon.
    ///
    /// The additive `AddStudyTime` path (F06 G09) has to place NEW sessions around the ones already
    /// in the plan, and the one thing it must not do is re-derive the rules the scheduler already
    /// applies: which weekdays are blocked, and how far an exam shrinks a subject's window. This is
    /// the same arithmetic `schedule` uses, exposed as the list of days it would consider.
    ///
    /// - Returns: the permitted days, ascending, or `[]` when the plan asks for nothing or every
    ///   weekday is blocked.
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

        let horizon = horizons(for: input, days: days, baseDay: baseDay)[subject]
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
        baseDay: Date
    ) -> [String: Horizon] {
        let calendar = Calendar.current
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
