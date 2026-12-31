//
//  CloudStudyPlanStore.swift
//  StudyForge
//
//  F06: keeps the on-device study plan as the source of truth and copies it to
//  Firestore `studyPlans/{planId}`, so a signed-in student keeps their plans after
//  deleting the app or changing device.
//

import Foundation
import FirebaseFirestore

actor CloudStudyPlanStore: StudyPlanStore {

    private let local: any StudyPlanStore
    private let auth: any AuthService

    /// The account whose cloud plans have already been read back in this run.
    private var restoredUid: String?

    private var plans: CollectionReference { Firestore.firestore().collection("studyPlans") }

    init(local: any StudyPlanStore, auth: any AuthService) {
        self.local = local
        self.auth = auth
    }

    func all() async throws -> [StudyPlan] {
        let stored = try await local.all()
        guard stored.isEmpty, let uid = auth.currentSession()?.id, restoredUid != uid else {
            return stored
        }
        // Nothing on this device: a new install. Read the account's plans back once.
        guard let remote = await cloudPlans(of: uid) else { return stored }
        restoredUid = uid
        for plan in remote {
            try await local.add(plan)
        }
        return try await local.all()
    }

    func plan(id: String) async throws -> StudyPlan? {
        try await local.plan(id: id)
    }

    func add(_ plan: StudyPlan) async throws {
        try await local.add(plan)
        upload(plan)
    }

    func delete(id: String) async throws {
        try await local.delete(id: id)
        guard auth.currentSession() != nil else { return }
        // Queued by Firestore, so an offline delete neither blocks nor fails the screen.
        queueCloudDelete(id: id)
    }

    /// Queues the cloud copy's deletion. Firestore delivers it, so nothing here awaits the server.
    private func queueCloudDelete(id: String) {
        plans.document(id).delete(completion: nil)
    }

    /// Queues the copy. A cloud failure never blocks or fails the local save.
    private func upload(_ plan: StudyPlan) {
        guard let uid = auth.currentSession()?.id,
              var data = try? Firestore.Encoder().encode(plan) else { return }
        data["ownerUid"] = uid
        plans.document(plan.id).setData(data, completion: nil)
    }

    private func cloudPlans(of uid: String) async -> [StudyPlan]? {
        guard let snapshot = try? await plans.whereField("ownerUid", isEqualTo: uid).getDocuments() else {
            return nil
        }
        return snapshot.documents.compactMap { try? $0.data(as: StudyPlan.self) }
    }
}
