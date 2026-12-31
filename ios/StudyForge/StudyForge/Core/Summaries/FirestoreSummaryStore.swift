import Foundation
import FirebaseFirestore

actor FirestoreSummaryStore: SummaryStore {

    private var db: Firestore { Firestore.firestore() }
    private let auth: any AuthService
    private let writeDeadline: Duration

    init(auth: any AuthService, writeDeadline: Duration = .seconds(6)) {
        self.auth = auth
        self.writeDeadline = writeDeadline
    }

    func all() async throws -> [Summary] {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await db.collection(SummaryFirestoreMapper.collection)
                .whereField(SummaryFirestoreMapper.ownerUidField, isEqualTo: ownerUid)
                .getDocuments()
            var summaries: [Summary] = []
            for document in snapshot.documents {
                let data = document.data()
                if let summary = SummaryFirestoreMapper.summary(from: data, id: document.documentID) {
                    summaries.append(summary)
                }
            }
            summaries.sort(by: Self.isNewer)
            return summaries
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func summary(id: String) async throws -> Summary? {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await db.collection(SummaryFirestoreMapper.collection).document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            guard SummaryFirestoreMapper.ownerUid(in: data) == ownerUid else { return nil }
            return SummaryFirestoreMapper.summary(from: data, id: id)
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func add(_ summary: Summary) async throws {
        let ownerUid = try ownerUidOrThrow()
        let document = SummaryFirestoreMapper.document(summary, ownerUid: ownerUid)
        let reference = db.collection(SummaryFirestoreMapper.collection).document(summary.id)
        do {
            _ = try await SummaryWriteGate.run(deadline: writeDeadline) { gate in
                reference.setData(document) { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
        } catch {
            throw SummaryError.storageFailed
        }
    }

    func delete(id: String) async throws {
        let ownerUid = try ownerUidOrThrow()
        let isOwned: Bool
        do {
            let snapshot = try await db.collection(SummaryFirestoreMapper.collection).document(id).getDocument()
            if snapshot.exists, let data = snapshot.data() {
                isOwned = SummaryFirestoreMapper.ownerUid(in: data) == ownerUid
            } else {
                isOwned = false
            }
        } catch {
            throw SummaryError.storageFailed
        }
        guard isOwned else { return }

        let reference = db.collection(SummaryFirestoreMapper.collection).document(id)
        do {
            _ = try await SummaryWriteGate.run(deadline: writeDeadline) { gate in
                reference.delete { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
        } catch {
            throw SummaryError.storageFailed
        }
    }

    private func ownerUidOrThrow() throws -> String {
        guard let uid = auth.currentSession()?.id else {
            throw SummaryError.storageFailed
        }
        return uid
    }

    private static func isNewer(_ lhs: Summary, _ rhs: Summary) -> Bool {
        lhs.createdAt > rhs.createdAt
    }
}
