//
//  FirestoreDeckStore.swift
//  StudyForge
//
//  A Firestore-backed `DeckStore`: `decks/{id}` plus `decks/{id}/cards/{id}`.
//
//  THE HARD PART IS NOT THE WRITE, IT IS THE DELETE
//  ------------------------------------------------
//  Firestore does not cascade. Deleting a deck document leaves its cards behind forever, and — worse —
//  a card REMOVED from a deck by an edit would silently reappear on the next read, because `add(_:)`
//  only ever writes. So the store reconciles: it reads the existing card ids, writes the current ones,
//  and deletes the difference. That is the one piece of real logic in this file, and it is why `add`
//  is not a thin wrapper around `setData`.
//
//  WHY THE CARDS ARE READ FOR EVERY DECK
//  -------------------------------------
//  The domain puts `cards` on the `Deck` because a review session needs the whole deck and the home
//  screen shows a due count (`Deck.dueCount`). A deck list without its cards would show "0 due" for
//  every deck, which is a lie the student would act on. The cost is one bounded query per deck, so the
//  deck read is capped at 50: a student with more than 50 decks is a case the UI does not have either.
//

import Foundation
import FirebaseFirestore

/// A `DeckStore` backed by `decks/{id}` and its `cards` subcollection.
actor FirestoreDeckStore: DeckStore {

    /// Created on first use, never in `init` — see `FirestoreMaterialStore` for the crash this avoids.
    private var db: Firestore { Firestore.firestore() }

    private let auth: any AuthService

    /// How many decks one read returns. See the header: each deck also costs one cards query.
    private static let pageSize = 50

    /// Firestore's cap on the operations in a single `WriteBatch`.
    private static let batchLimit = 500

    init(auth: any AuthService) {
        self.auth = auth
    }

    // MARK: - DeckStore

    func all() async throws -> [Deck] {
        let uid = try ownerUid()
        do {
            let snapshot = try await decks()
                .whereField(DeckDocumentLayout.ownerUid, isEqualTo: uid)
                .order(by: DeckDocumentLayout.updatedAt, descending: true)
                .limit(to: Self.pageSize)
                .getDocuments()

            // Sequential rather than in a task group: `Firestore` is not `Sendable`, so the reads
            // share the actor and stay in order. At 50 decks this is a handful of round trips on a
            // screen that is already showing a spinner.
            var decks: [Deck] = []
            for document in snapshot.documents {
                let cards = try await cards(inDeck: document.documentID)
                if let deck = DeckFirestoreMapper.deck(
                    id: document.documentID,
                    document: document.data(),
                    cards: cards
                ) {
                    decks.append(deck)
                }
            }
            return decks
        } catch {
            throw DeckError.storageFailed
        }
    }

    func deck(id: String) async throws -> Deck? {
        _ = try ownerUid()
        do {
            let snapshot = try await decks().document(id).getDocument()
            guard snapshot.exists, let data = snapshot.data() else { return nil }
            let cards = try await cards(inDeck: id)
            return DeckFirestoreMapper.deck(id: snapshot.documentID, document: data, cards: cards)
        } catch {
            throw DeckError.storageFailed
        }
    }

    func add(_ deck: Deck) async throws {
        let uid = try ownerUid()
        do {
            // Read first: the reconcile below needs to know which cards are already stored, or a card
            // the student deleted would come back on the next read.
            let existing = try await cards(inDeck: deck.id)
            let existingIds = Set(existing.map(\.id))
            let keptIds = Set(deck.cards.map(\.id))

            // PARENT FIRST, COMMITTED, THEN CHILDREN. This is not a style choice.
            //
            // `firestore.rules` authorises a card through its parent:
            //     deck().ownerUid == uid()      // deck() is get(/decks/$(deckId))
            // Inside a WriteBatch, a rule's `get()` sees the database as it was BEFORE the batch. So a
            // batch that creates the deck and its cards together evaluates the card rule against a deck
            // that does not exist yet, `deck()` throws, and the ENTIRE batch is denied. The symptom was
            // `deck-store-failed` on Save, with nothing written to either collection (3 Dec 2026).
            //
            // Writing the deck first makes the parent visible, so the children's rule resolves.
            try await decks().document(deck.id).setData(
                DeckFirestoreMapper.deckDocument(for: deck, ownerUid: uid),
                merge: true
            )

            let batch = db.batch()
            for card in deck.cards {
                batch.setData(
                    DeckFirestoreMapper.cardDocument(for: card),
                    forDocument: cards(inDeck: deck.id).document(card.id),
                    merge: true
                )
            }
            for removedId in existingIds.subtracting(keptIds) {
                batch.deleteDocument(cards(inDeck: deck.id).document(removedId))
            }
            try await batch.commit()
        } catch {
            throw DeckError.storageFailed
        }
    }

    func delete(id: String) async throws {
        _ = try ownerUid()
        do {
            // Cards first: if the deck document went first, an interruption would leave cards with no
            // parent, and nothing in the app can reach a subcollection whose parent is gone.
            let stored = try await cards(inDeck: id)
            for chunk in stride(from: 0, to: stored.count, by: Self.batchLimit) {
                let batch = db.batch()
                for card in stored[chunk..<min(chunk + Self.batchLimit, stored.count)] {
                    batch.deleteDocument(cards(inDeck: id).document(card.id))
                }
                try await batch.commit()
            }
            try await decks().document(id).delete()
        } catch {
            throw DeckError.storageFailed
        }
    }

    // MARK: - Helpers

    private func decks() -> CollectionReference {
        db.collection(DeckDocumentLayout.collection)
    }

    private func cards(inDeck deckId: String) -> CollectionReference {
        decks().document(deckId).collection(DeckDocumentLayout.cards)
    }

    /// Every stored card of one deck, oldest first so the review order is stable.
    ///
    /// A malformed card is dropped rather than failing the deck: one unreadable row must not hide the
    /// other nineteen cards of the deck the student is trying to review tonight.
    private func cards(inDeck deckId: String) async throws -> [Flashcard] {
        let snapshot = try await cards(inDeck: deckId)
            .order(by: DeckDocumentLayout.createdAt)
            .getDocuments()
        return snapshot.documents.compactMap {
            DeckFirestoreMapper.card(id: $0.documentID, document: $0.data())
        }
    }

    /// The signed-in student's uid, or a described failure.
    private func ownerUid() throws -> String {
        guard let uid = auth.currentSession()?.id, !uid.isEmpty else {
            throw DeckError.storageFailed
        }
        return uid
    }
}
