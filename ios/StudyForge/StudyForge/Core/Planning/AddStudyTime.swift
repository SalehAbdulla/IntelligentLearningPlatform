//
//  AddStudyTime.swift
//  StudyForge
//
//  F06 G09 / F07 → F06 — "give me N MORE minutes on this subject".
//
//  WHY THIS IS A SEPARATE TYPE FROM `ReplanRequest`
//  -----------------------------------------------
//  Scoped re-planning REDISTRIBUTES what is already there: it re-places the sessions in a scope and
//  leaves everything else alone, so the plan's total study time does not change. That is a different
//  promise from the one this file keeps. Here the student asks for MORE TIME, and success is measured
//  in minutes that did not exist before:
//
//      plan.sessions.minutes  →  plan.sessions.minutes + extraMinutes
//
//  Calling the first one "adding time" would be a lie about what happened to the student's week, and
//  it would make the capacity question unanswerable — a redistribution can always "succeed" by moving
//  work into a slot another session vacated. So the two live apart, share no code path, and are
//  asserted separately.
//
//  WHAT THIS FILE DOES *NOT* DO
//  ----------------------------
//  · **It never invents a duration.** The added sessions use the plan's own length
//    (`StudyPlanInput.effectiveSessionMinutes`); a remainder is honoured only when
//    `SessionDurationRule` could have produced it, and it is refused otherwise. Nothing here picks a
//    length the student did not choose.
//  · **It never stores the topic.** `topic` exists for the preview's provenance line — "because
//    Fractions is weak" — and appears nowhere on `StudySession` or `StudyPlan`. No wire key is added,
//    so no schema migration and nothing to migrate later.
//  · **It never touches an existing session.** Completed, skipped, in-progress and pending sessions
//    are byte-for-byte preserved; the added ones are appended.
//  · **It never writes.** `assess` computes; `StudyPlanViewModel.confirmAddStudyTime()` is the only
//    writer, and it writes once.
//

import Foundation

/// A request to add study time to one subject.
struct AddStudyTimeRequest: Equatable, Sendable {

    /// The subject to add time to, as the student typed or as the catalogue spells it. Matched
    /// case- and whitespace-insensitively against the plan's own subjects.
    let subject: String

    /// How many additional minutes the student asked for. Must be greater than zero.
    let extraMinutes: Int

    /// WHY the student asked — F07's weak topic, carried for the preview only.
    ///
    /// Deliberately absent from `StudySession` and `StudyPlan`: a topic belongs to a quiz's mastery
    /// record, not to a calendar entry, and persisting it here would be the schema change this
    /// feature exists without.
    let topic: String?

    init(subject: String, extraMinutes: Int, topic: String? = nil) {
        self.subject = subject
        self.extraMinutes = extraMinutes
        self.topic = topic
    }
}

/// Why a request may not be offered at all. Each case is something a student can act on.
enum AddStudyTimeValidation: Equatable, Sendable {

    /// The subject was blank.
    case emptySubject

    /// The subject is not one of the plan's own subjects. The plan is the authority: a subject the
    /// planner never scheduled has no availability, no horizon and no sessions to sit beside.
    case unknownSubject(String)

    /// Zero or a negative number of minutes. A request for `0` minutes is not a request.
    case invalidDuration(Int)

    /// The remainder cannot be expressed with the plan's duration conventions, so the exact number of
    /// minutes the student asked for could not be delivered. REFUSED rather than rounded: rounding up
    /// spends time the student did not ask for, and rounding down silently delivers less.
    case indivisibleDuration(requested: Int, sessionMinutes: Int)

    /// The subject, for a screen that wants to name it back.
    var subject: String? {
        if case .unknownSubject(let subject) = self { return subject }
        return nil
    }
}

/// A proposed addition, and the comparison a screen shows before anything is written.
///
/// Holds the WHOLE resulting session list as well as the added ones, so confirmation saves exactly
/// what the preview drew and never re-plans between the two moments.
struct AddStudyTimeProposal: Equatable, Sendable {

    /// The plan this proposal was made from.
    let planID: String

    /// The subject, as the plan spells it.
    let subject: String

    /// What the student asked for.
    let request: AddStudyTimeRequest

    /// Minutes the proposal actually adds. Equal to `request.extraMinutes` unless the week had no
    /// room, in which case the difference is the shortfall and nothing may be written.
    let addedMinutes: Int

    /// The length of a full added session — the plan's own, never a new number.
    let sessionMinutes: Int

    /// Just the NEW sessions, for the preview's list.
    let addedSessions: [StudySession]

    /// The whole plan if the student accepts: every existing session, then the additions.
    let proposedSessions: [StudySession]

    let baselineInput: StudyPlanInput
    let baselineCreatedAt: Date
    let baselineFingerprint: String

    /// Whether the week had room for everything that was asked.
    var isShort: Bool { addedMinutes < request.extraMinutes }

    /// Minutes the request could not be honoured, `0` when it was.
    var shortfallMinutes: Int { max(0, request.extraMinutes - addedMinutes) }

    /// How many sessions the proposal adds.
    var addedCount: Int { addedSessions.count }

    /// Whether accepting changes nothing (only possible when the request named nothing usable —
    /// `assess` refuses a non-positive request before it gets here).
    var hasChanges: Bool { !addedSessions.isEmpty }

    /// The proposal again if it is still safe to apply to `current`; otherwise `nil`.
    ///
    /// Four checks, each catching a case the others miss:
    ///   1. same plan — a proposal for A must never be written over B;
    ///   2. fresh baseline — the fingerprint covers every session's id, status, time and started
    ///      flag plus `updatedAt`, so any edit between propose and confirm is caught;
    ///   3. the additions still fit — re-checked against the LIVE sessions, because the plan may have
    ///      grown a session in the same slot while the sheet was open;
    ///   4. no collision inside what would be saved.
    func revalidated(
        against current: StudyPlan,
        calendar: Calendar = .current
    ) -> AddStudyTimeProposal? {
        guard current.id == planID else { return nil }
        guard current.fingerprint == baselineFingerprint else { return nil }

        for addition in addedSessions {
            let breakMinutes = current.input.timeBlocks.isEmpty ? 0 : BlockPlacement.minimumBreakMinutes
            let clashesWithLive = current.sessions.contains {
                BlockPlacement.conflicts($0, addition, breakMinutes: breakMinutes)
            }
            guard !clashesWithLive else { return nil }
        }

        guard !AddStudyTimePlanner.hasOverlap(proposedSessions) else { return nil }
        return self
    }

    /// The plan a confirmed proposal saves — the previewed one, with a new `updatedAt` and nothing else.
    func confirmed(now: Date) -> StudyPlan {
        StudyPlan(
            id: planID,
            input: baselineInput,
            sessions: proposedSessions,
            createdAt: baselineCreatedAt,
            updatedAt: now
        )
    }

    /// Half-open interval overlap: adjacency is not a collision.
}

/// What a request to add time produced.
enum AddStudyTimeAssessment: Equatable, Sendable {

    /// The full amount was placed. Accept writes.
    case ready(AddStudyTimeProposal)

    /// The week could hold some of it, or none of it. Accept MUST NOT write: a silently reduced
    /// addition is the same defect as a silently reduced re-plan.
    case insufficientCapacity(AddStudyTimeProposal)

    /// The request itself is not offerable.
    case rejected(AddStudyTimeValidation)

    /// The proposal, when one was built.
    var proposal: AddStudyTimeProposal? {
        switch self {
        case .ready(let proposal), .insufficientCapacity(let proposal): return proposal
        case .rejected: return nil
        }
    }

    /// Whether confirmation may be offered.
    var isConfirmable: Bool {
        if case .ready = self { return true }
        return false
    }

    /// The reason a request was refused, when it was.
    var validation: AddStudyTimeValidation? {
        if case .rejected(let validation) = self { return validation }
        return nil
    }
}


/// Places the additional minutes. Pure: no clock read, no store, no writes.
enum AddStudyTimePlanner {

    /// The earliest minute the legacy (no-blocks) path will place a session at.
    ///
    /// 17:00 is not invented here: it is where `StudyPlanner.scheduleOnWeekdayGrid` starts stacking,
    /// and a second, different "earliest hour" would let two features disagree about the same week.
    static let legacyFirstMinute = 17 * 60

    /// Assesses an additive request against `plan`.
    ///
    /// ORDER OF CHECKS IS THE CONTRACT: validate → place → judge. A request that names an unknown
    /// subject never reaches the placement loop, so it can never produce a "0 minutes added" answer
    /// that reads like a capacity problem.
    static func assess(
        plan: StudyPlan,
        request: AddStudyTimeRequest,
        now: Date,
        calendar: Calendar = .current
    ) -> AddStudyTimeAssessment {

        if let validation = validate(request, against: plan) {
            return .rejected(validation)
        }

        let sessionMinutes = plan.input.effectiveSessionMinutes
        let lengths = sessionLengths(for: request.extraMinutes, sessionMinutes: sessionMinutes)
        let subject = resolvedSubject(in: plan, requested: request.subject)

        let placement = place(
            lengths: lengths, subject: subject, plan: plan, now: now, calendar: calendar
        )

        let addedMinutes = placement.reduce(0) { $0 + $1.estimatedMinutes }
        let proposal = AddStudyTimeProposal(
            planID: plan.id,
            subject: subject,
            request: request,
            addedMinutes: addedMinutes,
            sessionMinutes: sessionMinutes,
            addedSessions: placement,
            proposedSessions: plan.sessions + placement,
            baselineInput: plan.input,
            baselineCreatedAt: plan.createdAt,
            baselineFingerprint: plan.fingerprint
        )

        return addedMinutes >= request.extraMinutes
            ? .ready(proposal)
            : .insufficientCapacity(proposal)
    }

    /// `nil` when the request may be offered.
    static func validate(
        _ request: AddStudyTimeRequest,
        against plan: StudyPlan
    ) -> AddStudyTimeValidation? {

        let trimmed = request.subject.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .emptySubject }

        // The plan is the authority on which subjects exist. Compared canonically so "maths" and
        // "Maths " name the same course across two screens.
        let known = plan.input.subjects.contains {
            ReplanRequest.canonicalSubject($0) == ReplanRequest.canonicalSubject(trimmed)
        }
        guard known else { return .unknownSubject(trimmed) }

        // ZERO AND NEGATIVE ARE REFUSED, not clamped: a request for 0 minutes is not a request, and
        // turning −30 into 0 would answer a question the student did not ask.
        guard request.extraMinutes > 0 else { return .invalidDuration(request.extraMinutes) }

        let sessionMinutes = plan.input.effectiveSessionMinutes
        guard sessionMinutes > 0 else { return .invalidDuration(request.extraMinutes) }

        let remainder = request.extraMinutes % sessionMinutes
        if remainder > 0, !SessionDurationRule.isAllowed(remainder) {
            return .indivisibleDuration(
                requested: request.extraMinutes, sessionMinutes: sessionMinutes
            )
        }

        return nil
    }

    /// The lengths of the added sessions, in the order they are placed.
    ///
    /// Whole sessions of the plan's own length, then — only when the remainder is a length the
    /// duration control could itself produce — one closing session of exactly the remainder. That is
    /// how the added total reaches the requested total EXACTLY without inventing a duration.
    static func sessionLengths(for extraMinutes: Int, sessionMinutes: Int) -> [Int] {
        guard extraMinutes > 0, sessionMinutes > 0 else { return [] }
        let whole = extraMinutes / sessionMinutes
        let remainder = extraMinutes % sessionMinutes
        var lengths = Array(repeating: sessionMinutes, count: whole)
        if remainder > 0, SessionDurationRule.isAllowed(remainder) {
            lengths.append(remainder)
        }
        return lengths
    }


    /// Whether any two of `sessions` occupy overlapping half-open intervals.
    ///
    /// Public so the confirmation path can re-check a WHOLE proposed plan — existing sessions plus
    /// additions — immediately before it is written. `O(n log n)`: sorted by start, each session only
    /// has to be compared with the furthest end seen so far, which is what lets one long early
    /// session still catch a short later one starting inside it.
    static func hasOverlap(_ sessions: [StudySession]) -> Bool {
        var furthestEnd: Date?
        for session in sessions.sorted(by: { $0.scheduledAt < $1.scheduledAt }) {
            let end = session.scheduledAt.addingTimeInterval(
                TimeInterval(session.estimatedMinutes) * 60
            )
            if let furthestEnd, session.scheduledAt < furthestEnd { return true }
            if furthestEnd == nil || end > furthestEnd! { furthestEnd = end }
        }
        return false
    }

    // MARK: Placement

    /// Deterministic placement: earliest day first, then earliest start, never on top of anything.
    ///
    /// The existing sessions are treated as OCCUPIED REGARDLESS OF STATUS. A completed session still
    /// holds its hour — the student was there — and a skipped one is history that must not be quietly
    /// overwritten by a new block.
    private static func place(
        lengths: [Int],
        subject: String,
        plan: StudyPlan,
        now: Date,
        calendar: Calendar
    ) -> [StudySession] {

        guard !lengths.isEmpty else { return [] }

        let days = StudyPlanner.availableDays(
            for: subject, in: plan.input, now: now, calendar: calendar
        )
        guard !days.isEmpty else { return [] }

        var occupied = plan.sessions
        var placed: [StudySession] = []
        placed.reserveCapacity(lengths.count)

        var remaining = lengths
        for day in days {
            guard !remaining.isEmpty else { break }
            let weekday = calendar.component(.weekday, from: day)

            var lengthIndex = 0
            while lengthIndex < remaining.count {
                let length = remaining[lengthIndex]
                let starts = candidateStarts(
                    on: weekday,
                    in: plan.input.timeBlocks,
                    sessionMinutes: length,
                    calendar: calendar
                )

                guard let start = starts.first(where: { minute in
                    guard let instant = instant(minuteOfDay: minute, on: day, calendar: calendar),
                          instant >= now else { return false }
                    let end = instant.addingTimeInterval(TimeInterval(length) * 60)
                    guard calendar.isDate(end.addingTimeInterval(-1), inSameDayAs: day),
                          plan.input.deadline.map({ end <= $0 }) ?? true,
                          !plan.input.examDates.contains(where: {
                              $0.subject == subject && end > calendar.startOfDay(for: $0.date)
                          }) else { return false }
                    let probe = StudySession(
                        id: "probe", subject: subject,
                        estimatedMinutes: length, scheduledAt: instant
                    )
                    let breakMinutes = plan.input.timeBlocks.isEmpty ? 0 : BlockPlacement.minimumBreakMinutes
                    return !occupied.contains {
                        BlockPlacement.conflicts($0, probe, breakMinutes: breakMinutes)
                    }
                }) else {
                    // This length does not fit on this day. Try the NEXT length rather than writing a
                    // shorter session than the student asked for.
                    lengthIndex += 1
                    continue
                }

                guard let scheduledAt = instant(minuteOfDay: start, on: day, calendar: calendar) else {
                    lengthIndex += 1
                    continue
                }

                let session = StudySession(
                    id: identifier(subject: subject, at: scheduledAt),
                    subject: subject,
                    estimatedMinutes: length,
                    scheduledAt: scheduledAt,
                    status: .pending,
                    startedAt: nil
                )
                placed.append(session)
                occupied.append(session)
                remaining.remove(at: lengthIndex)
            }
        }

        return placed
    }

    /// Every minute a session of `sessionMinutes` could start at on `weekday`.
    ///
    /// Blocks are authoritative when the student selected any — they ARE the availability contract.
    /// With no blocks the plan is on the legacy grid, whose sessions stack from 17:00 in whole session
    /// lengths; the list stops at midnight so a new block can never cross into the next day.
    static func candidateStarts(
        on weekday: Int,
        in timeBlocks: [TimeSlot],
        sessionMinutes: Int,
        calendar: Calendar = .current
    ) -> [Int] {
        guard sessionMinutes > 0 else { return [] }

        if !timeBlocks.isEmpty {
            return BlockPlacement.runs(on: weekday, in: timeBlocks).flatMap { run -> [Int] in
                let lastStart = run.endMinute - sessionMinutes
                guard lastStart >= run.startMinute else { return [] }
                return Array(run.startMinute...lastStart)
            }
        }

        var starts: [Int] = []
        var minute = legacyFirstMinute
        while minute + sessionMinutes <= 24 * 60 {
            starts.append(minute)
            minute += sessionMinutes
        }
        return starts
    }

    /// A stable identifier, so proposing twice yields the same session.
    ///
    /// DETERMINISTIC ON PURPOSE. A random id would make an identical proposal unequal to itself and
    /// would give the reminder layer a NEW identifier for the same block on every re-proposal —
    /// cancelling and rescheduling a banner that never changed.
    private static func identifier(subject: String, at date: Date) -> String {
        "extra-\(ReplanRequest.canonicalSubject(subject))-\(Int(date.timeIntervalSince1970))"
    }

    /// The subject as the PLAN spells it, so an addition's `subject` matches its siblings' exactly.
    private static func resolvedSubject(in plan: StudyPlan, requested: String) -> String {
        let key = ReplanRequest.canonicalSubject(requested)
        return plan.input.subjects.first {
            ReplanRequest.canonicalSubject($0) == key
        } ?? requested
    }

    private static func instant(minuteOfDay: Int, on day: Date, calendar: Calendar) -> Date? {
        calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: day)
    }

    private static func overlaps(_ a: StudySession, _ b: StudySession) -> Bool {
        let aEnd = a.scheduledAt.addingTimeInterval(TimeInterval(a.estimatedMinutes) * 60)
        let bEnd = b.scheduledAt.addingTimeInterval(TimeInterval(b.estimatedMinutes) * 60)
        return a.scheduledAt < bEnd && b.scheduledAt < aEnd
    }
}

