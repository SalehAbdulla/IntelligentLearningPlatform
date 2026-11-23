import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion engine (F15)")
@MainActor
struct CompanionEngineTests {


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

    @Test("Asking answers from the library with a citation")
    func askGrounded() async throws {
        let answer = try await engine().ask("How does an AVL tree rebalance?", scope: [], level: .standard)

        #expect(answer.isGrounded)
        #expect(!answer.isOffline)
        #expect(answer.citations.first?.materialTitle == "Lecture 4 — Trees")
        #expect(answer.citations.first?.page == 12)
    }

    @Test("A question the library cannot answer is not guessed")
    func askOffTopic() async throws {
        let answer = try await engine().ask("Who won the 1998 World Cup?", scope: [], level: .standard)
        #expect(!answer.isGrounded)
    }

    @Test("Offline mode quotes the material instead of calling a model")
    func offlineMode() async throws {
        let answer = try await engine(choice: .offline).ask("What does a rotation restore?", scope: [], level: .standard)

        #expect(answer.isOffline)
        #expect(answer.isGrounded)
        #expect(answer.text.contains("rotation"))
    }

    @Test("When every engine is unavailable the answer falls back to quoting")
    func unavailableFallsBack() async throws {
        let answer = try await engine(unavailable: true).ask("What does a rotation restore?", scope: [], level: .standard)
        #expect(answer.isOffline)
    }

    @Test("Nothing goes to the cloud before the student chooses the cloud engine")
    func noCloudWithoutConsent() async throws {
        let undecided = engine(choice: .automatic, answered: false)
        #expect(undecided.answersOffline)

        let answer = try await undecided.ask("What does a rotation restore?", scope: [], level: .standard)
        #expect(answer.isOffline)
    }

    @Test("Without on-device AI the first visit asks how to continue, once")
    func fallbackChoice() {
        let fresh = engine(choice: .automatic, answered: false)
        #expect(fresh.needsFallbackChoice)

        fresh.choose(.cloud)
        #expect(!fresh.needsFallbackChoice)
        #expect(fresh.preferences.engineChoice == .cloud)
    }

    @Test("An empty question is refused")
    func emptyQuestion() async {
        await #expect(throws: CoachError.emptyQuestion) {
            try await engine().ask("   ", scope: [], level: .standard)
        }
    }
}
