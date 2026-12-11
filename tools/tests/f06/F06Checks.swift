import Foundation

// F06 planning core — executable checks on Windows.
//
// These run against the ORIGINAL production sources compiled beside this file by run.sh: the real
// `StudyPlanner`, the real `BlockPlacement` geometry, the real `StudyPlan` model. There is no stub of
// the maths anywhere. What cannot be reached from here is anything that needs SwiftUI, Firebase or
// Observation — the 20 Swift Testing suites still need Xcode, and say so in the report.

var failures = 0
var checks = 0

func startCase(_ name: String) { print(name) }
func finishCase() { print("") }

func expect(_ condition: Bool, _ label: String) {
    checks += 1
    if condition { print("  ok    \(label)") }
    else { failures += 1; print("  FAIL  \(label)") }
}

let calendar = Calendar(identifier: .gregorian)
// A fixed Thursday, mid-morning: deterministic, and nowhere near a DST edge.
var components = DateComponents()
components.year = 2026; components.month = 12; components.day = 10
components.hour = 10; components.minute = 0
let now = calendar.date(from: components)!
let today = calendar.startOfDay(for: now)
func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }

func input(
    subjects: [String] = ["CS201"],
    weeklyHours: Int = 10,
    deadline: Date? = nil,
    blockedDays: [Int] = []
) -> StudyPlanInput {
    StudyPlanInput(subjects: subjects, weeklyHours: weeklyHours, deadline: deadline,
                   intensity: .balanced, blockedDays: blockedDays)
}

func session(_ hour: Int, _ minutes: Int, day offset: Int = 0) -> StudySession {
    StudySession(subject: "CS201", estimatedMinutes: minutes,
                 scheduledAt: calendar.date(byAdding: .hour, value: hour, to: day(offset))!,
                 status: .pending)
}

// MARK: - P01 · the scheduler produces a real plan

startCase("P01: a one-subject plan is scheduled inside the requested window")
do {
    let sessions = StudyPlanner.schedule(input(deadline: day(7)), now: now)
    expect(!sessions.isEmpty, "sessions were produced")
    expect(sessions.allSatisfy { $0.subject == "CS201" }, "every session carries the requested subject")
    expect(sessions.allSatisfy { $0.status == .pending }, "a fresh plan is entirely pending")
    expect(sessions.allSatisfy { $0.estimatedMinutes > 0 }, "no zero-length session")
    expect(sessions.allSatisfy { $0.scheduledAt >= today }, "nothing is scheduled in the past")
    expect(sessions.allSatisfy { $0.scheduledAt <= day(7) }, "nothing is scheduled past the deadline")
    expect(Set(sessions.map(\.id)).count == sessions.count, "session ids are unique")
}
finishCase()


// MARK: - P02 · the deadline is a real bound, and the window is computed from it

startCase("P02: the block window follows the deadline")
do {
    let noDeadline = StudyPlanner.blockWindowDays(now: now, deadline: nil, calendar: calendar)
    let elapsed = StudyPlanner.blockWindowDays(now: now, deadline: today, calendar: calendar)
    let endOfToday = StudyPlanner.blockWindowDays(
        now: now, deadline: calendar.date(byAdding: .hour, value: 23, to: today)!, calendar: calendar
    )
    let week = StudyPlanner.blockWindowDays(now: now, deadline: day(7), calendar: calendar)
    // A deadline at TODAY'S MIDNIGHT is already past at 10:00, so zero days is the correct answer —
    // the first version of this check expected one and was wrong, not the planner.
    expect(elapsed == 0, "a deadline that has already passed leaves no schedulable day")
    expect(endOfToday >= 1, "a deadline later today still leaves today schedulable")
    expect(week >= endOfToday, "a later deadline never shrinks the window")
    expect(noDeadline >= 1, "no deadline still yields a window")
    expect(week <= 366, "the window is bounded")
}
finishCase()

// MARK: - P03 · blocked days are honoured, whatever the weekday convention is

startCase("P03: a blocked weekday carries no session")
do {
    // Convention-agnostic: block the weekday that TOMORROW falls on, then assert no produced session
    // lands on that weekday. This cannot pass by accident if the numbering were read backwards.
    let tomorrowWeekday = calendar.component(.weekday, from: day(1))
    let sessions = StudyPlanner.schedule(input(deadline: day(10), blockedDays: [tomorrowWeekday]), now: now)
    let landedOnBlocked = sessions.contains {
        calendar.component(.weekday, from: $0.scheduledAt) == tomorrowWeekday
    }
    expect(!sessions.isEmpty, "the plan is still generated")
    expect(!landedOnBlocked, "and no session is scheduled on the blocked weekday")
}
finishCase()

// MARK: - P04 · determinism

startCase("P04: the same input and instant reproduce the schedule")
do {
    let first = StudyPlanner.schedule(input(deadline: day(7)), now: now)
    let second = StudyPlanner.schedule(input(deadline: day(7)), now: now)
    expect(first.map(\.scheduledAt) == second.map(\.scheduledAt), "identical start instants")
    expect(first.map(\.estimatedMinutes) == second.map(\.estimatedMinutes), "identical durations")
    // FOUND BY THIS HARNESS, AND NOT A DEFECT: `StudySession.id` is minted per generation, so two runs
    // over the same input produce the same TIMES but different ids. The archive's deterministic key is
    // `session-{planId}-{sessionId}` over the id that was actually STORED, so a re-generation is a new
    // plan with new evidence — not a duplicate. Asserted here so the property is recorded, not assumed.
    expect(Set(first.map(\.id)).count == first.count, "ids are unique within a generation")
    expect(first.map(\.id) != second.map(\.id), "and a second generation mints new ids (documented)")
}
finishCase()

// MARK: - P05 · block geometry: overlap and the minimum break

startCase("P05: two sessions conflict when they overlap or breach the break")
do {
    let nine = session(9, 60)
    let ten = session(10, 60)          // starts exactly when the first ends
    let halfNine = session(9, 30)      // inside the first
    let eleven = session(11, 60)       // an hour clear

    expect(!BlockPlacement.conflicts(nine, ten, breakMinutes: 0), "back-to-back with no break is legal")
    expect(BlockPlacement.conflicts(nine, ten, breakMinutes: 10), "back-to-back breaches a 10-minute break")
    expect(BlockPlacement.conflicts(nine, halfNine), "a contained session conflicts")
    expect(!BlockPlacement.conflicts(nine, eleven, breakMinutes: 10), "an hour apart is clear")
    expect(BlockPlacement.conflicts(nine, ten) == BlockPlacement.conflicts(ten, nine),
           "the relation is symmetric")
}
finishCase()

// MARK: - P06 · a plan that carries history keeps it

startCase("P06: completed and skipped sessions are history, not schedule")
do {
    var done = session(9, 60)
    done.status = .completed
    var skipped = session(11, 60, day: 1)
    skipped.status = .skipped
    let plan = StudyPlan(id: "p1", input: input(deadline: day(7)), sessions: [done, skipped])
    expect(plan.sessions.filter { $0.status == .completed }.count == 1, "the completed session is kept")
    expect(plan.sessions.filter { $0.status == .skipped }.count == 1, "the skipped session is kept")
    expect(plan.sessions.allSatisfy { $0.status != .pending }, "neither is still pending")
}
finishCase()
// MARK: - P07 · capacity: what the week can actually hold

startCase("P07: capacity is computed from the slots, not from the requested hours")
do {
    // Two slots on one weekday, one schedulable day: the calculation must be internally consistent
    // whatever the grid's slot length is, so nothing here assumes 30 or 60 minutes.
    let weekday = calendar.component(.weekday, from: day(0))
    let slots = [TimeSlot(weekday: weekday, startMinute: 9 * 60),
                 TimeSlot(weekday: weekday, startMinute: 10 * 60)]

    let generous = AvailabilityCapacityCalculator.evaluate(
        slots: slots, blockedWeekdays: [], requestedMinutes: 0, sessionMinutes: 30,
        windowDays: 1, baseDay: today, calendar: calendar
    )
    expect(generous.effectiveMinutes > 0, "two selected slots contribute effective time")
    expect(generous.schedulableMinutes <= generous.effectiveMinutes,
           "schedulable time never exceeds effective time")
    expect(!generous.isInsufficient, "a request of zero minutes is not 'insufficient'")

    // Ask for far more than a one-day window can hold: the shortfall must be positive and reported.
    let huge = AvailabilityCapacityCalculator.evaluate(
        slots: slots, blockedWeekdays: [], requestedMinutes: generous.effectiveMinutes * 100,
        sessionMinutes: 30, windowDays: 1, baseDay: today, calendar: calendar
    )
    expect(huge.isInsufficient, "requesting a hundred times the capacity is insufficient")
    expect(huge.missingMinutes > 0, "and the missing minutes are stated, not hidden")
    expect(huge.missingMinutes == huge.requestedMinutes - huge.schedulableMinutes,
           "the shortfall is exactly what was asked for minus what fits")
}
finishCase()

// MARK: - P08 · capacity: a blocked weekday removes its slots

startCase("P08: blocking the only day with slots leaves nothing schedulable")
do {
    let weekday = calendar.component(.weekday, from: day(0))
    let slots = [TimeSlot(weekday: weekday, startMinute: 9 * 60)]
    let blocked = AvailabilityCapacityCalculator.evaluate(
        slots: slots, blockedWeekdays: [weekday], requestedMinutes: 120, sessionMinutes: 30,
        windowDays: 7, baseDay: today, calendar: calendar
    )
    expect(blocked.effectiveMinutes == 0, "a blocked weekday contributes no effective time")
    expect(blocked.hasNoSchedulableSession, "and no session can be placed")
    expect(blocked.isInsufficient, "so a positive request is insufficient")
    expect(blocked.missingMinutes == blocked.requestedMinutes, "everything requested is missing")
}
finishCase()

// MARK: - P09 · add study time: the split, and what it is validated against

startCase("P09: extra minutes are split into real sessions that add up")
do {
    // PURE production splitter, not a re-implementation: every length must fit the session cap and the
    // lengths must sum to what was asked for.
    let four = AddStudyTimePlanner.sessionLengths(for: 120, sessionMinutes: 30)
    expect(four.reduce(0, +) == 120, "4 × 30 minutes sums to the 120 requested")
    expect(four.allSatisfy { $0 <= 30 }, "no chunk exceeds the session length")
    expect(four.allSatisfy { $0 > 0 }, "no empty chunk")

    let two = AddStudyTimePlanner.sessionLengths(for: 60, sessionMinutes: 20)
    expect(two.reduce(0, +) == 60, "3 × 20 minutes sums to the 60 requested")
    expect(two.allSatisfy { $0 <= 20 }, "and respects a different session length")
}
finishCase()

startCase("P10: a request is validated against the plan, then assessed")
do {
    let plan = StudyPlan(id: "p1", input: input(subjects: ["CS201"], deadline: day(7)), sessions: [])

    expect(AddStudyTimePlanner.validate(AddStudyTimeRequest(subject: "CS201", extraMinutes: 60),
                                        against: plan) == nil,
           "a known subject and a divisible duration validate")
    expect(AddStudyTimePlanner.validate(AddStudyTimeRequest(subject: "   ", extraMinutes: 60),
                                        against: plan) == .emptySubject,
           "a blank subject is refused as empty")
    expect(AddStudyTimePlanner.validate(AddStudyTimeRequest(subject: "Physics", extraMinutes: 60),
                                        against: plan) == .unknownSubject("Physics"),
           "a subject the plan does not know is refused, and named")
    expect(AddStudyTimePlanner.validate(AddStudyTimeRequest(subject: "CS201", extraMinutes: 0),
                                        against: plan) != nil,
           "a zero-minute request is refused")

    // Assessment must reject what validation rejected, rather than inventing a plan.
    let rejected = AddStudyTimePlanner.assess(
        plan: plan, request: AddStudyTimeRequest(subject: "Physics", extraMinutes: 60),
        now: now, calendar: calendar
    )
    var isRejected = false
    if case .rejected = rejected { isRejected = true }
    expect(isRejected, "the assessment surfaces the validation refusal")
}
finishCase()

startCase("P11: the plan diff is a pure function of the two plans")
do {
    let plan = StudyPlan(id: "p1", input: input(deadline: day(7)), sessions: [session(9, 60)])
    let same = StudyPlanDiffer.diff(current: plan, proposed: plan.sessions, calendar: calendar)
    let again = StudyPlanDiffer.diff(current: plan, proposed: plan.sessions, calendar: calendar)
    expect(same == again, "the same inputs produce an equal diff")

    let moved = [session(14, 60)]
    let changed = StudyPlanDiffer.diff(current: plan, proposed: moved, calendar: calendar)
    expect(changed != same, "moving the session changes the diff")
}
finishCase()

startCase("P12: add-time never places a session in the past or on top of another")
do {
    // The public surface is `assess` … `.proposal`; the elapsed/clash rejection happens INSIDE
    // placement, so it is asserted as the invariant it guarantees rather than by guessing a case name.
    let existing = session(9, 60)                      // 09:00–10:00, already elapsed at `now` 10:00
    let plan = StudyPlan(id: "p1", input: input(deadline: day(7)), sessions: [existing])
    let outcome = AddStudyTimePlanner.assess(
        plan: plan, request: AddStudyTimeRequest(subject: "CS201", extraMinutes: 60),
        now: now, calendar: calendar
    )

    if let proposal = outcome.proposal {
        expect(!AddStudyTimePlanner.hasOverlap(proposal.addedSessions),
               "the added sessions do not overlap each other")
        expect(proposal.addedSessions.allSatisfy { $0.scheduledAt >= now },
               "no added session starts in the past, so an elapsed slot is never reused")
        expect(!AddStudyTimePlanner.hasOverlap([existing] + proposal.addedSessions),
               "no added session overlaps the elapsed session already in the plan")
        expect(proposal.addedMinutes <= proposal.request.extraMinutes,
               "never adds more than was asked for")
        expect(proposal.planID == plan.id, "the proposal names the plan it belongs to")
        expect(proposal.subject == "CS201", "and the subject the student chose")
    } else {
        expect(outcome.validation != nil, "a refusal states which validation refused it")
    }

    // The overlap predicate itself, on a hand-built pair — production code, not a re-implementation.
    expect(AddStudyTimePlanner.hasOverlap([session(9, 60), session(9, 30)]), "a contained session overlaps")
    expect(!AddStudyTimePlanner.hasOverlap([session(9, 60), session(11, 60)]), "an hour apart does not")
}
finishCase()

startCase("P13: re-planning keeps completed and skipped history untouched")
do {
    // `ReplanProposer.propose(current:now:calendar:request:)` — the whole-plan default. History must
    // survive a re-plan with its id, its time and its status; only never-started pending work moves.
    var done = session(9, 60, day: -1); done.status = .completed
    var skipped = session(11, 60, day: -1); skipped.status = .skipped
    let missed = session(14, 60, day: -1)          // pending, in the past
    let plan = StudyPlan(id: "p1", input: input(deadline: day(7)),
                         sessions: [done, skipped, missed])

    let proposal = ReplanProposer.propose(current: plan, now: now, calendar: calendar)

    expect(proposal.planID == plan.id, "the proposal is attached to the plan it re-plans")
    expect(proposal.baselineFingerprint == plan.fingerprint,
           "and to the exact revision it was built from, so a stale accept is detectable")
    expect(proposal.proposedSessions.contains {
        $0.id == done.id && $0.status == .completed && $0.scheduledAt == done.scheduledAt
    }, "the completed session is preserved with its id, time and status")
    expect(proposal.proposedSessions.contains {
        $0.id == skipped.id && $0.status == .skipped && $0.scheduledAt == skipped.scheduledAt
    }, "the skipped session is preserved with its id, time and status")
    expect(proposal.proposedSessions.count >= plan.sessions.count - 1,
           "re-planning never loses more than the one missed session it is moving")
}
finishCase()

startCase("P14: a targeted re-plan touches only what it was asked to")
do {
    // `ReplanRequest.sessions(_:)` is the production factory for the scoped request (read from source).
    var done = session(9, 60, day: -1); done.status = .completed
    var skipped = session(11, 60, day: -1); skipped.status = .skipped
    let missed = session(14, 60, day: -1)                  // pending, past
    let future = session(9, 60, day: 3)                    // pending, untouched
    let plan = StudyPlan(id: "p1", input: input(deadline: day(7)),
                         sessions: [done, skipped, missed, future])

    let proposal = ReplanProposer.propose(
        current: plan, now: now, calendar: calendar,
        request: ReplanRequest.sessions([missed.id])
    )

    if case .sessions(let ids) = proposal.request.scope {
        expect(ids == [missed.id], "the proposal carries exactly the requested session scope")
    } else {
        expect(false, "the proposal must keep the scoped request it was given")
    }
    expect(proposal.proposedSessions.contains {
        $0.id == done.id && $0.status == .completed && $0.scheduledAt == done.scheduledAt
    }, "completed history is untouched by a targeted re-plan")
    expect(proposal.proposedSessions.contains {
        $0.id == skipped.id && $0.status == .skipped && $0.scheduledAt == skipped.scheduledAt
    }, "skipped history is untouched by a targeted re-plan")
    expect(proposal.proposedSessions.contains {
        $0.id == future.id && $0.scheduledAt == future.scheduledAt
    }, "an unselected future session is not moved")
    expect(proposal.baselineFingerprint == plan.fingerprint,
           "and the baseline still names the revision it was built from")
}
finishCase()

print("")
print(failures == 0
      ? "F06 CHECK RESULT: PASS — \(checks) assertions, 0 failures"
      : "F06 CHECK RESULT: FAIL — \(checks) assertions, \(failures) failures")
exit(failures == 0 ? 0 : 1)
