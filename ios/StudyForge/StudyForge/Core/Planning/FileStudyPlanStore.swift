//
//  FileStudyPlanStore.swift
//  StudyForge
//
//  The on-device store for study plans: one JSON file in Application Support.
//
//  WHY A FILE AND NOT FIRESTORE
//  ----------------------------
//  Plans must be viewable offline, and they are derived from the student's own profile answers.
//  The file is the local half; Firestore's `studyPlans/{id}` collection is what a future sync swaps
//  in behind this protocol.
//

import Foundation

actor FileStudyPlanStore: StudyPlanStore {

    private let fileURL: URL

    /// The plans once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: [StudyPlan]?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    /// - Parameter history: where durable evidence goes before scheduling records are removed (FD-11).
    ///   `nil` by default, which keeps the deletion refusal in force until a recorder is supplied.
    init(directory: URL? = nil, history: (any LearningHistoryRecording)? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("study-plans.json")
        self.history = history
    }

    /// See the `history` parameter above.
    private let history: (any LearningHistoryRecording)?

    // MARK: StudyPlanStore

    func all() async throws -> [StudyPlan] {
        try load().sorted { $0.updatedAt > $1.updatedAt }
    }

    func plan(id: String) async throws -> StudyPlan? {
        try load().first { $0.id == id }
    }

    @discardableResult
    func add(_ plan: StudyPlan) async throws -> StudyPlan {
        var plans = try load()

        guard let index = plans.firstIndex(where: { $0.id == plan.id }) else {
            guard plan.revision == 0 else {
                throw StudyPlanError.staleWrite(expected: plan.revision, stored: 0)
            }
            var created = plan
            created.revision = StudyPlanWriteGuard.nextRevision(after: 0)
            plans.append(created)
            try persist(plans)
            StudyPlanStoreChange.post(from: self)
            return created
        }

        let stored = plans[index]
        guard StudyPlanWriteGuard.isWriteCurrent(incoming: plan.revision, stored: stored.revision) else {
            throw StudyPlanError.staleWrite(expected: plan.revision, stored: stored.revision)
        }
        // FD-11: the file store is the durable home, so the same rule applies here as in the cloud.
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
        try persist(plans)
        StudyPlanStoreChange.post(from: self)
        return next
    }

    func delete(id: String) async throws {
        var plans = try load()
        // FD-11: the plan document is the only place these sessions exist locally, so deleting it
        // would erase the record of study that the progress layer counts.
        if let stored = plans.first(where: { $0.id == id }) {
            let blocking = await LearningHistoryGate.evidenceBlockingDeletion(
                planId: id,
                sessions: stored.sessions,
                // No account at this layer: the file store predates sign-in. A real uid is supplied by
                // the Firestore store, which is the one that talks to `activityEvents`.
                ownerUid: "",
                recorder: history
            )
            guard blocking.isEmpty else {
                throw StudyPlanError.wouldEraseLearningHistory(planID: id, sessionIDs: blocking)
            }
        }
        plans.removeAll { $0.id == id }
        try persist(plans)
        StudyPlanStoreChange.post(from: self)
    }

    // MARK: Storage

    private func load() throws -> [StudyPlan] {
        if let cache { return cache }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode([StudyPlan].self, from: data)
            cache = decoded
            return decoded
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    private func persist(_ plans: [StudyPlan]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(plans)
            try data.write(to: fileURL, options: .atomic)
            cache = plans
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    /// Application Support, with a fallback.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
