//
//  FirestoreStudyPlanStore.swift
//  StudyForge
//
//  A Firestore-backed `StudyPlanStore`: `studyPlans/{id}` plus `studyPlans/{id}/sessions/{id}`.
//
//  THIS STORE IS DESIGNED TO BE WRAPPED, NOT USED BARE
//  ---------------------------------------------------
//  `AppContainer` puts `ReminderSyncingStudyPlanStore` AROUND this one, exactly as it wraps the file
//  store today. That decorator writes to its inner store first and only then reconciles reminders, so
//  it is correct over any `StudyPlanStore` — and keeping it outside means the reminder logic, which
//  belongs to M3's lane, keeps working untouched while the storage underneath changes. Nothing in this
//  file may assume it is the outermost store: no notification work, no `NotificationScheduler`, no
//  knowledge that reminders exist.
//
//  SESSIONS ARE RECONCILED, LIKE CARDS
//  -----------------------------------
//  A re-plan REPLACES the week: the planner produces new session ids and the old ones must actually go,
//  or the student sees last week's sessions plus this week's on the same screen. So `add(_:)` writes the
//  current sessions and deletes the stored ids that are no longer present, in one atomic batch —
//  mark-done, start, skip and reschedule all travel through the same path, because every one of them
//  is `add(_:)` on a rewritten plan (see `StudyPlanStore`'s comment).
//

import Foundation
import FirebaseFirestore

/// A `StudyPlanStore` backed by `studyPlans/{id}` and its `sessions` subcollection.
actor FirestoreStudyPlanStore: StudyPlanStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// Plans per read. A student keeps one plan per term, so this is generous.
    private static let pageSize = 20

    /// Firestore rejects a batch of more than 500 writes wholesale.
    private static let maxWritesPerBatch = 500

    /// Firestore allows at most 20 document ACCESS calls in one multi-document (batched) request.
    ///
    /// This — not the 500-write cap — is the binding constraint here, and it is the one that is easy to
    /// miss: every `get` / `getAfter` / `exists` in `firestore.rules` counts, once per document written.
    /// The session rule makes exactly ONE such call per session write (see the note beside it), and the
    /// parent document's own write makes none.
    private static let maxDocumentAccessesPerBatch = 20

    /// Accesses spent per session write: a single `getAfter` on the parent.
    private static let documentAccessesPerSession = 1

    /// Held back so a future rule change that adds one call per request cannot push a save that passed
    /// this check over the platform limit mid-flight.
    private static let accessHeadroom = 2

    /// The most session operations ONE atomic save may contain.
    ///
    /// Derived rather than guessed, and deliberately conservative: `(20 − 2) ÷ 1 = 18`.
    ///
    /// A larger plan is REFUSED before anything is written (`.atomicSaveTooLarge`) instead of being
    /// split across batches. Splitting is what made "atomic" a lie: a failure between chunks left a
    /// plan with some sessions stored and some not, with nothing in the app able to tell.
    ///
    /// THE CONSEQUENCE, stated plainly: a plan with more than 18 session writes cannot be published by
    /// this build in one save. `StudyPlanner` produces a week, and 18 covers nine hours at the balanced
    /// 30-minute length, so ordinary plans fit — a very long or very fragmented plan meets the refusal.
    /// Lifting it requires the session rule to stop reading the parent (a Cloud Function writer, or an
    /// owner stamp the rules can trust without a read), which is a backend change recorded in the
    /// delivery report rather than worked around here.
    private static let maxSessionOperationsPerSave =
        (maxDocumentAccessesPerBatch - accessHeadroom) / documentAccessesPerSession

    /// Where durable learning evidence goes before scheduling records are removed (FD-11).
    ///
    /// `nil` by default, and that default is deliberate: with no durable home the deletion gate keeps
    /// REFUSING to remove a plan holding completed study, so the temporary guard survives until a
    /// recorder is genuinely composed in.
    private let history: (any LearningHistoryRecording)?

    /// The instant stamped on archived evidence. Injected so a test can pin it.
    private let now: @Sendable () -> Date

    init(
        auth: any AuthService,
        history: (any LearningHistoryRecording)? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.auth = auth
        self.history = history
        self.now = now
    }

    // MARK: - StudyPlanStore

    func loadAll() async throws -> StudyPlanLoadResult {
        let uid = try ownerUid()
        do {
            let snapshot = try await plans()
                .whereField(StudyPlanDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: StudyPlanDocumentLayout.updatedAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            var plans: [StudyPlan] = []
            var issues: [StudyPlanLoadIssue] = []
            for document in snapshot.documents {
                let loaded = try await loadedSessions(inPlan: document.documentID)
                issues.append(contentsOf: loaded.issues)
                switch StudyPlanFirestoreMapper.planResult(
                    id: document.documentID,
                    document: document.data(),
                    sessions: loaded.sessions
                ) {
                case let .plan(plan):
                    plans.append(plan)
                case let .unreadable(reason):
                    // Reported, never silently dropped and never replaced (FIX-05, FIX-06). The
                    // document stays exactly as stored; the UI can tell the student that one plan
                    // needs attention while every OTHER plan still loads.
                    issues.append(
                        StudyPlanLoadIssue(id: document.documentID, reason: reason, kind: .plan)
                    )
                }
            }
            return StudyPlanLoadResult(plans: plans, issues: issues)
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    /// `all()` stays the simple question — "which plans are there?" — and is answered by the
    /// coherent load, so a caller cannot obtain plans without their issues.
    func all() async throws -> [StudyPlan] {
        try await loadAll().plans
    }

    /// The diagnostics from the coherent load.
    ///
    /// IMPLEMENTED BECAUSE THE PROTOCOL REQUIRES IT AND THE EXTENSION'S DEFAULT IS `[]`. Without this
    /// method every `loadIssues()` call on this store answered "nothing was wrong" — even when plans
    /// and sessions could not be read — and the screen would have presented a partial week as if it
    /// were the student's whole schedule.
    ///
    /// It re-reads through `loadAll()` rather than caching the last issue list: a cached list belongs
    /// to whichever load finished last, so two concurrent loads or an account switch would pair one
    /// week's plans with another read's problems. `StudyPlanLoadResult` exists to make that
    /// association structural, and this keeps the single-entry-point rule.
    func loadIssues() async -> [StudyPlanLoadIssue] {
        (try? await loadAll())?.issues ?? []
    }

    func plan(id: String) async throws -> StudyPlan? {
        _ = try ownerUid()
        do {
            let snapshot = try await plans().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let loaded = try await loadedSessions(inPlan: id)
            switch StudyPlanFirestoreMapper.planResult(id: snapshot.documentID, document: data, sessions: loaded.sessions) {
            case let .plan(plan):
                return plan
            case .unreadable:
                throw StudyPlanError.unreadableStoredPlan(id: id)
            }
        } catch let error as StudyPlanError {
            throw error
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    @discardableResult
    func add(_ plan: StudyPlan) async throws -> StudyPlan {
        let uid = try ownerUid()
        do {
            // A LOCAL COPY MAY CLAIM AN OWNER, AND THE CLAIM IS CHECKED BEFORE IT CAN BE OVERWRITTEN.
            // Without this, a plan stamped for another account could be uploaded and silently re-owned
            // by whoever is signed in — the cross-account migration the migrator refuses to perform.
            if let claimed = plan.ownerUid, claimed != uid {
                throw StudyPlanError.notOwner(planID: plan.id)
            }

            // ONE READ DECIDES EVERYTHING (FD-17, FD-11, account isolation), because three separate
            // questions are all answered by the document that is already stored.
            let existing = try await plans().document(plan.id).getDocument()

            if let data = existing.data() {
                // ACCOUNT ISOLATION. A document belonging to somebody else must never be readable or
                // writable through this session, and a stale id from a previous sign-in is exactly how
                // that would happen. The rules refuse it too; this refuses it FIRST, so the client
                // never even attempts the write.
                if let owner = data[StudyPlanDocumentLayout.ownerUid] as? String, owner != uid {
                    throw StudyPlanError.notOwner(planID: plan.id)
                }

                // NEVER OVERWRITE A PLAN THIS BUILD CANNOT READ (FIX-05, FIX-06).
                //
                // The read is deliberate: `merge: true` would preserve unknown FIELDS, but the fields it
                // does write would be replaced by values derived from a plan this app only half
                // understood. Refusing keeps the stored document intact for a build that can read it.
                if case .unreadable = StudyPlanFirestoreMapper.planResult(
                    id: plan.id, document: data, sessions: []
                ) {
                    throw StudyPlanError.unreadableStoredPlan(id: plan.id)
                }
            }

            // FD-17 — the stored version, read from the document rather than assumed.
            let storedRevision = StudyPlanFirestoreMapper.storedRevision(of: existing.data())
            guard StudyPlanWriteGuard.isWriteCurrent(incoming: plan.revision, stored: storedRevision) else {
                throw StudyPlanError.staleWrite(expected: plan.revision, stored: storedRevision)
            }

            // Which sessions are already stored, so a re-planned week does not show both weeks.
            let loaded = try await loadedSessions(inPlan: plan.id)
            let storedIds = Set(loaded.sessions.map(\.id))
            let keptIds = Set(plan.sessions.map(\.id))

            // FD-11 — the write may not drop or un-complete stored evidence. Checked here, in the
            // storage layer, so it holds for every caller rather than only for the screen that
            // remembered to warn.
            let atRisk = StudyPlanWriteGuard.evidenceAtRisk(
                stored: loaded.sessions,
                incoming: plan.sessions
            )
            guard atRisk.isEmpty else {
                throw StudyPlanError.wouldEraseLearningHistory(planID: plan.id, sessionIDs: atRisk)
            }

            let nextRevision = StudyPlanWriteGuard.nextRevision(after: storedRevision)

            // ONE ATOMIC BATCH (FD-16). The parent write and its sessions commit together or not at
            // all, because the session rule authorises against the POST-batch parent (`getAfter()` in
            // `backend/firestore.rules`).
            //
            // WHY THIS WAS NOT POSSIBLE BEFORE: a rule's `get()` inside a batch sees the state BEFORE
            // the batch, so a session created alongside its parent found no parent, `plan().ownerUid`
            // failed, and the whole write was denied. That forced parent-first — commit the plan, then
            // batch the sessions — and the window between the two commits was a real partial state: a
            // plan stored with its sessions missing. The same defect broke deck saving on 3 Dec 2026.
            var payload = StudyPlanFirestoreMapper.planDocument(
                for: plan,
                ownerUid: uid,
                revision: nextRevision
            )

            var input = payload[StudyPlanDocumentLayout.input] as? [String: Any] ?? [:]
            for field in StudyPlanFirestoreMapper.clearedFields(for: plan) {
                // A cleared optional field must be DELETED, not merely omitted: `merge: true` keeps
                // whatever is already stored for every key the payload does not mention (FIX-04).
                switch field {
                case .inputSessionMinutes:
                    input[StudyPlanDocumentLayout.sessionMinutes] = FieldValue.delete()
                case .inputDeadline:
                    input[StudyPlanDocumentLayout.deadline] = FieldValue.delete()
                }
            }
            payload[StudyPlanDocumentLayout.input] = input

            // PRE-FLIGHT REFUSAL (FD-16) — before a single write is issued.
            let removedIds = storedIds.subtracting(keptIds)
            let operations = plan.sessions.count + removedIds.count
            guard operations <= Self.maxSessionOperationsPerSave else {
                throw StudyPlanError.atomicSaveTooLarge(
                    operations: operations,
                    limit: Self.maxSessionOperationsPerSave
                )
            }
            guard 1 + operations <= Self.maxWritesPerBatch else {
                throw StudyPlanError.atomicSaveTooLarge(
                    operations: 1 + operations,
                    limit: Self.maxWritesPerBatch
                )
            }

            // ONE BATCH, OR NOTHING. There is deliberately no chunking: a save that does not fit is
            // refused above rather than partially committed here.
            let pending = db.batch()

            // The parent goes in the same batch: `getAfter` resolves against the final state, so the
            // sessions below are authorised by this very write.
            pending.setData(payload, forDocument: plans().document(plan.id), merge: true)

            for session in plan.sessions {
                var document = StudyPlanFirestoreMapper.sessionDocument(for: session)
                for field in StudyPlanFirestoreMapper.clearedFields(for: session) {
                    // Same rule as the plan's optional fields: a cleared start time is DELETED,
                    // otherwise a rescheduled session keeps looking "started" (FIX-04).
                    switch field {
                    case .startedAt:
                        document[StudyPlanDocumentLayout.startedAt] = FieldValue.delete()
                    }
                }
                pending.setData(
                    document,
                    forDocument: sessions(inPlan: plan.id).document(session.id),
                    merge: true
                )
            }

            // The removed sessions are the previous week's, or ones the student deleted by re-planning.
            for removedId in removedIds {
                pending.deleteDocument(sessions(inPlan: plan.id).document(removedId))
            }

            try await pending.commit()

            // A COMPLETED write is what the app is told about — the contract `FileStudyPlanStore`
            // and `InMemoryStudyPlanStore` already honour, and what F06's week/month views, the F07
            // dashboard and the reminder reconciler subscribe to. Posted from the STORAGE layer, not
            // from `ReminderSyncingStudyPlanStore`, so one write never announces itself twice;
            // `StudyPlanChangeScope.identity(of:)` resolves this object to the identity that a reader
            // holding the decorator compares against.
            //
            // Posted only AFTER `commit()`, and the honest reason matters: a failure anywhere in
            // `add` posts nothing, so no screen is ever repainted over data that is not stored. The
            // single batch above is what makes that statement unconditional — there is no longer a
            // window in which the parent is committed and its sessions are not (FD-16), so a
            // returned `commit()` means the WHOLE plan is durable rather than most of it.
            StudyPlanStoreChange.post(from: self)

            // FD-17 — hand back the plan carrying the version the database now holds. The caller keeps
            // this copy; a caller that re-wrote its own stale copy instead would be refused next time,
            // which is why `add` returns it rather than leaving the caller to guess.
            var stored = plan
            stored.revision = nextRevision
            // The authoritative owner is the account that just wrote it, so the caller carries it and
            // a later migration can verify the claim instead of guessing.
            stored.ownerUid = uid
            return stored
        } catch let error as StudyPlanError {
            // THE REFUSAL KEEPS ITS MEANING. `.unreadableStoredPlan` says WHY nothing was written;
            // rewriting it as `.storageFailed` would tell the student to retry a write that will be
            // refused again for exactly the same reason, and would hide the one fact that explains
            // the missing plan. Same rule `plan(id:)` already follows.
            throw error
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    func delete(id: String) async throws {
        let uid = try ownerUid()
        do {
            let parent = try await plans().document(id).getDocument()

            // ACCOUNT ISOLATION — never remove another account's plan, even when handed its id.
            if let owner = parent.data()?[StudyPlanDocumentLayout.ownerUid] as? String, owner != uid {
                throw StudyPlanError.notOwner(planID: id)
            }

            // FD-11 — deleting the plan is the only operation that removes its sessions from storage
            // FOR GOOD. The sessions are read BEFORE anything is deleted, and evidence is made durable
            // first: with no recorder the gate reports them as still blocking, and with one that fails
            // it does the same. Only a durable record lets the deletion proceed.
            let loaded = try await loadedSessions(inPlan: id)
            let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
                planId: id,
                sessions: loaded.sessions,
                ownerUid: uid,
                recorder: history
            )
            guard blocking.isEmpty else {
                throw StudyPlanError.wouldEraseLearningHistory(planID: id, sessionIDs: blocking)
            }

            // Sessions and parent in ONE batch, so a failure cannot leave the parent behind with its
            // sessions gone (the old two-phase ordering was needed only because the session rule read
            // pre-batch state; `getAfter` removed that constraint).
            //
            // UNREADABLE sessions are deleted too. Once the plan document is gone the rules deny any
            // access to this subcollection, so an orphan here could never be read or cleaned again —
            // and the student asked for the whole plan to go.
            // PRE-FLIGHT (FD-16): a delete spends the same budget as a save, because every session
            // delete also costs one `get` in the rules. Refused before anything is removed.
            let sessionIDs = loaded.sessions.map(\.id) + loaded.issues.map(\.id)
            guard sessionIDs.count <= Self.maxSessionOperationsPerSave else {
                throw StudyPlanError.atomicSaveTooLarge(
                    operations: sessionIDs.count,
                    limit: Self.maxSessionOperationsPerSave
                )
            }

            let pending = db.batch()
            for sessionID in sessionIDs {
                pending.deleteDocument(sessions(inPlan: id).document(sessionID))
            }
            pending.deleteDocument(plans().document(id))

            try await pending.commit()

            // Same contract as `add(_:)`: the removal is durable before anyone is told about it.
            StudyPlanStoreChange.post(from: self)
        } catch let error as StudyPlanError {
            // A refusal must keep its meaning (`notOwner`, `wouldEraseLearningHistory`), exactly as in
            // `add(_:)` — rewriting it as `.storageFailed` would invite a retry that will always fail.
            throw error
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    // MARK: - Transactional deletion (FD-17)

    /// Deletes a plan the caller holds, with the revision check INSIDE a transaction.
    ///
    /// WHY THE EXTENSION DEFAULT IS NOT ENOUGH HERE
    /// --------------------------------------------
    /// `StudyPlanStore.delete(_:)` reads the plan, compares versions, then calls `delete(id:)` — two
    /// separate round trips. Another device can re-plan the week in that gap, so a delete authorised
    /// against version 3 can remove version 4 and its sessions. A transaction makes the read and the
    /// deletes ONE serialisable unit, so what is checked is what is removed.
    ///
    /// SDK: Firebase 12.19.2 (`Package.resolved`), whose `runTransaction` has an async closure form and
    /// a `Transaction.delete(_:)`. All reads happen before any write, as Firestore requires; the
    /// document references are captured OUTSIDE the closure so the closure only touches values.
    ///
    /// EVIDENCE FIRST, AND OUTSIDE THE TRANSACTION: `LearningHistoryGate` may write to `activityEvents`,
    /// and a transaction cannot mix an unbounded number of foreign writes with its own. Records are made
    /// durable before the transaction opens; if the transaction then fails, the evidence exists and the
    /// plan simply remains — the safe direction.
    func delete(_ plan: StudyPlan) async throws {
        let uid = try ownerUid()
        do {
            let loaded = try await loadedSessions(inPlan: plan.id)
            let sessionIDs = loaded.sessions.map(\.id) + loaded.issues.map(\.id)

            let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
                planId: plan.id,
                sessions: loaded.sessions,
                ownerUid: uid,
                recorder: history
            )
            guard blocking.isEmpty else {
                throw StudyPlanError.wouldEraseLearningHistory(planID: plan.id, sessionIDs: blocking)
            }
            guard sessionIDs.count + 1 <= Self.maxSessionOperationsPerSave else {
                throw StudyPlanError.atomicSaveTooLarge(
                    operations: sessionIDs.count + 1,
                    limit: Self.maxSessionOperationsPerSave
                )
            }

            let planReference = plans().document(plan.id)
            let sessionReferences = sessionIDs.map { sessions(inPlan: plan.id).document($0) }
            let expectedRevision = plan.revision
            let planID = plan.id

            try await db.runTransaction { transaction in
                let snapshot = try await transaction.getDocument(planReference)

                // Already gone: the caller's goal is met and there is nothing left to authorise.
                guard snapshot.exists else { return }

                // ACCOUNT ISOLATION, inside the same serialisable unit.
                if let owner = snapshot.data()?[StudyPlanDocumentLayout.ownerUid] as? String, owner != uid {
                    throw StudyPlanError.notOwner(planID: planID)
                }

                // THE AUTHORITATIVE CHECK: the version of the document being removed, read in the
                // transaction, not from a value the caller brought along.
                let storedRevision = StudyPlanFirestoreMapper.storedRevision(of: snapshot.data())
                guard StudyPlanWriteGuard.isWriteCurrent(incoming: expectedRevision, stored: storedRevision) else {
                    throw StudyPlanError.staleWrite(expected: expectedRevision, stored: storedRevision)
                }

                for reference in sessionReferences { transaction.delete(reference) }
                transaction.delete(planReference)
            }

            StudyPlanStoreChange.post(from: self)
        } catch let error as StudyPlanError {
            throw error
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    // MARK: - Helpers

    private func plans() -> CollectionReference {
        db.collection(StudyPlanDocumentLayout.collection)
    }

    private func sessions(inPlan planId: String) -> CollectionReference {
        plans().document(planId).collection(StudyPlanDocumentLayout.sessions)
    }

    /// A plan's sessions, ordered by when they are scheduled so the week view reads top to bottom.
    ///
    /// A plan's sessions, ordered by when they are scheduled so the week view reads top to bottom.
    ///
    /// A malformed session is REPORTED, not dropped (FIX-07). Dropping it was worse than it looks:
    /// the session vanished from the week, and because the save path computes `storedIds` from what
    /// was loaded, the unreadable document was neither shown nor removed — a permanently invisible
    /// block. Its id is reported here and the document is left exactly as it is.
    private func loadedSessions(
        inPlan planId: String
    ) async throws -> (sessions: [StudySession], issues: [StudyPlanLoadIssue]) {
        let snapshot = try await sessions(inPlan: planId)
            .order(by: StudyPlanDocumentLayout.scheduledAt)
            .getDocuments()
        var sessions: [StudySession] = []
        var issues: [StudyPlanLoadIssue] = []
        for document in snapshot.documents {
            switch StudyPlanFirestoreMapper.sessionResult(id: document.documentID, document: document.data()) {
            case let .session(session):
                sessions.append(session)
            case let .unreadable(reason):
                issues.append(
                    StudyPlanLoadIssue(id: document.documentID, reason: reason, kind: .session)
                )
            }
        }
        return (sessions, issues)
    }

    /// The signed-in student's uid, or a described failure.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw StudyPlanError.storageFailed
        }
        return uid
    }
}

// MARK: - Canonical learning history (FD-11)

/// Writes durable learning evidence into the platform's `activityEvents` log.
///
/// WHY THIS COLLECTION
/// -------------------
/// `activityEvents` is the log docs/02 §6 already specifies for "activity events → nightly
/// aggregation", and F07 already names it as the source of studied minutes. Filing evidence there means
/// deleting a plan removes SCHEDULING, not the record that study happened — the whole point of FD-11 —
/// and it lands where the aggregation job already expects to read.
///
/// IMMUTABLE BY CONSTRUCTION
/// -------------------------
/// A derived id plus `setData` WITHOUT `merge` makes the write idempotent: a retry overwrites the same
/// document with the same content instead of accumulating duplicates, and `merge` is avoided so a
/// partial write cannot leave a half-event. The rules then allow `create` only, so a client can never
/// rewrite or remove evidence — evidence that can be edited is not evidence.
actor FirestoreLearningHistoryStore: LearningHistoryRecording {

    private var db: Firestore { Firestore.firestore() }

    /// Field names declared once, so the writer, the rules and the nightly roll-up cannot drift apart
    /// over a string literal — which they DID: the first version of this writer used `ownerUid`,
    /// `scheduledAt` and `estimatedMinutes`, while `rollupDailyMetrics` reads `uid`, `at` and `minutes`.
    /// A field-name mismatch is not a loud failure, it is a SILENT one: the job skips the document
    /// (`if (!uid) continue`) and the dashboard simply shows nothing.
    enum Field {
        static let collection = "activityEvents"

        // ─── The roll-up's contract (backend/functions/src/index.ts, `ActivityEvent`) ───

        /// Who the activity belongs to. Also what the rules check, and the name every other
        /// user-scoped collection in this project already uses (`payments`, `quizAttempts`,
        /// `progress`), so one name serves the writer, the rules and the job.
        static let uid = "uid"

        /// WHEN the activity happened, as a Firestore `Timestamp`.
        ///
        /// It must be a Timestamp and not a number: the job runs
        /// `.where('at', '>=', Timestamp.fromDate(since)).orderBy('at', 'desc')`, and a range filter
        /// against a Double field matches nothing. This is the single most costly way to get this
        /// document wrong, because the write succeeds and the data never appears.
        static let at = "at"

        /// Units of activity. The job counts `event.items ?? 1`, so one completed session is 1.
        static let items = "items"

        // ─── Evidence fields (ignored by the roll-up, required by the gate and F07) ───

        static let kind = "kind"
        static let planId = "planId"
        static let sessionId = "sessionId"
        static let subject = "subject"

        /// What the student PLANNED. Written for the record and for F07's dedupe; NOT what the roll-up
        /// sums — see `record(_:)` for why `minutes` is deliberately absent.
        static let estimatedMinutes = "estimatedMinutes"

        /// WHEN the student said they finished — the only honest activity date.
        ///
        /// `at` carries `scheduledAt`, which is when the session was PLANNED for. Downstream reporting
        /// needs both and must not confuse them, so they are two fields, written by the same writer,
        /// derived from the same session — and therefore still deterministic for the retry rule.
        static let completedAt = "completedAt"

        /// What the archive preserves: `completed` or `skipped`. A reader must never have to assume.
        static let outcome = "outcome"

        /// Never written by this build. Declared so a future writer cannot invent the name.
        static let measuredMinutes = "measuredMinutes"

        /// The only kind this build writes — a distinct value rather than an implicit shape, so a
        /// future activity type cannot be mistaken for study evidence.
        static let sessionCompleted = "studySessionCompleted"
    }

    func record(_ event: LearningHistoryEvent) async throws {
        // THE DOCUMENT IS DETERMINISTIC — same session, same bytes, every time.
        //
        // `recordedAt` is deliberately NOT written. The id is derived and the write is a `setData`, so a
        // retry lands on the existing document as an UPDATE; the rule permits that update only when
        // `request.resource.data == resource.data`. A "now" timestamp would make every retry differ by
        // milliseconds, the rewrite would be denied, the archive would look failed, and the deletion
        // gate would keep refusing forever. Determinism is what makes the retry a success.
        var document: [String: Any] = [
            Field.uid: event.ownerUid,
            Field.at: Timestamp(date: event.scheduledAt),
            Field.items: 1,
            Field.kind: Field.sessionCompleted,
            Field.planId: event.planId,
            Field.sessionId: event.sessionId,
            Field.subject: event.subject,
            Field.estimatedMinutes: event.estimatedMinutes,
            // BOTH ARE SESSION-DERIVED, so the document stays byte-identical on a retry and the rule
            // that permits an update only when `request.resource.data == resource.data` still holds.
            Field.completedAt: Timestamp(date: event.completedAt),
            Field.outcome: event.outcome.rawValue,
        ]

        // NO DURATION KEY IS EVER WRITTEN — and the rule enforces that with `!('minutes' in event())`
        // and `!('measuredMinutes' in event())`.
        //
        // `rollupDailyMetrics` sums `event.minutes ?? 0` into `minutesThisWeek`, so writing the estimate
        // here would make the roll-up report PLANNED time as STUDIED time. The app has no measured
        // duration — a start and an end are not both retained — so the honest contribution is 0 minutes
        // while the day and the item still count.
        //
        // This is the distinction the type exists to keep: SELF-REPORTED COMPLETION (the student said
        // they finished, dated by `completedAt`) is not VERIFIED MEASURED DURATION (which nobody has
        // measured). `measuredMinutes` remains `nil` and is not written at all.
        try await db.collection(Field.collection).document(event.id).setData(document)
    }
}
