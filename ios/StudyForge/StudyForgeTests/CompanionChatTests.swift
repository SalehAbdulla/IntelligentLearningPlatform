import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion chat and home (F15)")
@MainActor
struct CompanionChatTests {


    private let lecture = Material(
        id: "trees",
        title: "Lecture 4 — Trees",
        source: .text,
        text: PageMarker.forPage(12) + "An AVL tree rebalances after each insert. A rotation restores the height balance of the subtree so the balance factor returns to minus one, zero or one."
    )

    private func engine(choice: CompanionEngineChoice = .cloud, answered: Bool = true, unavailable: Bool = false) -> CompanionEngine {
        let provider = unavailable
            ? MockProvider(tier: .firebaseAI, latency: .zero, availability: .unavailable(.notImplemented))
            : MockProvider(tier: .firebaseAI, latency: .zero)
        return CompanionEngine(
            index: CompanionIndex(persists: false),
            router: AIRouter(providers: [.firebaseAI: provider], governor: AICostGovernor()),
            materials: InMemoryMaterialStore(seededWith: [lecture]),
            preferences: InMemoryCompanionPreferences(engineChoice: choice, hasAnsweredFallback: answered)
        )
    }

    @Test("The chat keeps the conversation, re-renders at another depth and saves notes")
    func chatFlow() async throws {
        let store = InMemoryCoachStore()
        let notes = InMemoryCompanionNoteStore()
        let chat = CompanionChatModel(thread: CoachThread(), engine: engine(), store: store, notes: notes)

        await chat.send("How does an AVL tree rebalance?")
        #expect(chat.messages.map(\.role) == [.student, .coach])
        let answer = try #require(chat.messages.last)
        #expect(answer.isGrounded)
        #expect(chat.title == "How does an AVL tree rebalance?")
        #expect(try await store.threads().count == 1)

        await chat.rerender(answer, at: .examLevel)
        #expect(chat.messages.count == 2)
        #expect(chat.messages.last?.level == .examLevel)

        let rerendered = try #require(chat.messages.last)
        await chat.saveNote(rerendered)
        await chat.saveNote(rerendered)
        let saved = try await notes.notes()
        #expect(saved.count == 1)
        #expect(saved.first?.question == "How does an AVL tree rebalance?")
        #expect(saved.first?.level == .examLevel)
    }

    @Test("Ratings are recorded once per answer")
    func rating() async throws {
        let store = InMemoryCoachStore()
        let chat = CompanionChatModel(thread: CoachThread(), engine: engine(), store: store, notes: InMemoryCompanionNoteStore())
        await chat.send("How does an AVL tree rebalance?")
        let answer = try #require(chat.messages.last)

        await chat.submitRating(answer, rating: 2, reasons: [.tooLong], comment: "  Skipped double rotations ")

        let feedback = try #require(try await store.feedback().first)
        #expect(feedback.rating == 2)
        #expect(feedback.reasons == [.tooLong])
        #expect(feedback.comment == "Skipped double rotations")
        #expect(chat.ratedIds.contains(answer.id))
    }

    @Test("Home suggestions come from the library and the scope narrows the search")
    func home() async {
        let other = Material(id: "graphs", title: "Graphs", source: .text, text: "Breadth-first search explores level by level.")
        let engine = CompanionEngine(
            index: CompanionIndex(persists: false),
            router: AIRouter(providers: [.firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero)], governor: AICostGovernor()),
            materials: InMemoryMaterialStore(seededWith: [lecture, other]),
            preferences: InMemoryCompanionPreferences(engineChoice: .cloud, hasAnsweredFallback: true)
        )
        let home = CompanionHomeModel(engine: engine, store: InMemoryCoachStore(), notes: InMemoryCompanionNoteStore(), mastery: {
            [TopicScore(topic: "Balancing", mastery: 0.3), TopicScore(topic: "Traversal", mastery: 0.9)]
        })

        await home.load()

        #expect(home.stats.materials == 2)
        #expect(home.weakTopicCount == 1)
        #expect(home.suggestions.count == 4)
        #expect(home.suggestions.contains(CompanionCopy.suggestFormulas))

        await home.toggleScope(other)
        #expect(home.scopeIds == ["trees"])
        #expect(home.stats.materials == 1)
        #expect(!home.isInScope(other))

        home.askText = "What is a rotation?"
        let (thread, question) = home.startThread()
        #expect(thread.scope == ["trees"])
        #expect(question == "What is a rotation?")
        #expect(home.askText.isEmpty)
    }
}
