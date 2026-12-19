//
//  FlashcardCardEditingTests.swift
//  StudyForgeTests
//

import Foundation
import Testing
@testable import StudyForge

private struct TwoCardsProvider: AIProvider {
    let tier: AITier = .firebaseAI
    var availability: AIAvailability { .available }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        throw AIError.generationFailed("unused")
    }

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]> {
        AIGenerated(
            value: [
                AIFlashcard(front: "What is 1NF?", back: "Atomic values.", difficulty: 1),
                AIFlashcard(front: "What is 3NF?", back: "No transitive dependencies.", difficulty: 2)
            ],
            provenance: AIProvenance(materialId: request.context.materialId, pageNumbers: [1], confidence: .high),
            tier: tier,
            duration: .zero
        )
    }

    func makeQuiz(_ request: QuizRequest) async throws -> AIGenerated<[AIQuizQuestion]> {
        throw AIError.generationFailed("unused")
    }

    func makeStudyPath(_ request: StudyPathRequest) async throws -> AIGenerated<[AIStudyStep]> {
        throw AIError.generationFailed("unused")
    }
}

@Suite("Flashcard card types and editing (F04)")
@MainActor
struct FlashcardCardEditingTests {

    private func card(
        id: String,
        front: String = "Question",
        back: String = "Answer",
        type: CardType = .qa,
        reps: Int = 0
    ) -> Flashcard {
        Flashcard(
            id: id,
            front: front,
            back: back,
            cardType: type,
            provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high),
            sr: SpacedRepetitionState(reps: reps)
        )
    }

    @Test("A cloze prompt splits around its gap")
    func clozeSplits() throws {
        let cloze = try #require(ClozeText(prompt: "Third normal form removes _____ dependencies."))
        #expect(cloze.before == "Third normal form removes ")
        #expect(cloze.after == " dependencies.")
        #expect(cloze.filled(with: "transitive") == "Third normal form removes transitive dependencies.")
    }

    @Test("Bracketed gaps are recognised too")
    func clozeBrackets() {
        #expect(ClozeText(prompt: "A key is [...] for every row.") != nil)
        #expect(ClozeText(prompt: "A key is (blank) for every row.") != nil)
    }

    @Test("A prompt with no gap is not a cloze")
    func clozeWithoutGap() {
        #expect(ClozeText(prompt: "What is a primary key?") == nil)
    }

    @Test("A reversible card alternates direction between reviews")
    func reversibleAlternates() {
        let viewModel = FlashcardReviewViewModel(deck: Deck(id: "d", title: "D", cards: []), store: InMemoryDeckStore())
        let first = card(id: "c1", front: "Term", back: "Definition", type: .reversible, reps: 0)
        let second = card(id: "c2", front: "Term", back: "Definition", type: .reversible, reps: 1)

        #expect(viewModel.isReversed(first) == false)
        #expect(viewModel.prompt(for: first) == "Term")
        #expect(viewModel.isReversed(second))
        #expect(viewModel.prompt(for: second) == "Definition")
        #expect(viewModel.answer(for: second) == "Term")
    }

    @Test("Question-and-answer cards never reverse")
    func qaNeverReverses() {
        let viewModel = FlashcardReviewViewModel(deck: Deck(id: "d", title: "D", cards: []), store: InMemoryDeckStore())
        #expect(viewModel.isReversed(card(id: "c1", reps: 1)) == false)
    }

    @Test("Editing a card on the deck screen saves it to the store")
    func editCardSaves() async throws {
        let store = InMemoryDeckStore(seededWith: [Deck(id: "d1", title: "Deck", cards: [card(id: "c1")])])
        let viewModel = DeckDetailViewModel(deckId: "d1", store: store)
        await viewModel.load()

        await viewModel.updateCard(id: "c1", front: "  New question ", back: "New answer")

        #expect(viewModel.cards.first?.front == "New question")
        let saved = try await store.deck(id: "d1")
        #expect(saved?.cards.first?.back == "New answer")
    }

    @Test("An edit with an empty side is ignored")
    func emptyEditIgnored() async {
        let store = InMemoryDeckStore(seededWith: [Deck(id: "d1", title: "Deck", cards: [card(id: "c1")])])
        let viewModel = DeckDetailViewModel(deckId: "d1", store: store)
        await viewModel.load()

        await viewModel.updateCard(id: "c1", front: "   ", back: "New answer")

        #expect(viewModel.cards.first?.front == "Question")
    }

    @Test("Deleting a card removes it from the deck and the store")
    func deleteCardRemoves() async throws {
        let store = InMemoryDeckStore(seededWith: [Deck(id: "d1", title: "Deck", cards: [card(id: "c1"), card(id: "c2")])])
        let viewModel = DeckDetailViewModel(deckId: "d1", store: store)
        await viewModel.load()

        await viewModel.deleteCard(id: "c1")

        #expect(viewModel.cards.map(\.id) == ["c2"])
        let saved = try await store.deck(id: "d1")
        #expect(saved?.cards.map(\.id) == ["c2"])
    }

    @Test("A failed save keeps the deck as it was and reports the error")
    func failedEditKeepsDeck() async {
        let store = InMemoryDeckStore(seededWith: [Deck(id: "d1", title: "Deck", cards: [card(id: "c1")])])
        let viewModel = DeckDetailViewModel(deckId: "d1", store: store)
        await viewModel.load()
        await store.forceFailure(.storageFailed)

        await viewModel.deleteCard(id: "c1")

        #expect(viewModel.cards.map(\.id) == ["c1"])
        #expect(viewModel.actionError != nil)

        viewModel.dismissActionError()
        #expect(viewModel.actionError == nil)
    }

    @Test("Cards can be edited and removed before a new deck is saved")
    func editBeforeSaving() async {
        let material = Material(title: "Lecture 4", source: .text, text: String(repeating: "Third normal form removes transitive dependencies from a relation. ", count: 20))
        let viewModel = FlashcardGenerateViewModel(
            initialMaterial: material,
            materialStore: InMemoryMaterialStore(seededWith: [material]),
            deckStore: InMemoryDeckStore(),
            router: AIRouter(providers: [.firebaseAI: TwoCardsProvider()], governor: AICostGovernor())
        )
        await viewModel.generate()
        let ids = viewModel.cards.map(\.id)
        #expect(ids.count == 2)
        guard ids.count == 2 else { return }

        viewModel.updateCard(id: ids[0], front: "Edited", back: "Changed")
        viewModel.removeCard(id: ids[1])

        #expect(viewModel.cards.first?.front == "Edited")
        #expect(!viewModel.cards.contains { $0.id == ids[1] })
    }

    @Test("Image occlusion is not offered, because materials carry no images")
    func imageOcclusionHidden() {
        let viewModel = FlashcardGenerateViewModel(
            initialMaterial: nil,
            materialStore: InMemoryMaterialStore(),
            deckStore: InMemoryDeckStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
        #expect(viewModel.cardTypeOptions == [.qa, .cloze, .reversible])
    }
}
