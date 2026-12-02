//
//  DeckFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `decks/{id}` + `decks/{id}/cards/{id}` layout, proved without Firebase.
//
//  WHY THE CARD CASES MATTER MOST
//  ------------------------------
//  A card carries the spaced-repetition state, and that state is the ONLY thing in this app whose
//  corruption is silent: an ease factor or interval that fails to round-trip does not throw, it just
//  schedules reviews wrongly, and the student concludes the app "forgot" what they knew. So the tests
//  assert every scheduling field, the `dueAt` fallback, and the fact that a card document carries no
//  `ownerUid` (security comes from its parent deck, per `firestore.rules`).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Deck Firestore mapper")
struct DeckFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func card(
        id: String = "c1",
        front: String = "What does 3NF remove?",
        back: String = "Transitive dependencies.",
        cardType: CardType = .qa,
        tags: [String] = ["normalisation"],
        aiDrafted: Bool = true,
        ease: Double = 2.5,
        interval: Int = 6,
        dueAt: Date = Date(timeIntervalSince1970: 1_764_500_000),
        reps: Int = 2,
        lapses: Int = 1,
        createdAt: Date = Date(timeIntervalSince1970: 1_764_200_000)
    ) -> Flashcard {
        Flashcard(
            id: id,
            front: front,
            back: back,
            cardType: cardType,
            tags: tags,
            provenance: AIProvenance(
                materialId: "m1",
                pageNumbers: [14],
                confidence: .high
            ),
            aiDrafted: aiDrafted,
            sr: SpacedRepetitionState(
                ease: ease,
                interval: interval,
                dueAt: dueAt,
                reps: reps,
                lapses: lapses
            ),
            createdAt: createdAt
        )
    }

    private func deck(cards: [Flashcard] = []) -> Deck {
        Deck(
            id: "d1",
            title: "Normalisation",
            materialId: "m1",
            cards: cards,
            createdAt: Date(timeIntervalSince1970: 1_764_200_000),
            updatedAt: Date(timeIntervalSince1970: 1_764_500_000)
        )
    }

    // MARK: - Deck

    @Test("A deck document round-trips with its cards assembled from the subcollection")
    func deckRoundTrip() throws {
        let original = deck(cards: [card(id: "c1"), card(id: "c2", front: "What is BCNF?")])
        let document = DeckFirestoreMapper.deckDocument(for: original, ownerUid: ownerUid)

        let restored = try #require(
            DeckFirestoreMapper.deck(
                id: original.id,
                document: document,
                cards: original.cards
            )
        )

        #expect(restored == original)
        #expect(restored.cards.count == 2)
    }

    @Test("The deck document carries the ownerUid the rules check on create")
    func ownerUidIsWritten() {
        let document = DeckFirestoreMapper.deckDocument(for: deck(), ownerUid: ownerUid)
        #expect(document["ownerUid"] as? String == ownerUid)
    }

    @Test("A deck with no material omits the field rather than writing null")
    func handBuiltDeckOmitsMaterial() throws {
        let handBuilt = Deck(id: "d2", title: "My own cards", materialId: nil)
        let document = DeckFirestoreMapper.deckDocument(for: handBuilt, ownerUid: ownerUid)
        #expect(document[DeckDocumentLayout.materialId] == nil)

        let restored = try #require(
            DeckFirestoreMapper.deck(id: "d2", document: document, cards: [])
        )
        #expect(restored.materialId == nil)
    }

    @Test("A deck with no updatedAt falls back to createdAt instead of 1970")
    func missingUpdatedAtFallsBack() throws {
        var document = DeckFirestoreMapper.deckDocument(for: deck(), ownerUid: ownerUid)
        document.removeValue(forKey: DeckDocumentLayout.updatedAt)

        let restored = try #require(DeckFirestoreMapper.deck(id: "d1", document: document, cards: []))
        #expect(restored.updatedAt == restored.createdAt)
    }

    @Test("A document with no title or no date is not a deck")
    func malformedDeckIsRejected() {
        var noTitle = DeckFirestoreMapper.deckDocument(for: deck(), ownerUid: ownerUid)
        noTitle.removeValue(forKey: DeckDocumentLayout.title)
        #expect(DeckFirestoreMapper.deck(id: "x", document: noTitle, cards: []) == nil)

        var noDate = DeckFirestoreMapper.deckDocument(for: deck(), ownerUid: ownerUid)
        noDate.removeValue(forKey: DeckDocumentLayout.createdAt)
        #expect(DeckFirestoreMapper.deck(id: "x", document: noDate, cards: []) == nil)
    }

    // MARK: - Card

    @Test("A card round-trips, including every scheduling field")
    func cardRoundTrip() throws {
        let original = card()
        let document = DeckFirestoreMapper.cardDocument(for: original)
        let restored = try #require(DeckFirestoreMapper.card(id: original.id, document: document))

        #expect(restored == original)
        // Named individually, because these are the fields whose silent corruption is the whole risk.
        #expect(restored.sr.ease == 2.5)
        #expect(restored.sr.interval == 6)
        #expect(restored.sr.reps == 2)
        #expect(restored.sr.lapses == 1)
        #expect(restored.sr.dueAt == original.sr.dueAt)
        #expect(restored.provenance.citationLabel == "p.14")
    }

    @Test("A card document carries no ownerUid: its parent deck is the security boundary")
    func cardHasNoOwnerUid() {
        let document = DeckFirestoreMapper.cardDocument(for: card())
        #expect(document[DeckDocumentLayout.ownerUid] == nil)
    }

    @Test("A card with no dueAt is due immediately, not in 1970")
    func missingDueAtIsDueNow() throws {
        var document = DeckFirestoreMapper.cardDocument(for: card())
        document.removeValue(forKey: DeckDocumentLayout.dueAt)

        let restored = try #require(DeckFirestoreMapper.card(id: "c1", document: document))
        // Falling back to `createdAt` means the card surfaces again; falling back to `.distantPast`
        // would work too, but a created date keeps the sort order honest.
        #expect(restored.sr.dueAt == restored.createdAt)
        #expect(restored.sr.isDue(now: Date(timeIntervalSince1970: 1_800_000_000)))
    }

    @Test("An older card missing its scheduling state still decodes as new")
    func missingSchedulingUsesDefaults() throws {
        var document = DeckFirestoreMapper.cardDocument(for: card())
        for key in [
            DeckDocumentLayout.ease, DeckDocumentLayout.interval, DeckDocumentLayout.reps,
            DeckDocumentLayout.lapses, DeckDocumentLayout.cardType, DeckDocumentLayout.tags,
            DeckDocumentLayout.aiDrafted,
        ] {
            document.removeValue(forKey: key)
        }

        let restored = try #require(DeckFirestoreMapper.card(id: "c1", document: document))
        #expect(restored.sr.ease == 2.5)
        #expect(restored.sr.interval == 0)
        #expect(restored.sr.reps == 0)
        #expect(restored.sr.lapses == 0)
        #expect(restored.cardType == .qa)
        #expect(restored.tags.isEmpty)
        // Hand-typed, not AI-drafted: an unlabelled card must not claim a model wrote it.
        #expect(restored.aiDrafted == false)
    }

    @Test("A card with no citation or no content is not a card")
    func malformedCardIsRejected() {
        var noFront = DeckFirestoreMapper.cardDocument(for: card())
        noFront.removeValue(forKey: DeckDocumentLayout.front)
        #expect(DeckFirestoreMapper.card(id: "x", document: noFront) == nil)

        var noCitation = DeckFirestoreMapper.cardDocument(for: card())
        noCitation.removeValue(forKey: DeckDocumentLayout.materialId)
        #expect(DeckFirestoreMapper.card(id: "x", document: noCitation) == nil)

        var noDate = DeckFirestoreMapper.cardDocument(for: card())
        noDate.removeValue(forKey: DeckDocumentLayout.createdAt)
        #expect(DeckFirestoreMapper.card(id: "x", document: noDate) == nil)
    }

    @Test("An unknown confidence on a card reads as low, so it is flagged")
    func unknownCardConfidenceIsConservative() throws {
        var document = DeckFirestoreMapper.cardDocument(for: card())
        document[DeckDocumentLayout.confidence] = "certain"

        let restored = try #require(DeckFirestoreMapper.card(id: "c1", document: document))
        #expect(restored.provenance.confidence == .low)
    }
}
