import Foundation
import Synchronization
import Testing
@testable import StudyForge

private final class RotatingSummaryProvider: AIProvider {
    let tier: AITier = .firebaseAI
    var availability: AIAvailability { .available }

    private let calls = Mutex(0)
    private let laterLatency: Duration

    init(laterLatency: Duration = .zero) {
        self.laterLatency = laterLatency
    }

    var callCount: Int { calls.withLock { $0 } }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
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
        // The timeout is a REAL clock race: the first generate (latency ~0) must finish well
        // inside it, and the regeneration (latency 5 s) must not. 80 ms was too tight — the first
        // generate intermittently timed out under test load and left `summary` nil. 400 ms keeps
        // the ratio (≪ 5 s) while giving the fast path room.
        let viewModel = model(provider: RotatingSummaryProvider(laterLatency: .seconds(5)), timeout: .milliseconds(400))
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
        governor.seed(usedToday: governor.limit)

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

    @Test("Regenerating is refused before there is a result")
    func regenerateNeedsAResult() {
        let viewModel = model(provider: RotatingSummaryProvider())

        #expect(viewModel.regenerate(.all) == nil)
        #expect(viewModel.step == .configure)
    }
}
