//
//  StudyPlanStore.swift
//  StudyForge
//
//  Where the student's study plans are kept, and the seam that hides WHERE.
//
//  LOCAL-FIRST, FOR THE SAME REASON DECKS AND QUIZZES ARE
//  ------------------------------------------------------
//  A plan must be viewable offline, and it is derived from the student's own profile answers. So
//  the durable home is a local file, and this protocol is the only place that knows that.
//

import Foundation

/// Reads and writes the student's study plans.
protocol StudyPlanStore: Sendable {

    /// Every plan, most recently updated first.
    func all() async throws -> [StudyPlan]

    /// One plan, or `nil` when nothing is stored under that id.
    func plan(id: String) async throws -> StudyPlan?

    /// Stores a plan, replacing any existing one with the same id. Marking a session done is the
    /// same call: the plan is rewritten with the updated session status.
    ///
    /// RETURNS THE STORED PLAN, and that return value is a requirement rather than a convenience
    /// (FD-17). The store — not the caller — owns the version number: it compares `plan.revision`
    /// with the version it actually holds, writes the next one, and hands back the authoritative
    /// copy. A caller that discards the result and re-writes the plan it passed in would offer a
    /// stale version and be refused on its NEXT write, so the write paths that keep a plan in memory
    /// adopt what comes back.
    ///
    /// - Throws: `.staleWrite` when the caller's `revision` no longer matches the stored one, so a
    ///   stale copy can never overwrite a newer document; `.wouldEraseLearningHistory` when the write
    ///   would drop or un-complete stored evidence (FD-11); `.notOwner` when the id belongs to
    ///   another account.
    @discardableResult
    func add(_ plan: StudyPlan) async throws -> StudyPlan

    /// Issues from the MOST RECENT load.
    ///
    /// A REQUIREMENT, not just a default (FIX-06 follow-up). A protocol-extension-only method does
    /// not guarantee the conformance's own implementation wins the call, and every decorator in the
    /// chain — `ReminderSyncingStudyPlanStore` today — would answer `[]` and silently hide the inner
    /// store's diagnostics. Declaring it here makes the call polymorphic and forces each wrapper to
    /// forward it.
    func loadIssues() async -> [StudyPlanLoadIssue]

    /// The whole load: the plans that could be read and the records that could not, together.
    ///
    /// A REQUIREMENT FOR THE SAME REASON AS `loadIssues()` ABOVE, and the reason is not stylistic.
    /// While this lived only in the extension, a call through `any StudyPlanStore` — which is what
    /// every view model holds — was dispatched STATICALLY to the extension's default, so
    /// `FirestoreStudyPlanStore`'s own single-read implementation was never reached and the
    /// "plans and issues come from ONE read" guarantee below was void in production. Declaring the
    /// requirement makes the call polymorphic; the default in the extension still supplies the
    /// answer for the stores that have nothing partial to report, so no conformance grows a method.
    func loadAll() async throws -> StudyPlanLoadResult

    /// Removes a plan. Removing one that is already gone is not an error.
    func delete(id: String) async throws

    /// Removes a plan the caller has IN HAND, refusing first if its copy is out of date (FD-17).
    ///
    /// WHY DELETION NEEDS THE SAME CHECK AS A WRITE
    /// --------------------------------------------
    /// Deleting is the most destructive operation in the store, and it used to take only an id. A
    /// screen holding a week it loaded ten minutes ago could therefore delete a plan that another
    /// device had already re-planned — removing sessions the student never saw, including completed
    /// ones. The version says which document the caller is actually looking at, so a stale copy is
    /// refused exactly as a stale write is.
    ///
    /// A REQUIREMENT rather than an extension-only method, for the reason `loadAll()` documents: an
    /// extension-only method is dispatched statically through `any StudyPlanStore`, so a store that
    /// overrode it would never be reached.
    func delete(_ plan: StudyPlan) async throws
}

extension Notification.Name {
    /// Posted once, **after** a plan has been durably written or removed.
    ///
    /// The `object` is the store that changed, so a reader can ignore events raised by a different
    /// store — a second account's container, a preview store, a test double. Without that scope a
    /// signed-in student could be refreshed by another student's write.
    static let studyPlanStoreDidChange = Notification.Name("StudyPlanStore.didChange")
}

/// A store that WRAPS another store, and therefore has to agree with it about identity.
///
/// THE DEFECT THIS EXISTS TO PREVENT (measured 3 December 2026)
/// -----------------------------------------------------------
/// The change notification is posted from the **storage layer** — `FileStudyPlanStore` and
/// `InMemoryStudyPlanStore` — so its `object` is the object that actually wrote. But the app never
/// hands a screen the storage layer: `AppContainer` wires
/// `ReminderSyncingStudyPlanStore(inner: FileStudyPlanStore())`. A reader therefore holds the
/// DECORATOR while the notification carries the INNER store, and
/// `notification.object === reader.storeIdentity` is **false in production** — for every write.
///
/// The fix is NOT to post from the decorator: that would announce one write twice. It is to make
/// "which object does this store's notification carry" a QUESTION the store answers.
protocol StudyPlanChangeForwarding {

    /// The object this store forwards its writes to — EXACTLY ONE HOP.
    ///
    /// ONE HOP IS THE CONTRACT, and it is what makes the resolution safe. An earlier version let an
    /// implementation answer with a RESOLVED identity (`StudyPlanChangeScope.identity(of: inner)`),
    /// which reads naturally but creates unbounded mutual recursion: `identity` calls
    /// `changeSource`, `changeSource` calls `identity`, and the bounded loop in `identity` bounds only
    /// its own iteration count, not the nested calls happening inside the accessor. A wrapper that
    /// (by mistake, or after a refactor) forwarded to something that forwarded back would recurse
    /// until the stack died — in the notification path, i.e. during a save.
    ///
    /// So: return the raw wrapped object. `StudyPlanChangeScope.identity(of:)` is the only thing that
    /// walks the chain, and it walks it iteratively with cycle detection.
    var changeSource: AnyObject { get }
}

/// Resolves, in exactly one place, which object a store's change notifications carry.
///
/// EVERY reader goes through this. `StudyPlanStoreChange.post(from:)` uses it to decide what to put in
/// `object`, and a consumer uses it to decide whether an event is its own — so the two sides cannot
/// drift apart the way they did while the post and the check were written independently.
enum StudyPlanChangeScope {

    /// How many forwarding hops are followed before the walk gives up.
    ///
    /// A safety net, not the mechanism: cycle detection below is what makes the walk terminate for
    /// every possible graph. The depth bound only stops a pathological chain of DISTINCT stores from
    /// costing unbounded time in a notification path.
    static let maximumHops = 8

    /// The object a change notification for `store` carries.
    ///
    /// Iterative, not recursive: each step takes ONE `changeSource` hop and the loop owns the walking.
    /// A cycle — including a store that forwards to itself, which would be a bug rather than a graph
    /// feature — is detected by object identity and stops the walk instead of spinning. The object
    /// that closes the cycle is returned as the identity, which is stable and comparable.
    ///
    /// A struct conformance is boxed fresh by `as AnyObject` on every call, so its identity is not
    /// stable and cannot scope anything. That is not a defect to work around: a value type stores
    /// nothing durably, so it never posts. Only the reference-typed stores are scoped.
    static func identity(of store: any StudyPlanStore) -> AnyObject {
        var current: AnyObject = store as AnyObject
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(current)]

        for _ in 0..<maximumHops {
            guard let asStore = current as? any StudyPlanStore,
                  let forwarding = asStore as? any StudyPlanChangeForwarding
            else { return current }

            let next = forwarding.changeSource
            let identity = ObjectIdentifier(next)

            // Cycle (or a store forwarding to itself): stop HERE rather than looping or recursing.
            if seen.contains(identity) { return next }

            seen.insert(identity)
            current = next
        }

        return current
    }

    /// Whether `notification` was raised by the store behind `store`.
    ///
    /// THE FILTER A CONSUMER MUST USE. Nil `object` (a sender that posted without one) is refused:
    /// an unscoped event cannot be attributed, and refreshing on it would let another account's
    /// write repaint this student's screen.
    static func accepts(_ notification: Notification, from store: any StudyPlanStore) -> Bool {
        guard notification.name == .studyPlanStoreDidChange else { return false }
        guard let origin = notification.object as AnyObject? else { return false }
        return origin === identity(of: store)
    }
}

/// The one place a change is announced, so every implementation behaves identically.
///
/// Posted from the **storage layer**, never from a decorator: a decorator that also posted would make
/// one write look like two, and a reader that reloads per event would reload twice for every save.
enum StudyPlanStoreChange {

    /// Announce a completed mutation. Call this only after the write returned without throwing —
    /// a failed write changed nothing and must not look like a change.
    ///
    /// Deliberately NOT wrapped in `MainActor.run`: the object is the store itself, which is not
    /// `Sendable`, so hopping it to the main actor would be a data race the compiler is right to
    /// refuse. `NotificationCenter.post` is thread-safe, and a reader declares its own queue.
    ///
    /// The carried object is resolved through `StudyPlanChangeScope`, so what is posted and what a
    /// reader compares against are produced by the same function.
    static func post(from store: any StudyPlanStore) {
        NotificationCenter.default.post(
            name: .studyPlanStoreDidChange,
            object: StudyPlanChangeScope.identity(of: store)
        )
    }
}

/// One stored record that could not be read during a load.
///
/// Carried rather than thrown: one corrupt plan must not hide the student's other plans (FIX-06),
/// and it must not be silently replaced either — so a read returns the records it could read and
/// reports the ones it could not here, where the UI can say so.
struct StudyPlanLoadIssue: Equatable, Sendable {
    enum Kind: Equatable, Sendable { case plan, session }

    let id: String
    let reason: String
    let kind: Kind
}

extension StudyPlanStore {
    /// Default: no partial diagnostics.
    ///
    /// A file or in-memory store reads one document and either succeeds or throws, so it has
    /// nothing partial to report. The Firestore store overrides this — and every decorator must
    /// forward it, because this default would otherwise hide the inner store's issues.
    func loadIssues() async -> [StudyPlanLoadIssue] { [] }

    /// The whole load, plans and their problems TOGETHER.
    ///
    /// WHY THIS EXISTS (FIX-06 follow-up): a mutable `lastIssues` on the store associates issues
    /// with whichever load happened to finish last, so two concurrent loads, an account switch or a
    /// stale callback can pair plan A with plan B's issues. Returning both from one call makes the
    /// association structural — there is nothing to get out of step. The default composes the two
    /// older requirements, so a store that has nothing partial inherits a correct implementation.
    ///
    /// NOTE FOR IMPLEMENTORS: because this default calls `loadIssues()`, a conformance that implements
    /// `loadIssues()` IN TERMS OF `loadAll()` must implement `loadAll()` itself as well — otherwise the
    /// two defaults call each other forever. `FirestoreStudyPlanStore` implements both, which is what
    /// makes its delegation safe; `ReminderSyncingStudyPlanStore` delegates `loadIssues()` to its
    /// wrapped store instead, so it is safe either way.
    func loadAll() async throws -> StudyPlanLoadResult {
        StudyPlanLoadResult(plans: try await all(), issues: await loadIssues())
    }

    /// Refuses a stale delete, then removes the plan.
    ///
    /// Implemented once, in the extension, so every store enforces the same rule: a conformance only
    /// has to supply `plan(id:)` and `delete(id:)`. A store that can check the version more cheaply
    /// (the Firestore store already reads the parent) may override it.
    ///
    /// A plan that is no longer stored is NOT a conflict — deleting something already gone is the
    /// outcome the caller asked for, and reporting staleness there would be a false alarm.
    func delete(_ plan: StudyPlan) async throws {
        // `self.plan(id:)` — the parameter shadows the method of the same name.
        if let stored = try await self.plan(id: plan.id),
           !StudyPlanWriteGuard.isWriteCurrent(incoming: plan.revision, stored: stored.revision) {
            throw StudyPlanError.staleWrite(expected: plan.revision, stored: stored.revision)
        }
        try await delete(id: plan.id)
    }
}

/// One load's outcome: the plans it could read, and the records it could not.
struct StudyPlanLoadResult: Equatable, Sendable {
    var plans: [StudyPlan]
    var issues: [StudyPlanLoadIssue]

    static let empty = StudyPlanLoadResult(plans: [], issues: [])
}

/// Failures from the plan layer, in the app's own vocabulary.
enum StudyPlanError: Error, Equatable {

    /// The local store could not be read or written.
    case storageFailed

    /// A stored plan is plan-shaped but unreadable, so it was NOT dropped and NOT replaced.
    ///
    /// Raised instead of silently skipping the document: a plan that vanishes from the list is one
    /// the student re-creates, and the write after that overwrites the very document nobody could
    /// read. Surfacing it keeps the evidence and stops the destructive round trip.
    case unreadableStoredPlan(id: String)

    /// A session transition was refused, and the refusal must be visible.
    ///
    /// Carries the reason so the UI can say WHAT was protected instead of a generic failure. It is
    /// deliberately an error rather than a silent no-op: a refused transition that looks like a
    /// successful one is how a student "completes" a session whose real state this build cannot read.
    case sessionTransitionRefused(reason: String)

    /// The caller's plan is out of date (FD-17).
    ///
    /// `expected` is the revision the caller held; `stored` is what the store has now. The write is
    /// refused instead of applied, because applying it would silently revert whatever the newer
    /// writer changed — a completed session, a reschedule, a whole re-plan. Both numbers are carried
    /// so the screen can re-read and retry deliberately rather than guess.
    case staleWrite(expected: Int, stored: Int)

    /// The write would destroy learning evidence (FD-11).
    ///
    /// Raised by the STORE, not by a screen: a banner asks politely, this refuses. `sessionIDs` are
    /// the completed sessions that the incoming plan drops or un-completes, named so the caller can
    /// say which record it is protecting.
    case wouldEraseLearningHistory(planID: String, sessionIDs: [String])

    /// The plan id belongs to another account (account isolation).
    ///
    /// A client should never be able to reach this — the query is scoped by `ownerUid` and the rules
    /// refuse a foreign owner — but a stale id from a previous session is exactly the case where
    /// defence in depth earns its keep.
    case notOwner(planID: String)

    /// The save is too large to publish atomically (FD-16).
    ///
    /// REFUSED BEFORE ANYTHING IS WRITTEN, and that ordering is the whole point. Chunking a save
    /// across several batches silently downgraded "atomic" to "partially committed": a failure between
    /// chunks left a plan with some of its sessions stored and the rest not, which is precisely the
    /// partial persistence the single batch exists to prevent. A refusal is recoverable; a half-written
    /// week is not.
    ///
    /// The limit is not arbitrary — see `FirestoreStudyPlanStore.maxSessionOperationsPerSave`, which
    /// derives it from Firestore's document-access budget for a batched request.
    case atomicSaveTooLarge(operations: Int, limit: Int)

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed:
            .server(reference: "study-plan-store-failed")
        case .unreadableStoredPlan:
            .server(reference: "study-plan-unreadable")
        case .sessionTransitionRefused:
            // Not a server failure: the session is locked because its stored status came from a
            // newer build. The reference is what the diagnostics screen resolves to that sentence.
            .server(reference: "study-plan-locked-session")
        case .staleWrite:
            // A conflict, and the honest instruction is "read it again", not "try again": the retry
            // succeeds only once the newer document has been seen.
            .server(reference: "study-plan-stale-write")
        case .wouldEraseLearningHistory:
            .server(reference: "study-plan-history-protected")
        case .notOwner:
            // A permission answer, not a failure: `notPermitted` exists for exactly this and carries
            // the app's own "you cannot do that here" tone rather than a retry suggestion.
            .notPermitted
        case .atomicSaveTooLarge:
            // A server-side limit rather than a defect, and retrying the same plan cannot help — the
            // reference is what the diagnostics screen resolves to "this plan is too large to save at
            // once", which is a plan-size problem the student can act on.
            .server(reference: "study-plan-save-too-large")
        }
    }
}

// MARK: - Destructive-write protection (FD-11)

/// The ONE definition of "this write would destroy learning evidence".
///
/// WHY THIS IS A DOMAIN RULE AND NOT A SCREEN RULE
/// ----------------------------------------------
/// A banner that warns before deleting is a request; it protects nothing from a second code path, a
/// retry, an offline replay or a caller written next term. Three stores write plans — file, in-memory
/// and Firestore — and a re-plan, a reset and a delete all travel through them. Putting the rule in
/// one pure function and calling it from every `add`/`delete` means evidence survives regardless of
/// which screen asked, and the rule can be tested without a store, a screen or a network.
///
/// WHAT COUNTS AS EVIDENCE
/// -----------------------
/// A `.completed` session, and a session carrying an unsupported stored status (a value written by a
/// build that knows more than this one — nobody here can say it was not study). `.skipped` is
/// deliberately NOT evidence: skipping records "not studied", so dropping it destroys nothing, while
/// refusing to let it go would strand a plan the student has moved on from.
///
/// Evidence may MOVE (a re-plan may reschedule the remainder) and may be carried forward verbatim, but
/// it may not be dropped and may not be un-completed.
enum StudyPlanWriteGuard {

    /// Whether an incoming write may replace the stored version (FD-17).
    ///
    /// THREE CASES, and the difference between them is the whole point:
    ///
    /// 1. **Same version** — the caller loaded the document and nothing has changed since. Allowed.
    /// 2. **New plan, or a document written before FD-17** — both sides are `0`, because a legacy
    ///    document has no `revision` field and a plan the wizard just built has never been stored.
    ///    Allowed, and this is the ONLY case in which a `0` is accepted against anything: the write
    ///    initialises the sequence to 1, and a second concurrent writer then finds 1 — its `0` no
    ///    longer matches, so it is refused. Server-side the same transition is enforced
    ///    (`new == old + 1`), which is what makes the initialisation safe rather than merely polite.
    /// 3. **Unversioned or stale caller against a versioned document** — the caller offers `0` while
    ///    the store holds 1 or more. REFUSED. The first version of this rule accepted every `0` as an
    ///    opt-out, which left a blind-overwrite path open to exactly the careless caller the check
    ///    exists for; that bypass is now closed.
    ///
    /// A caller holding no version can therefore no longer clobber a plan it never read. The only
    /// remaining escape is to read the plan first, which is the behaviour the rule wants.
    static func isWriteCurrent(incoming: Int, stored: Int) -> Bool {
        if incoming == stored { return true }
        return incoming == 0 && stored == 0
    }

    /// The version a store must write when the check above passes.
    static func nextRevision(after stored: Int) -> Int { stored + 1 }

    /// The completed/unreadable sessions in `stored` that writing `incoming` would lose.
    ///
    /// - Returns: the affected session ids, sorted, so two runs produce equal values and a test can
    ///   assert on them. Empty means the write destroys no evidence.
    static func evidenceAtRisk(stored: [StudySession], incoming: [StudySession]) -> [String] {
        // A dictionary, not `Dictionary(uniqueKeysWithValues:)`: a duplicated id in `incoming` must
        // not trap. The last one wins, matching what the store would write.
        var kept: [String: StudySession] = [:]
        for session in incoming { kept[session.id] = session }

        var atRisk: [String] = []
        for session in stored {
            guard let replacement = kept[session.id] else {
                // Dropped entirely. Only evidence matters; a pending session may be re-planned away.
                if session.status == .completed || session.hasUnsupportedStatus {
                    atRisk.append(session.id)
                }
                continue
            }
            if session.status == .completed, replacement.status != .completed {
                atRisk.append(session.id)
            } else if session.hasUnsupportedStatus, replacement.storedStatus != session.storedStatus {
                // The newer build's status must travel back byte-for-byte, or a plain save of an
                // unrelated session would rewrite someone else's evidence.
                atRisk.append(session.id)
            }
        }
        return atRisk.sorted()
    }

    /// The sessions that make deleting `storedPlan` destructive, sorted. Empty means delete is safe.
    ///
    /// Deleting the plan is the one operation that removes sessions from storage for good, so it is the
    /// one that needs the strictest answer. A plan holding completed sessions is refused rather than
    /// removed — the student can start a new plan, and the record of what they actually studied stays
    /// derivable for F07.
    static func evidenceBlockingDeletion(of storedPlan: StudyPlan) -> [String] {
        evidenceBlockingDeletion(of: storedPlan.sessions)
    }

    /// The same rule for a caller that has the sessions but not a whole `StudyPlan` — the Firestore
    /// store reads a subcollection and a parent document separately, so it never assembles a plan
    /// merely to ask this question.
    static func evidenceBlockingDeletion(of sessions: [StudySession]) -> [String] {
        sessions
            .filter { $0.status == .completed || $0.hasUnsupportedStatus }
            .map(\.id)
            .sorted()
    }
}

// MARK: - Local → Firebase migration

/// Copies plans from a local store into a remote one, safely and idempotently.
///
/// WHY A SEPARATE TYPE RATHER THAN A FLAG ON A STORE
/// ------------------------------------------------
/// The local and remote stores must not know about each other: `FileStudyPlanStore` knows nothing about
/// Firebase, and `FirestoreStudyPlanStore` is designed to be wrapped and must not reach for a file. A
/// small type holding two `StudyPlanStore`s composes them without either learning about the other, and
/// it works identically in a test with two in-memory stores.
///
/// THE THREE PROPERTIES THAT MATTER
/// -------------------------------
/// 1. **Idempotent.** A second run writes nothing, because the destination's copy is already at least
///    as new. A migration that re-wrote on every launch would bump `revision` and fire a change
///    notification for every plan, every time the app opened.
/// 2. **Never destructive.** It only writes. It does not delete local plans, does not delete remote
///    plans, and does not overwrite a remote plan newer than the local copy — that remote copy may be
///    the one the student is using on another device.
/// 3. **Never throws.** One bad plan must not abort the other nine; failures are reported per plan so
///    the caller can log them and retry on the next launch.
struct StudyPlanMigrator {

    /// What one run did, so a caller can log it and a test can assert idempotency.
    struct Outcome: Equatable, Sendable {
        /// Plan ids written to the destination.
        var migrated: [String] = []
        /// Plan ids already present and at least as new remotely.
        var skipped: [String] = []
        /// Plan ids NOT uploaded because their owner could not be established. They stay on the
        /// device, untouched and recoverable, rather than being assigned to whoever is signed in.
        var unresolved: [String] = []
        /// Plan ids the destination refused, with the reason.
        var failed: [Failed] = []

        struct Failed: Equatable, Sendable {
            var id: String
            var reason: String
        }
    }

    let source: any StudyPlanStore
    let destination: any StudyPlanStore

    /// Copies every readable local plan the destination does not already have.
    ///
    /// A plan that cannot be READ locally is deliberately not migrated: `loadAll()` reports it as an
    /// issue, and inventing a replacement would be worse than leaving it where it is.
    func run() async -> Outcome {
        var outcome = Outcome()

        guard let local = try? await source.loadAll() else { return outcome }
        guard let remoteResult = try? await destination.loadAll() else {
            // Without knowing what the destination holds, every write could overwrite a newer remote
            // copy. Failing closed is the only safe direction, and the next launch retries.
            outcome.failed = local.plans.map { Outcome.Failed(id: $0.id, reason: "destination unreadable") }
            return outcome
        }

        var remote: [String: StudyPlan] = [:]
        for plan in remoteResult.plans { remote[plan.id] = plan }

        for plan in local.plans {
            // OWNERSHIP BEFORE ANYTHING ELSE (corrected 9 Dec 2026).
            //
            // A plan with no recorded owner cannot be attributed to the account that happens to be
            // signed in. Uploading it would ASSIGN ownership nobody verified: after A signs out and B
            // signs in, A's local study would silently become B's, and A would never see it again.
            // It stays on the device and is reported as unresolved — recoverable — instead.
            guard plan.ownerUid != nil else {
                outcome.unresolved.append(plan.id)
                continue
            }

            if let existing = remote[plan.id], existing.updatedAt >= plan.updatedAt {
                // Already migrated, or the remote copy is newer — the student may have edited it on
                // another device, in which case the local copy is the stale one.
                outcome.skipped.append(plan.id)
                continue
            }
            // Offer the version the destination actually holds (or `0` when it holds nothing), so the
            // FD-17 check passes and the DESTINATION decides the next revision.
            var candidate = plan
            candidate.revision = remote[plan.id]?.revision ?? 0
            do {
                _ = try await destination.add(candidate)
                outcome.migrated.append(plan.id)
            } catch {
                outcome.failed.append(Outcome.Failed(id: plan.id, reason: String(describing: error)))
            }
        }

        return outcome
    }
}

// MARK: - Canonical learning history (FD-11)

/// One durable record that study happened.
///
/// WHY THIS EXISTS
/// ---------------
/// F06 owns SCHEDULING; the evidence that study occurred belongs to the activity log the platform
/// already plans (`activityEvents`, docs/02 §6). Without it, deleting or re-planning a plan destroyed
/// the only copy of "45 minutes of Databases on Tuesday", and the store could protect that only by
/// REFUSING the deletion — a temporary safety guard, not a solution, because a student must be able to
/// clear a finished term's schedule.
///
/// WHY THE ID IS DERIVED, NOT RANDOM
/// --------------------------------
/// `session-<planId>-<sessionId>` makes the write IDEMPOTENT: archiving the same session twice lands on
/// the same document, so a retry after a network failure, a double tap or a migration replay cannot
/// create duplicate evidence. A random id would silently double every total F07 derives.
///
/// ESTIMATED vs MEASURED TIME
/// --------------------------
/// The two are SEPARATE FIELDS and must never be collapsed. `estimatedMinutes` is what the student
/// planned; `measuredMinutes` is what was actually observed, and today it is `nil` because a session
/// records when it was STARTED but not when it was finished, so elapsed time is simply not derivable.
/// Writing the estimate into the measured field would convert a guess into a measurement and every
/// average built on it afterwards would inherit the error.
struct LearningHistoryEvent: Equatable, Sendable {
    /// The canonical record id: stable, derived, unique per completed session.
    let id: String
    /// Who studied. The rules require this to equal the caller, so evidence cannot be filed against
    /// another account.
    let ownerUid: String
    let planId: String
    let sessionId: String
    let subject: String

    /// What the archive PRESERVES rather than normalises: `completed` or `skipped`.
    ///
    /// ADDED 10 DECEMBER 2026 for the F07 progress archive. Without it the archive could not tell a
    /// skipped session from a studied one, so any reader downstream had to assume — and assuming
    /// "completed" would credit study that never happened. A skipped session is evidence, not activity.
    let outcome: StudySessionStatus

    /// Minutes the student planned to study. A plan, never a measurement.
    let estimatedMinutes: Int

    /// Minutes actually measured, or `nil` when the app cannot know (see the note above).
    let measuredMinutes: Int?

    /// When the session was PLANNED for. Recorded for reference only — it is NOT the activity date.
    let scheduledAt: Date

    /// When the student said they finished it — the event's activity date.
    ///
    /// This is the ONLY honest source for "when did this study happen", and it is why `completedAt`
    /// exists on `StudySession`. It is still self-reported: it dates the study, it does not measure it.
    let completedAt: Date

    /// The deterministic id for one session's evidence.
    static func makeID(planId: String, sessionId: String) -> String {
        "session-\(planId)-\(sessionId)"
    }

    init(planId: String, session: StudySession, ownerUid: String, completedAt: Date) {
        self.id = Self.makeID(planId: planId, sessionId: session.id)
        self.ownerUid = ownerUid
        self.planId = planId
        self.sessionId = session.id
        self.subject = session.subject
        // PRESERVED, NOT DERIVED. The gate already treats a completed session as the only evidence
        // worth archiving; the skip case is kept so a future writer can archive it honestly too.
        self.outcome = session.status
        self.estimatedMinutes = session.estimatedMinutes
        // NOT `session.estimatedMinutes`. There is no measured duration — a start and an end are not
        // both retained — so the honest value is "unknown". See the type's note.
        self.measuredMinutes = nil
        self.scheduledAt = session.scheduledAt
        self.completedAt = completedAt
    }

    /// Rebuilds an event from its ARCHIVED form.
    ///
    /// The reader needs this and cannot use the initialiser above, which requires a live `StudySession`
    /// — precisely the record that no longer exists once a plan is deleted. Kept separate so a reader
    /// can only reconstruct what was actually stored: every parameter is a field the writer wrote, and
    /// `measuredMinutes` stays optional because the archive genuinely does not know it.
    init(
        id: String,
        ownerUid: String,
        planId: String,
        sessionId: String,
        subject: String,
        outcome: StudySessionStatus,
        estimatedMinutes: Int,
        measuredMinutes: Int?,
        scheduledAt: Date,
        completedAt: Date
    ) {
        self.id = id
        self.ownerUid = ownerUid
        self.planId = planId
        self.sessionId = sessionId
        self.subject = subject
        self.outcome = outcome
        self.estimatedMinutes = estimatedMinutes
        self.measuredMinutes = measuredMinutes
        self.scheduledAt = scheduledAt
        self.completedAt = completedAt
    }
}

/// Somewhere durable to put learning evidence before the scheduling records are removed.
///
/// A protocol so the store never learns which database holds the log, and so a test can assert the
/// gate with no network at all.
protocol LearningHistoryRecording: Sendable {
    /// Records one event. Must be IDEMPOTENT: recording the same event twice leaves one record.
    /// Throwing means "not durable", and the caller must then refuse to delete.
    func record(_ event: LearningHistoryEvent) async throws
}

/// The READ side of the same archive (added 10 December 2026).
///
/// WHY IT TOOK A SECOND PROTOCOL. `LearningHistoryRecording` is deliberately write-only: the deletion
/// gate only ever needs to know that evidence is durable, so it never reads anything back. F07's
/// progress screen is the opposite — it derives the streak, the heatmap and the study minutes from
/// sessions whose plan no longer exists, and the only honest place to get them is this archive. Rather
/// than let F07 open the collection itself (a second reader, a second set of field names, a second
/// chance to disagree), the owner of the data exposes the read, and F07 consumes it through a seam of
/// its own (`ArchivedLearningHistoryReading`).
///
/// IT IS DELIBERATELY NOT A STORE: one method, no write path, so nothing outside F06 can create,
/// amend or delete history through this protocol.
protocol LearningHistoryReading: Sendable {
    /// Every archived event for one account, newest activity first.
    ///
    /// - Parameter ownerUid: whose archive to read. Required, not optional: the archive refuses evidence
    ///   filed against another account, so a read that did not name an account would be a read of
    ///   everyone's. The implementation still filters on the stored field — the rules enforce it, and
    ///   the query states it.
    /// - Returns: the events that could be read. A re-read returns the SAME set, because every document
    ///   id is derived from `(planId, sessionId)`: a caller may therefore deduplicate by id without
    ///   asking whether two reads were the same read.
    func recordedEvents(ownerUid: String) async throws -> [LearningHistoryEvent]
}

/// The rule that decides whether scheduling records may be removed.
///
/// Kept separate from the stores so the decision is one function, testable without a store, a screen
/// or a network — and so every store answers the deletion question identically.
enum LearningHistoryGate {

    /// Makes evidence durable for one plan's sessions, then returns the sessions that still BLOCK deletion.
    ///
    /// - Returns: an empty array when it is safe to delete; otherwise the ids still blocking, sorted.
    ///
    /// - A session with NO completion instant blocks, because the event would have to be dated with
    ///   `scheduledAt` — inventing an activity date. Sessions marked done before `completedAt` existed
    ///   are exactly this case, so the temporary refusal survives for them rather than being satisfied
    ///   with a guess.
    /// - `nil` recorder means NO DURABLE HOME IS CONFIGURED, so every completed session blocks. That is
    ///   the temporary guard, retained deliberately.
    /// - A recorder that throws leaves its sessions blocking for the same reason.
    static func evidenceBlockingDeletion(
        planId: String,
        sessions: [StudySession],
        ownerUid: String,
        recorder: (any LearningHistoryRecording)?
    ) async -> [String] {
        let evidence = sessions.filter { $0.status == .completed || $0.hasUnsupportedStatus }
        guard !evidence.isEmpty else { return [] }

        // UNDATABLE EVIDENCE CANNOT BE ARCHIVED HONESTLY, so it keeps blocking.
        let undatable = evidence.filter { $0.completedAt == nil }
        guard undatable.isEmpty else { return undatable.map(\.id).sorted() }

        guard let recorder else { return evidence.map(\.id).sorted() }

        for session in evidence {
            guard let completedAt = session.completedAt else {
                return evidence.map(\.id).sorted()
            }
            let event = LearningHistoryEvent(
                planId: planId,
                session: session,
                ownerUid: ownerUid,
                completedAt: completedAt
            )
            do {
                try await recorder.record(event)
            } catch {
                // Not durable — say so by leaving it blocking rather than deleting anyway.
                return evidence.map(\.id).sorted()
            }
        }
        return []
    }
}
