//
//  InMemoryStudyPlanStore.swift
//  StudyForge
//
//  A `StudyPlanStore` that keeps everything in memory — previews and tests.
//
//  A REAL conformance rather than a stub, mirroring `InMemoryDeckStore`, so a screen driven by it
//  behaves exactly as it does against the file store.
//

import Foundation

actor InMemoryStudyPlanStore: StudyPlanStore {

    private var plans: [StudyPlan]

    /// Where durable evidence goes before scheduling records are removed (FD-11).
    ///
    /// `nil` by default, and that default is load-bearing: with no durable home the deletion gate
    /// keeps REFUSING to remove a plan holding completed study. The temporary guard therefore survives
    /// until a recorder is genuinely supplied.
    private let history: (any LearningHistoryRecording)?

    /// When set, every call fails with it until cleared.
    private var failure: StudyPlanError?

    init(
        seededWith plans: [StudyPlan] = [],
        history: (any LearningHistoryRecording)? = nil
    ) {
        self.plans = plans
        self.history = history
    }

    // MARK: StudyPlanStore

    func all() async throws -> [StudyPlan] {
        try failIfForced()
        return plans.sorted { $0.updatedAt > $1.updatedAt }
    }

    func plan(id: String) async throws -> StudyPlan? {
        try failIfForced()
        return plans.first { $0.id == id }
    }

    @discardableResult
    func add(_ plan: StudyPlan) async throws -> StudyPlan {
        try failIfForced()

        guard let index = plans.firstIndex(where: { $0.id == plan.id }) else {
            // A plan the store has never seen. The caller may not claim a version it was never given.
            guard plan.revision == 0 else {
                throw StudyPlanError.staleWrite(expected: plan.revision, stored: 0)
            }
            var created = plan
            created.revision = StudyPlanWriteGuard.nextRevision(after: 0)
            plans.append(created)
            StudyPlanStoreChange.post(from: self)
            return created
        }

        let stored = plans[index]
        guard StudyPlanWriteGuard.isWriteCurrent(incoming: plan.revision, stored: stored.revision) else {
            throw StudyPlanError.staleWrite(expected: plan.revision, stored: stored.revision)
        }
        // FD-11, enforced regardless of revisions: a stale-looking write must still not delete study.
        let atRisk = StudyPlanWriteGuard.evidenceAtRisk(
            stored: stored.sessions,
            incoming: plan.sessions
        )
        guard atRisk.isEmpty else {
            throw StudyPlanError.wouldEraseLearningHistory(planID: plan.id, sessionIDs: atRisk)
        }

        var next = plan
        next.revision = StudyPlanWriteGuard.nextRevision(after: stored.revision)
        plans[index] = next
        StudyPlanStoreChange.post(from: self)
        return next
    }

    func delete(id: String) async throws {
        try failIfForced()
        // FD-11: deleting the plan removes its sessions from storage for good, so the evidence is made
        // durable FIRST. Without a recorder the gate reports every completed session as still blocking,
        // which is the temporary refusal — kept deliberately until durable preservation exists.
        if let stored = plans.first(where: { $0.id == id }) {
            let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
                planId: id,
                sessions: stored.sessions,
                // This store has no account: it is a preview/test double, so evidence is filed under
                // the empty owner. The Firestore store supplies the real uid.
                ownerUid: "",
                recorder: history
            )
            guard blocking.isEmpty else {
                throw StudyPlanError.wouldEraseLearningHistory(planID: id, sessionIDs: blocking)
            }
        }
        plans.removeAll { $0.id == id }
        StudyPlanStoreChange.post(from: self)
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: StudyPlanError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
