//
//  FirestoreLearningHistoryArchive.swift
//  StudyForge
//
//  F06 — THE READ SIDE OF THE ARCHIVE (added 10 December 2026).
//
//  WHY THIS FILE EXISTS
//  --------------------
//  `FirestoreLearningHistoryStore` only ever WROTE. The deletion gate needed nothing else, so nothing
//  else was built — but F07's progress screen derives the streak, the heatmap and the study minutes
//  from sessions whose plan may no longer exist, and the archive is the only honest source for them.
//  This is the reader for exactly that collection, in F06's lane, next to the writer whose field names
//  it reuses on purpose: `FirestoreLearningHistoryStore.Field` is the ONE declaration of those strings,
//  so the two cannot drift apart. A second copy of `"activityEvents"` in F07 would be the start of the
//  same silent mismatch the writer's own note describes.
//
//  IT IS A READER, NOT A STORE
//  ---------------------------
//  It implements `LearningHistoryReading`, which has one method and no write path. Nothing outside F06
//  can create, amend or delete history through it, and this type owns no cache, no queue and no
//  migration — the writer remains the only producer.
//
//  WHAT IT REFUSES TO GUESS
//  ------------------------
//  A document is only reconstructed when the fields that make it HONEST are present:
//   · `completedAt` — the activity date. Without it the only date available is `scheduledAt`, which is
//     when the session was PLANNED; dating study with it is precisely the invention `LearningHistoryGate`
//     refuses, so such a document is SKIPPED rather than mis-dated. (Documents written before this field
//     existed are the only case, and they are old enough to have no F07 assignment behind them.)
//   · `outcome` — completed or skipped. Defaulting it would credit study that may never have happened.
//  Skipping is deliberate: one unreadable record must not fail the whole read, and it must not be
//  silently normalised either. The caller sees fewer events, which is a visible, honest difference.
//
//  COST AND INDEXES
//  ----------------
//  The query filters on ONE field (`uid`), which Firestore indexes automatically, and sorts in memory.
//  That is enough for a per-student history and — deliberately — needs no change to
//  `backend/firestore.indexes.json`, which is not F06's file. If the collection ever grows past a few
//  thousand events per account, an ordered query plus the composite index (uid ASC, at DESC) is the
//  optimisation, and it is a backend change rather than a correctness one.
//

import Foundation
import FirebaseFirestore

/// Reads one account's archived study evidence from the collection the writer fills.
actor FirestoreLearningHistoryArchive: LearningHistoryReading {

    private var db: Firestore { Firestore.firestore() }

    /// Every archived event for `ownerUid`, newest ACTIVITY first.
    func recordedEvents(ownerUid: String) async throws -> [LearningHistoryEvent] {
        guard !ownerUid.isEmpty else { return [] }

        let snapshot = try await db
            .collection(FirestoreLearningHistoryStore.Field.collection)
            .whereField(FirestoreLearningHistoryStore.Field.uid, isEqualTo: ownerUid)
            .getDocuments()

        return snapshot.documents
            .compactMap(Self.event(from:))
            .sorted { $0.completedAt > $1.completedAt }
    }

    /// One stored document as an event, or `nil` when it cannot be reconstructed honestly.
    ///
    /// `static` and free of Firestore state so the mapping is one function with one job — the same
    /// shape `StudyPlanFirestoreMapper` uses on the plan side.
    private static func event(from document: QueryDocumentSnapshot) -> LearningHistoryEvent? {
        let data = document.data()

        guard
            let planId = data[FirestoreLearningHistoryStore.Field.planId] as? String,
            let sessionId = data[FirestoreLearningHistoryStore.Field.sessionId] as? String,
            let subject = data[FirestoreLearningHistoryStore.Field.subject] as? String,
            let scheduledAt = data[FirestoreLearningHistoryStore.Field.at] as? Timestamp,
            let completedAt = data[FirestoreLearningHistoryStore.Field.completedAt] as? Timestamp,
            let outcomeRaw = data[FirestoreLearningHistoryStore.Field.outcome] as? String,
            let outcome = StudySessionStatus(rawValue: outcomeRaw)
        else {
            // Refuse rather than guess — see the file header.
            return nil
        }

        let estimated = (data[FirestoreLearningHistoryStore.Field.estimatedMinutes] as? NSNumber)?.intValue
        let measured = (data[FirestoreLearningHistoryStore.Field.measuredMinutes] as? NSNumber)?.intValue

        return LearningHistoryEvent(
            id: document.documentID,
            // The query already filtered on it; the field is re-read so the value returned is the one
            // the archive actually holds, not the one the caller asked for.
            ownerUid: (data[FirestoreLearningHistoryStore.Field.uid] as? String) ?? "",
            planId: planId,
            sessionId: sessionId,
            subject: subject,
            outcome: outcome,
            estimatedMinutes: estimated ?? 0,
            // `nil` when absent, which is what the writer intends: the archive knows the plan, not the
            // measurement. Never `estimated`, never `0`.
            measuredMinutes: measured,
            scheduledAt: scheduledAt.dateValue(),
            completedAt: completedAt.dateValue()
        )
    }
}
