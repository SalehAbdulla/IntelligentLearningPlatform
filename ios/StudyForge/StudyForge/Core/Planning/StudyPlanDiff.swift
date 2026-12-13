//
//  StudyPlanDiff.swift
//  StudyForge
//
//  F06 G09 — the before/after comparison a re-plan must show BEFORE it writes anything.
//
//  WHY THIS IS A PURE VALUE AND NOT VIEW CODE
//  -----------------------------------------
//  A preview is a promise: "if you accept, this is what changes". If the comparison is computed
//  inside a view body it cannot be asserted, and a wrong count is indistinguishable from a right one
//  until a student sees their week move. Everything here is a function of two inputs, so the promise
//  is testable without a screen.
//
//  THE TWO RULES THAT MAKE THE COMPARISON HONEST
//  --------------------------------------------
//  1. **History is never a "change".** A completed, skipped or in-progress session is preserved by
//     contract (F06-N1), so it is reported as `.preserved` even when the proposed schedule would put
//     something there. A preview that offered to "move" a session the student already did would be
//     describing an operation the re-plan is forbidden to perform.
//  2. **A session is matched before it is called added or removed.** Identity first (an id the
//     planner reused), then position (same subject, same instant, same length). Without the position
//     pass every fresh session would appear as one removal plus one addition, and the diff would
//     report churn that never happened.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  It decides nothing: no scheduling, no collision handling, no persistence. The proposed sessions
//  are supplied by the caller — normally `StudyPlanner.schedule(plan.input, now:)`.
//

import Foundation

/// One entry in the preview: what a single session was, and what it would become.
struct SessionChange: Identifiable, Equatable, Sendable {

    /// The kind of change, in the order a preview should read.
    enum Kind: String, Equatable, Sendable, CaseIterable {
        /// Completed, skipped or started — preserved exactly, by contract.
        case preserved
        /// Identical before and after.
        case unchanged
        /// Same session, different time or length.
        case moved
        /// Only in the proposed plan.
        case added
        /// Only in the current plan.
        case removed
    }

    let kind: Kind

    /// The subject from whichever side exists, so a removal still names what was removed.
    let subject: String

    /// The session as it is now — `nil` for `.added`.
    let previous: StudySession?

    /// The session as it would be — `nil` for `.removed`.
    let proposed: StudySession?

    /// Stable identity for a `ForEach`.
    var id: String { proposed?.id ?? previous?.id ?? "\(kind.rawValue)-\(subject)" }

    /// Minutes this entry contributes to the plan's total, positive or negative.
    var minutesDelta: Int {
        (proposed?.estimatedMinutes ?? 0) - (previous?.estimatedMinutes ?? 0)
    }
}

/// The whole comparison, ready to render and to assert.
struct StudyPlanDiff: Equatable, Sendable {

    /// Every entry, in reading order: preserved, unchanged, moved, added, removed.
    let changes: [SessionChange]

    let previousCount: Int
    let proposedCount: Int
    let previousMinutes: Int
    let proposedMinutes: Int

    var preserved: [SessionChange] { changes.filter { $0.kind == .preserved } }
    var unchanged: [SessionChange] { changes.filter { $0.kind == .unchanged } }
    var moved: [SessionChange] { changes.filter { $0.kind == .moved } }
    var added: [SessionChange] { changes.filter { $0.kind == .added } }
    var removed: [SessionChange] { changes.filter { $0.kind == .removed } }

    /// Minutes the plan gains (positive) or loses (negative).
    var minutesDelta: Int { proposedMinutes - previousMinutes }

    /// Whether accepting would alter the schedule at all.
    ///
    /// History alone never makes a plan "changed": a re-plan that preserves everything and moves
    /// nothing has nothing to preview, and offering Accept/Cancel would be a dialog about nothing.
    var hasScheduleChanges: Bool { !added.isEmpty || !removed.isEmpty || !moved.isEmpty }
}

/// Builds a `StudyPlanDiff`. Deterministic; no clock, no store.
enum StudyPlanDiffer {

    /// Compares a stored plan with a proposed set of sessions.
    ///
    /// - Parameters:
    ///   - current: the plan as it is now; its `sessions` are the "before" side.
    ///   - proposed: what the planner would produce. Supplied by the caller, so this function can
    ///     never re-plan behind the user's back.
    static func diff(
        current: StudyPlan,
        proposed: [StudySession],
        calendar: Calendar = .current
    ) -> StudyPlanDiff {

        // ── 1. History is preserved by contract, and is reported as such. ────────────────────
        let history = current.sessions.filter { $0.status != .pending || $0.startedAt != nil }
        let historyIDs = Set(history.map(\.id))
        let preservedChanges = history.map {
            SessionChange(kind: .preserved, subject: $0.subject, previous: $0, proposed: $0)
        }

        // ── 2. Only never-started pending sessions may be re-placed. ─────────────────────────
        var remainingCurrent = current.sessions.filter { !historyIDs.contains($0.id) }
        let proposedPool = proposed

        // ── 3. Identity pass: an id the planner reused is the SAME session. ───────────────────
        var identityChanges: [SessionChange] = []
        var unmatchedProposed: [StudySession] = []
        for candidate in proposedPool {
            guard let position = remainingCurrent.firstIndex(where: { $0.id == candidate.id }) else {
                unmatchedProposed.append(candidate)
                continue
            }
            let before = remainingCurrent.remove(at: position)
            identityChanges.append(SessionChange(
                kind: sameSlot(before, candidate) ? .unchanged : .moved,
                subject: candidate.subject,
                previous: before,
                proposed: candidate
            ))
        }

        // ── 4. Position pass: same subject, same instant, same length ⇒ unchanged. ───────────
        var positionChanges: [SessionChange] = []
        var stillProposed: [StudySession] = []
        for candidate in unmatchedProposed {
            if let position = remainingCurrent.firstIndex(where: { sameSlot($0, candidate) }) {
                let before = remainingCurrent.remove(at: position)
                positionChanges.append(SessionChange(
                    kind: .unchanged, subject: candidate.subject, previous: before, proposed: candidate
                ))
            } else {
                stillProposed.append(candidate)
            }
        }

        // ── 5. Whatever is left on each side is genuinely added or removed. ──────────────────
        let addedChanges = stillProposed.map {
            SessionChange(kind: .added, subject: $0.subject, previous: nil, proposed: $0)
        }
        let removedChanges = remainingCurrent.map {
            SessionChange(kind: .removed, subject: $0.subject, previous: $0, proposed: nil)
        }

        // Reading order: preserved · matched-by-id · matched-by-position · added · removed.
        let changes = preservedChanges + identityChanges + positionChanges + addedChanges + removedChanges

        return StudyPlanDiff(
            changes: changes,
            previousCount: current.sessions.count,
            proposedCount: proposed.count,
            previousMinutes: current.sessions.reduce(0) { $0 + $1.estimatedMinutes },
            proposedMinutes: proposed.reduce(0) { $0 + $1.estimatedMinutes }
        )
    }

    /// Two sessions occupy the same slot when subject, instant and length all agree.
    ///
    /// The id is deliberately NOT part of this test: a re-planned session is a new row with a new id,
    /// so comparing ids would report every unchanged session as a removal plus an addition.
    private static func sameSlot(_ a: StudySession, _ b: StudySession) -> Bool {
        a.subject == b.subject
            && a.scheduledAt == b.scheduledAt
            && a.estimatedMinutes == b.estimatedMinutes
    }
}

