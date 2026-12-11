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

// MARK: - The adapter to F06's event source

/// One archived session as the bridge RECEIVES it.
///
/// WHY A PROJECTION TYPE EXISTS AT ALL. F06's `LearningHistoryEvent` is declared on
/// `feat/F06-plan-firestore-compat`, which is not merged into this branch, so naming it here would not
/// compile, and referring to it through a conditional import would make the reader untestable on
/// Windows. This value therefore carries exactly the nine fields the archive contract defines, in F07's
/// own terms; the composition root supplies one closure that maps F06's event onto it. Nothing is
/// re-derived and nothing is defaulted: a field the source omits stays optional here.
struct ArchivedStudyEvent: Equatable, Sendable {

    /// Whose study this is. The reader checks it against the account it asked for.
    let ownerUid: String
    let planId: String
    let sessionId: String
    let subject: String

    /// Preserved exactly as the source reported it — `completed`, `skipped` or `pending`.
    let outcome: StudySessionStatus

    /// When the session was PLANNED for. Reference only; never the activity date.
    let scheduledAt: Date

    /// When the student said they finished it. The only honest activity date.
    let completedAt: Date

    /// Minutes planned. A plan, never a measurement.
    let estimatedMinutes: Int

    /// Minutes observed, or `nil` when the source cannot know. Never synthesised here.
    let measuredMinutes: Int?
}

/// The one seam the composition root has to satisfy from F06.
///
/// THE UID IS A PARAMETER, NOT STATE — deliberately. F06's real API is
/// `recordedEvents(ownerUid:)`; keeping the owner visible here means the bridge cannot quietly read
/// "whoever is signed in" at a different moment than the caller intended, and it makes the source's
/// owner-scoping testable without a network or a Firebase project.
protocol ArchivedStudyEventSource: Sendable {

    /// Archived events belonging to `ownerUid`, and only that account.
    func events(ownerUid: String) async throws -> [ArchivedStudyEvent]
}

/// Why the reader refuses to hand records back.
enum ArchivedStudyRecordError: Error, Equatable {

    /// The source returned evidence filed against a different account than the one requested.
    case foreignAccount(expected: String, received: String)
}

/// F07's read seam, satisfied from F06's archive. ONE archive, ONE writer: this is a query, not a store.
struct ArchivedStudyRecordReader: ArchivedLearningHistoryReading {

    /// Who is signed in, resolved AT READ TIME.
    ///
    /// A CLOSURE, NOT A STRING. The account can change between the container being built and the
    /// dashboard loading, and a captured string would keep reading the previous account's archive after
    /// a switch. Returning `nil` means "nobody is signed in", which is answered with no records rather
    /// than an error.
    private let ownerUid: @Sendable () -> String?

    private let source: any ArchivedStudyEventSource

    init(ownerUid: @Sendable @escaping () -> String?, source: any ArchivedStudyEventSource) {
        self.ownerUid = ownerUid
        self.source = source
    }

    func orphanedStudyRecords() async throws -> [ArchivedStudyRecord] {
        // FAIL CLOSED ON A MISSING OR BLANK OWNER. An unauthenticated read has no account to scope to,
        // so it returns NOTHING and does not call the source at all: no records is the honest answer,
        // and it is the only one that cannot disclose somebody else's evidence.
        guard let uid = ownerUid()?.trimmingCharacters(in: .whitespacesAndNewlines),
              !uid.isEmpty else {
            return []
        }

        let events = try await source.events(ownerUid: uid)

        // THE SOURCE IS CONTRACTUALLY OWNER-SCOPED; THIS VERIFIES IT RATHER THAN TRUSTING IT. The note on
        // `ArchivedLearningHistoryReading` already says F07 verifies rather than inventing a second
        // isolation rule, so evidence filed under another account is a CONTRACT VIOLATION that must be
        // raised. Filtering it away instead would hide a broken source and still let one foreign row
        // through on every read that followed.
        for event in events where event.ownerUid != uid {
            throw ArchivedStudyRecordError.foreignAccount(expected: uid, received: event.ownerUid)
        }

        // NO FILTERING AND NO DEDUPLICATION HERE. F07's merge dedupes on (planID, sessionID) and excludes
        // anything the live plan still holds; a reader that repeated those rules would be a second copy
        // of them, and the copy is what would drift.
        return events.map { event in
            ArchivedStudyRecord(
                accountID: event.ownerUid,
                planID: event.planId,
                sessionID: event.sessionId,
                subject: event.subject,
                outcome: event.outcome,
                scheduledAt: event.scheduledAt,
                completedAt: event.completedAt,
                estimatedMinutes: event.estimatedMinutes,
                measuredMinutes: event.measuredMinutes
            )
        }
    }
}

