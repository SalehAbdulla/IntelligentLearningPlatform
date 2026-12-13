import Foundation
import Testing
@testable import StudyForge

private struct FixedCardsProvider: AIProvider {
    let tier: AITier = .firebaseAI
    let cards: [AIFlashcard]
    var availability: AIAvailability { .available }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        throw AIError.generationFailed("unused")
    }

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]> {
        AIGenerated(
            value: cards,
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

@Suite("Flashcard fixes (F04)")
@MainActor
struct FlashcardBugFixTests {

    private let sampleText = String(
        repeating: "Third normal form removes transitive dependencies from a relation. ",
        count: 20
    )

    private func card(id: String, sr: SpacedRepetitionState = SpacedRepetitionState()) -> Flashcard {
        Flashcard(
            id: id,
            front: "Question \(id)",
            back: "Answer \(id)",
            provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high),
            sr: sr
        )
    }

    private func generator(returning cards: [AIFlashcard]) -> FlashcardGenerateViewModel {
        let material = Material(title: "Lecture 4", source: .text, text: sampleText)
        return FlashcardGenerateViewModel(
            initialMaterial: material,
            materialStore: InMemoryMaterialStore(seededWith: [material]),
            deckStore: InMemoryDeckStore(),
            router: AIRouter(providers: [.firebaseAI: FixedCardsProvider(cards: cards)], governor: AICostGovernor())
        )
    }

    @Test("Hard raises the Hard count and not the correct count")
    func hardIsCountedSeparately() async {
        let deck = Deck(id: "d1", title: "Deck", cards: [card(id: "c1"), card(id: "c2"), card(id: "c3")])
        let viewModel = FlashcardReviewViewModel(deck: deck, store: InMemoryDeckStore())

        await viewModel.rate(.hard)
        await viewModel.rate(.good)
        await viewModel.rate(.again)

        #expect(viewModel.hardCount == 1)
        #expect(viewModel.correctCount == 1)
        #expect(viewModel.reviewedCount == 3)
        #expect(viewModel.accuracyPercent == 67)
    }

    @Test("Keep going clears the Hard count with the rest of the session")
    func keepGoingResetsHard() async {
        let deck = Deck(id: "d1", title: "Deck", cards: [card(id: "c1")])
        let viewModel = FlashcardReviewViewModel(deck: deck, store: InMemoryDeckStore())
        await viewModel.rate(.hard)

        viewModel.keepGoing()

        #expect(viewModel.hardCount == 0)
    }

    @Test("A lapsed card counts as learning instead of vanishing from every count")
    func lapsedCardIsLearning() {
        let lapsed = SpacedRepetitionState(interval: 0, reps: 0, lapses: 1)
        let deck = Deck(title: "Deck", cards: [card(id: "new"), card(id: "lapsed", sr: lapsed)])

        #expect(deck.newCount == 1)
        #expect(deck.learningCount == 1)
        #expect(deck.newCount + deck.learningCount + deck.masteredCount == deck.cards.count)
    }

    @Test("Blank cards from the AI are dropped and the rest are trimmed")
    func blankCardsAreDropped() async {
        let viewModel = generator(returning: [
            AIFlashcard(front: "  What is 3NF?  ", back: "No transitive dependencies.", difficulty: 1),
            AIFlashcard(front: "", back: "Orphan answer", difficulty: 1),
            AIFlashcard(front: "Question with no answer", back: "   ", difficulty: 2),
        ])

        await viewModel.generate()

        #expect(viewModel.cards.count == 1)
        #expect(viewModel.cards.first?.front == "What is 3NF?")
        #expect(viewModel.error == nil)
        #expect(viewModel.phase == .review)
    }

    @Test("When every card is blank the student gets an error instead of nothing happening")
    func allBlankShowsAnError() async {
        let viewModel = generator(returning: [AIFlashcard(front: " ", back: "", difficulty: 1)])

        await viewModel.generate()

        #expect(viewModel.cards.isEmpty)
        #expect(viewModel.error != nil)
        #expect(viewModel.phase == .configuring)
    }
}
