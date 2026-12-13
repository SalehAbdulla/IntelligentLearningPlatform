//
//  SessionDuration.swift
//  StudyForge
//
//  F06 G04 (`85:2124`) — how long one study session lasts.
//
//  THE APPROVED RULE, AND THE PROPOSED ONE, ARE KEPT APART
//  ------------------------------------------------------
//  Approved today (PR #151–#155, unchanged): a session's length comes from the chosen intensity —
//  light 30 · balanced 45 · intensive 60 (`StudyIntensity.sessionMinutes`). Nothing here removes
//  that: when `StudyPlanInput.sessionMinutes` is `nil` the planner still uses the intensity, so every
//  existing plan and every existing test keeps its exact behaviour.
//
//  The G04 frame draws the length as its own control (`85:2124`: "Session length − 45 min +"), which
//  means a student may want 90 minutes without changing intensity. The NUMBERS for that control
//  (15 · 120 · step 15 · default 45) are a **proposal to the owner**, not approval, so they live here
//  in one named place, are used by nothing the owner has not seen, and can be changed in a single
//  edit. `docs/02`/`docs/03` fix no durations, and `F06-S1-DURATION` (15/30/45/60/90/120 + Custom) is
//  classified *exploratory* — so none of these values may be defended as approved.
//
//  WHY VALIDATION LIVES WITH THE RULE
//  ----------------------------------
//  A duration that the control cannot produce must not be storable, otherwise every consumer
//  (planner, capacity, manual-session validator, calendar projection) has to defend against a value
//  the UI could never create. `StudyPlanInput` canonicalises against `isAllowed` on the way in, the
//  same way `blockedDays` and `timeBlocks` are canonicalised.
//

import Foundation

/// The permitted session lengths. One place to change; nothing else hard-codes a number.
enum SessionDurationRule {

    /// PROPOSED — pending the owner (D-06).
    static let minimumMinutes = 15
    /// PROPOSED — pending the owner (D-06).
    static let maximumMinutes = 120
    /// PROPOSED — pending the owner (D-06).
    static let incrementMinutes = 15
    /// PROPOSED — pending the owner (D-06).
    static let defaultMinutes = 45

    /// Every length the control may offer, ascending.
    static var options: [Int] {
        stride(from: minimumMinutes, through: maximumMinutes, by: incrementMinutes).map { $0 }
    }

    /// Whether a length is one the control can produce.
    ///
    /// A multiple of the increment inside the closed range — stated as arithmetic rather than as
    /// membership of `options`, so a range change cannot silently leave a gap.
    static func isAllowed(_ minutes: Int) -> Bool {
        guard minutes >= minimumMinutes, minutes <= maximumMinutes else { return false }
        return (minutes - minimumMinutes) % incrementMinutes == 0
    }

    /// The nearest allowed length to `minutes`, used to seed the control from an existing value.
    ///
    /// Clamping is for DISPLAY; storage never sees a coerced value, because `StudyPlanInput` keeps
    /// whatever was supplied and `sessionDurationChoice` says whether it is usable.
    static func clamped(_ minutes: Int) -> Int {
        let bounded = min(max(minutes, minimumMinutes), maximumMinutes)
        let steps = Int(((Double(bounded - minimumMinutes) / Double(incrementMinutes)).rounded()))
        return min(max(minimumMinutes + steps * incrementMinutes, minimumMinutes), maximumMinutes)
    }
}

/// What a plan's stored session length actually MEANS — three cases that a bare `Int?` collapses.
///
/// WHY THIS TYPE EXISTS (corrected 2 Dec 2026)
/// -------------------------------------------
/// The first version of G04 stored `sessionMinutes: Int?` and canonicalised an unacceptable value to
/// `nil` on the way in. That made two very different situations indistinguishable:
///
///   · a plan written **before** G04, which has no length at all — `nil` genuinely means "follow the
///     intensity", and must keep doing so forever; and
///   · a plan that **supplied** a length the control cannot produce (7, 20, 200) and had it silently
///     thrown away. The student's input was deleted, and the planner then applied the intensity as
///     though nobody had chosen anything.
///
/// The second is data loss dressed as a default. Nothing here RESOLVES the invalid case — the policy
/// (refuse the plan? clamp? ask?) is not approved, so `.refused` only *names* it and leaves the
/// decision to the caller, while `StudyPlanner` continues to schedule at the intensity exactly as it
/// did, so no existing plan or test moves.
enum SessionDurationChoice: Equatable, Sendable {

    /// No explicit choice: every plan written before G04, and every student who never touched the
    /// control. The intensity supplies the length. This is the APPROVED legacy behaviour.
    case intensity

    /// A length the control can produce. Honoured by the planner.
    case explicit(Int)

    /// A length was supplied and the control cannot produce it. NOT treated as `.intensity` — a caller
    /// that wants to report, refuse or repair has to say so; the planner keeps scheduling at the
    /// intensity in the meantime, which is the pre-existing behaviour and not a new policy.
    case refused(Int)

    /// The usable length, or `nil` when the value supplied was unacceptable.
    var minutes: Int? {
        if case .explicit(let minutes) = self { return minutes }
        return nil
    }

    /// Whether a value was supplied that the control cannot produce — the question a screen asks before
    /// it decides how loudly to complain.
    var isRefused: Bool {
        if case .refused = self { return true }
        return false
    }

    /// Whether the student (or a legacy document) made no choice at all.
    var isIntensity: Bool { self == .intensity }
}
