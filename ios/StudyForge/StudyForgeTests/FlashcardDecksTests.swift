import Foundation
import Testing
@testable import StudyForge

@Suite("Flashcard decks in Firestore and on screen (F04)")
@MainActor
struct FlashcardDecksTests {

    private let created = Date(timeIntervalSince1970: 1_764_000_000)

    private func card(id: String, front: String = "What is 3NF?", sr: SpacedRepetitionState? = nil) -> Flashcard {
        Flashcard(
            id: id,
            front: front,
            back: "No transitive dependencies.",
            cardType: .cloze,
            tags: ["db"],
            provenance: AIProvenance(materialId: "m-1", pageNumbers: [4, 5], confidence: .medium),
            aiDrafted: false,
            sr: sr ?? SpacedRepetitionState(
                ease: 2.36,
                interval: 6,
                dueAt: Date(timeIntervalSince1970: 1_764_500_000),
                reps: 2,
                lapses: 1
            ),
            createdAt: created
        )
    }

    @Test("A deck and its cards survive the trip to Firestore documents and back")
    func deckRoundTrip() throws {
        let original = Deck(
            id: "d-1",
            title: "Normalisation",
            materialId: "m-1",
            cards: [card(id: "c-1"), card(id: "c-2", front: "What is 1NF?")],
            createdAt: created,
            updatedAt: created.addingTimeInterval(3_600)
        )

        var entries: [DeckCardEntry] = []
        for (position, item) in original.cards.enumerated() {
            let document = DeckFirestoreMapper.cardDocument(item, position: position)
            entries.append(try #require(DeckFirestoreMapper.card(from: document, id: item.id)))
        }
        let deckDocument = DeckFirestoreMapper.document(original, ownerUid: "uid-1")
        let decoded = try #require(DeckFirestoreMapper.deck(
            from: deckDocument,
            id: original.id,
            cards: DeckFirestoreMapper.ordered(entries)
        ))

        #expect(decoded == original)
        #expect(DeckFirestoreMapper.ownerUid(in: deckDocument) == "uid-1")
        #expect(deckDocument["cardCount"] as? Int == 2)
    }

    @Test("Cards come back in their saved order whatever order Firestore returns them in")
    func cardsKeepTheirOrder() throws {
        let first = try #require(DeckFirestoreMapper.card(from: DeckFirestoreMapper.cardDocument(card(id: "a"), position: 0), id: "a"))
        let second = try #require(DeckFirestoreMapper.card(from: DeckFirestoreMapper.cardDocument(card(id: "b"), position: 1), id: "b"))

        #expect(DeckFirestoreMapper.ordered([second, first]).map(\.id) == ["a", "b"])
    }

    @Test("A card missing its schedule is refused rather than half-read")
    func brokenCardIsRefused() {
        var document = DeckFirestoreMapper.cardDocument(card(id: "c-1"), position: 0)
        document["sr"] = nil

        #expect(DeckFirestoreMapper.card(from: document, id: "c-1") == nil)
    }

    @Test("A deck without a material keeps that field out of the document")
    func optionalMaterialIsOmitted() {
        let document = DeckFirestoreMapper.document(Deck(title: "Loose cards"), ownerUid: "uid-1")

        #expect(document["materialId"] == nil)
    }

    @Test("A failed delete keeps the deck list and reports the error")
    func failedDeleteKeepsTheList() async {
        let deck = Deck(id: "d-1", title: "Normalisation", cards: [card(id: "c-1")])
        let store = InMemoryDeckStore(seededWith: [deck])
        let viewModel = DeckListViewModel(store: store)
        await viewModel.load()
        await store.forceFailure(.storageFailed)

        await viewModel.delete(deck)

        #expect(viewModel.decks.map(\.id) == ["d-1"])
        #expect(viewModel.deletionError != nil)
        #expect(viewModel.error == nil)
    }

    @Test("Deleting the last deck shows the empty state")
    func deletingTheLastDeck() async throws {
        let deck = Deck(id: "d-1", title: "Normalisation")
        let store = InMemoryDeckStore(seededWith: [deck])
        let viewModel = DeckListViewModel(store: store)
        await viewModel.load()

        await viewModel.delete(deck)

        #expect(viewModel.isEmpty)
        #expect(try await store.all().isEmpty)
    }

    @Test("The session summary reports how long the session took")
    func sessionDurationIsMeasured() async {
        var now = Date(timeIntervalSince1970: 1_000)
        let fresh = SpacedRepetitionState()
        let deck = Deck(id: "d-1", title: "Deck", cards: [card(id: "c-1", sr: fresh)])
        let viewModel = FlashcardReviewViewModel(deck: deck, store: InMemoryDeckStore(), clock: { now })

        now = now.addingTimeInterval(372)
        await viewModel.rate(.good)

        #expect(viewModel.phase == .summary)
        #expect(viewModel.sessionDuration == 372)
    }

    @Test("Strength follows the ratings, and a card that was never studied has none")
    func strength() throws {
        func rated(_ ratings: ReviewRating...) -> Flashcard {
            card(id: "c", sr: ratings.reduce(SpacedRepetitionState()) {
                SpacedRepetition.nextState($0, rating: $1, now: created)
            })
        }
        func value(_ card: Flashcard) throws -> Double { try #require(card.strength) }

        let unstudied = rated()
        #expect(unstudied.strength == nil)
        #expect(try value(rated(.again)) < value(rated(.hard)))
        #expect(try value(rated(.hard)) < value(rated(.good)))
        #expect(try value(rated(.good)) < value(rated(.easy)))
        #expect(try value(rated(.good)) < value(rated(.good, .good)))
        #expect(StrengthLevel(try value(rated(.good, .good, .again))) == .weak)
        #expect(StrengthLevel(try value(rated(.hard))) == .weak)
        #expect(StrengthLevel(try value(rated(.good))) == .learning)
        #expect(StrengthLevel(try value(rated(.good, .good, .good))) == .strong)
        #expect(try value(rated(.easy, .easy, .easy, .easy, .easy)) == 1)

        let good = rated(.good)
        #expect(Deck(title: "Half done", cards: [good, unstudied]).strength == good.strength)
        #expect(Deck(title: "New", cards: [unstudied]).strength == nil)
    }

    @Test("Card counts read naturally in the singular and plural")
    func cardCountCopy() {
        #expect(FlashcardCopy.cardCount(1) == "1 card")
        #expect(FlashcardCopy.cardCount(3) == "3 cards")
        #expect(FlashcardCopy.generateCount(20) == "Generate 20 cards")
    }
}
