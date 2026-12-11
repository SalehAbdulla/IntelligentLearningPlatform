//
//  StudyPlanStoreTests.swift
//  StudyForgeTests
//
//  Tests for the study-plan models and their stores.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Model

@Suite("Study plan model")
struct StudyPlanModelTests {

    private func plan() -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, deadline: nil, intensity: .balanced),
            sessions: [
                StudySession(id: "s1", subject: "Maths", estimatedMinutes: 45,
                             scheduledAt: Date(timeIntervalSince1970: 1_000_000), status: .pending),
                StudySession(id: "s2", subject: "Maths", estimatedMinutes: 45,
                             scheduledAt: Date(timeIntervalSince1970: 1_000_000), status: .completed),
            ]
        )
    }

    @Test("A plan round-trips through JSON without losing its sessions or input")
    func codableRoundTrip() throws {
        let original = plan()
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StudyPlan.self, from: data)

        #expect(decoded == original)
        #expect(decoded.input.intensity == .balanced)
        #expect(decoded.sessions.count == 2)
    }

    @Test("Pending sessions exclude the ones already handled")
    func pendingSessions() {
        #expect(plan().pendingSessions.map(\.id) == ["s1"])
    }
}

// MARK: - Store

@Suite("Study plan store")
struct StudyPlanStoreTests {

    private func plan(id: String, updatedAt: Date) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: [],
            updatedAt: updatedAt
        )
    }

    @Test("The in-memory store returns plans most recently updated first")
    func inMemoryOrdersNewestFirst() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [
            plan(id: "old", updatedAt: .now.addingTimeInterval(-3600)),
            plan(id: "new", updatedAt: .now),
        ])
        #expect(try await store.all().map(\.id) == ["new", "old"])
    }

    @Test("The in-memory store adds, looks up and deletes")
    func inMemoryCRUD() async throws {
        let store = InMemoryStudyPlanStore()
        let record = plan(id: "p1", updatedAt: .now)

        try await store.add(record)
        #expect(try await store.plan(id: "p1") == record)

        try await store.delete(id: "p1")
        #expect(try await store.plan(id: "p1") == nil)
    }

    @Test("The in-memory store surfaces a forced failure")
    func inMemoryFailureIsReported() async {
        let store = InMemoryStudyPlanStore()
        await store.forceFailure(.storageFailed)
        await #expect(throws: StudyPlanError.self) {
            try await store.all()
        }
    }

    @Test("The file store persists plans across instances")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("plan-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileStudyPlanStore(directory: directory).add(plan(id: "p1", updatedAt: .now))
        #expect(try await FileStudyPlanStore(directory: directory).plan(id: "p1")?.id == "p1")
    }

    @Test("Study-plan store failures map to the app's single user-facing error")
    func errorMapsToAppError() {
        #expect(StudyPlanError.storageFailed.asAppError == AppError.server(reference: "study-plan-store-failed"))
    }
}

// MARK: - FD-17 revisions and FD-11 history protection

@Suite("Study plan writes (FD-17, FD-11)")
struct StudyPlanWriteGuardTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(
        _ id: String,
        status: StudySessionStatus = .pending,
        day: Int = 0,
        storedStatus: String? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: "Maths",
            estimatedMinutes: 45,
            scheduledAt: base.addingTimeInterval(Double(day) * 86_400),
            status: status,
            storedStatus: storedStatus
        )
    }

    private func plan(
        id: String = "p1",
        sessions: [StudySession] = [],
        updatedAt: Date? = nil
    ) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            updatedAt: updatedAt ?? base
        )
    }

    private func refusal(_ body: () async throws -> Void) async -> StudyPlanError? {
        do { try await body(); return nil } catch let error as StudyPlanError { return error } catch { return nil }
    }

    // MARK: FD-17

    @Test("A first write is version 1, and the store returns that version")
    func createAssignsFirstRevision() async throws {
        let store = InMemoryStudyPlanStore()
        let created = try await store.add(plan())

        // The RETURN VALUE is what the caller must keep; the plan it passed in still says 0.
        #expect(created.revision == 1)
        #expect(try await store.plan(id: "p1")?.revision == 1)
    }

    @Test("Writing with the returned version succeeds and advances it")
    func consecutiveWritesAdvance() async throws {
        let store = InMemoryStudyPlanStore()
        var current = try await store.add(plan())
        current.sessions = [session("s1")]
        current.updatedAt = base.addingTimeInterval(60)

        let second = try await store.add(current)
        #expect(second.revision == 2)
    }

    @Test("A stale write is refused, and the newer document is left untouched")
    func staleWriteRefused() async throws {
        let store = InMemoryStudyPlanStore()
        let loaded = try await store.add(plan())

        var newer = loaded
        newer.updatedAt = base.addingTimeInterval(60)
        _ = try await store.add(newer)                     // takes the plan to version 2

        // A second device still holds version 1 and tries to write: refused, not applied.
        let refused = await refusal { _ = try await store.add(loaded) }
        #expect(refused == .staleWrite(expected: 1, stored: 2))
        #expect(try await store.plan(id: "p1")?.revision == 2)
    }

    @Test("A plan stored before the revision field existed decodes as version 0 and still saves")
    func legacyPlanDecodesAsZero() async throws {
        // The shape `study-plans.json` had before FD-17: no `revision` key at all.
        let json = """
        {"id":"p1","input":{"subjects":["Maths"],"weeklyHours":8,"intensity":"balanced",
        "examDates":[],"blockedDays":[],"timeBlocks":[]},"sessions":[],
        "createdAt":0,"updatedAt":0}
        """
        let decoded = try JSONDecoder().decode(StudyPlan.self, from: Data(json.utf8))
        #expect(decoded.revision == 0)

        // 0 means "no version held", so the write is accepted and starts the sequence.
        let store = InMemoryStudyPlanStore(seededWith: [decoded])
        let saved = try await store.add(decoded)
        #expect(saved.revision == 1)
    }

    @Test("Revision is metadata: a stored plan still equals the plan that was written")
    func revisionIsNotContent() async throws {
        let store = InMemoryStudyPlanStore()
        let written = plan(sessions: [session("s1")])
        let stored = try await store.add(written)

        // The whole existing suite asserts on this equality; version 1 vs 0 must not break it.
        #expect(stored == written)
        #expect(stored.revision != written.revision)
    }
}

// MARK: - FD-11 evidence protection

@Suite("Study plan history protection (FD-11)")
struct StudyPlanHistoryGuardTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(
        _ id: String,
        status: StudySessionStatus = .pending,
        storedStatus: String? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: "Maths",
            estimatedMinutes: 45,
            scheduledAt: base,
            status: status,
            storedStatus: storedStatus
        )
    }

    private func plan(sessions: [StudySession], updatedAt: Date? = nil) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            updatedAt: updatedAt ?? base
        )
    }

    // MARK: The guard in isolation — no store, no screen, no network

    @Test("Dropping a completed session is evidence at risk; dropping a pending one is not")
    func guardSeparatesEvidenceFromWork() {
        let completed = session("done", status: .completed)
        let pending = session("todo")

        #expect(StudyPlanWriteGuard.evidenceAtRisk(stored: [completed, pending], incoming: []) == ["done"])
        #expect(StudyPlanWriteGuard.evidenceAtRisk(stored: [completed], incoming: [completed]).isEmpty)
    }

    @Test("Un-completing a completed session is evidence at risk")
    func guardRefusesUncompletion() {
        let completed = session("done", status: .completed)
        let reopened = session("done", status: .pending)

        #expect(StudyPlanWriteGuard.evidenceAtRisk(stored: [completed], incoming: [reopened]) == ["done"])
    }

    @Test("A status from a newer build must travel back byte-for-byte")
    func guardProtectsUnsupportedStatus() {
        let newer = session("s1", storedStatus: "missed")

        #expect(StudyPlanWriteGuard.evidenceAtRisk(stored: [newer], incoming: [newer]).isEmpty)
        #expect(
            StudyPlanWriteGuard.evidenceAtRisk(stored: [newer], incoming: [session("s1")]) == ["s1"],
            "rewriting 'missed' as 'pending' destroys a record this build cannot read"
        )
    }

    // MARK: At the store — the level that actually refuses

    @Test("A re-plan that drops a completed session is refused by the store")
    func storeRefusesDroppingEvidence() async throws {
        let store = InMemoryStudyPlanStore()
        var current = try await store.add(plan(sessions: [
            session("done", status: .completed), session("todo"),
        ]))

        current.sessions = [session("todo")]        // the completed session would vanish
        current.updatedAt = base.addingTimeInterval(60)

        var refused: StudyPlanError?
        do { _ = try await store.add(current) } catch let error as StudyPlanError { refused = error }

        #expect(refused == .wouldEraseLearningHistory(planID: "p1", sessionIDs: ["done"]))
        // Nothing was written: the evidence is still there.
        #expect(try await store.plan(id: "p1")?.sessions.count == 2)
    }

    @Test("A re-plan that carries completed history forward is allowed")
    func storeAllowsPreservingReplan() async throws {
        let store = InMemoryStudyPlanStore()
        var current = try await store.add(plan(sessions: [
            session("done", status: .completed), session("todo"),
        ]))

        // What `ReplanProposal` does: keep history by id, replace the rest.
        current.sessions = [session("done", status: .completed), session("new-todo")]
        current.updatedAt = base.addingTimeInterval(60)

        let stored = try await store.add(current)
        #expect(stored.sessions.contains { $0.id == "done" && $0.status == .completed })
    }

    @Test("Deleting a plan that holds completed study is refused")
    func storeRefusesDestructiveDelete() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [
            session("done", status: .completed),
        ])])

        var refused: StudyPlanError?
        do { try await store.delete(id: "p1") } catch let error as StudyPlanError { refused = error }

        #expect(refused == .wouldEraseLearningHistory(planID: "p1", sessionIDs: ["done"]))
        #expect(try await store.plan(id: "p1") != nil, "the plan is still there")
    }

    @Test("A plan with no completed sessions can still be deleted")
    func storeAllowsHarmlessDelete() async throws {
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session("todo")])])
        try await store.delete(id: "p1")
        #expect(try await store.plan(id: "p1") == nil)
    }
}

// MARK: - Local → remote migration

@Suite("Study plan migration")
struct StudyPlanMigrationTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(_ id: String) -> StudySession {
        StudySession(id: id, subject: "Maths", estimatedMinutes: 45, scheduledAt: base)
    }

    private func plan(
        sessions: [StudySession],
        updatedAt: Date? = nil,
        ownerUid: String? = "u1"
    ) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            updatedAt: updatedAt ?? base,
            ownerUid: ownerUid
        )
    }

    @Test("An ownerless local plan is NOT uploaded — it is left unresolved on the device")
    func migrationRefusesOwnerlessPlans() async throws {
        // The A→B case: A studied locally before signing in, B signs in next. Uploading would assign
        // A's plan to B. It must stay unresolved instead.
        let local = InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [session("s1")], ownerUid: nil),
        ])
        let remote = InMemoryStudyPlanStore()

        let outcome = await StudyPlanMigrator(source: local, destination: remote).run()

        #expect(outcome.migrated.isEmpty)
        #expect(outcome.unresolved == ["p1"])
        #expect(try await remote.plan(id: "p1") == nil, "B must not inherit A's plan")
        #expect(try await local.plan(id: "p1") != nil, "and A's copy is preserved, not destroyed")
    }

    @Test("A local plan is copied into an empty destination")
    func migrationCopiesPlans() async throws {
        let local = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session("s1")])])
        let remote = InMemoryStudyPlanStore()

        let outcome = await StudyPlanMigrator(source: local, destination: remote).run()

        #expect(outcome.migrated == ["p1"])
        #expect(outcome.failed.isEmpty)
        #expect(try await remote.plan(id: "p1")?.sessions.map(\.id) == ["s1"])
    }

    @Test("Migration is idempotent: the second run writes nothing and bumps no version")
    func migrationIsIdempotent() async throws {
        let local = InMemoryStudyPlanStore(seededWith: [plan(sessions: [session("s1")])])
        let remote = InMemoryStudyPlanStore()
        let migrator = StudyPlanMigrator(source: local, destination: remote)

        _ = await migrator.run()
        let afterFirst = try await remote.plan(id: "p1")?.revision

        let second = await migrator.run()

        #expect(second.migrated.isEmpty)
        #expect(second.skipped == ["p1"])
        // A re-write would have taken the version higher; idempotency is visible in the number.
        #expect(try await remote.plan(id: "p1")?.revision == afterFirst)
    }

    @Test("Migration never overwrites a newer remote plan")
    func migrationKeepsNewerRemote() async throws {
        let localPlan = plan(sessions: [session("local")], updatedAt: base)
        let remotePlan = plan(sessions: [session("remote")], updatedAt: base.addingTimeInterval(3_600))

        let remote = InMemoryStudyPlanStore(seededWith: [remotePlan])
        let outcome = await StudyPlanMigrator(
            source: InMemoryStudyPlanStore(seededWith: [localPlan]),
            destination: remote
        ).run()

        #expect(outcome.skipped == ["p1"])
        #expect(try await remote.plan(id: "p1")?.sessions.map(\.id) == ["remote"])
    }

    @Test("Migration fails closed when the destination cannot be read")
    func migrationFailsClosed() async {
        let local = InMemoryStudyPlanStore(seededWith: [plan(sessions: [])])
        let remote = InMemoryStudyPlanStore()
        await remote.forceFailure(.storageFailed)

        let outcome = await StudyPlanMigrator(source: local, destination: remote).run()

        // Nothing written and nothing claimed: guessing what the remote holds risks overwriting it.
        #expect(outcome.migrated.isEmpty)
        #expect(outcome.failed.map(\.id) == ["p1"])
    }
}

// MARK: - FD-17 revision-0 rules and FD-11 durable evidence

@Suite("Revision-zero rules and durable evidence")
struct StudyPlanRevisionAndEvidenceTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(_ id: String, status: StudySessionStatus = .pending) -> StudySession {
        StudySession(id: id, subject: "Maths", estimatedMinutes: 45, scheduledAt: base, status: status, completedAt: status == .completed ? base : nil)
    }

    private func plan(sessions: [StudySession] = [], updatedAt: Date? = nil) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            updatedAt: updatedAt ?? base
        )
    }

    /// Counts what it was asked to record, and can refuse on demand.
    private actor RecordingHistory: LearningHistoryRecording {
        private var recorded: [LearningHistoryEvent] = []
        private var shouldFail = false

        func record(_ event: LearningHistoryEvent) async throws {
            if shouldFail { throw StudyPlanError.storageFailed }
            // Idempotent, exactly as the real store is: one record per derived id.
            if !recorded.contains(where: { $0.id == event.id }) { recorded.append(event) }
        }

        func setShouldFail(_ value: Bool) { shouldFail = value }
        func ids() -> [String] { recorded.map(\.id) }
        func events() -> [LearningHistoryEvent] { recorded }
    }

    // MARK: FD-17 — the revision-0 bypass is closed

    @Test("An unversioned caller cannot overwrite a versioned plan")
    func revisionZeroCannotOverwrite() async throws {
        let store = InMemoryStudyPlanStore()
        var current = try await store.add(plan())
        current.updatedAt = base.addingTimeInterval(60)
        _ = try await store.add(current)                 // now at version 2

        // A caller that never read the plan offers 0 against a document at 2: REFUSED.
        var refusal: StudyPlanError?
        do {
            _ = try await store.add(plan(updatedAt: base.addingTimeInterval(120)))
        } catch let error as StudyPlanError {
            refusal = error
        }

        #expect(refusal == .staleWrite(expected: 0, stored: 2))
        #expect(try await store.plan(id: "p1")?.revision == 2, "the document is untouched")
    }

    @Test("A legacy document (revision 0 on both sides) may still be initialised")
    func legacyInitialisationAllowed() async throws {
        // Seeded without a version: the shape every plan stored before FD-17 has.
        let store = InMemoryStudyPlanStore(seededWith: [plan()])
        let saved = try await store.add(plan())
        #expect(saved.revision == 1)
    }

    @Test("A stale delete is refused before anything is removed")
    func staleDeleteRefused() async throws {
        let store = InMemoryStudyPlanStore()
        let loaded = try await store.add(plan(sessions: [session("s1")]))

        var newer = loaded
        newer.updatedAt = base.addingTimeInterval(60)
        _ = try await store.add(newer)                   // another device moved on

        var refused: StudyPlanError?
        do { try await store.delete(loaded) } catch let error as StudyPlanError { refused = error }

        #expect(refused == .staleWrite(expected: 1, stored: 2))
        #expect(try await store.plan(id: "p1") != nil, "the plan survives a refused delete")
    }
}

// MARK: - FD-11 durable evidence, not merely a refusal

@Suite("Durable learning evidence")
struct LearningHistoryGateTests {

    private let base = Date(timeIntervalSince1970: 1_800_000_000)

    private func session(_ id: String, status: StudySessionStatus = .pending) -> StudySession {
        StudySession(id: id, subject: "Maths", estimatedMinutes: 45, scheduledAt: base, status: status, completedAt: status == .completed ? base : nil)
    }

    private func plan(sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            updatedAt: base
        )
    }

    private actor RecordingHistory: LearningHistoryRecording {
        private var recorded: [LearningHistoryEvent] = []
        private var shouldFail = false

        func record(_ event: LearningHistoryEvent) async throws {
            if shouldFail { throw StudyPlanError.storageFailed }
            if !recorded.contains(where: { $0.id == event.id }) { recorded.append(event) }
        }

        func setShouldFail(_ value: Bool) { shouldFail = value }
        func ids() -> [String] { recorded.map(\.id) }
        func events() -> [LearningHistoryEvent] { recorded }
    }

    @Test("With no durable home, completed evidence still blocks deletion — the guard is retained")
    func gateBlocksWithoutRecorder() async {
        let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
            planId: "p1",
            sessions: [session("done", status: .completed), session("todo")],
            ownerUid: "u1",
            recorder: nil
        )
        #expect(blocking == ["done"])
    }

    @Test("Once evidence is recorded durably, deletion is no longer blocked")
    func gateReleasesAfterRecording() async {
        let history = RecordingHistory()
        let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
            planId: "p1",
            sessions: [session("done", status: .completed)],
            ownerUid: "u1",
            recorder: history
        )
        #expect(blocking.isEmpty)
        #expect(await history.ids() == ["session-p1-done"])
    }

    @Test("A recorder that fails leaves the sessions blocking, so nothing is deleted")
    func gateBlocksWhenRecordingFails() async {
        let history = RecordingHistory()
        await history.setShouldFail(true)

        let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
            planId: "p1",
            sessions: [session("done", status: .completed)],
            ownerUid: "u1",
            recorder: history
        )
        #expect(blocking == ["done"])
    }

    @Test("Archiving the same session twice produces ONE record, not duplicate evidence")
    func evidenceIsIdempotent() async {
        let history = RecordingHistory()
        let sessions = [session("done", status: .completed)]

        for _ in 0..<2 {
            _ = await LearningHistoryGate.evidenceBlockingDeletion(
                planId: "p1", sessions: sessions, ownerUid: "u1", recorder: history
            )
        }
        #expect(await history.ids() == ["session-p1-done"])
    }

    @Test("Evidence separates the estimate from the measurement, and never borrows one for the other")
    func evidenceDistinguishesEstimateFromMeasurement() async {
        let history = RecordingHistory()
        _ = await LearningHistoryGate.evidenceBlockingDeletion(
            planId: "p1", sessions: [session("done", status: .completed)],
            ownerUid: "u1", recorder: history
        )
        let event = await history.events().first
        #expect(event?.estimatedMinutes == 45)
        // NOT 45: there is no completion instant to measure against, so the truth is "unmeasured".
        #expect(event?.measuredMinutes == nil)
        #expect(event?.ownerUid == "u1")
    }

    @Test("A store with a recorder lets a completed plan go; without one it keeps refusing")
    func storeDeletionDependsOnDurableEvidence() async throws {
        // Without a recorder the temporary guard is intact.
        let guarded = InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [session("done", status: .completed)]),
        ])
        var refused: StudyPlanError?
        do { try await guarded.delete(id: "p1") } catch let error as StudyPlanError { refused = error }
        #expect(refused == .wouldEraseLearningHistory(planID: "p1", sessionIDs: ["done"]))

        // With one, evidence is filed first and the scheduling record may go.
        let history = RecordingHistory()
        let durable = InMemoryStudyPlanStore(
            seededWith: [plan(sessions: [session("done", status: .completed)])],
            history: history
        )
        try await durable.delete(id: "p1")
        #expect(try await durable.plan(id: "p1") == nil)
        #expect(await history.ids() == ["session-p1-done"])
    }
}
