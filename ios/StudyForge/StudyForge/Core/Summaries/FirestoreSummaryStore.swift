//
//  FirestoreSummaryStore.swift
//  StudyForge
//
//  A Firestore-backed `SummaryStore` behind the unchanged protocol.
//
//  THIS IS THE PROMISE THE SIGN-UP SCREEN MAKES
//  -------------------------------------------
//  "Only summaries sync." Until this file existed the app said that and wrote to JSON. The student
//  who generated a summary on their phone and opened the iPad found nothing, which is a defect a unit
//  test cannot see: every test ran against `InMemorySummaryStore`, and the promise lived in copy.
//
//  WHY THE FILE STORE STAYS
//  ------------------------
//  `FileSummaryStore` is not deleted. It is the offline fallback for the emulator, the test host and a
//  build with no configured project, exactly as `FileMaterialStore` is for materials. Deleting it
//  would make the app unlaunchable without a network, which is a worse defect than a missing sync.
//
//  MISSING DOCUMENT IS NOT AN ERROR
//  --------------------------------
//  `summary(id:)` returns `nil` for a document that does not exist. A *failed read* throws. Those are
//  different facts and the screens treat them differently, which is the lesson from the profile bug
//  that sent completed students back to an empty wizard (docs/23 §7).
//

import Foundation
import FirebaseFirestore

/// A `SummaryStore` backed by `summaries/{id}`.
actor FirestoreSummaryStore: SummaryStore {

    /// Created on first use, never in `init`: `Firestore.firestore()` needs a configured
    /// `FirebaseApp`, and the app skips `FirebaseApp.configure()` under tests. Touching it from an
    /// initialiser crashed the test host before a single test ran (see `FirestoreMaterialStore`).
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// docs/05 rule 5: bounded reads. A student's summary list is small, so one window is enough and
    /// the UI can page later.
    private static let pageSize = 100

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - SummaryStore

    func all() async throws -> [Summary] {
        let uid = try ownerUid()
        do {
            let snapshot = try await collection()
                .whereField(SummaryDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: SummaryDocumentLayout.createdAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            // One malformed row is dropped, not fatal: a single bad document must not empty a
            // student's whole set of saved summaries.
            return snapshot.documents.compactMap {
                SummaryFirestoreMapper.summary(id: $0.documentID, document: $0.data())
            }
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func add(_ summary: Summary) async throws {
        let uid = try ownerUid()
        do {
            // `merge: true` so re-saving after an edit does not have to know which fields changed.
            // The document id is the summary id, so a save is idempotent.
            try await collection()
                .document(summary.id)
                .setData(
                    SummaryFirestoreMapper.document(for: summary, ownerUid: uid),
                    merge: true
                )
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            // Deleting a document that is already gone is a success in Firestore, which is what the
            // protocol asks for.
            try await collection().document(id).delete()
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func summary(id: String) async throws -> Summary? {
        _ = try ownerUid()
        do {
            let snapshot = try await collection().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            return SummaryFirestoreMapper.summary(id: snapshot.documentID, document: data)
        } catch {
            throw SummaryError.storageFailed
        }
    }

    // MARK: - Helpers

    private func collection() -> CollectionReference {
        db.collection(SummaryDocumentLayout.collection)
    }

    /// The signed-in student's uid, or a described failure.
    ///
    /// `SummaryError.storageFailed` rather than a new error case: the protocol's vocabulary is the
    /// app's, and "we could not reach the store that belongs to you" is exactly what a signed-out
    /// read is. The screen already knows how to explain it and offer a retry.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw SummaryError.storageFailed
        }
        return uid
    }
}
