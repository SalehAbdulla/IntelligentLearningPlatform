//
//  ReplanProposal.swift
//  StudyForge
//
//  F06 G09 — a proposed re-plan that has NOT been written, plus the check that keeps it honest.
//
//  PROPOSAL AND PERSISTENCE ARE SEPARATE TYPES, ON PURPOSE
//  ------------------------------------------------------
//  `replan()` in `StudyPlanViewModel` computes and saves in one step, which is right for a one-tap
//  action and wrong for a preview: a preview must be able to produce the exact plan it is offering,
//  compare it, and then either save THAT plan or drop it. `ReplanProposal` is that value. Nothing
//  here writes; nothing here mutates the plan it was given.
//
//  STALENESS
//  ---------
//  A preview is shown for as long as the student reads it. If the plan changes underneath — a
//  session completed, a reschedule, another re-plan — accepting the old proposal would apply a
//  decision about a plan that no longer exists. `fingerprint` is a cheap, stable summary of the plan's
//  identity and live state; `isStale(for:)` compares it, and the view is expected to close rather
//  than offer a stale Accept.
//
//  WHAT IT PRESERVES
//  -----------------
//  Completed, skipped and in-progress sessions are carried through untouched and are never
//  re-placed — F06-N1's contract, which the preview must show rather than assume.
//

import Foundation

/// A proposed plan and its comparison with the live one. A value; never a write.
struct ReplanProposal: Equatable, Sendable {

    /// The plan this proposal was made from.
    let planID: String

    /// The input the plan was generated from, carried so a confirmed proposal rebuilds the exact
    /// same plan rather than guessing at it.
    let baselineInput: StudyPlanInput

    /// The plan's original creation instant, preserved so confirming does not rewrite history.
    let baselineCreatedAt: Date

    /// The plan's identity + live state at proposal time, for staleness detection.
    let baselineFingerprint: String

    /// The sessions that would be saved — history plus fresh placements.
    let proposedSessions: [StudySession]

    /// What would change, already computed for the preview.
    let diff: StudyPlanDiff

    /// WHICH sessions this proposal was asked to re-place.
    ///
    /// Carried so the preview can say "of the 4 sessions you selected, 3 moved and 1 is already done",
    /// and so a confirmation can prove it is applying the request the student saw. Defaulted for the
    /// whole-plan case, which is the only request that existed before targeted planning.
    var request: ReplanRequest = .wholePlan

    /// How many sessions the request named. `0` on a proposal built without a request.
    var targetedCount: Int = 0
    var replacementCount: Int = 0

    /// Whether accepting would alter the schedule at all.
    var hasChanges: Bool { diff.hasScheduleChanges }

    /// How many sessions the proposed plan holds.
    var proposedCount: Int { proposedSessions.count }

    /// Whether the proposal holds FEWER sessions than the plan it came from.
    ///
    /// A re-plan may move sessions; it may not quietly lose them. History is preserved by contract and
    /// every placeholder is meant to be re-placed, so a shorter proposed plan means the planner could
    /// not fit everything — the condition `replan()` reports as `insufficientCapacity` and refuses to
    /// save. Stated here as arithmetic so the preview and the live action cannot disagree.
    var isShort: Bool { shortfallCount > 0 }

    /// How many sessions the proposed plan is missing, `0` when none are.
    ///
    /// The number the preview puts beside a refusal. `isShort` is the verdict; this is the count
    /// behind it, and both come from the same subtraction so they cannot disagree.
    var shortfallCount: Int { max(0, diff.previousCount + replacementCount - proposedSessions.count) }

    /// How many of the request's named sessions were actually re-placed.
    ///
    /// Only meaningful for a targeted request; `targetedCount` is `0` otherwise, and so is this.
    /// Never negative: a proposal can place fewer sessions than were named, never more than were
    /// asked for, because the placement loop stops at the target.
    var placedTargetedCount: Int { max(0, targetedCount - shortfallCount) }


    /// Whether the plan has moved on since this proposal was made.
    func isStale(for current: StudyPlan) -> Bool {
        current.fingerprint != baselineFingerprint
    }

    /// The proposal again, if it is still safe to apply to `current`; otherwise `nil`.
    ///
    /// THIS IS THE "REVALIDATE" STEP, NOT A SECOND OPINION
    /// --------------------------------------------------
    /// A preview sits on screen while the plan can change underneath it: a session completed in another
    /// sheet, a reschedule, a second re-plan. Accepting then would apply a decision about a plan that no
    /// longer exists. Four independent checks, because each one alone misses a real case:
    ///
    ///   1. **Same plan.** A proposal for plan A must never be written over plan B.
    ///   2. **Freshness.** The fingerprint must match, so an edit between propose and confirm is caught
    ///      even when it happens to leave the count unchanged.
    ///   3. **History intact.** Every completed/skipped/in-progress session the proposal preserved must
    ///      still exist, with its id AND its status — otherwise the write would resurrect or overwrite
    ///      something the student already did.
    ///   4. **No collisions in what would be saved.** The proposal is checked as a WHOLE, history
    ///      included, so a preserved session and a fresh one can never be written on top of each other.
    ///
    /// - Returns: `self` when every check passes, `nil` when any fails. There is no partial pass: a
    ///   stale proposal is never "mostly" applicable.
    func revalidated(
        against current: StudyPlan,
        calendar: Calendar = .current,
        now: Date? = nil
    ) -> ReplanProposal? {

        guard current.id == planID else { return nil }
        guard !isStale(for: current) else { return nil }

        if let now {
            let originals = Dictionary(grouping: current.sessions) { $0.id }
            guard proposedSessions.allSatisfy({ proposed in
                proposed.scheduledAt >= now || originals[proposed.id]?.contains(proposed) == true
            }) else { return nil }
        }

        let liveHistory = current.sessions.filter { session in
            session.status != .pending || session.startedAt != nil
                || (now.map { session.isMissedForReplanning(at: $0) } ?? false)
        }
        for original in liveHistory {
            guard let kept = proposedSessions.first(where: { $0.id == original.id }) else { return nil }
            guard kept.status == original.status,
                  kept.scheduledAt == original.scheduledAt,
                  kept.startedAt == original.startedAt
            else { return nil }
        }

        guard !ReplanProposer.hasOverlap(proposedSessions) else { return nil }

        return self
    }

    /// The plan a confirmed proposal would save.
    ///
    /// Built here rather than by the view so the saved plan is exactly the previewed one — the same
    /// sessions, the same order, a new `updatedAt` and nothing else.
    func confirmed(now: Date) -> StudyPlan {
        StudyPlan(
            id: planID,
            input: baselineInput,
            sessions: proposedSessions,
            createdAt: baselineCreatedAt,
            updatedAt: now
        )
    }
}

extension StudyPlan {

    /// A cheap summary of the facts a preview depends on: which plan, how recently it changed, and
    /// which sessions it holds in which state. Two plans with equal fingerprints are
    /// interchangeable as far as a proposal is concerned.
    var fingerprint: String {
        let sessionPart = sessions
            .map { "\($0.id):\($0.status.rawValue):\($0.scheduledAt.timeIntervalSince1970):\($0.startedAt == nil ? 0 : 1)" }
            .joined(separator: "|")
        return "\(id)#\(updatedAt.timeIntervalSince1970)#\(sessionPart)"
    }
}

/// What a request to re-plan produced — and whether it may be offered at all.
///
/// WHY A THREE-WAY VERDICT AND NOT `ReplanProposal?`
/// ------------------------------------------------
/// A preview screen must be able to say three different things, and a bare optional collapses them
/// into one: *"here is the change"*, *"there is nothing to change"* and *"your week cannot be
/// rebuilt in the time you have"*. The last one is not a failure of the proposal — the planner ran
/// fine — it is the refusal `StudyPlanViewModel.replan()` already makes (`insufficientCapacity`,
/// pinned by its own tests), and a preview that offered Accept on a shrunken plan would be offering
/// a silent reduction through a different door.
///
/// Every case carries the proposal it decided from, so a screen can show the numbers behind a
/// refusal instead of a bare sentence.
enum ReplanAssessment: Equatable, Sendable {

    /// Something would move. The only case whose Accept writes.
    case ready(ReplanProposal)

    /// The week would come out identical. Nothing to confirm — a dialog about nothing.
    case unchanged(ReplanProposal)

    /// The re-plan could not place every session it must. NOTHING may be written: the live plan is
    /// left exactly as it was, which is the same contract `replan()` reports.
    case insufficientCapacity(ReplanProposal)

    /// The proposal, whichever case it is in — for a screen that wants to show counts either way.
    var proposal: ReplanProposal {
        switch self {
        case .ready(let proposal), .unchanged(let proposal), .insufficientCapacity(let proposal):
            return proposal
        }
    }

    /// Whether Accept may be offered.
    var isConfirmable: Bool {
        if case .ready = self { return true }
        return false
    }
}

/// Builds a proposal without writing anything.
enum ReplanProposer {

    /// Proposes a re-plan for `current`, anchored at `now`.
    ///
    /// The rules mirror the invariants the live re-plan is required to keep, and each is asserted in
    /// `tools/tests/f06`:
    ///   · history is preserved with its ids, times and statuses;
    ///   · only never-started pending sessions are re-placed, so the count cannot grow or shrink;
    ///   · a fresh placement never overlaps history or another fresh placement.
    ///
    /// THE TARGET, AND WHY IT NOW READS THE PLANNER FIRST (corrected 2 Dec 2026)
    /// ------------------------------------------------------------------------
    /// A plan carrying history has a fixed number of sessions to re-place: everything that is not
    /// history. A plan carrying NO history is the different case `replan()` already documents as
    /// Option A — the whole week is regenerated, so the count is the PLANNER's, not the plan's. The
    /// first version of this function used `current.sessions.count` for both, so a history-free plan
    /// holding one stale placeholder was offered a one-session "re-plan" while the live action would
    /// have produced a full week. `fresh` is therefore computed first and the target read from it.
    /// Both readings agree whenever the plan was generated from its own input, which is every plan the
    /// wizard wrote — and the two harness cases that pin the count (`proposal: proposing writes
    /// nothing…`, `proposal: an unchanged plan offers nothing to confirm`) are unaffected because the
    /// fixture's plan and input agree.
    static func propose(
        current: StudyPlan,
        now: Date,
        calendar: Calendar = .current,
        request: ReplanRequest = .wholePlan
    ) -> ReplanProposal {

        // THE SCOPE DECIDES WHAT MAY MOVE. Everything else is kept, and the placement loop validates
        // against the kept list — so a fresh placement can never land on a session the request did
        // not name. This replaces the old `status != .pending || startedAt != nil` filter with the
        // same three-group rule expressed once, in `ReplanRequest`.
        if case .sessions(let ids) = request.scope, ids.count == 1,
           let missed = current.sessions.first(where: {
               ids.contains($0.id) && $0.isMissedForReplanning(at: now)
           }) {
            return proposeReplacement(for: missed, current: current, now: now,
                                      calendar: calendar, request: request)
        }

        let preserved = request.keptSessions(in: current, calendar: calendar, now: now)
        let movable = request.movableSessions(in: current, calendar: calendar, now: now)

        let fresh = StudyPlanner.schedule(current.input, now: now, calendar: calendar)

        // CANDIDATES STAY INSIDE THE REQUEST. For `.wholePlan` this is every candidate, so the
        // whole-plan behaviour is exactly what it was; for a targeted request it is the subset the
        // student asked about, which is the only way a subject-scoped re-plan can avoid placing a
        // subject nobody mentioned.
        let eligible = fresh.filter { request.admitsFresh($0, in: current, calendar: calendar) }

        // Option A: nothing to protect ⇒ the planner's own week is the target.
        // Otherwise only the request's own movable sessions may be re-placed, so the count can
        // neither grow nor shrink.
        let target: Int
        if preserved.isEmpty {
            target = request.isWholePlan ? fresh.count : eligible.count
        } else {
            target = movable.count
        }

        var accepted: [StudySession] = []
        accepted.reserveCapacity(target)

        let breakMinutes = current.input.timeBlocks.isEmpty ? 0 : BlockPlacement.minimumBreakMinutes
        for candidate in eligible {
            guard accepted.count < target else { break }
            guard !preserved.contains(where: {
                BlockPlacement.conflicts($0, candidate, breakMinutes: breakMinutes)
            }), !accepted.contains(where: {
                BlockPlacement.conflicts($0, candidate, breakMinutes: breakMinutes)
            }) else { continue }
            accepted.append(candidate)
        }

        let placed = reidentified(accepted, from: movable)

        let proposed = preserved + placed
        let diff = StudyPlanDiffer.diff(current: current, proposed: proposed, calendar: calendar)

        return ReplanProposal(
            planID: current.id,
            baselineInput: current.input,
            baselineCreatedAt: current.createdAt,
            baselineFingerprint: current.fingerprint,
            proposedSessions: proposed,
            diff: diff,
            request: request,
            targetedCount: movable.count
        )
    }

    private static func proposeReplacement(
        for missed: StudySession, current: StudyPlan, now: Date,
        calendar: Calendar, request: ReplanRequest
    ) -> ReplanProposal {
        let replacementID = "replacement-\(missed.id)"
        let alreadyPlaced = current.sessions.contains { $0.id == replacementID }
        var sessions = current.sessions
        if !alreadyPlaced,
           case .ready(let addition) = AddStudyTimePlanner.assess(
               plan: current,
               request: AddStudyTimeRequest(subject: missed.subject, extraMinutes: missed.estimatedMinutes),
               now: now, calendar: calendar
           ),
           addition.addedSessions.count == 1,
           let slot = addition.addedSessions.first {
            sessions.append(StudySession(
                id: replacementID, subject: slot.subject,
                estimatedMinutes: slot.estimatedMinutes, scheduledAt: slot.scheduledAt
            ))
        }
        return ReplanProposal(
            planID: current.id, baselineInput: current.input,
            baselineCreatedAt: current.createdAt, baselineFingerprint: current.fingerprint,
            proposedSessions: sessions, diff: StudyPlanDiffer.diff(current: current, proposed: sessions, calendar: calendar),
            request: request, targetedCount: alreadyPlaced ? 0 : 1, replacementCount: alreadyPlaced ? 0 : 1
        )
    }

    /// Gives each fresh placement back the id of the session it replaces.
    ///
    /// Match by subject and original time so a move retains its reminder and progress identity.
    ///
    /// A candidate with no counterpart in `movable` (the planner placed more than was asked for —
    /// impossible while the loop stops at the target, but not worth assuming) keeps its own id.
    static func reidentified(
        _ accepted: [StudySession],
        from movable: [StudySession]
    ) -> [StudySession] {
        var pool = movable.sorted {
            if $0.scheduledAt != $1.scheduledAt { return $0.scheduledAt < $1.scheduledAt }
            return $0.id < $1.id
        }

        return accepted.map { candidate in
            let key = ReplanRequest.canonicalSubject(candidate.subject)
            guard let index = pool.firstIndex(where: {
                ReplanRequest.canonicalSubject($0.subject) == key
            }) else {
                return candidate
            }
            let original = pool.remove(at: index)
            return StudySession(
                id: original.id,
                subject: candidate.subject,
                estimatedMinutes: candidate.estimatedMinutes,
                scheduledAt: candidate.scheduledAt,
                status: .pending,
                startedAt: nil
            )
        }
    }

    /// Proposes, then says whether the result may be offered.
    ///
    /// The adequacy test is the live re-plan's own rule, restated once: a re-plan must place exactly
    /// as many sessions as the plan is supposed to hold. Falling short is reported, never written —
    /// and that includes a targeted request that named four sessions and could place three.
    static func assess(
        current: StudyPlan,
        now: Date,
        calendar: Calendar = .current,
        request: ReplanRequest = .wholePlan
    ) -> ReplanAssessment {

        let proposal = propose(current: current, now: now, calendar: calendar, request: request)

        if proposal.replacementCount > 0, proposal.isShort { return .insufficientCapacity(proposal) }
        guard proposal.diff.hasScheduleChanges else { return .unchanged(proposal) }
        guard !proposal.isShort else { return .insufficientCapacity(proposal) }
        return .ready(proposal)
    }

    /// Whether any two of `sessions` occupy overlapping half-open [start, start + minutes) intervals.
    ///
    /// Public so the confirmation path can re-check a WHOLE proposed plan — history plus fresh
    /// placements — before it is written. `O(n²)` over a week's sessions, which is the same order the
    /// placement loop already pays and small enough that an index would be noise.
    static func hasOverlap(_ sessions: [StudySession]) -> Bool {
        for index in sessions.indices {
            for other in sessions.index(after: index)..<sessions.endIndex {
                if overlaps(sessions[index], sessions[other]) { return true }
            }
        }
        return false
    }

    /// Half-open interval overlap on absolute time. Adjacency is not a collision: a session ending at
    /// 19:00 and one starting at 19:00 do not conflict, which is the rule the re-plan already uses.
    private static func overlaps(_ a: StudySession, _ b: StudySession) -> Bool {
        let aEnd = a.scheduledAt.addingTimeInterval(TimeInterval(a.estimatedMinutes) * 60)
        let bEnd = b.scheduledAt.addingTimeInterval(TimeInterval(b.estimatedMinutes) * 60)
        return a.scheduledAt < bEnd && b.scheduledAt < aEnd
    }
}
