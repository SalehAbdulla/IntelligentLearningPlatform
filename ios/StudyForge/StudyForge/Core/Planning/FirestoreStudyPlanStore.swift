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

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - StudyPlanStore

    func all() async throws -> [StudyPlan] {
        let uid = try ownerUid()
        do {
            let snapshot = try await plans()
                .whereField(StudyPlanDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: StudyPlanDocumentLayout.updatedAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            var plans: [StudyPlan] = []
            for document in snapshot.documents {
                let sessions = try await loadedSessions(inPlan: document.documentID)
                if let plan = StudyPlanFirestoreMapper.plan(
                    id: document.documentID,
                    document: document.data(),
                    sessions: sessions
                ) {
                    plans.append(plan)
                }
            }
            return plans
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    func plan(id: String) async throws -> StudyPlan? {
        _ = try ownerUid()
        do {
            let snapshot = try await plans().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let sessions = try await loadedSessions(inPlan: id)
            return StudyPlanFirestoreMapper.plan(
                id: snapshot.documentID,
                document: data,
                sessions: sessions
            )
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    func add(_ plan: StudyPlan) async throws {
        let uid = try ownerUid()
        do {
            // Which sessions are already stored, so a re-planned week does not show both weeks.
            let storedIds = Set(try await loadedSessions(inPlan: plan.id).map(\.id))
            let keptIds = Set(plan.sessions.map(\.id))

            // PARENT FIRST, COMMITTED, THEN SESSIONS. A session is authorised through its plan
            // (`plan().ownerUid == uid()`), and a rule's `get()` inside a batch sees the state BEFORE the
            // batch, so creating both together makes the session rule fail and denies the whole write.
            // The same defect broke deck saving on 3 Dec 2026 (see FirestoreDeckStore.add).
            try await plans().document(plan.id).setData(
                StudyPlanFirestoreMapper.planDocument(for: plan, ownerUid: uid),
                merge: true
            )

            let batch = db.batch()

            for session in plan.sessions {
                batch.setData(
                    StudyPlanFirestoreMapper.sessionDocument(for: session),
                    forDocument: sessions(inPlan: plan.id).document(session.id),
                    merge: true
                )
            }

            // The removed sessions are the previous week's, or ones the student deleted by re-planning.
            for removedId in storedIds.subtracting(keptIds) {
                batch.deleteDocument(sessions(inPlan: plan.id).document(removedId))
            }

            try await batch.commit()
        } catch {
            throw StudyPlanError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            // Sessions first, then the plan: an interruption mid-way leaves a plan whose sessions are
            // partially gone (visible and re-plannable) rather than orphaned sessions nothing shows.
            let stored = try await loadedSessions(inPlan: id)
            let batch = db.batch()
            for session in stored {
                batch.deleteDocument(sessions(inPlan: id).document(session.id))
            }
            batch.deleteDocument(plans().document(id))
            try await batch.commit()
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
    /// One malformed session is dropped rather than failing the whole plan: a single bad row must not
    /// hide the student's entire week.
    private func loadedSessions(inPlan planId: String) async throws -> [StudySession] {
        let snapshot = try await sessions(inPlan: planId)
            .order(by: StudyPlanDocumentLayout.scheduledAt)
            .getDocuments()
        return snapshot.documents.compactMap {
            StudyPlanFirestoreMapper.session(id: $0.documentID, document: $0.data())
        }
    }

    /// The signed-in student's uid, or a described failure.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw StudyPlanError.storageFailed
        }
        return uid
    }
}
