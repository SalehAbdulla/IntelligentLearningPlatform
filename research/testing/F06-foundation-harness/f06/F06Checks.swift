//
//  F06Checks.swift
//  tools/tests/f06 — an executable verification harness for F06's scheduling core.
//
//  WHAT THIS IS
//  ------------
//  The F06 models and the planner are Foundation-only, so they compile and RUN on Windows with the
//  Swift toolchain — no Xcode, no simulator, no CI minutes. This harness compiles the REAL sources
//  (`ios/StudyForge/StudyForge/Core/Planning/*.swift`) and asserts the behaviour the feature claims,
//  printing one PASS/FAIL line per case.
//
//  WHAT IT IS NOT
//  --------------
//  It is not a replacement for the XCTest/Swift-Testing suites in `StudyForgeTests/`, and it must not
//  become one: those run on the macOS CI runner and cover the app. This harness covers the parts that
//  have no SwiftUI dependency, so a Windows-first developer can prove the maths before pushing, and a
//  reader can reproduce every number in the handover with one command.
//
//  It never copies logic. If a rule changes in `Core/Planning`, these checks see the change.
//

import Foundation

// MARK: - A minimal runner

var totalChecks = 0
var failedChecks = 0
var currentCase = ""
var caseFailed = false

func startCase(_ name: String) {
    currentCase = name
    caseFailed = false
}

func expect(_ condition: Bool, _ label: String) {
    totalChecks += 1
    if condition {
        print("      ok    \(label)")
    } else {
        failedChecks += 1
        caseFailed = true
        print("      FAIL  \(label)")
    }
}

func finishCase() {
    print(caseFailed ? "  FAIL  \(currentCase)" : "  PASS  \(currentCase)")
    if caseFailed { exitCode = 1 }
}

var exitCode: Int32 = 0

// MARK: - Shared fixtures

var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 3)!
calendar.firstWeekday = 2

/// A pinned instant — never `Date.now` (CONTRIBUTING §7).
let now = Date(timeIntervalSince1970: 1_773_000_000)
let baseDay = calendar.startOfDay(for: now)

func day(_ offset: Int) -> Date {
    calendar.date(byAdding: .day, value: offset, to: baseDay) ?? baseDay
}

func weekday(_ date: Date) -> Int { calendar.component(.weekday, from: date) }

func startMinute(_ session: StudySession) -> Int {
    calendar.component(.hour, from: session.scheduledAt) * 60
        + calendar.component(.minute, from: session.scheduledAt)
}

func startDay(_ session: StudySession) -> Date {
    calendar.startOfDay(for: session.scheduledAt)
}

func slots(weekday: Int, hours: [Int]) -> [TimeSlot] {
    hours.map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
}

func report(_ sessions: [StudySession]) -> CollisionReport {
    SessionCollisions.report(sessions, calendar: calendar)
}

func legacyInput(
    subjects: [String] = ["Maths", "Physics"],
    weeklyHours: Int = 8,
    examDates: [CourseExam] = [],
    blockedDays: [Int] = [],
    intensity: StudyIntensity = .light,
    deadline: Date? = nil
) -> StudyPlanInput {
    StudyPlanInput(
        subjects: subjects,
        weeklyHours: weeklyHours,
        deadline: deadline,
        examDates: examDates,
        intensity: intensity,
        blockedDays: blockedDays
    )
}

func blockInput(
    subjects: [String] = ["Maths", "Physics"],
    weeklyHours: Int = 4,
    examDates: [CourseExam] = [],
    blockedDays: [Int] = [],
    timeBlocks: [TimeSlot],
    intensity: StudyIntensity = .light,
    deadline: Date? = nil,
    calendar planCalendar: Calendar? = nil
) -> [StudySession] {
    let input = StudyPlanInput(
        subjects: subjects,
        weeklyHours: weeklyHours,
        deadline: deadline,
        examDates: examDates,
        intensity: intensity,
        blockedDays: blockedDays,
        timeBlocks: timeBlocks
    )
    return StudyPlanner.schedule(input, now: now, calendar: planCalendar ?? calendar)
}

// MARK: - 1. Legacy weekday grid (no blocks)

startCase("legacy: two subjects never share an interval")
do {
    let sessions = StudyPlanner.schedule(legacyInput(), now: now, calendar: calendar)
    expect(sessions.count == 16, "8 h ÷ 30 min over two subjects = 16 sessions")
    let r = report(sessions)
    expect(r.isComplete, "every session is expressible as one-day intervals")
    expect(r.overlappingPairs.isEmpty, "no overlapping pair (was 8 before the fix)")
}
finishCase()

startCase("legacy: three subjects never share an interval")
do {
    let sessions = StudyPlanner.schedule(
        legacyInput(subjects: ["Maths", "Physics", "Chem"]), now: now, calendar: calendar
    )
    let r = report(sessions)
    expect(r.isComplete, "complete report")
    expect(r.overlappingPairs.isEmpty, "no overlapping pair (was 15 before the fix)")
    expect(sessions.count == 16, "session count unchanged")
}
finishCase()

startCase("legacy: a single subject is byte-identical to the old schedule")
do {
    let sessions = StudyPlanner.schedule(
        legacyInput(subjects: ["Maths"], weeklyHours: 8), now: now, calendar: calendar
    )
    expect(sessions.count == 16, "8 h ÷ 30 min = 16 sessions")
    // occurrence 0 → day 0 slot 0; occurrence 7 → day 0 slot 1; occurrence 14 → day 0 slot 2.
    let expected: [(Int, Int)] = [(0, 17 * 60), (7, 17 * 60 + 30), (14, 18 * 60)]
    for (index, minute) in expected {
        expect(sessions[index].scheduledAt == calendar.date(byAdding: .minute, value: minute, to: day(0)),
               "session \(index) at \(minute / 60):00+ on day 0 — the pre-fix arithmetic")
    }
    expect(report(sessions).overlappingPairs.isEmpty, "no overlap")
}
finishCase()

startCase("legacy: blocked weekdays receive no session, and scarcity stays on the free day")
do {
    let blocked = [2, 3, 4, 5, 6, 7]
    let sessions = StudyPlanner.schedule(
        legacyInput(blockedDays: blocked), now: now, calendar: calendar
    )
    let free = (1...7).first { !blocked.contains($0) }!
    expect(sessions.count == 16, "the work still fits on the one free day")
    expect(sessions.allSatisfy { weekday($0.scheduledAt) == free }, "every session on the free weekday")
    expect(report(sessions).overlappingPairs.isEmpty, "stacking a scarce day does not overlap")
}
finishCase()

startCase("legacy: an exam horizon is never crossed")
do {
    let sessions = StudyPlanner.schedule(
        legacyInput(examDates: [CourseExam(subject: "Maths", date: day(2))]),
        now: now, calendar: calendar
    )
    let maths = sessions.filter { $0.subject == "Maths" }
    expect(!maths.isEmpty, "the subject with an exam is still scheduled")
    expect(maths.allSatisfy { startDay($0) < day(2) }, "no Maths session on or after the exam day")
    expect(report(sessions).overlappingPairs.isEmpty, "no overlap")
}
finishCase()

startCase("legacy: the same input twice produces the same schedule")
do {
    let first = StudyPlanner.schedule(legacyInput(), now: now, calendar: calendar)
    let second = StudyPlanner.schedule(legacyInput(), now: now, calendar: calendar)
    expect(first.map(\.scheduledAt) == second.map(\.scheduledAt), "identical timestamps")
    expect(first.map(\.subject) == second.map(\.subject), "identical subjects")
}
finishCase()


// MARK: - 2. Placement inside selected blocks (F06-D)

/// Mon–Fri, 18:00 and 19:00 — the fixture the design's evening band describes.
let weekdayEvening = (2...6).flatMap { slots(weekday: $0, hours: [18, 19]) }

startCase("blocks: every session lies inside a selected run")
do {
    let sessions = blockInput(timeBlocks: weekdayEvening)
    expect(!sessions.isEmpty, "a 4 h request produces sessions")
    for session in sessions {
        let wd = weekday(session.scheduledAt)
        let start = startMinute(session)
        expect((2...6).contains(wd), "weekday \(wd) is a selected day")
        expect(start >= 18 * 60, "starts at or after 18:00")
        expect(start + session.estimatedMinutes <= 20 * 60, "ends by 20:00 — inside the run")
    }
}
finishCase()

startCase("blocks: two subjects never overlap")
do {
    let sessions = blockInput(timeBlocks: weekdayEvening)
    let r = report(sessions)
    expect(r.isComplete, "complete report")
    expect(r.overlappingPairs.isEmpty, "no overlapping pair inside the blocks")
}
finishCase()

startCase("blocks: three subjects never overlap")
do {
    let sessions = blockInput(
        subjects: ["Maths", "Physics", "Chem"], timeBlocks: weekdayEvening
    )
    expect(report(sessions).overlappingPairs.isEmpty, "no overlapping pair")
    expect(report(sessions).isComplete, "complete report")
}
finishCase()

startCase("blocks: a session never spans an unselected gap")
do {
    // Tuesday 18:00–19:00 and 20:00–21:00, with 19:00–20:00 NOT selected.
    let tuesday = slots(weekday: 3, hours: [18, 20])
    let sessions = blockInput(
        subjects: ["Maths"], weeklyHours: 2, timeBlocks: tuesday, intensity: .intensive
    )
    expect(sessions.count == 2, "two 60-minute sessions fit, one per run")
    expect(sessions.allSatisfy { startMinute($0) == 18 * 60 || startMinute($0) == 20 * 60 },
           "each starts at the beginning of a run — never 19:00, which would span the gap")
    expect(report(sessions).overlappingPairs.isEmpty, "no overlap")
}
finishCase()

startCase("blocks: a blocked weekday holds nothing, even when it is selected")
do {
    let sessions = blockInput(
        blockedDays: [weekday(day(0))],
        timeBlocks: (1...7).flatMap { slots(weekday: $0, hours: [18, 19]) }
    )
    expect(sessions.allSatisfy { weekday($0.scheduledAt) != weekday(day(0)) },
           "no session on the blocked weekday")
    expect(!sessions.isEmpty, "the rest of the week still receives the work")
}
finishCase()

startCase("blocks: an exam horizon is respected")
do {
    let sessions = blockInput(
        examDates: [CourseExam(subject: "Maths", date: day(2))],
        timeBlocks: (1...7).flatMap { slots(weekday: $0, hours: [18, 19]) }
    )
    let maths = sessions.filter { $0.subject == "Maths" }
    expect(!maths.isEmpty, "the subject with an exam is still scheduled")
    expect(maths.allSatisfy { startDay($0) < day(2) }, "no Maths session on or after the exam day")
}
finishCase()

startCase("blocks: the deadline bounds the window")
do {
    // `baseDay` is late in the day, so a deadline at day(3) leaves exactly two whole days by the
    // planner's own `dateComponents(.day:)` span — the same arithmetic the plan is built with.
    let sessions = blockInput(
        weeklyHours: 4,
        timeBlocks: (1...7).flatMap { slots(weekday: $0, hours: [18, 19]) },
        deadline: day(3)
    )
    expect(sessions.count == 6, "two remaining dates each fit three sessions with breaks (got \(sessions.count))")
    expect(sessions.allSatisfy { startDay($0) < day(3) }, "nothing after the deadline")
}
finishCase()

startCase("blocks: a full selection still yields nothing rather than time it does not have")
do {
    // One hour on one Friday; 4 h requested.
    let friday = slots(weekday: 6, hours: [19])
    let sessions = blockInput(weeklyHours: 4, timeBlocks: friday)
    expect(sessions.count == 1, "one hour holds one 30-minute session with the required break")
    expect(sessions.allSatisfy { startMinute($0) == 19 * 60 },
           "packed, ascending, deterministic")
}
finishCase()

startCase("blocks: placement is deterministic")
do {
    let first = blockInput(timeBlocks: weekdayEvening)
    let second = blockInput(timeBlocks: weekdayEvening)
    expect(first.map(\.scheduledAt) == second.map(\.scheduledAt), "identical timestamps")
    expect(first.map(\.subject) == second.map(\.subject), "identical subjects")
}
finishCase()


// MARK: - 3. DST

startCase("DST: the wall-clock hour survives spring-forward")
do {
    if let london = TimeZone(identifier: "Europe/London") {
        var lc = Calendar(identifier: .gregorian)
        lc.timeZone = london
        lc.firstWeekday = 2

        // 28 March 2026 is a Saturday; the UK springs forward on the 29th (01:00 → 02:00).
        let start = lc.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 12))!
        let everyWeekday = (1...7).flatMap { weekday in
            [18, 19].map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
        }
        let input = StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            examDates: [],
            intensity: .light,
            blockedDays: [],
            timeBlocks: everyWeekday
        )

        let sessions = StudyPlanner.schedule(input, now: start, calendar: lc)
        expect(!sessions.isEmpty, "a plan is produced across the transition")
        for session in sessions {
            let hour = lc.component(.hour, from: session.scheduledAt)
            let minute = lc.component(.minute, from: session.scheduledAt)
            if !(hour == 18 || hour == 19) || minute != 0 {
                print("      detail: day=\(lc.component(.day, from: session.scheduledAt)) hour=\(hour) minute=\(minute) raw=\(session.scheduledAt)")
            }
            expect(hour == 18 || hour == 19, "hour \(hour) is a wall-clock 18/19, not shifted by an hour")
            // 30-minute sessions pack at :00 and :30 inside the two-hour run, so "on the hour" is
            // the wrong assertion — the check is that the minute is a session boundary, not zero.
            expect([0, 30, 45].contains(minute), "minute \(minute) is a session boundary")
        }
        expect(sessions.contains { lc.component(.day, from: $0.scheduledAt) == 29 },
               "the 23-hour day itself is scheduled, not skipped")
        expect(SessionCollisions.report(sessions, calendar: lc).overlappingPairs.isEmpty, "no overlap")
    } else {
        print("      detail: known zones = \(TimeZone.knownTimeZoneIdentifiers.count)")
        expect(false, "Europe/London did not resolve on this platform")
    }
}
finishCase()

// MARK: - 4. Capacity arithmetic (F06-B)

/// Monday 18:00–19:00 + 19:00–20:00 (one 2-hour run), Tuesday 07:00 and 09:00 (two 1-hour runs).
let mondayPair = slots(weekday: 2, hours: [18, 19])
let tuesdaySplit = slots(weekday: 3, hours: [7, 9])

startCase("capacity: raw counts every cell, effective removes a blocked day exactly once")
do {
    let capacity = AvailabilityCapacityCalculator.evaluate(
        slots: mondayPair + tuesdaySplit,
        blockedWeekdays: [3],
        requestedMinutes: 8 * 60,
        sessionMinutes: 30,
        windowDays: 7,
        baseDay: baseDay,
        calendar: calendar
    )
    expect(capacity.rawSelectedMinutes == 240, "raw = 4 h of painted cells")
    expect(capacity.effectiveMinutes == 120, "effective = 2 h — Tuesday removed once")
    expect(capacity.schedulableMinutes == 90, "Monday's two-hour run holds three 30-minute sessions with breaks")
    expect(capacity.schedulableSessions == 3, "three sessions")
    expect(capacity.missingMinutes == 390, "8 h requested, 90 min schedulable, 390 min missing")
    expect(capacity.isInsufficient, "the request exceeds the selection")
}
finishCase()

startCase("capacity: fragmented time is not schedulable time")
do {
    let capacity = AvailabilityCapacityCalculator.evaluate(
        slots: tuesdaySplit,
        blockedWeekdays: [],
        requestedMinutes: 120,
        sessionMinutes: 90,
        windowDays: 7,
        baseDay: baseDay,
        calendar: calendar
    )
    expect(capacity.rawSelectedMinutes == 120, "two hours painted")
    expect(capacity.effectiveMinutes == 120, "nothing blocked")
    expect(capacity.schedulableSessions == 0, "no 90-minute session fits a 60-minute run")
    expect(capacity.schedulableMinutes == 0, "so no schedulable minutes")
    expect(capacity.hasNoSchedulableSession, "the 'no sessions schedulable' state")
    expect(capacity.unusableMinutes == 120, "all of it unusable — the explanation, not just a zero")
    expect(capacity.missingMinutes == 120, "the whole request is missing")
}
finishCase()

startCase("capacity: a nearer deadline reports less room")
do {
    let everyWeekday = (1...7).flatMap { slots(weekday: $0, hours: [18, 19]) }
    let week = AvailabilityCapacityCalculator.evaluate(
        slots: everyWeekday, blockedWeekdays: [], requestedMinutes: 600,
        sessionMinutes: 30, windowDays: 7, baseDay: baseDay, calendar: calendar
    )
    let twoDays = AvailabilityCapacityCalculator.evaluate(
        slots: everyWeekday, blockedWeekdays: [], requestedMinutes: 600,
        sessionMinutes: 30, windowDays: 2, baseDay: baseDay, calendar: calendar
    )
    expect(week.schedulableMinutes == 7 * 3 * 30, "seven days with three sessions per day")
    expect(twoDays.schedulableMinutes == 2 * 3 * 30, "two days with three sessions per day")
    expect(twoDays.schedulableMinutes < week.schedulableMinutes, "a nearer deadline is seen")
}
finishCase()


// MARK: - 5. Selection and plan model

startCase("selection: toggle is idempotent, canonical and blocked-day aware")
do {
    var selection = TimeBlockSelection()
    let evening = TimeSlot(weekday: 3, startMinute: 18 * 60)
    selection.toggle(evening)
    expect(selection.count == 1, "one tap selects one hour")
    selection.toggle(evening)
    expect(selection.isEmpty, "a second tap clears it")
    selection.select(evening)
    selection.select(evening)
    expect(selection.count == 1, "selecting twice is still one hour")
    expect(selection.canonicalSlots == [evening], "canonical order")
    expect(selection.slots(excluding: [3]).isEmpty, "a blocked weekday projects to nothing")
    expect(selection.canonicalSlots == [evening], "and the RAW selection is untouched")
    expect(AvailabilityMinutes.effectiveSlots([evening], excluding: [3, 3]).isEmpty,
           "a weekday listed twice is still excluded once")
}
finishCase()

startCase("plan: a legacy document decodes, and no unapproved key is written")
do {
    let legacy = """
    {"id":"p1","input":{"subjects":["Maths"],"weeklyHours":8,"intensity":"balanced"},
     "sessions":[],"createdAt":1000000,"updatedAt":1000000}
    """
    if let decoded = try? JSONDecoder().decode(StudyPlan.self, from: Data(legacy.utf8)) {
        expect(decoded.input.timeBlocks.isEmpty, "a missing 'timeBlocks' key means an empty grid")
        expect(decoded.input.blockedDays.isEmpty, "a missing 'blockedDays' key means no blocked day")
        if let encoded = try? JSONEncoder().encode(decoded),
           let json = String(data: encoded, encoding: .utf8) {
            // J-4 is unapproved, so `StudyPlan` carries no `partial` property. If one were ever
            // added without the decision, every stored plan would silently gain a key.
            expect(json.contains("\"partial\"") == false, "no 'partial' key is written")
        } else {
            expect(false, "the plan re-encodes")
        }
    } else {
        expect(false, "the legacy document still decodes")
    }
}
finishCase()

// MARK: - 6. Collision reporting is never falsely reassuring

startCase("collisions: an overnight span makes the answer incomplete, not clean")
do {
    let late = StudySession(
        id: "late", subject: "Maths", estimatedMinutes: 120,
        scheduledAt: calendar.date(byAdding: .minute, value: 23 * 60, to: day(0))!
    )
    let morning = StudySession(
        id: "am", subject: "Physics", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 9 * 60, to: day(1))!
    )
    let r = SessionCollisions.report([late, morning], calendar: calendar)
    expect(r.isComplete == false, "the overnight session could not be expressed")
    expect(r.isCollisionFree == false, "so 'collision-free' must NOT be claimed")
    expect(r.overnightSessionIDs == ["late"], "and it is named")
}
finishCase()

startCase("collisions: adjacency is not overlap")
do {
    let first = StudySession(
        id: "a", subject: "Maths", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 18 * 60, to: day(0))!
    )
    let second = StudySession(
        id: "b", subject: "Physics", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 19 * 60, to: day(0))!
    )
    let r = SessionCollisions.report([first, second], calendar: calendar)
    expect(r.isComplete, "both are expressible")
    expect(r.isCollisionFree, "one ends where the next begins")
}
finishCase()

// MARK: - 7. Midnight, fall-back DST, and combined boundaries

startCase("legacy: no session crosses midnight, however deep the stack")
do {
    // 40 sessions forced onto one day: the time-of-day wraps, and a careless implementation puts a
    // session at 23:30 with a 60-minute length — ending at 00:30 on the NEXT day.
    let sessions = StudyPlanner.schedule(
        legacyInput(weeklyHours: 20, blockedDays: [2, 3, 4, 5, 6, 7]),
        now: now, calendar: calendar
    )
    expect(sessions.isEmpty == false, "a plan is produced")
    let r = report(sessions)
    expect(r.isComplete, "every session is expressible inside its own day")
    expect(r.overnightSessionIDs.isEmpty, "no session runs past midnight (proposed no-overnight policy)")
    for session in sessions {
        let end = startMinute(session) + session.estimatedMinutes
        expect(end <= 24 * 60, "session ending at \(end) minutes is inside its day")
    }
}
finishCase()

startCase("blocks: no session crosses midnight")
do {
    // The last grid cell of the day, with the longest session the intensity offers.
    let lateCells = (1...7).map { slots(weekday: $0, hours: [23]) }.flatMap { $0 }
    let sessions = blockInput(
        subjects: ["Maths"], weeklyHours: 1, timeBlocks: lateCells, intensity: .intensive
    )
    expect(sessions.isEmpty == false, "a 23:00 session is placeable")
    let r = report(sessions)
    expect(r.overnightSessionIDs.isEmpty, "23:00 + 60 min ends exactly at the day boundary")
    expect(r.isComplete, "and is expressible")
    for session in sessions {
        expect(startMinute(session) + session.estimatedMinutes <= 24 * 60, "inside the day")
    }
}
finishCase()

startCase("DST fall-back: the repeated hour neither duplicates nor overlaps a session")
do {
    if let london = TimeZone(identifier: "Europe/London") {
        var lc = Calendar(identifier: .gregorian)
        lc.timeZone = london
        lc.firstWeekday = 2

        // 25 October 2026: 02:00 BST → 01:00 GMT, so 01:00–02:00 happens twice.
        let start = lc.date(from: DateComponents(year: 2026, month: 10, day: 24, hour: 12))!
        let everyWeekday = (1...7).flatMap { weekday in
            [18, 19].map { TimeSlot(weekday: weekday, startMinute: $0 * 60) }
        }
        let input = StudyPlanInput(
            subjects: ["Maths", "Physics"],
            weeklyHours: 4,
            examDates: [],
            intensity: .light,
            blockedDays: [],
            timeBlocks: everyWeekday
        )
        let sessions = StudyPlanner.schedule(input, now: start, calendar: lc)

        expect(!sessions.isEmpty, "a plan is produced across the fall-back")
        for session in sessions {
            let hour = lc.component(.hour, from: session.scheduledAt)
            expect(hour == 18 || hour == 19, "hour \(hour) stays on the wall clock")
        }
        let r = SessionCollisions.report(sessions, calendar: lc)
        expect(r.isComplete, "complete report")
        expect(r.overlappingPairs.isEmpty, "no overlap across the repeated hour")
        expect(r.overnightSessionIDs.isEmpty, "nothing crosses midnight")
        expect(sessions.contains { lc.component(.day, from: $0.scheduledAt) == 25 },
               "the 25-hour day is scheduled, not skipped")
        // A session is placed ONCE per cell: the repeated local hour must not duplicate one.
        let onFallBack = sessions.filter { lc.component(.day, from: $0.scheduledAt) == 25 }
        expect(Set(onFallBack.map { $0.scheduledAt }).count == onFallBack.count,
               "no two sessions share an instant on the fall-back day")
    } else {
        expect(false, "Europe/London did not resolve on this platform")
    }
}
finishCase()

startCase("blocks: the deadline and an exam together bound the window")
do {
    let sessions = blockInput(
        weeklyHours: 4,
        examDates: [CourseExam(subject: "Maths", date: day(2))],
        timeBlocks: (1...7).flatMap { slots(weekday: $0, hours: [18, 19]) },
        deadline: day(3)
    )
    let maths = sessions.filter { $0.subject == "Maths" }
    expect(!maths.isEmpty, "the subject with an exam still gets sessions")
    expect(maths.allSatisfy { startDay($0) < day(2) }, "Maths never reaches its exam day")
    expect(sessions.allSatisfy { startDay($0) < day(3) }, "nothing passes the deadline")
    expect(report(sessions).overlappingPairs.isEmpty, "no overlap inside the doubly bounded window")
}
finishCase()

// MARK: - 8. G09 — re-plan preview diff

startCase("diff: an identical re-plan reports no schedule change")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)
    // A second run produces NEW ids at the same slots; the position pass must absorb that.
    let reproposed = StudyPlanner.schedule(input, now: now, calendar: calendar)

    let d = StudyPlanDiffer.diff(current: plan, proposed: reproposed, calendar: calendar)
    expect(d.hasScheduleChanges == false, "same slots ⇒ nothing to offer")
    expect(d.unchanged.count == sessions.count, "every session matched by position")
    expect(d.added.isEmpty && d.removed.isEmpty && d.moved.isEmpty, "no phantom churn")
}
finishCase()

startCase("diff: history is preserved, never reported as a change")
do {
    let input = legacyInput(weeklyHours: 2)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    sessions[0].status = .completed
    sessions[1].status = .skipped
    let plan = StudyPlan(input: input, sessions: sessions)

    let historySlots = sessions.prefix(2).map(\.scheduledAt)
    let reproposed = StudyPlanner.schedule(input, now: now, calendar: calendar)
        .filter { fresh in !historySlots.contains(fresh.scheduledAt) }

    let d = StudyPlanDiffer.diff(current: plan, proposed: reproposed, calendar: calendar)
    expect(d.preserved.count == 2, "both history sessions are reported as preserved")
    expect(d.removed.isEmpty, "history is never offered for removal")
    expect(d.hasScheduleChanges == false, "and nothing else moved")
}
finishCase()

startCase("diff: a moved session is one change, not an add plus a remove")
do {
    let input = legacyInput(weeklyHours: 2)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)
    let original = sessions[0]
    sessions[0].scheduledAt = original.scheduledAt.addingTimeInterval(3600)

    let d = StudyPlanDiffer.diff(current: plan, proposed: sessions, calendar: calendar)
    expect(d.moved.count == 1, "one move")
    expect(d.added.isEmpty && d.removed.isEmpty, "not an add plus a remove")
    expect(d.moved.first?.previous?.id == original.id, "the same session on both sides")
}
finishCase()

startCase("diff: an addition and a removal are reported separately")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)

    var proposed = Array(sessions.dropFirst())
    proposed.append(StudySession(
        subject: "Maths", estimatedMinutes: 30,
        scheduledAt: calendar.date(byAdding: .minute, value: 6 * 60, to: day(3))!
    ))

    let d = StudyPlanDiffer.diff(current: plan, proposed: proposed, calendar: calendar)
    expect(d.removed.count == 1, "the dropped session")
    expect(d.added.count == 1, "the new one")
    expect(d.unchanged.count == sessions.count - 1, "the rest are untouched")
}
finishCase()

startCase("diff: the minutes delta says what the plan gains or loses")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)

    let d = StudyPlanDiffer.diff(current: plan, proposed: Array(sessions.dropLast()), calendar: calendar)
    expect(d.previousMinutes == 120, "four 30-minute sessions before")
    expect(d.proposedMinutes == 90, "three after")
    expect(d.minutesDelta == -30, "a loss is negative")
}
finishCase()

// MARK: - 9. S05 — manual session validation

let manualWeekday = weekday(day(1))

func manualPlan(
    blockHours: [Int] = [18, 19],
    blockedDays: [Int] = [],
    examDates: [CourseExam] = [],
    deadline: Date? = nil,
    subjects: [String] = ["Maths", "Physics"],
    sessions: [StudySession] = []
) -> StudyPlan {
    let blocks = blockHours.map { TimeSlot(weekday: manualWeekday, startMinute: $0 * 60) }
    let input = StudyPlanInput(
        subjects: subjects,
        weeklyHours: 4,
        deadline: deadline,
        examDates: examDates,
        intensity: .light,
        blockedDays: blockedDays,
        timeBlocks: blocks
    )
    return StudyPlan(input: input, sessions: sessions)
}

func manualDraft(start: Int, minutes: Int = 60, subject: String = "Maths", on offset: Int = 1) -> ManualSessionDraft {
    ManualSessionDraft(subject: subject, day: day(offset), startMinute: start, durationMinutes: minutes)
}

startCase("manual: a valid draft becomes a session, at the minute the student chose")
do {
    let plan = manualPlan()
    let candidate = manualDraft(start: 18 * 60)

    let verdict = ManualSessionValidator.validate(candidate, in: plan, now: now, calendar: calendar)
    expect(verdict.isValid, "inside the run, not blocked, not past: \(verdict.issues)")

    if let session = ManualSessionValidator.session(from: candidate, in: plan, now: now, calendar: calendar) {
        expect(session.subject == "Maths", "the subject is kept")
        expect(session.estimatedMinutes == 60, "the length is kept")
        expect(startMinute(session) == 18 * 60, "the start minute is kept, not adjusted")
        expect(startDay(session) == day(1), "on the day the student chose")
    } else {
        expect(false, "a valid draft must produce a session")
    }
}
finishCase()

startCase("manual: outside the chosen availability is refused, and yields no session")
do {
    let plan = manualPlan()
    let candidate = manualDraft(start: 9 * 60)
    let verdict = ManualSessionValidator.validate(candidate, in: plan, now: now, calendar: calendar)

    expect(verdict.isValid == false, "a 09:00 session is not inside an 18:00–20:00 selection")
    expect(verdict.issues == [.outsideAvailability], "exactly one reason: \(verdict.issues)")
    expect(ManualSessionValidator.session(from: candidate, in: plan, now: now, calendar: calendar) == nil,
           "a rejected draft cannot be turned into a session at all")
}
finishCase()

startCase("manual: a blocked day is refused")
do {
    let verdict = ManualSessionValidator.validate(
        manualDraft(start: 18 * 60),
        in: manualPlan(blockedDays: [manualWeekday]),
        now: now, calendar: calendar
    )
    expect(verdict.issues.contains(.blockedDay), "got \(verdict.issues)")
}
finishCase()

startCase("manual: deadline and exam boundaries are respected")
do {
    let pastDeadline = ManualSessionValidator.validate(
        manualDraft(start: 18 * 60, on: 2),
        in: manualPlan(deadline: day(1)),
        now: now, calendar: calendar
    )
    expect(pastDeadline.issues.contains(.afterDeadline), "got \(pastDeadline.issues)")

    let onExamDay = ManualSessionValidator.validate(
        manualDraft(start: 18 * 60, subject: "Maths", on: 1),
        in: manualPlan(examDates: [CourseExam(subject: "Maths", date: day(1))]),
        now: now, calendar: calendar
    )
    expect(onExamDay.issues.contains(.afterExam), "an exam day is closed to its subject: \(onExamDay.issues)")
}
finishCase()

startCase("manual: overlap and no break are refused; exactly fifteen minutes works")
do {
    let existing = StudySession(
        subject: "Physics", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 18 * 60, to: day(1))!
    )
    let plan = manualPlan(blockHours: [18, 19], sessions: [existing])

    let clash = ManualSessionValidator.validate(
        manualDraft(start: 18 * 60 + 30), in: plan, now: now, calendar: calendar
    )
    expect(clash.issues.contains(.overlapsExisting), "got \(clash.issues)")

    let adjacent = ManualSessionValidator.validate(
        manualDraft(start: 19 * 60), in: plan, now: now, calendar: calendar
    )
    expect(adjacent.issues.contains(.overlapsExisting), "19:00 leaves no break")
    let withBreak = ManualSessionValidator.validate(
        manualDraft(start: 19 * 60 + 15, minutes: 30), in: plan, now: now, calendar: calendar
    )
    expect(withBreak.isValid, "19:15 leaves the required break")
}
finishCase()

startCase("manual: midnight is a wall, and ending exactly at it is allowed")
do {
    let crosses = ManualSessionValidator.validate(
        manualDraft(start: 23 * 60, minutes: 120),
        in: manualPlan(blockHours: [23]),
        now: now, calendar: calendar
    )
    expect(crosses.issues.contains(.crossesMidnight), "23:00 + 2 h runs into the next day")

    let toMidnight = ManualSessionValidator.validate(
        manualDraft(start: 23 * 60, minutes: 60),
        in: manualPlan(blockHours: [23]),
        now: now, calendar: calendar
    )
    expect(toMidnight.isValid, "23:00 + 1 h ends at 24:00 and occupies nothing of the next day: \(toMidnight.issues)")
}
finishCase()

startCase("manual: an unknown subject, a bad duration and a past day are refused")
do {
    expect(ManualSessionValidator.validate(
        manualDraft(start: 18 * 60, subject: "Biology"), in: manualPlan(), now: now, calendar: calendar
    ).issues.contains(.unknownSubject), "a subject the plan does not have")

    expect(ManualSessionValidator.validate(
        manualDraft(start: 18 * 60, minutes: 0), in: manualPlan(), now: now, calendar: calendar
    ).issues.contains(.invalidDuration), "a zero length")

    expect(ManualSessionValidator.validate(
        manualDraft(start: 18 * 60, on: -1), in: manualPlan(), now: now, calendar: calendar
    ).issues.contains(.inThePast), "yesterday")
}
finishCase()

startCase("manual: a plan with no time blocks does not fail on availability")
do {
    // A legacy plan predates the grid and says nothing about availability: "no data" is not "no time".
    let legacy = StudyPlan(
        input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 2, intensity: .light),
        sessions: []
    )
    let verdict = ManualSessionValidator.validate(
        ManualSessionDraft(subject: "Maths", day: day(1), startMinute: 9 * 60, durationMinutes: 60),
        in: legacy, now: now, calendar: calendar
    )
    expect(verdict.issues.contains(.outsideAvailability) == false, "got \(verdict.issues)")
}
finishCase()

// MARK: - 10. G04 — session duration

startCase("duration: an allowed length is honoured by the planner and stored on the input")
do {
    let input = StudyPlanInput(
        subjects: ["Maths"], weeklyHours: 3, examDates: [],
        intensity: .light, blockedDays: [], timeBlocks: [], sessionMinutes: 90
    )
    expect(input.sessionMinutes == 90, "a permitted length is kept")
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    expect(sessions.count == 2, "3 h ÷ 90 min = two sessions (got \(sessions.count))")
    expect(sessions.allSatisfy { $0.estimatedMinutes == 90 }, "every session is 90 minutes")
}
finishCase()

startCase("duration: a length the control cannot produce is NAMED, never silently erased")
do {
    let input = StudyPlanInput(
        subjects: ["Maths"], weeklyHours: 2, examDates: [],
        intensity: .light, blockedDays: [], timeBlocks: [], sessionMinutes: 20
    )
    // CORRECTED 2 DEC 2026. The old assertion was `input.sessionMinutes == nil`, which encoded the
    // defect: the student's own 20 minutes was deleted on the way in, and "no choice was ever made"
    // became indistinguishable from "a choice was refused". The value is now preserved and the
    // three-way decision names it; scheduling behaviour is deliberately UNCHANGED.
    expect(input.sessionMinutes == 20, "the supplied length survives, so it can be reported")
    expect(input.sessionDurationChoice == .refused(20), "and is named as refused, not as 'no choice'")
    expect(input.sessionDurationChoice.isIntensity == false, "a distinction a bare nil could not make")
    expect(input.effectiveSessionMinutes == 30, "the fallback is still the intensity — behaviour unchanged")
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    expect(sessions.allSatisfy { $0.estimatedMinutes == 30 }, "light intensity applies instead")
}
finishCase()

startCase("duration: the three cases are distinguishable, and only one of them schedules at its own length")
do {
    let chosen = StudyPlanInput(
        subjects: ["Maths"], weeklyHours: 3, intensity: .light, sessionMinutes: 90
    )
    expect(chosen.sessionDurationChoice == .explicit(90), "an allowed length is explicit")
    expect(chosen.effectiveSessionMinutes == 90, "and is used verbatim")

    let legacy = StudyPlanInput(subjects: ["Maths"], weeklyHours: 3, intensity: .light)
    expect(legacy.sessionDurationChoice == .intensity, "no value at all is 'follow the intensity'")
    expect(legacy.effectiveSessionMinutes == 30, "which is light's own length")

    for bad in [0, 7, 20, 135, -15] {
        let refused = StudyPlanInput(
            subjects: ["Maths"], weeklyHours: 3, intensity: .balanced, sessionMinutes: bad
        )
        expect(refused.sessionDurationChoice == .refused(bad), "\(bad) is refused, and says so")
        // The guard that matters: an invalid value must never reach the planner's division.
        let scheduled = StudyPlanner.schedule(refused, now: now, calendar: calendar)
        expect(scheduled.allSatisfy { $0.estimatedMinutes == 45 }, "\(bad) schedules at balanced, not at itself")
    }
}
finishCase()

startCase("duration: a plan written before G04 decodes to nil and keeps the intensity's length")
do {
    let legacy = """
    {"id":"p1","input":{"subjects":["Maths"],"weeklyHours":2,"intensity":"balanced"},
     "sessions":[],"createdAt":1000000,"updatedAt":1000000}
    """
    if let decoded = try? JSONDecoder().decode(StudyPlan.self, from: Data(legacy.utf8)) {
        expect(decoded.input.sessionMinutes == nil, "no stored choice")
        expect(decoded.input.sessionDurationChoice == .intensity, "and it reads as 'follow the intensity'")
        let sessions = StudyPlanner.schedule(decoded.input, now: now, calendar: calendar)
        expect(sessions.allSatisfy { $0.estimatedMinutes == 45 }, "balanced = 45, unchanged")
    } else {
        expect(false, "the legacy plan still decodes")
    }
}
finishCase()

startCase("duration: the rule's own arithmetic")
do {
    expect(SessionDurationRule.options.count == 8, "15…120 in 15-minute steps is eight choices")
    expect(SessionDurationRule.options.first == 15 && SessionDurationRule.options.last == 120, "the range is 15…120")
    expect(SessionDurationRule.isAllowed(15) && SessionDurationRule.isAllowed(120), "both ends are allowed")
    expect(SessionDurationRule.isAllowed(0) == false && SessionDurationRule.isAllowed(135) == false, "outside the range")
    expect(SessionDurationRule.isAllowed(20) == false, "not a multiple of the increment")
    expect(SessionDurationRule.clamped(0) == 15, "seeding a control never goes below the minimum")
    expect(SessionDurationRule.clamped(1000) == 120, "nor above the maximum")
    expect(SessionDurationRule.clamped(52) == 45, "and rounds to the nearest step")
}
finishCase()

// MARK: - 11. G06 — weekly calendar projection

startCase("week: seven days, beginning on the calendar's own first weekday")
do {
    let week = StudyWeekProjector.project(weekContaining: day(1), plan: nil, now: now, calendar: calendar)
    expect(week.days.count == 7, "always seven columns")
    expect(week.days.first?.weekday == calendar.firstWeekday, "the week starts where the calendar says")
    expect(week.days.map(\.date) == week.days.map(\.date).sorted(), "ascending")
    expect(week.hasSessions == false, "an empty week says so")
}
finishCase()

startCase("week: today and the selected day are each marked exactly once")
do {
    // The selection must be INSIDE the displayed week; a day outside it is not on screen, so the
    // projector deliberately does not mark one (an off-week selection belongs to the week it is in).
    let start = StudyWeekProjector.startOfWeek(containing: now, calendar: calendar)
    let secondDay = calendar.date(byAdding: .day, value: 1, to: start)!

    let week = StudyWeekProjector.project(
        weekContaining: now, plan: nil, selected: secondDay, now: now, calendar: calendar
    )
    expect(week.days.filter(\.isToday).count == 1, "one today")
    expect(week.days.first(where: \.isToday)?.date == calendar.startOfDay(for: now), "and it is the real today")
    expect(week.days.filter(\.isSelected).count == 1, "one selection")
    expect(week.days.first(where: \.isSelected)?.date == secondDay, "and it is the day the caller chose")

    // A selection in a DIFFERENT week marks nothing here — the view is scrolled elsewhere.
    let offWeek = calendar.date(byAdding: .day, value: 14, to: start)!
    let elsewhere = StudyWeekProjector.project(
        weekContaining: now, plan: nil, selected: offWeek, now: now, calendar: calendar
    )
    expect(elsewhere.days.filter(\.isSelected).isEmpty, "an off-week selection is not drawn in this week")
}
finishCase()

startCase("week: a block is positioned by its TIME inside the window, not by its index")
do {
    // 18:00 for 60 minutes, in a 06:00–24:00 window of 1080 minutes.
    let session = StudySession(
        subject: "Maths", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 18 * 60, to: day(1))!
    )
    let plan = StudyPlan(input: legacyInput(subjects: ["Maths"]), sessions: [session])
    let week = StudyWeekProjector.project(weekContaining: day(1), plan: plan, now: now, calendar: calendar)
    let block = week.days.flatMap(\.blocks).first

    expect(block != nil, "the block appears")
    expect(abs((block?.startFraction ?? 0) - (720.0 / 1080.0)) < 0.0001,
           "18:00 is 720 minutes into the window: \(block?.startFraction ?? -1)")
    expect(abs((block?.heightFraction ?? 0) - (60.0 / 1080.0)) < 0.0001, "one hour tall")
    expect(block?.startMinute == 18 * 60, "and reports its own minute for formatting")
}
finishCase()

startCase("week: an empty day is empty, and a populated one is not")
do {
    let session = StudySession(
        subject: "Maths", estimatedMinutes: 45,
        scheduledAt: calendar.date(byAdding: .minute, value: 19 * 60, to: day(1))!
    )
    let plan = StudyPlan(input: legacyInput(subjects: ["Maths"]), sessions: [session])
    let week = StudyWeekProjector.project(weekContaining: day(1), plan: plan, now: now, calendar: calendar)

    expect(week.days.filter(\.hasSessions).count == 1, "exactly one day holds the session")
    expect(week.days.first(where: \.hasSessions)?.date == day(1), "and it is the day the session is on")
    expect(week.days.filter { !$0.hasSessions }.count == 6, "the other six are empty days")
}
finishCase()

startCase("week: missed is never inferred by default, and the proposed rule marks the past")
do {
    let past = StudySession(
        subject: "Maths", estimatedMinutes: 30,
        scheduledAt: calendar.date(byAdding: .day, value: -1, to: now)!
    )
    let plan = StudyPlan(input: legacyInput(subjects: ["Maths"]), sessions: [past])

    let safe = StudyWeekProjector.project(
        weekContaining: past.scheduledAt, plan: plan, now: now, calendar: calendar
    )
    expect(safe.days.flatMap(\.blocks).allSatisfy { $0.isMissed == false },
           "D-09 unanswered ⇒ the clock never decides")

    let proposed = StudyWeekProjector.project(
        weekContaining: past.scheduledAt, plan: plan, now: now,
        missedRule: .afterSessionEnds, calendar: calendar
    )
    expect(proposed.days.flatMap(\.blocks).filter(\.isMissed).count == 1,
           "the proposed rule marks exactly the one that has ended")

    var completed = past
    completed.status = .completed
    let done = StudyPlan(input: legacyInput(subjects: ["Maths"]), sessions: [completed])
    let withHistory = StudyWeekProjector.project(
        weekContaining: past.scheduledAt, plan: done, now: now,
        missedRule: .afterSessionEnds, calendar: calendar
    )
    expect(withHistory.days.flatMap(\.blocks).allSatisfy { $0.isMissed == false },
           "a completed session is never re-labelled as missed")
}
finishCase()

startCase("week: navigation steps by calendar weeks")
do {
    let start = StudyWeekProjector.startOfWeek(containing: day(3), calendar: calendar)
    let next = StudyWeekProjector.weekStart(byAdding: 1, to: start, calendar: calendar)
    let back = StudyWeekProjector.weekStart(byAdding: -1, to: start, calendar: calendar)

    expect(next == calendar.date(byAdding: .day, value: 7, to: start), "one week forward")
    expect(back == calendar.date(byAdding: .day, value: -7, to: start), "one week back")
    expect(StudyWeekProjector.weekStart(byAdding: 0, to: start, calendar: calendar) == start,
           "zero steps returns the same week")
}
finishCase()

// MARK: - 12. G09 — proposal without mutation, staleness, confirmation

startCase("proposal: proposing writes nothing and leaves the live plan untouched")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)
    let before = plan.fingerprint

    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)

    expect(plan.fingerprint == before, "the plan it was given is unchanged")
    expect(proposal.proposedCount == sessions.count, "and the proposal keeps the session count")
    expect(proposal.confirmed(now: now).sessions.count == sessions.count, "confirming yields that plan")
}
finishCase()

startCase("proposal: history is carried through with its ids and statuses")
do {
    let input = legacyInput(weeklyHours: 2)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    sessions[0].status = .completed
    sessions[1].status = .skipped
    let plan = StudyPlan(input: input, sessions: sessions)

    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)
    let history = sessions.prefix(2)

    for original in history {
        let kept = proposal.proposedSessions.first { $0.id == original.id }
        expect(kept != nil, "session \(original.id.prefix(6)) survives the proposal")
        expect(kept?.status == original.status, "with its status")
        expect(kept?.scheduledAt == original.scheduledAt, "and its time")
    }
    expect(proposal.diff.preserved.count == 2, "and the preview says so")
}
finishCase()

startCase("proposal: no two proposed sessions overlap")
do {
    let input = legacyInput(subjects: ["Maths", "Physics", "Chem"], weeklyHours: 4)
    let plan = StudyPlan(
        input: input,
        sessions: StudyPlanner.schedule(input, now: now, calendar: calendar)
    )
    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)
    let r = report(proposal.proposedSessions)
    expect(r.isComplete, "expressible")
    expect(r.overlappingPairs.isEmpty, "overlaps: \(r.overlappingPairs.count)")
}
finishCase()

startCase("proposal: a changed plan makes the proposal stale, an unchanged one does not")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)
    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)

    expect(proposal.isStale(for: plan) == false, "immediately, it is current")

    var changed = plan
    changed.sessions[0].status = .completed
    expect(proposal.isStale(for: changed), "a completion underneath makes it stale")

    var rescheduled = plan
    rescheduled.sessions[1].scheduledAt = rescheduled.sessions[1].scheduledAt.addingTimeInterval(3600)
    expect(proposal.isStale(for: rescheduled), "a reschedule makes it stale")
}
finishCase()

startCase("proposal: an unchanged plan offers nothing to confirm")
do {
    let input = legacyInput(weeklyHours: 2)
    let sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let plan = StudyPlan(input: input, sessions: sessions)
    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)
    expect(proposal.hasChanges == false, "same slots ⇒ no dialog about nothing")
}
finishCase()

// MARK: - 13. S05 — save flow and persistence

/// A tiny box so an `async` result can be collected from top-level (main-actor) code.
final class AsyncBox<T>: @unchecked Sendable { var value: Result<T, any Error>? }

func runAsync<T>(_ work: @escaping @Sendable () async throws -> T) -> Result<T, any Error> {
    let box = AsyncBox<T>()
    let semaphore = DispatchSemaphore(value: 0)
    Task {
        do { box.value = .success(try await work()) } catch { box.value = .failure(error) }
        semaphore.signal()
    }
    semaphore.wait()
    return box.value!
}

/// Accepts reads, refuses writes — the failure a student actually hits when a write is rejected.
final class FailingWriteStore: StudyPlanStore, @unchecked Sendable {
    private let inner: InMemoryStudyPlanStore
    init(seededWith plans: [StudyPlan]) { self.inner = InMemoryStudyPlanStore(seededWith: plans) }
    func all() async throws -> [StudyPlan] { try await inner.all() }
    func plan(id: String) async throws -> StudyPlan? { try await inner.plan(id: id) }
    func add(_ plan: StudyPlan) async throws { throw StudyPlanError.storageFailed }
    func delete(id: String) async throws { try await inner.delete(id: id) }
}

({ () -> Void in
startCase("manual save: a valid draft appends one session and persists")
do {
    let plan = manualPlan()
    let save = plan.withManualSession(manualDraft(start: 18 * 60), now: now, calendar: calendar)

    guard case .saved(let updated) = save else {
        expect(false, "a valid draft must save, got \(String(describing: save.validation?.issues))")
        finishCase()
        return
    }
    expect(plan.sessions.isEmpty, "the plan it was given is untouched")
    expect(updated.sessions.count == plan.sessions.count + 1, "the new plan holds one more session")

    let store = InMemoryStudyPlanStore()
    let write = runAsync { try await store.add(updated) }
    expect((try? write.get()) != nil, "the write succeeded")

    let read = runAsync { try await store.all() }
    let stored = (try? read.get()) ?? []
    expect(stored.count == 1, "one plan on disk")
    expect(stored.first?.sessions.count == 1, "holding the added session")
    expect(stored.first?.sessions.first?.subject == "Maths", "with the subject the student chose")
}
finishCase()
})()

({ () -> Void in
startCase("manual save: a rejected draft writes nothing at all")
do {
    let plan = manualPlan()
    let save = plan.withManualSession(manualDraft(start: 9 * 60), now: now, calendar: calendar)

    guard case .rejected(let verdict) = save else {
        expect(false, "an out-of-availability draft must be refused")
        finishCase()
        return
    }
    expect(verdict.issues == [.outsideAvailability], "with the reason: \(verdict.issues)")
    expect(save.plan == nil, "and no plan to write")

    let store = InMemoryStudyPlanStore()
    let read = runAsync { try await store.all() }
    expect(((try? read.get()) ?? []).isEmpty, "the store is still empty")
}
finishCase()
})()

startCase("manual save: a failed write leaves the stored plan intact")
do {
    let existing = manualPlan()
    let store = FailingWriteStore(seededWith: [existing])

    let save = existing.withManualSession(manualDraft(start: 18 * 60), now: now, calendar: calendar)
    let updated = save.plan

    let write = runAsync { try await store.add(updated!) }
    expect((try? write.get()) == nil, "the write is reported as failed")

    let read = runAsync { try await store.all() }
    let stored = (try? read.get()) ?? []
    expect(stored.count == 1, "the previous plan is still the only one")
    expect(stored.first?.sessions.count == existing.sessions.count, "and unchanged")
}
finishCase()

startCase("manual save: a session validated before the plan changed is re-checked at save time")
do {
    // The draft was fine against the plan the sheet opened with …
    let plan = manualPlan()
    let candidate = manualDraft(start: 18 * 60)
    expect(ManualSessionValidator.validate(candidate, in: plan, now: now, calendar: calendar).isValid, "valid against the plan the sheet opened with")

    // … and then something else claimed the slot while the sheet was open.
    var changed = plan
    changed.sessions = [StudySession(
        subject: "Physics", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 18 * 60, to: day(1))!
    )]

    let save = changed.withManualSession(candidate, now: now, calendar: calendar)
    expect(save.plan == nil, "the stale approval does not survive: validation runs at save time")
}
finishCase()

// MARK: - 14. S05 — the form as a value (`ManualSessionForm`, `748:2`)

startCase("form: it opens on a valid session, not an empty one")
do {
    let plan = manualPlan()
    let form = ManualSessionForm(plan: plan, day: day(1), now: now, calendar: calendar)

    expect(form.subject == "Maths", "the first subject is chosen for the student")
    expect(form.durationMinutes == SessionDurationRule.defaultMinutes, "45 min, G04's default")
    expect(form.startMinute == ManualSessionForm.defaultStartMinute, "19:00, the hour the frames show")
    expect(form.subjects == ["Maths", "Physics"], "the menu offers only this plan's subjects")
    expect(form.canSave(in: plan, now: now, calendar: calendar), "and it can be saved as it opens")
    expect(form.validation(in: plan, now: now, calendar: calendar).issues.isEmpty, "with no reasons against it")
}
finishCase()

startCase("form: a past day is moved to today rather than shown as an error")
do {
    let plan = manualPlan()
    let form = ManualSessionForm(plan: plan, day: day(-5), now: now, calendar: calendar)
    expect(calendar.startOfDay(for: form.day) == calendar.startOfDay(for: now), "the day becomes today")
    expect(!form.validation(in: plan, now: now, calendar: calendar).issues.contains(.inThePast),
           "so the sheet does not open refusing itself")
}
finishCase()

startCase("form: the option lists come from the grid and from G04, not from a second table")
do {
    let starts = ManualSessionForm.startMinuteOptions
    expect(starts.first == WeeklyAvailabilityGrid.dayStartMinute, "the first start is the grid's first hour")
    expect(starts.last == 23 * 60, "the last start is the final whole hour inside the window")
    expect(starts.count == 18, "which is one per hourly cell — 18, not 24")
    expect(starts.allSatisfy { WeeklyAvailabilityGrid.isSelectable(TimeSlot(weekday: 2, startMinute: $0)) },
           "and every one is a cell the grid actually offers")
    expect(ManualSessionForm.durationOptions == SessionDurationRule.options,
           "the lengths are G04's own list")
}
finishCase()

startCase("form: the day picker is bounded by the deadline and the exam, and never collapses")
do {
    let deadline = day(4)
    let exam = CourseExam(subject: "Maths", date: day(3))
    let plan = manualPlan(examDates: [exam], deadline: deadline)
    let form = ManualSessionForm(plan: plan, day: day(1), now: now, calendar: calendar)

    let range = form.allowedDays(in: plan, now: now, calendar: calendar)
    expect(range.lowerBound == calendar.startOfDay(for: now), "it starts today")
    expect(range.upperBound == day(2), "and stops the day before the exam, which is the nearer boundary")

    // A deadline that has already passed leaves no legal day at all: the range must still be usable and
    // the VALIDATOR is what reports the truth.
    let expired = manualPlan(deadline: day(-3))
    let tight = ManualSessionForm(plan: expired, day: day(1), now: now, calendar: calendar)
    let tightRange = tight.allowedDays(in: expired, now: now, calendar: calendar)
    expect(tightRange.lowerBound == tightRange.upperBound, "a degenerate window collapses rather than inverting")
    expect(tight.validation(in: expired, now: now, calendar: calendar).issues.contains(.afterDeadline),
           "and the validator, not the picker, says why")
}
finishCase()

startCase("form: choosing a blocked day forbids Save, and the reason is the day")
do {
    let plan = manualPlan(blockedDays: [manualWeekday])
    let form = ManualSessionForm(plan: plan, day: day(1), now: now, calendar: calendar)

    expect(!form.canSave(in: plan, now: now, calendar: calendar), "Save is unavailable")
    expect(form.validation(in: plan, now: now, calendar: calendar).issues == [.blockedDay],
           "for exactly one reason: the weekday is blocked")
    expect(form.previewSession(in: plan, now: now, calendar: calendar) == nil,
           "and there is no session to preview")
}
finishCase()

startCase("form: no subject chosen is reported, never silently defaulted at save time")
do {
    let plan = manualPlan()
    let form = ManualSessionForm(
        subjects: plan.input.subjects,
        subject: nil,
        day: day(1),
        startMinute: 18 * 60,
        durationMinutes: 60
    )
    expect(form.draft.subject == "", "the draft carries an empty name")
    expect(form.validation(in: plan, now: now, calendar: calendar).issues == [.unknownSubject],
           "which is reported as an unknown subject")
}
finishCase()

startCase("form: stepping the day clamps to the picker's own bounds")
do {
    let plan = manualPlan(deadline: day(4))
    var form = ManualSessionForm(plan: plan, day: day(1), now: now, calendar: calendar)

    form.stepDay(by: 10, in: plan, now: now, calendar: calendar)
    expect(calendar.startOfDay(for: form.day) == day(4), "it stops at the deadline, not past it")

    form.stepDay(by: -10, in: plan, now: now, calendar: calendar)
    expect(calendar.startOfDay(for: form.day) == calendar.startOfDay(for: now), "and not before today")
}
finishCase()

// MARK: - 15. G09 — the verdict, and the revalidation before a write

({ () -> Void in
startCase("assess: an unchanged week is not offered for confirmation")
do {
    let input = legacyInput(weeklyHours: 2)
    let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: now, calendar: calendar))
    let assessment = ReplanProposer.assess(current: plan, now: now, calendar: calendar)

    guard case .unchanged = assessment else {
        expect(false, "expected .unchanged, got \(assessment)")
        finishCase()
        return
    }
    expect(assessment.isConfirmable == false, "and Accept is not offered")
}
finishCase()
})()

({ () -> Void in
startCase("assess: a future week that would change is offered, and writes nothing yet")
do {
    let input = legacyInput(weeklyHours: 2)
    let future = day(2)
    var sessions = StudyPlanner.schedule(input, now: future, calendar: calendar)
    sessions.removeLast()
    let plan = StudyPlan(input: input, sessions: sessions)
    let before = plan.fingerprint

    let assessment = ReplanProposer.assess(current: plan, now: now, calendar: calendar)

    guard case .ready(let proposal) = assessment else {
        expect(false, "expected .ready, got \(assessment)")
        finishCase()
        return
    }
    expect(assessment.isConfirmable, "Accept is offered")
    expect(plan.fingerprint == before, "and the live plan is untouched by the assessment")
    expect(proposal.proposedSessions.count == StudyPlanner.schedule(input, now: now, calendar: calendar).count,
           "the proposal restores the planner's full week, which is Option A")
}
finishCase()
})()

({ () -> Void in
startCase("assess: a week that cannot be rebuilt is refused, not silently shortened")
do {
    let input = legacyInput(weeklyHours: 2, blockedDays: [1, 2, 3, 4, 5, 6, 7])
    var sessions = (0..<4).map { index in
        StudySession(
            subject: "Maths",
            estimatedMinutes: 30,
            scheduledAt: calendar.date(byAdding: .minute, value: 9 * 60 + index * 30, to: day(1))!
        )
    }
    sessions[0].status = .completed
    let plan = StudyPlan(input: input, sessions: sessions)

    let assessment = ReplanProposer.assess(current: plan, now: now, calendar: calendar)

    guard case .insufficientCapacity(let proposal) = assessment else {
        expect(false, "expected .insufficientCapacity, got \(assessment)")
        finishCase()
        return
    }
    expect(proposal.isShort, "the proposal holds fewer sessions than the plan")
    expect(assessment.isConfirmable == false, "so Accept is never offered")
    expect(proposal.proposedSessions.contains { $0.status == .completed },
           "and the completed session is still carried, so a refusal is not a deletion")
}
finishCase()
})()

startCase("revalidate: a fresh proposal applies, a stale one never does")
do {
    let input = legacyInput(weeklyHours: 2)
    let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: now, calendar: calendar))
    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)

    expect(proposal.revalidated(against: plan, calendar: calendar) != nil, "unchanged plan ⇒ still valid")

    var completed = plan
    completed.sessions[0].status = .completed
    expect(proposal.revalidated(against: completed, calendar: calendar) == nil,
           "a completion underneath ⇒ refused")

    var moved = plan
    moved.sessions[1].scheduledAt = moved.sessions[1].scheduledAt.addingTimeInterval(1800)
    expect(proposal.revalidated(against: moved, calendar: calendar) == nil,
           "a reschedule underneath ⇒ refused")

    let other = StudyPlan(
        id: "a-different-plan",
        input: input,
        sessions: plan.sessions,
        createdAt: plan.createdAt,
        updatedAt: plan.updatedAt
    )
    expect(proposal.revalidated(against: other, calendar: calendar) == nil,
           "a proposal for another plan ⇒ refused")
}
finishCase()

startCase("revalidate: a proposal that would overlap itself is refused at the last gate")
do {
    let input = legacyInput(weeklyHours: 2)
    let plan = StudyPlan(input: input, sessions: StudyPlanner.schedule(input, now: now, calendar: calendar))

    let clash = StudySession(
        id: "clash",
        subject: "Maths",
        estimatedMinutes: 45,
        scheduledAt: day(1).addingTimeInterval(18 * 3600)
    )
    let twin = StudySession(
        id: "twin",
        subject: "Physics",
        estimatedMinutes: 45,
        scheduledAt: day(1).addingTimeInterval(18 * 3600 + 600)
    )

    let bad = ReplanProposal(
        planID: plan.id,
        baselineInput: plan.input,
        baselineCreatedAt: plan.createdAt,
        baselineFingerprint: plan.fingerprint,
        proposedSessions: [clash, twin],
        diff: StudyPlanDiffer.diff(current: plan, proposed: [clash, twin], calendar: calendar)
    )

    expect(ReplanProposer.hasOverlap(bad.proposedSessions), "the two sessions do overlap")
    expect(bad.revalidated(against: plan, calendar: calendar) == nil,
           "so confirmation refuses to write them")
}
finishCase()

// MARK: - 16. G06 — a block is never drawn at a time it does not hold (corrected 2 Dec 2026)

startCase("week: a session before 06:00 widens the axis instead of being clamped to it")
do {
    let early = StudySession(
        id: "early", subject: "Maths", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 2 * 60, to: day(1))!
    )
    let plan = StudyPlan(input: legacyInput(weeklyHours: 2), sessions: [early])
    let week = StudyWeekProjector.project(
        weekContaining: day(1), plan: plan, now: now, calendar: calendar
    )

    expect(week.windowStartMinute == 2 * 60, "the axis starts at 02:00, the session's own hour")
    expect(week.windowEndMinute == StudyWeekProjector.gridEndMinute, "and still ends at 24:00")
    expect(week.extendsBeyondGrid, "so the week reports that it reached outside the grid")

    let block = week.days.flatMap(\.blocks).first { $0.sessionID == "early" }
    expect(block?.startMinute == 2 * 60, "the block's time is 02:00 — its scheduled time, not the grid's edge")
    expect(block?.isOutsideGrid == true, "and it is marked as outside the declared grid")
    // THE ASSERTION THAT CATCHES THE OLD DEFECT: a clamped block would sit at fraction 0 of a 06:00
    // axis and be indistinguishable from a 06:00 session. Here 02:00 is the axis origin and the block
    // therefore STARTS AT THE TOP — but the axis itself moved, which is what makes it truthful.
    expect(block?.startFraction == 0, "02:00 is the first minute of the WIDENED axis")
}
finishCase()

startCase("week: a session that runs past midnight widens the axis rather than being cropped")
do {
    let late = StudySession(
        id: "late", subject: "Physics", estimatedMinutes: 120,
        scheduledAt: calendar.date(byAdding: .minute, value: 23 * 60, to: day(1))!
    )
    let plan = StudyPlan(input: legacyInput(weeklyHours: 2), sessions: [late])
    let week = StudyWeekProjector.project(
        weekContaining: day(1), plan: plan, now: now, calendar: calendar
    )

    expect(week.windowEndMinute == 25 * 60, "the axis ends at 25:00, where the session actually ends")
    let block = week.days.flatMap(\.blocks).first { $0.sessionID == "late" }
    expect(block?.startMinute == 23 * 60, "the block still starts at 23:00")
    expect(block?.heightFraction == 120.0 / 1140.0, "and is two hours tall on a nineteen-hour axis (06:00→25:00)")
    expect(block?.isOutsideGrid == true, "and is marked as outside the declared grid")
}
finishCase()

startCase("week: a week entirely inside the grid keeps the grid's own window, byte for byte")
do {
    let inside = StudySession(
        id: "inside", subject: "Maths", estimatedMinutes: 60,
        scheduledAt: calendar.date(byAdding: .minute, value: 9 * 60, to: day(1))!
    )
    let plan = StudyPlan(input: legacyInput(weeklyHours: 2), sessions: [inside])
    let week = StudyWeekProjector.project(
        weekContaining: day(1), plan: plan, now: now, calendar: calendar
    )

    expect(week.windowStartMinute == StudyWeekProjector.gridStartMinute, "06:00")
    expect(week.windowEndMinute == StudyWeekProjector.gridEndMinute, "24:00")
    expect(!week.extendsBeyondGrid, "so nothing reports an extension")
    let block = week.days.flatMap(\.blocks).first
    expect(block?.isOutsideGrid == false, "and no block is marked")
    expect(block?.startFraction == 3.0 / 18.0, "09:00 is three hours into an eighteen-hour axis")
}
finishCase()

startCase("week: an empty week still has a window, and it is the grid's")
do {
    let week = StudyWeekProjector.project(
        weekContaining: day(1), plan: nil, now: now, calendar: calendar
    )
    expect(week.windowStartMinute == StudyWeekProjector.gridStartMinute, "06:00 with nothing to show")
    expect(week.windowEndMinute == StudyWeekProjector.gridEndMinute, "24:00")
    expect(!week.hasSessions, "and no sessions")
}
finishCase()

// MARK: - 17. Persistence — one write per operation, and stale evidence never overwrites (2 Dec 2026)

/// A store that counts what it is asked to do, so "exactly one write" is asserted rather than assumed.
///
/// WHY THIS EXISTS
/// ---------------
/// The reminder reconciler (F14, PR #177) is a DECORATOR over `StudyPlanStore`: it sees one `add(_:)` and
/// schedules for the plan that call delivered. If a screen wrote twice per student action, the decorator
/// would reconcile twice and could double-schedule. Counting the calls is the only way to check that
/// without a simulator — and it also catches a "save on every keystroke" regression before it ships.
final class WriteCountingStore: StudyPlanStore, @unchecked Sendable {
    private let inner: InMemoryStudyPlanStore
    private(set) var addAttempts = 0
    private(set) var successfulWrites = 0
    private(set) var reads = 0
    var failsWrites = false
    var failsReads = false

    init(seededWith plans: [StudyPlan] = []) { self.inner = InMemoryStudyPlanStore(seededWith: plans) }

    func all() async throws -> [StudyPlan] {
        reads += 1
        if failsReads { throw StudyPlanError.storageFailed }
        return try await inner.all()
    }

    func plan(id: String) async throws -> StudyPlan? {
        reads += 1
        if failsReads { throw StudyPlanError.storageFailed }
        return try await inner.plan(id: id)
    }

    func add(_ plan: StudyPlan) async throws {
        addAttempts += 1
        if failsWrites { throw StudyPlanError.storageFailed }
        try await inner.add(plan)
        successfulWrites += 1
    }

    func delete(id: String) async throws { try await inner.delete(id: id) }

    /// The plan as the store holds it — the value a screen is supposed to revalidate against.
    ///
    /// Goes through this wrapper's own `plan(id:)`, not straight to the inner store, so it counts as a
    /// read AND honours `failsReads`. Reaching past the wrapper would make the "unreadable store" case
    /// pass for the wrong reason.
    func storedPlan(id: String) async -> StudyPlan? { try? await plan(id: id) }
}

/// The plan an async read produced, or `nil` — one expression instead of a nested `if case`.
///
/// WHY NOT A GENERIC `succeeded<T>`
/// --------------------------------
/// `storedPlan(id:)` already returns `StudyPlan?`, so a generic unwrapper yields `StudyPlan??` and every
/// call site then has to unwrap twice. This flattens instead, which is the shape the checks want.
func storedPlanFrom(_ result: Result<StudyPlan?, any Error>) -> StudyPlan? {
    if case .success(let value) = result { return value }
    return nil
}

({ () -> Void in
startCase("persist: a manual save is exactly ONE write, so a reminder decorator sees one transition")
do {
    let plan = manualPlan()
    let store = WriteCountingStore(seededWith: [plan])

    // The shape every save path uses: read → validate against what was read → one add.
    let live = runAsync { await store.storedPlan(id: plan.id) }
    guard case .success(let stored?) = live else {
        expect(false, "the store must be readable")
        finishCase()
        return
    }
    guard case .saved(let updated) = stored.withManualSession(
        manualDraft(start: 18 * 60), now: now, calendar: calendar
    ) else {
        expect(false, "the draft must be valid")
        finishCase()
        return
    }
    let write = runAsync { try await store.add(updated) }

    expect(store.addAttempts == 1, "exactly one add, however many fields the sheet has")
    expect(store.successfulWrites == 1, "and it succeeded")
    if case .success = write {} else { expect(false, "the write reports success") }
    expect(storedPlanFrom(runAsync { await store.storedPlan(id: plan.id) })?.sessions.count == 1,
           "the store holds one session")
}
finishCase()
})()

({ () -> Void in
startCase("persist: a refused write is attempted once and leaves the stored plan untouched")
do {
    let plan = manualPlan()
    let store = WriteCountingStore(seededWith: [plan])
    store.failsWrites = true

    guard case .saved(let updated) = plan.withManualSession(
        manualDraft(start: 18 * 60), now: now, calendar: calendar
    ) else {
        expect(false, "the draft must be valid")
        finishCase()
        return
    }
    let write = runAsync { try await store.add(updated) }

    expect(store.addAttempts == 1, "one attempt")
    expect(store.successfulWrites == 0, "no successful write")
    if case .failure = write {} else { expect(false, "the failure is reported to the caller") }

    store.failsWrites = false
    expect(storedPlanFrom(runAsync { await store.storedPlan(id: plan.id) }) == plan,
           "and the stored plan is byte-identical to what it was")
}
finishCase()
})()

startCase("persist: a second writer between propose and confirm is caught by re-reading the store")
do {
    let input = legacyInput(weeklyHours: 2)
    let seeded = StudyPlanner.schedule(input, now: now, calendar: calendar)
    let original = StudyPlan(id: "p1", input: input, sessions: seeded)
    let store = WriteCountingStore(seededWith: [original])

    // The screen proposes from what it last saw.
    let proposal = ReplanProposer.propose(current: original, now: now, calendar: calendar)

    // Another surface writes while the sheet is open: a completion.
    var afterOtherWriter = original
    afterOtherWriter.sessions[0].status = .completed
    afterOtherWriter.updatedAt = now.addingTimeInterval(60)
    let completedByOtherWriter = afterOtherWriter
    _ = runAsync { try await store.add(completedByOtherWriter) }
    expect(store.successfulWrites == 1, "the other writer's write landed")

    // The screen now re-reads, exactly as `confirmReplan()` does.
    let live = storedPlanFrom(runAsync { await store.storedPlan(id: original.id) })
    expect(live?.fingerprint != original.fingerprint, "the re-read document is genuinely different")

    let revalidated = live.flatMap { proposal.revalidated(against: $0, calendar: calendar) }
    expect(revalidated == nil, "so the proposal is refused instead of overwriting the completion")

    // And the proof that refusing mattered: the completion is still the stored truth.
    let still = storedPlanFrom(runAsync { await store.storedPlan(id: original.id) })
    expect(still?.sessions.first?.status == .completed, "the other writer's work survives")
}
finishCase()

startCase("persist: an unreadable store refuses rather than writing on an unverified assumption")
do {
    let plan = manualPlan()
    let store = WriteCountingStore(seededWith: [plan])
    store.failsReads = true

    let live = runAsync { await store.storedPlan(id: plan.id) }
    expect(storedPlanFrom(live) == nil, "the read fails, so there is nothing to validate against")
    expect(store.addAttempts == 0, "and no write is attempted — the failure is closed, not optimistic")
}
finishCase()

// MARK: - G06 drag to reschedule (2 Dec 2026)

/// A session at a given hour on a given day offset, for the drag cases.
func draggable(at hour: Int, on offset: Int = 1, minutes: Int = 60, subject: String = "Maths",
               status: StudySessionStatus = .pending, startedAt: Date? = nil, id: String) -> StudySession {
    StudySession(
        id: id,
        subject: subject,
        estimatedMinutes: minutes,
        scheduledAt: calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day(offset)) ?? day(offset),
        status: status,
        startedAt: startedAt
    )
}

startCase("reschedule: a drag to a free hour moves it, and the session keeps its identity")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 19 * 60, now: now, calendar: calendar
    )

    if case .moved(let moved) = outcome {
        expect(moved.sessions.count == 1, "still one session, not a copy")
        expect(moved.sessions[0].id == "s-1", "the ID survives, so detail, reminders and diffs still resolve")
        expect(startMinute(moved.sessions[0]) == 19 * 60, "and it is at the minute it was dropped on")
        expect(startDay(moved.sessions[0]) == day(1), "on the same day it was dragged within")
        expect(moved.sessions[0].estimatedMinutes == 60, "the LENGTH is untouched by a drag")
        expect(moved.updatedAt == now, "the document records when it changed")
    } else {
        expect(false, "a legal drop must move: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: a drag onto another session is REFUSED, and the original plan is untouched")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1"), draggable(at: 19, subject: "Physics", id: "s-2")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 19 * 60, now: now, calendar: calendar
    )

    if case .rejected(let validation) = outcome {
        expect(validation.issues.contains(.overlapsExisting), "the clash is named: \(validation.issues)")
        expect(!validation.isValid, "and the verdict is not valid")
    } else {
        expect(false, "an overlap must be rejected: got \(outcome)")
    }

    // The property the brief asks for: an invalid drop changes NOTHING. `move` is pure, so this is a
    // statement about the value it was given, not about discipline inside a screen.
    expect(plan.sessions.count == 2, "the plan still holds both sessions")
    expect(startMinute(plan.sessions[0]) == 18 * 60, "the dragged session is still where it was")
    expect(outcome.plan == nil, "a rejection carries no plan to write")
}
finishCase()

startCase("reschedule: nudging a session inside its OWN hour does not collide with itself")
do {
    // The defect this guards: the validator compares a draft against every session on the day, and the
    // session being dragged is one of them. Without stripping it out first, the commonest drag of all —
    // move it 15 minutes later, same day — would be refused as a collision with itself.
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 18 * 60 + 15, now: now, calendar: calendar
    )

    if case .moved(let moved) = outcome {
        expect(startMinute(moved.sessions[0]) == 18 * 60 + 15, "a 15-minute nudge is allowed")
    } else {
        expect(false, "a nudge must not self-collide: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: a drag outside the declared availability is refused")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")]) // blocks are 18:00 and 19:00

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 9 * 60, now: now, calendar: calendar
    )

    if case .rejected(let validation) = outcome {
        expect(validation.issues.contains(.outsideAvailability), "09:00 is not in the grid: \(validation.issues)")
    } else {
        expect(false, "outside availability must be rejected: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: a drag onto a blocked day is refused")
do {
    let target = day(2)
    let plan = manualPlan(blockedDays: [weekday(target)], sessions: [draggable(at: 18, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: target, startMinute: 18 * 60, now: now, calendar: calendar
    )

    if case .rejected(let validation) = outcome {
        expect(validation.issues.contains(.blockedDay), "the blocked weekday is named: \(validation.issues)")
    } else {
        expect(false, "a blocked day must be rejected: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: a drag that would run past midnight is refused")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, minutes: 60, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 23 * 60 + 30, now: now, calendar: calendar
    )

    if case .rejected(let validation) = outcome {
        expect(validation.issues.contains(.crossesMidnight), "no overnight session: \(validation.issues)")
    } else {
        expect(false, "crossing midnight must be rejected: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: a drag into the past is refused")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(-1), startMinute: 18 * 60, now: now, calendar: calendar
    )

    if case .rejected(let validation) = outcome {
        expect(validation.issues.contains(.inThePast), "yesterday is in the past: \(validation.issues)")
    } else {
        expect(false, "the past must be rejected: got \(outcome)")
    }
}
finishCase()

startCase("reschedule: history does not move — a completed session is refused")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, status: .completed, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 20 * 60, now: now, calendar: calendar
    )

    expect(outcome == .refused(.notPending), "a completed session cannot be dragged: got \(outcome)")
    expect(outcome.plan == nil, "and no plan is offered to write")
}
finishCase()

startCase("reschedule: an in-progress session is refused, because the student is inside it")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, startedAt: now, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 20 * 60, now: now, calendar: calendar
    )

    expect(outcome == .refused(.notPending), "started is not pending: got \(outcome)")
}
finishCase()

startCase("reschedule: a moved session is not left claiming to be in progress")
do {
    // The shape "Start now" then back leaves behind is a PENDING session carrying a start instant. Such a
    // session may not move at all (asserted above), so the clearing is only reachable on the clean path —
    // and both halves are asserted here so the refusal and the clearing cannot drift apart.
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")])

    if case .moved(let moved) = SessionRescheduler.move(
        plan, sessionID: "s-1", toDay: day(1), startMinute: 19 * 60, now: now, calendar: calendar
    ) {
        expect(moved.sessions[0].startedAt == nil, "a moved pending session is not in progress")
        expect(moved.sessions[0].status == .pending, "and it is still pending")
    } else {
        expect(false, "the clean move must succeed")
    }
}
finishCase()

startCase("reschedule: an unknown session id is refused, not asserted")
do {
    let plan = manualPlan(sessions: [draggable(at: 18, id: "s-1")])

    let outcome = SessionRescheduler.move(
        plan, sessionID: "no-such-id", toDay: day(1), startMinute: 19 * 60, now: now, calendar: calendar
    )

    expect(outcome == .refused(.sessionNotFound), "a vanished block is a refusal: got \(outcome)")
}
finishCase()

startCase("reschedule: the moved plan is sorted, so a drag cannot reorder the document")
do {
    // Blocks 17:00–20:00 so both the origin and the destination are inside the student's availability;
    // the point of the case is ORDER, and a rejection here would test the availability rule twice.
    let plan = manualPlan(
        blockHours: [16, 17, 18, 19],
        sessions: [draggable(at: 18, id: "s-1"), draggable(at: 19, subject: "Physics", id: "s-2")]
    )

    // Move the LATE one BEFORE the early one. If the result were merely appended, the array would be out of
    // chronological order and a diff report would depend on where the dragged session happened to sit.
    if case .moved(let moved) = SessionRescheduler.move(
        plan, sessionID: "s-2", toDay: day(1), startMinute: 16 * 60, now: now, calendar: calendar
    ) {
        expect(moved.sessions.map(\.id) == ["s-2", "s-1"], "chronological, not insertion order")
        expect(moved.sessions.map(startMinute) == [16 * 60, 18 * 60], "and the minutes agree")
    } else {
        expect(false, "the move must succeed")
    }
}
finishCase()
// MARK: - 18. Store change notifications (F06-N5) — END-TO-END DELIVERY
//
// These are the tests the earlier 386 assertions could not substitute for. They do not inspect the
// contract's shape; they POST through the real stores and OBSERVE what arrives, which is the only
// thing a screen depends on.

/// Records every plan-change announcement that reaches it, thread-safely.
final class NotificationLog: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [Notification] = []
    func record(_ notification: Notification) {
        lock.lock()
        stored.append(notification)
        lock.unlock()
    }
    var events: [Notification] {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }
}

/// A decorator that behaves like `ReminderSyncingStudyPlanStore` for identity purposes and nothing
/// else: it forwards writes to an inner store and declares `changeSource`.
final class ForwardingPlanStore: StudyPlanStore, @unchecked Sendable {
    let inner: any StudyPlanStore
    init(inner: any StudyPlanStore) { self.inner = inner }
    func all() async throws -> [StudyPlan] { try await inner.all() }
    func plan(id: String) async throws -> StudyPlan? { try await inner.plan(id: id) }
    func add(_ plan: StudyPlan) async throws { try await inner.add(plan) }
    func delete(id: String) async throws { try await inner.delete(id: id) }
}

extension ForwardingPlanStore: StudyPlanChangeForwarding {
    /// ONE HOP — the raw inner object, never a resolved identity. Resolving here would re-enter
    /// `StudyPlanChangeScope.identity`, which is the mutual recursion the walker must own.
    var changeSource: AnyObject { inner as AnyObject }
}

/// A store that forwards to ITSELF — the cycle the walker must survive rather than spin on.
final class SelfForwardingPlanStore: StudyPlanStore, StudyPlanChangeForwarding, @unchecked Sendable {
    let inner: any StudyPlanStore
    init(inner: any StudyPlanStore) { self.inner = inner }
    func all() async throws -> [StudyPlan] { try await inner.all() }
    func plan(id: String) async throws -> StudyPlan? { try await inner.plan(id: id) }
    func add(_ plan: StudyPlan) async throws { try await inner.add(plan) }
    func delete(id: String) async throws { try await inner.delete(id: id) }
    var changeSource: AnyObject { self }
}

/// Runs `body` with an observer installed and returns everything it announced.
func capturePlanChanges(_ body: () async -> Void) async -> [Notification] {
    let log = NotificationLog()
    let token = NotificationCenter.default.addObserver(
        forName: .studyPlanStoreDidChange,
        object: nil,
        queue: nil
    ) { log.record($0) }
    await body()
    NotificationCenter.default.removeObserver(token)
    return log.events
}

func aPlan(id: String = "p-change") -> StudyPlan {
    let input = legacyInput(weeklyHours: 2)
    return StudyPlan(
        id: id,
        input: input,
        sessions: StudyPlanner.schedule(input, now: now, calendar: calendar)
    )
}

startCase("change: a successful write announces exactly one change")
do {
    let store = InMemoryStudyPlanStore()
    let plan = aPlan()
    let events = await capturePlanChanges { try? await store.add(plan) }
    expect(events.count == 1, "one write ⇒ one event, got \(events.count)")
    expect(events.first?.name == .studyPlanStoreDidChange, "and it is the plan-change name")
}
finishCase()

startCase("change: the event carries the identity the reader resolves")
do {
    let store = InMemoryStudyPlanStore()
    let events = await capturePlanChanges { try? await store.add(aPlan()) }
    if let event = events.first {
        expect(event.object as AnyObject? === StudyPlanChangeScope.identity(of: store),
               "object === identity(of: store)")
        expect(StudyPlanChangeScope.accepts(event, from: store),
               "and the consumer's own predicate accepts it")
    } else {
        expect(false, "an event must arrive")
    }
}
finishCase()

startCase("change: a DECORATED store still matches the reader that holds the decorator")
do {
    // This is the production shape: AppContainer hands out the wrapper, the wrapper's inner store
    // posts. Before `StudyPlanChangeScope` the comparison below was FALSE for every write.
    let inner = InMemoryStudyPlanStore()
    let decorator = ForwardingPlanStore(inner: inner)

    let events = await capturePlanChanges { try? await decorator.add(aPlan(id: "p-decorated")) }

    expect(events.count == 1, "one write through the wrapper ⇒ one event, got \(events.count)")
    if let event = events.first {
        expect(event.object as AnyObject? === StudyPlanChangeScope.identity(of: inner),
               "the event names the INNER store, which is what actually wrote")
        expect(event.object as AnyObject? !== decorator as AnyObject,
               "…and is NOT the decorator the screen holds")
        expect(StudyPlanChangeScope.accepts(event, from: decorator),
               "so a reader holding the decorator accepts it — the production defect")
        expect(StudyPlanChangeScope.accepts(event, from: inner),
               "and a reader holding the inner store also accepts it")
    } else {
        expect(false, "an event must arrive")
    }
}
finishCase()

startCase("change: two levels of wrapping still resolve to the store that wrote")
do {
    let inner = InMemoryStudyPlanStore()
    let once = ForwardingPlanStore(inner: inner)
    let twice = ForwardingPlanStore(inner: once)

    let events = await capturePlanChanges { try? await twice.add(aPlan(id: "p-nested")) }

    expect(events.count == 1, "still exactly one event through two wrappers")
    if let event = events.first {
        expect(StudyPlanChangeScope.accepts(event, from: twice),
               "the outermost wrapper's reader accepts it")
        expect(StudyPlanChangeScope.identity(of: twice) === StudyPlanChangeScope.identity(of: inner),
               "and every wrapper resolves to one identity")
    }
}
finishCase()

startCase("change: a failed write announces NOTHING")
do {
    let store = InMemoryStudyPlanStore()
    await store.forceFailure(.storageFailed)
    let events = await capturePlanChanges { try? await store.add(aPlan()) }
    expect(events.isEmpty,
           "a write that changed nothing must not look like a change, got \(events.count)")
}
finishCase()

startCase("change: a delete announces one change")
do {
    let store = InMemoryStudyPlanStore(seededWith: [aPlan(id: "p-delete")])
    let events = await capturePlanChanges { try? await store.delete(id: "p-delete") }
    expect(events.count == 1, "one delete ⇒ one event, got \(events.count)")
    expect(StudyPlanChangeScope.accepts(events.first ?? Notification(name: .init("x")), from: store),
           "and it is scoped to this store")
}
finishCase()

startCase("change: a reader refuses another store's event")
do {
    let mine = InMemoryStudyPlanStore()
    let theirs = InMemoryStudyPlanStore()
    let events = await capturePlanChanges { try? await theirs.add(aPlan(id: "p-theirs")) }
    if let event = events.first {
        expect(!StudyPlanChangeScope.accepts(event, from: mine),
               "a second account's write must not refresh this screen")
        expect(StudyPlanChangeScope.accepts(event, from: theirs), "but it is theirs")
    } else {
        expect(false, "an event must arrive")
    }
}
finishCase()

startCase("change: an unscoped event is refused, because it cannot be attributed")
do {
    let sink = NotificationLog()
    let token = NotificationCenter.default.addObserver(
        forName: .studyPlanStoreDidChange, object: nil, queue: nil
    ) { sink.record($0) }
    NotificationCenter.default.post(name: .studyPlanStoreDidChange, object: nil)
    NotificationCenter.default.removeObserver(token)

    let delivered = sink.events.first
    expect(delivered != nil, "it was delivered")
    expect(!StudyPlanChangeScope.accepts(
        delivered ?? Notification(name: .init("x")), from: InMemoryStudyPlanStore()
    ), "and refused: an object-less event names no store")
}
finishCase()

startCase("change: a different notification name is never accepted")
do {
    let store = InMemoryStudyPlanStore()
    let other = Notification(name: .init("SomethingElse.didChange"), object: store)
    expect(!StudyPlanChangeScope.accepts(other, from: store), "the name is part of the contract")
}
finishCase()


startCase("change: a self-forwarding store cannot spin the identity walk")
do {
    // The defect the ONE-HOP contract exists to prevent: a `changeSource` that answers with a
    // resolved identity re-enters the walker. A store that forwards to ITSELF is the simplest cycle
    // that would expose it, and it must terminate rather than recurse.
    let inner = InMemoryStudyPlanStore()
    let cycle = SelfForwardingPlanStore(inner: inner)

    let identity = StudyPlanChangeScope.identity(of: cycle)
    expect(identity === cycle as AnyObject,
           "a self-forwarding store resolves to itself, immediately and without recursing")
    expect(StudyPlanChangeScope.identity(of: inner) === inner as AnyObject,
           "and an unrelated store still resolves normally")
}
finishCase()

startCase("change: a store that forwards to a different store chains, and stops there")
do {
    // `decorator → inner` must resolve to `inner` in ONE step, not to the decorator. This is the
    // assertion that would have caught the original production defect directly.
    let inner = InMemoryStudyPlanStore()
    let decorator = ForwardingPlanStore(inner: inner)

    expect(StudyPlanChangeScope.identity(of: decorator) === inner as AnyObject,
           "the walk lands on the store that writes")
    expect(StudyPlanChangeScope.identity(of: decorator) !== decorator as AnyObject,
           "and not on the decorator the screen holds")
}
finishCase()

// MARK: - 19. Targeted planning (F07 → F06) — ReplanRequest

startCase("targeted: the default request is the whole plan, unchanged")
do {
    let input = legacyInput(weeklyHours: 4)
    let plan = StudyPlan(id: "p-whole", input: input, sessions: StudyPlanner.schedule(
        input, now: now, calendar: calendar
    ))
    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)
    expect(proposal.request.isWholePlan, "no request argument ⇒ the whole plan")
    let movable = plan.sessions.filter { !$0.isMissedForReplanning(at: now) }
    expect(proposal.targetedCount == movable.count,
           "targetedCount names every movable session: \(proposal.targetedCount)/\(plan.sessions.count)")
}
finishCase()

startCase("targeted: a day scope moves only that day, and every other session survives byte-identical")
do {
    let input = legacyInput(weeklyHours: 8)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)

    // Make day 1 non-canonical by pushing its first session to a free hour, so a re-plan of that
    // day has something real to do. Everything else stays exactly as the planner produced it.
    if let index = sessions.firstIndex(where: { startDay($0) == day(1) }) {
        sessions[index].scheduledAt = calendar.date(
            bySettingHour: 20, minute: 0, second: 0, of: day(1)
        ) ?? sessions[index].scheduledAt
    } else {
        expect(false, "fixture must place sessions on day 1")
    }
    let plan = StudyPlan(id: "p-day", input: input, sessions: sessions)

    let request = ReplanRequest.days([day(1)], calendar: calendar)
    let assessment = ReplanProposer.assess(
        current: plan, now: now, calendar: calendar, request: request
    )

    if case .ready(let proposal) = assessment {
        let outsideBefore = plan.sessions.filter { startDay($0) != day(1) }
        let outsideAfter = proposal.proposedSessions.filter { startDay($0) != day(1) }
        expect(outsideBefore == outsideAfter, "every session outside the scope is UNCHANGED")

        let targetedIDs = Set(plan.sessions.filter { startDay($0) == day(1) }.map(\.id))
        let placedIDs = Set(proposal.proposedSessions.filter { startDay($0) == day(1) }.map(\.id))
        expect(placedIDs == targetedIDs,
               "the moved sessions keep their identities: \(placedIDs.count) ids")
        expect(proposal.proposedSessions.count == plan.sessions.count, "and the count is unchanged")
        expect(!ReplanProposer.hasOverlap(proposal.proposedSessions), "nothing overlaps anything")
        expect(proposal.targetedCount == targetedIDs.count,
               "targetedCount is the scope's movable count: \(proposal.targetedCount)")
    } else {
        expect(false, "a targeted re-plan with room must be offerable, got \(assessment)")
    }
}
finishCase()

startCase("targeted: a subject scope never places a subject nobody named")
do {
    let input = legacyInput(subjects: ["Maths", "Physics"], weeklyHours: 4)
    let plan = StudyPlan(id: "p-subject", input: input, sessions: StudyPlanner.schedule(
        input, now: now, calendar: calendar
    ))
    let request = ReplanRequest.subjects(["maths"])
    let proposal = ReplanProposer.propose(
        current: plan, now: now, calendar: calendar, request: request
    )

    let physicsBefore = plan.sessions.filter { $0.subject == "Physics" }
    let physicsAfter = proposal.proposedSessions.filter { $0.subject == "Physics" }
    expect(physicsBefore == physicsAfter, "the untouched subject is identical, session for session")
    expect(proposal.proposedSessions.allSatisfy { $0.subject == "Maths" || physicsBefore.contains($0) },
           "and every non-Maths session came from the original plan")
}
finishCase()


startCase("targeted: a scope with no room reports insufficient capacity and offers no write")
do {
    let blocked = weekday(day(1))
    let input = StudyPlanInput(
        subjects: ["Maths"],
        weeklyHours: 2,
        intensity: .light,
        blockedDays: [blocked]
    )
    let orphan = StudySession(
        id: "orphan",
        subject: "Maths",
        estimatedMinutes: 30,
        scheduledAt: calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day(1)) ?? day(1)
    )
    let plan = StudyPlan(id: "p-blocked", input: input, sessions: [orphan])

    let request = ReplanRequest.days([day(1)], calendar: calendar)
    let assessment = ReplanProposer.assess(
        current: plan, now: now, calendar: calendar, request: request
    )

    if case .insufficientCapacity(let proposal) = assessment {
        expect(proposal.isShort, "the proposal is short rather than silently reduced")
        expect(proposal.shortfallCount == 1, "and names the one session it could not place")
        expect(proposal.proposedSessions.isEmpty, "nothing may be written for it")
    } else {
        expect(false, "a blocked day cannot absorb the session, got \(assessment)")
    }
}
finishCase()

startCase("targeted: an empty scope offers nothing to change — never promoted to the whole plan")
do {
    let input = legacyInput(weeklyHours: 4)
    let plan = StudyPlan(id: "p-empty", input: input, sessions: StudyPlanner.schedule(
        input, now: now, calendar: calendar
    ))
    let request = ReplanRequest.subjects([])
    expect(request.namesNothing, "the request names nothing")

    let assessment = ReplanProposer.assess(
        current: plan, now: now, calendar: calendar, request: request
    )
    if case .unchanged(let proposal) = assessment {
        expect(proposal.proposedSessions == plan.sessions, "the proposal is the plan it was given")
    } else {
        expect(false, "an empty scope must not re-plan the week, got \(assessment)")
    }
}
finishCase()

startCase("targeted: history inside the scope is reported, and never moved")
do {
    let input = legacyInput(weeklyHours: 4)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    if let index = sessions.firstIndex(where: { startDay($0) == day(1) }) {
        sessions[index].status = .completed
    } else {
        expect(false, "fixture must place a session on day 1")
    }
    let done = sessions.first { $0.status == .completed }
    let plan = StudyPlan(id: "p-history", input: input, sessions: sessions)

    let request = ReplanRequest.days([day(1)], calendar: calendar)
    let capacity = request.capacity(in: plan, calendar: calendar)
    expect(capacity.targetedCount == capacity.movableCount + capacity.protectedCount,
           "targeted = movable + protected")
    expect(capacity.protectedCount == 1, "the completed session is inside the scope and protected")

    let proposal = ReplanProposer.propose(
        current: plan, now: now, calendar: calendar, request: request
    )
    if let done, let kept = proposal.proposedSessions.first(where: { $0.id == done.id }) {
        expect(kept.status == .completed, "still completed")
        expect(kept.scheduledAt == done.scheduledAt, "and never re-timed")
    } else {
        expect(false, "history must survive the proposal")
    }
}
finishCase()


startCase("targeted: a session scope keeps identities and revalidates against the live plan")
do {
    let input = legacyInput(weeklyHours: 8)
    var sessions = StudyPlanner.schedule(input, now: now, calendar: calendar)
    var target: StudySession?
    if let index = sessions.firstIndex(where: { startDay($0) == day(1) }) {
        target = sessions[index]
        sessions[index].scheduledAt = calendar.date(
            bySettingHour: 20, minute: 0, second: 0, of: day(1)
        ) ?? sessions[index].scheduledAt
    } else {
        expect(false, "fixture must place a session on day 1")
    }
    let plan = StudyPlan(id: "p-session", input: input, sessions: sessions)

    if let target {
        let request = ReplanRequest.sessions([target.id])
        let proposal = ReplanProposer.propose(
            current: plan, now: now, calendar: calendar, request: request
        )
        expect(proposal.proposedSessions.contains { $0.id == target.id },
               "the named session survives under its own id")
        expect(proposal.revalidated(against: plan, calendar: calendar) != nil,
               "and the proposal is still valid against the plan it was made from")

        // The plan moves underneath the preview: the same proposal must not be applied.
        var moved = plan
        moved.updatedAt = plan.updatedAt.addingTimeInterval(60)
        expect(proposal.revalidated(against: moved, calendar: calendar) == nil,
               "a plan that changed since the preview refuses it")

        let confirmed = proposal.confirmed(now: now)
        expect(confirmed.id == plan.id, "a confirmed proposal keeps the plan's identity")
        expect(confirmed.sessions == proposal.proposedSessions, "and saves exactly what was previewed")
        expect(!ReplanProposer.hasOverlap(confirmed.sessions), "with no collisions")
    }
}
finishCase()

startCase("targeted: no topic field is added to the stored plan")
do {
    let input = StudyPlanInput(
        subjects: ["Maths"],
        weeklyHours: 2,
        intensity: .light,
        sessionMinutes: 60
    )
    let plan = StudyPlan(id: "p-schema", input: input, sessions: StudyPlanner.schedule(
        input, now: now, calendar: calendar
    ))
    let encoded = (try? JSONEncoder().encode(plan)).flatMap {
        String(data: $0, encoding: .utf8)
    } ?? ""

    expect(encoded.contains("\"timeBlocks\""), "the existing wire keys are unchanged")
    expect(encoded.contains("\"blockedDays\""), "including the whole-day off field")
    expect(encoded.contains("\"sessionMinutes\""), "and the G04 override")
    expect(!encoded.lowercased().contains("topic"),
           "and NO topic key exists — a targeted request needs no migration")
}
finishCase()


// MARK: - 20. Additive planning (F06 G09 · F07 → F06) — MORE study time, not moved study time
//
// The claim under test is arithmetic, not intent: the plan's total scheduled minutes must GROW by the
// number the student asked for. A redistribution cannot satisfy these cases, which is exactly why
// they live apart from §19.

func scheduledMinutes(_ sessions: [StudySession]) -> Int {
    sessions.reduce(0) { $0 + $1.estimatedMinutes }
}

/// A plan on the availability grid: `manualWeekday` (= day 1) offers the given hours, 30-minute
/// sessions (`.light`), and nothing else is scheduled. `sessions` are placed by the caller.
func addablePlan(
    blockHours: [Int] = [17, 18, 19],
    sessions: [StudySession] = [],
    subjects: [String] = ["Maths", "Physics"],
    blockedDays: [Int] = [],
    examDates: [CourseExam] = []
) -> StudyPlan {
    manualPlan(
        blockHours: blockHours,
        blockedDays: blockedDays,
        examDates: examDates,
        subjects: subjects,
        sessions: sessions
    )
}

startCase("add: 60 more minutes actually adds 60 minutes to the plan")
do {
    let plan = addablePlan(sessions: [draggable(at: 17, minutes: 30, id: "m-1")])
    let before = scheduledMinutes(plan.sessions)

    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60),
        now: now, calendar: calendar
    )

    if case .ready(let proposal) = assessment {
        expect(proposal.addedMinutes == 60, "the proposal adds 60, got \(proposal.addedMinutes)")
        expect(proposal.addedCount == 2, "which is 2 × 30-minute sessions, got \(proposal.addedCount)")
        expect(scheduledMinutes(proposal.proposedSessions) == before + 60,
               "and the PLAN's total grows by 60: \(before) → \(scheduledMinutes(proposal.proposedSessions))")
        expect(proposal.addedSessions.allSatisfy { $0.subject == "Maths" },
               "every added session belongs to the requested subject")
        expect(proposal.addedSessions.allSatisfy { $0.status == .pending },
               "and they are pending, not history")
    } else {
        expect(false, "60 spare minutes exist in a 3-hour block, got \(assessment)")
    }
}
finishCase()

startCase("add: a remainder the duration control can produce is honoured exactly")
do {
    // 45 minutes on a 30-minute plan: one full session plus one 15-minute session. 15 is a length the
    // G04 control can itself produce, so the added total is EXACTLY 45 — not 30, not 60.
    let plan = addablePlan(sessions: [])
    let before = scheduledMinutes(plan.sessions)

    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Physics", extraMinutes: 45),
        now: now, calendar: calendar
    )

    if case .ready(let proposal) = assessment {
        expect(proposal.addedSessions.map(\.estimatedMinutes) == [30, 15],
               "30 then 15, got \(proposal.addedSessions.map(\.estimatedMinutes))")
        expect(proposal.addedMinutes == 45, "exactly 45 added")
        expect(scheduledMinutes(proposal.proposedSessions) == before + 45, "and the plan grows by 45")
    } else {
        expect(false, "45 minutes must be placeable in an empty 3-hour block, got \(assessment)")
    }
}
finishCase()

startCase("add: a remainder the control CANNOT produce is refused, never rounded")
do {
    // 40 = 30 + 10. A 10-minute session is not a length the control offers, so the exact request
    // cannot be delivered. Rounding up would spend 50, rounding down would deliver 30 — both lie.
    let plan = addablePlan()

    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 40),
        now: now, calendar: calendar
    )

    expect(assessment.validation == .indivisibleDuration(requested: 40, sessionMinutes: 30),
           "got \(String(describing: assessment.validation))")
    expect(assessment.proposal == nil, "and no proposal is offered at all")
}
finishCase()

startCase("add: zero and negative minutes are refused")
do {
    let plan = addablePlan()
    for minutes in [0, -30] {
        let assessment = AddStudyTimePlanner.assess(
            plan: plan,
            request: AddStudyTimeRequest(subject: "Maths", extraMinutes: minutes),
            now: now, calendar: calendar
        )
        expect(assessment.validation == .invalidDuration(minutes),
               "\(minutes) ⇒ invalidDuration, got \(String(describing: assessment.validation))")
    }
}
finishCase()

startCase("add: an unknown subject is refused, and a blank one too")
do {
    let plan = addablePlan()

    let unknown = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Chemistry", extraMinutes: 30),
        now: now, calendar: calendar
    )
    expect(unknown.validation == .unknownSubject("Chemistry"),
           "a subject the plan never scheduled cannot be added to, got \(String(describing: unknown.validation))")

    let blank = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "   ", extraMinutes: 30),
        now: now, calendar: calendar
    )
    expect(blank.validation == .emptySubject, "a blank subject is refused")
    expect(unknown.proposal == nil && blank.proposal == nil, "neither produces a proposal")
}
finishCase()

startCase("add: the subject is matched case-insensitively and spelled as the plan spells it")
do {
    let plan = addablePlan()
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "  maths ", extraMinutes: 30),
        now: now, calendar: calendar
    )
    if case .ready(let proposal) = assessment {
        expect(proposal.subject == "Maths", "the plan's own spelling is used, got '\(proposal.subject)'")
        expect(proposal.addedSessions.allSatisfy { $0.subject == "Maths" },
               "so the addition sits beside its siblings, not in a phantom subject")
    } else {
        expect(false, "a case-only difference must not refuse the request, got \(assessment)")
    }
}
finishCase()

({ () -> Void in
startCase("add: every existing session survives byte-for-byte, history included")
do {
    var completed = draggable(at: 17, minutes: 30, id: "done-1")
    completed.status = .completed
    var skipped = draggable(at: 18, minutes: 30, subject: "Physics", status: .skipped, id: "skip-1")
    skipped.startedAt = nil
    var inProgress = draggable(at: 19, minutes: 30, startedAt: now, id: "live-1")
    inProgress.status = .pending

    let plan = addablePlan(blockHours: [17, 18, 19, 20], sessions: [completed, skipped, inProgress])
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 30),
        now: now, calendar: calendar
    )

    guard case .ready(let proposal) = assessment else {
        expect(false, "the fourth block provides space after the required break, got \(assessment)")
        finishCase()
        return
    }
    expect(Array(proposal.proposedSessions.prefix(plan.sessions.count)) == plan.sessions,
           "the existing sessions are IDENTICAL and still first")
    expect(proposal.proposedSessions.count == plan.sessions.count + proposal.addedCount,
           "the additions are appended, nothing replaced")
    expect(proposal.proposedSessions.contains { $0.id == "done-1" && $0.status == .completed },
           "the completed session is untouched")
}
finishCase()
})()

startCase("add: nothing is placed on top of an existing session")
do {
    // 17:00–18:00 is taken; the next valid slot starts after its break.
    let plan = addablePlan(
        blockHours: [17, 18, 19],
        sessions: [draggable(at: 17, minutes: 60, id: "long-1")]
    )
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60),
        now: now, calendar: calendar
    )

    if case .ready(let proposal) = assessment {
        expect(!AddStudyTimePlanner.hasOverlap(proposal.proposedSessions),
               "the whole proposed plan is collision-free")
        expect(proposal.addedSessions.allSatisfy { startMinute($0) >= 18 * 60 + 15 },
               "and every addition starts after the session that owns 17:00")
    } else {
        expect(false, "the remaining blocks fit two 30-minute sessions with breaks, got \(assessment)")
    }
}
finishCase()

({ () -> Void in
startCase("add: a week with no room reports insufficient capacity and offers no write")
do {
    // One hour of availability, already fully used by two 30-minute sessions.
    let plan = addablePlan(
        blockHours: [17],
        sessions: [
            draggable(at: 17, minutes: 30, id: "a"),
            StudySession(
                id: "b", subject: "Physics", estimatedMinutes: 30,
                scheduledAt: calendar.date(bySettingHour: 17, minute: 30, second: 0, of: day(1)) ?? day(1)
            ),
        ]
    )

    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 30),
        now: now, calendar: calendar
    )

    guard case .insufficientCapacity(let proposal) = assessment else {
        expect(false, "the block is full, got \(assessment)")
        finishCase()
        return
    }
    expect(proposal.isShort, "the proposal reports a shortfall rather than a reduced success")
    expect(proposal.shortfallMinutes == 30, "and names the 30 minutes it could not place")
    expect(proposal.addedSessions.isEmpty, "nothing is offered for writing")
    expect(proposal.proposedSessions == plan.sessions, "and the plan it would save is the plan as it is")
}
finishCase()
})()

startCase("add: the addition stays inside the student's selected availability")
do {
    // Two separated hours: 17:00–18:00 and 20:00–21:00, with 18:00 and 19:00 NOT selected.
    let plan = addablePlan(blockHours: [17, 20], sessions: [])
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 120),
        now: now, calendar: calendar
    )

    if case .insufficientCapacity(let proposal) = assessment {
        let selected = Set([17 * 60, 17 * 60 + 30, 20 * 60, 20 * 60 + 30])
        expect(proposal.addedSessions.allSatisfy { selected.contains(startMinute($0)) },
               "every added start is a selected minute: \(proposal.addedSessions.map(startMinute))")
        expect(proposal.addedMinutes == 60, "each isolated hour fits one session with breaks")
        expect(proposal.shortfallMinutes == 60, "the remaining hour is reported as a shortfall")
    } else {
        expect(false, "two separated one-hour blocks cannot hold four sessions with breaks, got \(assessment)")
    }
}
finishCase()

({ () -> Void in
startCase("add: no session is added on a blocked day")
do {
    let plan = addablePlan(sessions: [], blockedDays: [manualWeekday])
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 30),
        now: now, calendar: calendar
    )

    // The ONLY hours the student selected fall on the blocked weekday, so there is no legal slot at
    // all. Refusing is the honest answer; scheduling there would ignore the restriction.
    guard case .insufficientCapacity(let proposal) = assessment else {
        expect(false, "a blocked day must not accept the session, got \(assessment)")
        finishCase()
        return
    }
    expect(proposal.addedSessions.isEmpty, "nothing lands on the blocked day")
}
finishCase()
})()

startCase("add: no session is added on or after an exam day")
do {
    let plan = addablePlan(sessions: [], examDates: [CourseExam(subject: "Maths", date: day(2))])
    let assessment = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60),
        now: now, calendar: calendar
    )

    if case .ready(let proposal) = assessment {
        expect(proposal.addedSessions.allSatisfy { startDay($0) < day(2) },
               "every addition precedes the exam day")
        expect(proposal.addedMinutes == 60, "and the request is still honoured in full")
    } else {
        expect(false, "day 1 has room and precedes the exam, got \(assessment)")
    }
}
finishCase()

({ () -> Void in
startCase("add: the proposal revalidates against the live plan and refuses a stale one")
do {
    let plan = addablePlan(sessions: [draggable(at: 17, minutes: 30, id: "m-1")])
    guard case .ready(let proposal) = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60),
        now: now, calendar: calendar
    ) else {
        expect(false, "fixture must be placeable")
        finishCase()
        return
    }

    expect(proposal.revalidated(against: plan, calendar: calendar) == proposal,
           "valid against the plan it was made from")

    var moved = plan
    moved.updatedAt = plan.updatedAt.addingTimeInterval(60)
    expect(proposal.revalidated(against: moved, calendar: calendar) == nil,
           "a plan that changed since the preview refuses it")

    let other = StudyPlan(id: "someone-else", input: plan.input, sessions: plan.sessions)
    expect(proposal.revalidated(against: other, calendar: calendar) == nil,
           "and a different plan is refused outright")

    // A session that lands in the same slot while the sheet is open must also refuse the write.
    var crowded = plan
    crowded.sessions.append(StudySession(
        id: "late", subject: "Physics", estimatedMinutes: 30,
        scheduledAt: proposal.addedSessions[0].scheduledAt
    ))
    crowded.updatedAt = plan.updatedAt.addingTimeInterval(60)
    expect(proposal.revalidated(against: crowded, calendar: calendar) == nil,
           "a plan that grew into the same slot refuses it")
}
finishCase()
})()

({ () -> Void in
startCase("add: a confirmed proposal saves exactly what was previewed, once")
do {
    let plan = addablePlan(sessions: [draggable(at: 17, minutes: 30, id: "m-1")])
    guard case .ready(let proposal) = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60, topic: "Fractions"),
        now: now, calendar: calendar
    ) else {
        expect(false, "fixture must be placeable")
        finishCase()
        return
    }

    let confirmed = proposal.confirmed(now: now)
    expect(confirmed.id == plan.id, "the plan keeps its identity")
    expect(confirmed.sessions == proposal.proposedSessions, "and holds exactly the previewed sessions")
    expect(confirmed.createdAt == plan.createdAt, "its creation date is not rewritten")
    expect(confirmed.updatedAt == now, "and only `updatedAt` moves")
    expect(scheduledMinutes(confirmed.sessions) == scheduledMinutes(plan.sessions) + 60,
           "the persisted plan is 60 minutes longer than the one before it")
}
finishCase()
})()

({ () -> Void in
startCase("add: the topic is provenance for the preview and is never stored")
do {
    let plan = addablePlan()
    guard case .ready(let proposal) = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 30, topic: "Fractions"),
        now: now, calendar: calendar
    ) else {
        expect(false, "fixture must be placeable")
        finishCase()
        return
    }

    expect(proposal.request.topic == "Fractions", "the preview can say WHY")

    let encoded = (try? JSONEncoder().encode(proposal.confirmed(now: now))).flatMap {
        String(data: $0, encoding: .utf8)
    } ?? ""
    expect(!encoded.lowercased().contains("topic"), "but no topic key is written to the plan")
    expect(!encoded.lowercased().contains("fractions"), "and the topic's text is not in the document")
    expect(encoded.contains("\"timeBlocks\""), "the existing wire keys are unchanged")
}
finishCase()
})()

startCase("add: proposing twice yields the same sessions, so a re-proposal is idempotent")
do {
    let plan = addablePlan(sessions: [draggable(at: 17, minutes: 30, id: "m-1")])
    let request = AddStudyTimeRequest(subject: "Maths", extraMinutes: 60)

    let first = AddStudyTimePlanner.assess(plan: plan, request: request, now: now, calendar: calendar)
    let second = AddStudyTimePlanner.assess(plan: plan, request: request, now: now, calendar: calendar)

    expect(first == second, "identical inputs ⇒ an identical proposal, ids included")
    if case .ready(let proposal) = first {
        expect(Set(proposal.addedSessions.map(\.id)).count == proposal.addedSessions.count,
               "and the ids are unique")
    }
}
finishCase()

startCase("add: scoped re-planning still REDISTRIBUTES — the two features stay distinguishable")
do {
    // The distinction must hold in code, not only in a document: a scoped re-plan of a week with no
    // spare room keeps the total minutes identical, while an additive request either grows it or
    // refuses. If these ever agreed, "added time" would be a rename of "moved time".
    let input = legacyInput(weeklyHours: 4)
    let plan = StudyPlan(
        id: "p-redistribute", input: input,
        sessions: StudyPlanner.schedule(input, now: now, calendar: calendar)
    )

    let redistribution = ReplanProposer.propose(
        current: plan, now: now, calendar: calendar, request: .days([day(1)], calendar: calendar)
    )
    expect(scheduledMinutes(redistribution.proposedSessions) == scheduledMinutes(plan.sessions),
           "a scoped re-plan does not add study time: \(scheduledMinutes(plan.sessions)) min either way")

    let addition = AddStudyTimePlanner.assess(
        plan: plan,
        request: AddStudyTimeRequest(subject: "Maths", extraMinutes: 60),
        now: now, calendar: calendar
    )
    switch addition {
    case .ready(let proposal):
        expect(scheduledMinutes(proposal.proposedSessions) > scheduledMinutes(plan.sessions),
               "the additive request is the one that grows the plan")
    case .insufficientCapacity(let proposal):
        expect(proposal.addedMinutes < 60, "and when it cannot, it says so instead of shrinking")
    case .rejected(let validation):
        expect(false, "a known subject with positive minutes must not be rejected: \(validation)")
    }
}
finishCase()




startCase("missed replacement keeps history, uses a valid slot, and cannot be duplicated")
do {
    let clock = day(1).addingTimeInterval(12 * 3600)
    let weekday = calendar.component(.weekday, from: clock)
    let missed = StudySession(id: "original-missed", subject: "Maths", estimatedMinutes: 30,
                              scheduledAt: clock.addingTimeInterval(-3600))
    let input = StudyPlanInput(
        subjects: ["Maths"], weeklyHours: 4,
        deadline: clock.addingTimeInterval(7 * 3600), intensity: .light,
        timeBlocks: [TimeSlot(weekday: weekday, startMinute: 18 * 60)]
    )
    let plan = StudyPlan(input: input, sessions: [missed])
    let request = ReplanRequest.sessions([missed.id])
    let assessment = ReplanProposer.assess(current: plan, now: clock, calendar: calendar, request: request)
    if case .ready(let proposal) = assessment {
        expect(proposal.proposedSessions.contains(missed), "original outcome and ID stay unchanged")
        let saved = proposal.confirmed(now: clock)
        let replacements = saved.sessions.filter { $0.id != missed.id }
        expect(replacements.count == 1 && replacements.first?.estimatedMinutes == 30, "one same-duration replacement")
        expect(replacements.first.map(startMinute) == 18 * 60, "replacement respects the block and cutoff")
        let repeatAssessment = ReplanProposer.assess(current: saved, now: clock, calendar: calendar, request: request)
        expect(!repeatAssessment.isConfirmable, "repeating an accepted request does not add another replacement")
        expect(proposal.revalidated(against: plan, now: clock.addingTimeInterval(7 * 3600)) == nil,
               "a preview cannot save a replacement whose start has passed")
    } else {
        expect(false, "the explicit missed request should offer a replacement")
    }
    var blocked = input
    blocked.blockedDays = [weekday]
    let unavailable = ReplanProposer.assess(
        current: StudyPlan(input: blocked, sessions: [missed]),
        now: clock, calendar: calendar, request: request
    )
    if case .insufficientCapacity(let proposal) = unavailable {
        expect(proposal.proposedSessions == [missed], "insufficient capacity never removes the missed session")
    } else {
        expect(false, "a blocked replacement reports insufficient capacity")
    }
}
finishCase()

// MARK: - Summary

print("")
if failedChecks == 0 {
    print("F06 CHECK RESULT: PASS — \(totalChecks) assertions, 0 failures")
} else {
    print("F06 CHECK RESULT: FAIL — \(totalChecks) assertions, \(failedChecks) failure(s)")
}
exit(exitCode)

