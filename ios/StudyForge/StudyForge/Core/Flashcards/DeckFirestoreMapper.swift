//
//  DeckFirestoreMapper.swift
//  StudyForge
//
//  `decks/{id}` + `decks/{id}/cards/{id}` ⇄ `Deck` — the first collection pair of the D34 pattern.
//
//  WHY THIS ONE IS DIFFERENT FROM materials AND summaries
//  ------------------------------------------------------
//  A `Deck` owns its `cards` in the domain, because a review session always needs the whole deck and
//  the file store has no size limit (`Deck.swift` explains that). Firestore has a 1 MiB document
//  limit and a real card can carry a long back, so the cards go in the subcollection that docs/05 §3
//  and `firestore.rules` already define. The store assembles the two halves; this mapper knows the
//  shape of each half and nothing about how they are fetched.
//
//  WHY THE CARD HAS NO `ownerUid`
//  ------------------------------
//  `firestore.rules` reads a card only through its parent deck (`deck().ownerUid == uid()`), so an
//  `ownerUid` on every card would be a copy of a fact that cannot disagree usefully and can grow
//  stale after a transfer. It is deliberately absent, and the rules test proves the parent check is
//  what protects the card.
//
//  WHY THE PROVENANCE IS FLATTENED, AGAIN
//  --------------------------------------
//  Same reason as summaries: the rules and a future "which cards came from this material" query both
//  want `materialId` at the top level, not nested under a map.
//

import Foundation

/// Field names for a deck document and its card documents.
enum DeckDocumentLayout {

    static let collection = "decks"
    static let cards = "cards"

    // Deck
    static let ownerUid = "ownerUid"
    static let title = "title"
    static let materialId = "materialId"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    // Card
    static let front = "front"
    static let back = "back"
    static let cardType = "cardType"
    static let tags = "tags"
    static let aiDrafted = "aiDrafted"
    static let pageNumbers = "pageNumbers"
    static let confidence = "confidence"

    /// The spaced-repetition state, flattened onto the card: one write persists a rating.
    static let ease = "ease"
    static let interval = "interval"
    static let dueAt = "dueAt"
    static let reps = "reps"
    static let lapses = "lapses"
}

/// The mapping between a `Deck`/`Flashcard` and its Firestore documents.
///
/// An empty enum: a namespace, never instantiated.
enum DeckFirestoreMapper {

    // MARK: - Deck document

    /// The deck's own document, without its cards.
    static func deckDocument(for deck: Deck, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [
            DeckDocumentLayout.ownerUid: ownerUid,
            DeckDocumentLayout.title: deck.title,
            DeckDocumentLayout.createdAt: deck.createdAt.timeIntervalSince1970,
            DeckDocumentLayout.updatedAt: deck.updatedAt.timeIntervalSince1970,
        ]
        // Omitted rather than nulled: absent reads as `nil` on decode, a null has to be unwrapped.
        if let materialId = deck.materialId, !materialId.isEmpty {
            document[DeckDocumentLayout.materialId] = materialId
        }
        return document
    }

    /// Rebuilds a deck from its document plus the cards read from the subcollection.
    ///
    /// `nil` when the document cannot be a deck. `title` and `createdAt` are the fields a deck cannot
    /// exist without; `updatedAt` falls back to `createdAt` so a deck written before that field
    /// existed still sorts sensibly instead of jumping to 1970.
    static func deck(id: String, document: [String: Any], cards: [Flashcard]) -> Deck? {
        guard
            let title = document[DeckDocumentLayout.title] as? String,
            let createdSeconds = document[DeckDocumentLayout.createdAt] as? Double
        else {
            return nil
        }
        let updatedSeconds = document[DeckDocumentLayout.updatedAt] as? Double ?? createdSeconds
        let materialId = document[DeckDocumentLayout.materialId] as? String

        return Deck(
            id: id,
            title: title,
            materialId: materialId?.isEmpty == true ? nil : materialId,
            cards: cards,
            createdAt: Date(timeIntervalSince1970: createdSeconds),
            updatedAt: Date(timeIntervalSince1970: updatedSeconds)
        )
    }

    // MARK: - Card document

    /// The document for one card. No `ownerUid`: see the file header.
    static func cardDocument(for card: Flashcard) -> [String: Any] {
        [
            DeckDocumentLayout.front: card.front,
            DeckDocumentLayout.back: card.back,
            DeckDocumentLayout.cardType: card.cardType.rawValue,
            DeckDocumentLayout.tags: card.tags,
            DeckDocumentLayout.aiDrafted: card.aiDrafted,
            DeckDocumentLayout.materialId: card.provenance.materialId,
            DeckDocumentLayout.pageNumbers: card.provenance.pageNumbers,
            DeckDocumentLayout.confidence: card.provenance.confidence.rawValue,
            DeckDocumentLayout.ease: card.sr.ease,
            DeckDocumentLayout.interval: card.sr.interval,
            DeckDocumentLayout.dueAt: card.sr.dueAt.timeIntervalSince1970,
            DeckDocumentLayout.reps: card.sr.reps,
            DeckDocumentLayout.lapses: card.sr.lapses,
            DeckDocumentLayout.createdAt: card.createdAt.timeIntervalSince1970,
        ]
    }

    /// Rebuilds a card, or `nil` when the document is not one.
    ///
    /// The four fields a card cannot lose are `front`, `back`, `materialId` and `createdAt`: without
    /// the material id the back face has no citation, and this app does not show an uncited card.
    /// Everything else falls back to the same defaults a hand-typed card has, with one deliberate
    /// choice: an unknown `confidence` reads as `.low`, so an unlabelled card is flagged rather than
    /// trusted.
    static func card(id: String, document: [String: Any]) -> Flashcard? {
        guard
            let front = document[DeckDocumentLayout.front] as? String,
            let back = document[DeckDocumentLayout.back] as? String,
            let materialId = document[DeckDocumentLayout.materialId] as? String,
            let createdSeconds = document[DeckDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        // `dueAt` falls back to `createdAt`, NOT to "now": a card whose due date was lost is due
        // immediately, which is the recoverable direction — the student sees it again.
        let dueSeconds = document[DeckDocumentLayout.dueAt] as? Double ?? createdSeconds

        return Flashcard(
            id: id,
            front: front,
            back: back,
            cardType: CardType(rawValue: document[DeckDocumentLayout.cardType] as? String ?? "")
                ?? .qa,
            tags: document[DeckDocumentLayout.tags] as? [String] ?? [],
            provenance: AIProvenance(
                materialId: materialId,
                pageNumbers: document[DeckDocumentLayout.pageNumbers] as? [Int] ?? [],
                confidence: AIConfidence(
                    rawValue: document[DeckDocumentLayout.confidence] as? String ?? ""
                ) ?? .low
            ),
            aiDrafted: document[DeckDocumentLayout.aiDrafted] as? Bool ?? false,
            sr: SpacedRepetitionState(
                ease: document[DeckDocumentLayout.ease] as? Double ?? 2.5,
                interval: document[DeckDocumentLayout.interval] as? Int ?? 0,
                dueAt: Date(timeIntervalSince1970: dueSeconds),
                reps: document[DeckDocumentLayout.reps] as? Int ?? 0,
                lapses: document[DeckDocumentLayout.lapses] as? Int ?? 0
            ),
            createdAt: Date(timeIntervalSince1970: createdSeconds)
        )
    }
}
