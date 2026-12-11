//
//  FirestoreStudyPlanStore.swift
//  StudyForge
//
//  F06: a Firestore-backed `StudyPlanStore`, alongside `FileStudyPlanStore`.
//
//  WHY THIS EXISTS
//  ---------------
//  A study plan is derived from the student's own answers and must survive a reinstall and
//  appear on a second device. The file store cannot do that: it is one JSON document on one
//  device, so "my plan" became "my plan on the phone I happened to use". Firestore makes the
//  plan the account's, not the device's.
//
//  WHY IT IS NOT THE DEFAULT YET
//  -----------------------------
//  `AppContainer` is shared composition owned by another lane, so this store is deliberately
//  NOT wired in here. Selecting it is a one-line change in `AppContainer.live` plus a decision
//  about the offline story; both are recorded as a handoff rather than taken unilaterally.
//
//  OWNER SCOPING, NOT CLIENT TRUST
//  -------------------------------
//  Every read filters on `ownerUid == the signed-in uid`, and every write stamps that same
//  `ownerUid`. `backend/firestore.rules` already enforces the identical rule on the server
//  (`studyPlans`: `create` requires `request.resource.data.ownerUid == uid()`, `update`/`delete`
//  require `isOwner()`), so the client-side filter is convenience and defence in depth — never
//  the protection itself. A signed-out caller throws rather than reading a stray document.
//
//  NO COMPOSITE INDEX, ON PURPOSE
//  ------------------------------
//  The obvious query is `where ownerUid == ... order by updatedAt desc`, which needs a composite
//  index that does not exist in `backend/firestore.indexes.json` — and that file belongs to
//  another lane. So the server filters on the owner only and the ORDER is applied here. The
//  result is one indexed equality query and no deployment prerequisite.
//
//  OFFLINE
//  -------
//  Firestore's own cache serves reads while offline and queues writes. That is the intended
//  behaviour, but it is NOT proven by any test on Windows, and it changes the failure mode the
//  planner screens were built against (`StudyPlanError.storageFailed` on a disk write). Treat
//  offline behaviour as unverified until it is exercised on a device.
//

import Foundation
import FirebaseFirestore

/// A `StudyPlanStore` backed by Firestore, scoped to the signed-in account.
actor FirestoreStudyPlanStore: StudyPlanStore {

    /// Created on first use, never in `init`: `Firestore.firestore()` needs a configured
    /// `FirebaseApp`, and the test host deliberately skips `FirebaseApp.configure()`. Deferring
    /// keeps app launch free of Firestore, the same reason `FirestoreBookmarkStore` defers.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// The collection `backend/firestore.rules` already defines for plans.
    static let collectionName = "studyPlans"

    /// The field the rules read, so it must always be present on write.
    private static let ownerField = "ownerUid"

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - StudyPlanStore

    /// Every plan this account owns, most recently updated first.
    func all() async throws -> [StudyPlan] {
        let owner = try ownerUid()
        do {
            let snapshot = try await db.collection(Self.collectionName)
                .whereField(Self.ownerField, isEqualTo: owner)
                .getDocuments()
            // Sorted here rather than by the query: see the header note on indexes.
            return try snapshot.documents
                .map { try Self.plan(from: $0) }
                .sorted { $0.updatedAt > $1.updatedAt }
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    /// One plan, or `nil` when it does not exist or belongs to somebody else.
    ///
    /// The owner check is not redundant with the rules: `studyPlans` also allows tutors and
    /// admins to read, so a document can be legitimately readable while not being this
    /// account's plan.
    func plan(id: String) async throws -> StudyPlan? {
        let owner = try ownerUid()
        do {
            let document = try await db.collection(Self.collectionName).document(id).getDocument()
            guard document.exists, document.get(Self.ownerField) as? String == owner else {
                return nil
            }
            return try Self.plan(from: document)
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    /// Stores a plan, replacing any existing document with the same id.
    ///
    /// `merge: false` rather than a merge: a plan is a whole value, and marking one session done
    /// rewrites the array. Merging would leave removed sessions behind.
    func add(_ plan: StudyPlan) async throws {
        let owner = try ownerUid()
        do {
            var payload = try Firestore.Encoder().encode(plan)
            payload[Self.ownerField] = owner
            // The document id is the plan id, so a second save of the same plan is an update and
            // a retry cannot create a duplicate document.
            try await db.collection(Self.collectionName).document(plan.id)
                .setData(payload, merge: false)
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    /// Removes a plan. Removing one that is already gone is not an error.
    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            try await db.collection(Self.collectionName).document(id).delete()
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    // MARK: - Helpers

    /// The signed-in account, or a storage failure.
    ///
    /// Signed-out is a failure rather than an empty list on purpose: answering "no plans" for an
    /// account that has plans would let the wizard create a duplicate plan over the top.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw StudyPlanError.storageFailed
        }
        return uid
    }

    /// Decodes a document into a plan.
    ///
    /// `Firestore.Decoder` ignores the extra `ownerUid` field, so the document does not need a
    /// second shape that could drift from `StudyPlan`.
    private static func plan(from document: DocumentSnapshot) throws -> StudyPlan {
        try Firestore.Decoder().decode(StudyPlan.self, from: document.data() ?? [:])
    }
}
