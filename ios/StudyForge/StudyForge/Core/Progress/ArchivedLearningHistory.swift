//
//  ArchivedLearningHistory.swift
//  StudyForge
//
//  F07 — READING THE APPROVED ARCHIVE CONTRACT, WITHOUT OWNING A STORE.
//
//  WHY THIS EXISTS
//  ---------------
//  Progress is derived from the plan the student still has. When a plan is deleted, the sessions it
//  recorded go with it — and the streak, the heatmap and the study totals silently lose that week.
//  F06 already solved the durability half of this on `feat/F06-plan-firestore-compat`:
//
//      LearningHistoryEvent        — one completed session, dated by `completedAt`
//      LearningHistoryRecording    — "put this somewhere durable", idempotent, throws if it cannot
//      LearningHistoryGate         — refuses a deletion whose evidence is not durable yet
//
//  That contract is WRITE-ONLY. Nothing in it can be read back, so F07 cannot consume it as it
//  stands, and inventing a second history store to read from would be exactly the duplicate this
//  feature must not have. What F07 therefore declares is the READ side it needs, in F07's own terms,
//  as a value and a protocol — never a store. The integrated tree satisfies it with a thin adapter
//  over the existing Firestore `activityEvents` collection (see
//  `research/testing/F07-F06-archive-adapter.patch`), so there is still ONE archive and ONE writer:
//  F06's.
//
//  This file imports Foundation only, so the merge into activity is testable on Windows.
//

import Foundation

/// One archived study session, filed under the approved identity.
///
/// THE IDENTITY IS THE CONTRACT: `accountID` + `planID` + `sessionID`. That triple is what makes
/// evidence attributable, deduplicable and impossible to double count, and it is what F06's
/// `LearningHistoryEvent` already carries (`ownerUid`, `planId`, `sessionId`, with a deterministic
/// `session-{planId}-{sessionId}` id). F07 mirrors it rather than inventing a looser key: without the
/// plan and session ids, two sessions of the same subject and duration on the same day would be
/// indistinguishable, and a merge could not tell a re-read from a second session.
///
/// THE OUTCOME, THE TIMESTAMPS AND THE DURATION ARE ALL PRESERVED, each for its own reason:
/// - `outcome` — a SKIPPED session is archived evidence too, and F07 must be able to see that it was
///   skipped rather than silently count it as study. Nothing is normalised on the way in.
/// - `scheduledAt` vs `completedAt` — kept apart. The first is when the session was planned for, the
///   second is when the student said they finished it, and only the second dates the activity.
/// - `estimatedMinutes` vs `measuredMinutes` — also kept apart. The first is a plan, the second is what
///   was actually observed; F06 sets `measuredMinutes = nil` because a start and a finish are not both
///   retained, and collapsing the two would turn a guess into a measurement. F07 therefore counts the
///   session as activity exactly once and contributes NO minutes when the actual duration is unknown.
struct ArchivedStudyRecord: Equatable, Sendable, Identifiable {

    /// Whose study this is. The archive refuses evidence filed against another account; carrying the
    /// account here lets the reader prove it returned the right owner.
    let accountID: String

    /// The plan the session belonged to, which is how a record is recognised as orphaned.
    let planID: String

    /// The session within that plan — the archive's unit of idempotency.
    let sessionID: String

    let subject: String

    /// `completed`, `skipped`, or whichever status the archive preserved. Never coerced.
    let outcome: StudySessionStatus

    /// When the session was PLANNED for. Reference only — it is not the activity date.
    let scheduledAt: Date

    /// When the student said they finished it. The activity date, and the only honest one.
    let completedAt: Date

    /// Minutes the student planned to study. A plan, never a measurement.
    let estimatedMinutes: Int

    /// Minutes actually measured, or `nil` when the archive does not know.
    let measuredMinutes: Int?

    /// The same deterministic id F06 derives, so a record and its source event cannot disagree.
    var id: String { "session-\(planID)-\(sessionID)" }

    /// Whether this record records an act of study. A skipped session is evidence, not activity.
    var isStudyActivity: Bool { outcome == .completed }
}

/// Where F07 reads evidence for sessions whose plan no longer exists.
///
/// A reading seam, not a store: it has one method and no write path, so nothing in F07 can create,
/// amend or delete history. `nil` is a valid dependency everywhere it is used — a build with no
/// archive configured simply has no archived evidence to merge, which is the honest behaviour rather
/// than an error.
///
/// THE MERGE NO LONGER TRUSTS THE READER. Each record carries its own `planID` + `sessionID`, so
/// `ProgressCalculator` excludes anything the live plan already holds and collapses a record delivered
/// twice: the approved identity makes double counting impossible to write, rather than a promise an
/// implementation has to keep.
protocol ArchivedLearningHistoryReading: Sendable {
    /// Archived study sessions for the signed-in account.
    ///
    /// Every record carries the account it belongs to. The archive already refuses evidence filed
    /// against another user, so F07 verifies rather than inventing a second isolation rule.
    func orphanedStudyRecords() async throws -> [ArchivedStudyRecord]
}
