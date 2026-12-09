import Foundation
import FirebaseFirestore

actor FirestoreDeckStore: DeckStore {

    private static let batchLimit = 400

    private var db: Firestore { Firestore.firestore() }
    private let auth: any AuthService
    private let writeDeadline: Duration
    private var knownCards: [String: [String: Flashcard]] = [:]

    init(auth: any AuthService, writeDeadline: Duration = .seconds(6)) {
        self.auth = auth
        self.writeDeadline = writeDeadline
    }

    func all() async throws -> [Deck] {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await db.collection(DeckFirestoreMapper.collection)
                .whereField(DeckFirestoreMapper.ownerUidField, isEqualTo: ownerUid)
                .getDocuments()
            var decks: [Deck] = []
            for document in snapshot.documents {
                let data = document.data()
                let cards = try await loadCards(deckId: document.documentID)
                if let deck = DeckFirestoreMapper.deck(from: data, id: document.documentID, cards: cards) {
                    decks.append(deck)
                }
            }
            decks.sort(by: Self.isNewer)
            return decks
        } catch {
            throw DeckError.storageFailed
        }
    }

    func deck(id: String) async throws -> Deck? {
        let ownerUid = try ownerUidOrThrow()
        do {
            let snapshot = try await db.collection(DeckFirestoreMapper.collection).document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            guard DeckFirestoreMapper.ownerUid(in: data) == ownerUid else { return nil }
            let cards = try await loadCards(deckId: id)
            return DeckFirestoreMapper.deck(from: data, id: id, cards: cards)
        } catch {
            throw DeckError.storageFailed
        }
    }

    func add(_ deck: Deck) async throws {
        let ownerUid = try ownerUidOrThrow()
        let deckDocument = DeckFirestoreMapper.document(deck, ownerUid: ownerUid)
        let deckReference = db.collection(DeckFirestoreMapper.collection).document(deck.id)
        do {
            _ = try await DeckWriteGate.run(deadline: writeDeadline) { gate in
                deckReference.setData(deckDocument) { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
        } catch {
            throw DeckError.storageFailed
        }

        let previous = knownCards[deck.id] ?? [:]
        var current: [String: Flashcard] = [:]
        var writes: [(id: String, data: [String: Any])] = []
        for (position, card) in deck.cards.enumerated() {
            current[card.id] = card
            if previous[card.id] != card {
                writes.append((id: card.id, data: DeckFirestoreMapper.cardDocument(card, position: position)))
            }
        }
        var removals: [String] = []
        for cardId in previous.keys where current[cardId] == nil {
            removals.append(cardId)
        }

        try await commitCards(deckId: deck.id, writes: writes, removals: removals)
        knownCards[deck.id] = current
    }

    func delete(id: String) async throws {
        let ownerUid = try ownerUidOrThrow()
        var cardIds: [String] = []
        do {
            let snapshot = try await db.collection(DeckFirestoreMapper.collection).document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data(),
                  DeckFirestoreMapper.ownerUid(in: data) == ownerUid else { return }
            let cards = try await db.collection(DeckFirestoreMapper.collection).document(id)
                .collection(DeckFirestoreMapper.cardsCollection)
                .getDocuments()
            for document in cards.documents {
                cardIds.append(document.documentID)
            }
        } catch {
            throw DeckError.storageFailed
        }

        try await commitCards(deckId: id, writes: [], removals: cardIds)

        let deckReference = db.collection(DeckFirestoreMapper.collection).document(id)
        do {
            _ = try await DeckWriteGate.run(deadline: writeDeadline) { gate in
                deckReference.delete { error in
                    if let error {
                        gate.fail(error)
                    } else {
                        gate.confirm()
                    }
                }
            }
        } catch {
            throw DeckError.storageFailed
        }
        knownCards[id] = nil
    }

    private func loadCards(deckId: String) async throws -> [Flashcard] {
        let snapshot = try await db.collection(DeckFirestoreMapper.collection).document(deckId)
            .collection(DeckFirestoreMapper.cardsCollection)
            .getDocuments()
        var entries: [DeckCardEntry] = []
        for document in snapshot.documents {
            if let entry = DeckFirestoreMapper.card(from: document.data(), id: document.documentID) {
                entries.append(entry)
            }
        }
        let cards = DeckFirestoreMapper.ordered(entries)
        var known: [String: Flashcard] = [:]
        for card in cards {
            known[card.id] = card
        }
        knownCards[deckId] = known
        return cards
    }

    private func commitCards(
        deckId: String,
        writes: [(id: String, data: [String: Any])],
        removals: [String]
    ) async throws {
        var start = 0
        let total = writes.count + removals.count
        while start < total {
            let end = min(start + Self.batchLimit, total)
            let batch = db.batch()
            let cards = db.collection(DeckFirestoreMapper.collection).document(deckId)
                .collection(DeckFirestoreMapper.cardsCollection)
            for index in start..<end {
                if index < writes.count {
                    let write = writes[index]
                    batch.setData(write.data, forDocument: cards.document(write.id))
                } else {
                    batch.deleteDocument(cards.document(removals[index - writes.count]))
                }
            }
            do {
                _ = try await DeckWriteGate.run(deadline: writeDeadline) { gate in
                    batch.commit { error in
                        if let error {
                            gate.fail(error)
                        } else {
                            gate.confirm()
                        }
                    }
                }
            } catch {
                throw DeckError.storageFailed
            }
            start = end
        }
    }

    private func ownerUidOrThrow() throws -> String {
        guard let uid = auth.currentSession()?.id else {
            throw DeckError.storageFailed
        }
        return uid
    }

    private static func isNewer(_ lhs: Deck, _ rhs: Deck) -> Bool {
        lhs.updatedAt > rhs.updatedAt
    }
}
