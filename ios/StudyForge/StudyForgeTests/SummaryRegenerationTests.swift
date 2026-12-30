import Foundation
import Synchronization
import Testing
@testable import StudyForge

private final class RotatingSummaryProvider: AIProvider {
    let tier: AITier = .firebaseAI
    var availability: AIAvailability { .available }

    private let calls = Mutex(0)
    private let lastKept = Mutex<[String]>([])
    private let laterLatency: Duration

    init(laterLatency: Duration = .zero) {
        self.laterLatency = laterLatency
    }

    var callCount: Int { calls.withLock { $0 } }
    var lastKeptKeyPoints: [String] { lastKept.withLock { $0 } }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        lastKept.withLock { $0 = request.keptKeyPoints }
        let round: Int = calls.withLock { value in
            value += 1
            return value
        }
        if round > 1, laterLatency > .zero {
            try await Task.sleep(for: laterLatency)
        }
        let summary = AISummary(
            tldr: "Round \(round) takeaway about trees.",
            keyPoints: [
                "Round \(round) point about roots",
                "Round \(round) point about leaves",
                "Round \(round) point about height",
            ],
            glossary: []
        )
        return AIGenerated(
            value: summary,
            provenance: AIProvenance(materialId: request.context.materialId, pageNumbers: [12], confidence: .high),
            tier: tier,
            duration: .zero
        )
    }

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]> {
        throw AIError.generationFailed("unused")
    }

    func makeQuiz(_ request: QuizRequest) async throws -> AIGenerated<[AIQuizQuestion]> {
        throw AIError.generationFailed("unused")
    }

    func makeStudyPath(_ request: StudyPathRequest) async throws -> AIGenerated<[AIStudyStep]> {
        throw AIError.generationFailed("unused")
    }
}

@Suite("Summary regeneration (F03 · D05)")
@MainActor
struct SummaryRegenerationTests {

    private let paragraph = """
    A tree is a hierarchy with one root node at the top. \
    Each node holds children, enabling fast search over sorted keys. \
    A binary tree has at most two children per node, enabling logarithmic search in balanced cases. \
    Traversal visits nodes in-order, pre-order or post-order. \
    A leaf is a node with no children. \
    Height counts edges to the deepest leaf while depth counts edges from the root.
    """

    private var sampleText: String {
        PageMarker.forPage(12) + String(repeating: paragraph + " ", count: 4)
    }

    private func model(
        provider: RotatingSummaryProvider,
        store: any SummaryStore = InMemorySummaryStore(),
        governor: AICostGovernor = AICostGovernor(),
        timeout: Duration = .seconds(30)
    ) -> SummaryScreensViewModel {
        SummaryScreensViewModel(
            material: Material(title: "Lecture 4, Trees", source: .pdf, text: sampleText, pageCount: 20),
            router: AIRouter(providers: [.firebaseAI: provider], governor: governor),
            store: store,
            cache: SummaryResponseCache(),
            timeout: timeout
        )
    }

    @Test("Regenerating the key points keeps the edited title and TL;DR")
    func regeneratePartKeepsEdits() async throws {
        let provider = RotatingSummaryProvider()
        let viewModel = model(provider: provider)
        await viewModel.generate()?.value
        viewModel.applyEdits(title: "My trees notes", tldr: "Trees have one root.", keyPoints: ["Round 1 point about roots"])

        await viewModel.regenerate(.keyPoints)?.value

        let summary = try #require(viewModel.summary)
        #expect(viewModel.step == .result)
        #expect(summary.title == "My trees notes")
        #expect(summary.tldr == "Trees have one root.")
        #expect(summary.keyPoints.first == "Round 2 point about roots")
        #expect(summary.keyPoints.count == 3)
        #expect(provider.callCount == 2)
        #expect(viewModel.hasUnsavedChanges)
    }

    @Test("Regenerating all replaces the text but keeps the saved identity")
    func regenerateAllKeepsSavedIdentity() async throws {
        let store = InMemorySummaryStore()
        let viewModel = model(provider: RotatingSummaryProvider(), store: store)
        await viewModel.generate()?.value
        await viewModel.save()
        let savedID = try #require(viewModel.savedSummaryID)

        await viewModel.regenerate(.all)?.value

        #expect(viewModel.summary?.tldr == "Round 2 takeaway about trees.")
        #expect(viewModel.savedSummaryID == savedID)
        #expect(viewModel.isSaved == false)

        await viewModel.save()

        let stored = try await store.all()
        #expect(stored.count == 1)
        #expect(stored.first?.id == savedID)
        #expect(stored.first?.tldr == "Round 2 takeaway about trees.")
    }

    @Test("Regeneration skips the response cache, so the engine is really asked again")
    func regenerationBypassesCache() async {
        let provider = RotatingSummaryProvider()
        let viewModel = model(provider: provider)
        await viewModel.generate()?.value

        await viewModel.regenerate(.all)?.value

        #expect(provider.callCount == 2)
        #expect(viewModel.servedFromCache == false)
    }

    @Test("Cancelling a regeneration puts the previous summary back")
    func cancelRestoresThePreviousSummary() async throws {
        let viewModel = model(provider: RotatingSummaryProvider(laterLatency: .seconds(5)))
        await viewModel.generate()?.value
        let before = try #require(viewModel.summary)

        let task = viewModel.regenerate(.all)
        #expect(viewModel.step == .generating)
        #expect(viewModel.isRegenerating)
        viewModel.cancelGeneration()
        await task?.value

        #expect(viewModel.step == .result)
        #expect(viewModel.summary == before)
        #expect(viewModel.isRegenerating == false)
        #expect(viewModel.error == nil)
    }

    @Test("A regeneration that times out restores the summary and says why")
    func timeoutRestoresWithAnError() async throws {
        let viewModel = model(provider: RotatingSummaryProvider(laterLatency: .seconds(5)), timeout: .milliseconds(80))
        await viewModel.generate()?.value
        let before = try #require(viewModel.summary)

        await viewModel.regenerate(.keyPoints)?.value

        #expect(viewModel.step == .result)
        #expect(viewModel.summary == before)
        #expect(viewModel.error == .timedOut)
        #expect(viewModel.resultFailure == .regenerate)
    }

    @Test("Running out of allowance mid-regeneration shows the quota screen, and leaving it keeps the draft")
    func quotaDuringRegenerationKeepsTheDraft() async throws {
        let governor = AICostGovernor()
        let viewModel = model(provider: RotatingSummaryProvider(), governor: governor)
        await viewModel.generate()?.value
        let before = try #require(viewModel.summary)
        governor.seed(usedThisMonth: governor.limit)

        await viewModel.regenerate(.all)?.value
        #expect(viewModel.step == .quotaExceeded)

        viewModel.leaveQuota()

        #expect(viewModel.step == .result)
        #expect(viewModel.summary == before)
    }

    @Test("Every finished generation is counted for the VoiceOver announcement")
    func finishedGenerationsAreCounted() async {
        let viewModel = model(provider: RotatingSummaryProvider())

        await viewModel.generate()?.value
        await viewModel.regenerate(.keyPoints)?.value

        #expect(viewModel.completedGenerations == 2)
    }

    @Test("Recreating keeps the chosen points word for word and rewrites the TL;DR")
    func recreateKeepsChosenPoints() async throws {
        let provider = RotatingSummaryProvider()
        let store = InMemorySummaryStore()
        let viewModel = model(provider: provider, store: store)
        await viewModel.generate()?.value
        await viewModel.save()
        let savedID = try #require(viewModel.savedSummaryID)

        await viewModel.recreate(keeping: [0, 2])?.value

        let kept = ["Round 1 point about roots", "Round 1 point about height"]
        #expect(provider.lastKeptKeyPoints == kept)
        #expect(viewModel.summary?.keyPoints == kept)
        #expect(viewModel.summary?.tldr == "Round 2 takeaway about trees.")
        #expect(viewModel.savedSummaryID == savedID)
        #expect(viewModel.hasUnsavedChanges)
    }

    @Test("Recreating needs one point left and one point removed")
    func recreateLimits() async {
        let provider = RotatingSummaryProvider()
        let viewModel = model(provider: provider)
        await viewModel.generate()?.value

        #expect(viewModel.recreate(keeping: []) == nil)
        #expect(viewModel.recreate(keeping: [0, 1, 2]) == nil)
        #expect(viewModel.step == .result)

        await viewModel.recreate(keeping: [1])?.value
        #expect(viewModel.summary?.keyPoints == ["Round 1 point about leaves"])
        #expect(viewModel.recreate(keeping: []) == nil)
        #expect(provider.callCount == 2)
    }

    @Test("A failed recreate puts the removed points back")
    func failedRecreateRestores() async throws {
        let viewModel = model(provider: RotatingSummaryProvider(laterLatency: .seconds(5)), timeout: .milliseconds(80))
        await viewModel.generate()?.value
        let before = try #require(viewModel.summary)

        await viewModel.recreate(keeping: [0])?.value

        #expect(viewModel.summary == before)
        #expect(viewModel.error == .timedOut)
    }

    @Test("The recreate prompt names only the kept points")
    func recreatePrompt() {
        let context = AIGenerationContext(materialId: "m", text: sampleText, language: .english, learningStyle: .visual)
        let prompt = PromptTemplates.summarize(
            SummaryRequest(context: context, length: .standard, style: .bullets, focusTopics: "leaves", keptKeyPoints: ["Trees have a root"])
        )
        #expect(prompt.contains("1. Trees have a root"))
        #expect(prompt.contains("Focus especially on:") == false)
    }

    @Test("Regenerating is refused before there is a result")
    func regenerateNeedsAResult() {
        let viewModel = model(provider: RotatingSummaryProvider())

        #expect(viewModel.regenerate(.all) == nil)
        #expect(viewModel.step == .configure)
    }
}
