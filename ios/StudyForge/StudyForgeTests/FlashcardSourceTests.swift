import Foundation
import Testing
@testable import StudyForge

@Suite("Flashcard sources and search (F04)")
@MainActor
struct FlashcardSourceTests {

    private let material = Material(
        id: "m1",
        title: "Trees",
        source: .pdf,
        text: PageMarker.forPage(1) + "A tree is a hierarchy with one root.\nA binary tree has at most two\nchildren per node."
            + PageMarker.forPage(2) + "Balanced trees\nAVL trees rebalance themselves with rotations. A leaf is a node with no children."
    )

    private func card(_ id: String, _ front: String, _ back: String, material: String = "m1") -> Flashcard {
        Flashcard(id: id, front: front, back: back,
                  provenance: AIProvenance(materialId: material, pageNumbers: [], confidence: .medium))
    }

    @Test("A card's source is the sentence that supports it, with its page and surroundings")
    func passage() async throws {
        let store = InMemoryMaterialStore(seededWith: [material])
        let sources = await FlashcardSource.sources(for: [
            card("avl", "How do AVL trees stay balanced?", "They rebalance with rotations."),
            card("wrapped", "How many children can a binary tree node have?", "At most two."),
            card("cloze", "A ____ is a node with no children.", "leaf"),
        ], in: store)

        let avl = try #require(sources["avl"]?.passage)
        #expect(sources["avl"]?.materialTitle == "Trees")
        #expect(avl.page == 2)
        #expect(avl.quote == "AVL trees rebalance themselves with rotations.")
        #expect(avl.before == "Balanced trees")
        #expect(avl.after == "A leaf is a node with no children.")
        #expect(sources["wrapped"]?.passage?.page == 1)
        #expect(sources["wrapped"]?.passage?.quote == "A binary tree has at most two children per node.")
        #expect(sources["cloze"]?.passage?.quote == "A leaf is a node with no children.")
    }

    @Test("A card the material does not support gets no passage, and a missing material says so")
    func unsupported() async {
        let store = InMemoryMaterialStore(seededWith: [material])
        let sources = await FlashcardSource.sources(for: [
            card("other", "What is photosynthesis?", "Plants turning sunlight into chemical energy."),
            card("gone", "What is a tree?", "A hierarchy.", material: "deleted"),
        ], in: store)

        #expect(sources["other"] == FlashcardSource(materialTitle: "Trees", passage: nil))
        #expect(sources["gone"] == FlashcardSource(materialTitle: nil, passage: nil))
    }

    @Test("Text without pages has a passage but no page number")
    func noPages() {
        let passage = FlashcardPassageFinder(text: "Osmosis moves water across a membrane.")
            .passage(front: "What does osmosis move?", back: "Water")
        #expect(passage?.quote == "Osmosis moves water across a membrane.")
        #expect(passage != nil && passage?.page == nil)
    }

    @Test("Searching decks looks at titles and cards, and searching a deck looks at both sides")
    func search() async throws {
        let store = InMemoryDeckStore(seededWith: [
            Deck(id: "d1", title: "Trees", cards: [card("a", "What is a leaf?", "A node with no children"), card("b", "What is a root?", "The top node")]),
            Deck(id: "d2", title: "Networks", cards: [card("c", "What is a router?", "It forwards packets")]),
        ])
        let list = DeckListViewModel(store: store)
        await list.load()
        #expect(list.visibleDecks.count == 2)
        list.query = "PACKETS router"
        #expect(list.visibleDecks.map(\.id) == ["d2"])
        list.query = "tree"
        #expect(list.visibleDecks.map(\.id) == ["d1"])
        list.query = "enzyme"
        #expect(list.visibleDecks.isEmpty)

        let detail = DeckDetailViewModel(deckId: "d1", store: store, materials: InMemoryMaterialStore(seededWith: [material]))
        await detail.load()
        await detail.loadSources()
        #expect(detail.sources["a"]?.passage?.page == 2)
        detail.query = "children leaf"
        #expect(detail.visibleCards.map(\.id) == ["a"])
        detail.query = " "
        #expect(detail.visibleCards.count == 2)
    }
}
