import Foundation
import Testing
@testable import StudyForge

@Suite("Saved summaries (F03 · reopen, edit and delete)")
@MainActor
struct SummarySavedFlowTests {

    private let paragraph = """
    A tree is a hierarchy with one root node at the top. \
    Each node holds children, enabling fast search over sorted keys. \
    A binary tree has at most two children per node, enabling logarithmic search in balanced cases. \
    Traversal visits nodes in-order, pre-order or post-order. \
    A leaf is a node with no children. \
    Height counts edges to the deepest leaf while depth counts edges from the root.
    """

    private let materialID = "material-trees"

    private var sampleText: String {
        PageMarker.forPage(12) + String(repeating: paragraph + " ", count: 4)
    }

    private func material() -> Material {
        Material(id: materialID, title: "Lecture 4, Trees", source: .pdf, text: sampleText, pageCount: 20)
    }

    private func saved(
        id: String,
        materialId: String? = nil,
        createdAt: Date,
        showsAIDraftLabel: Bool = true
    ) -> Summary {
        Summary(
            id: id,
            title: "Saved \(id)",
            length: .short,
            style: .narrative,
            language: .english,
            tldr: "A tree has one root node at the top.",
            keyPoints: ["Each node holds children", "A leaf is a node with no children"],
            glossary: [SummaryTerm(term: "Leaf", definition: "A node with no children.")],
            provenance: AIProvenance(materialId: materialId ?? materialID, pageNumbers: [12], confidence: .high),
            tier: .onDevice,
            showsAIDraftLabel: showsAIDraftLabel,
            createdAt: createdAt
        )
    }

    private func model(store: any SummaryStore, latency: Duration = .zero) -> SummaryScreensViewModel {
        SummaryScreensViewModel(
            material: material(),
            router: AIRouter(
                providers: [.firebaseAI: MockProvider(tier: .firebaseAI, latency: latency)],
                governor: AICostGovernor()
            ),
            store: store,
            cache: SummaryResponseCache()
        )
    }

    @Test("Only this material's saved summaries are listed, newest first")
    func listsThisMaterialsSummaries() async {
        let older = saved(id: "a", createdAt: Date(timeIntervalSince1970: 1_000))
        let newer = saved(id: "b", createdAt: Date(timeIntervalSince1970: 2_000))
        let other = saved(id: "c", materialId: "material-graphs", createdAt: Date(timeIntervalSince1970: 3_000))
        let viewModel = model(store: InMemorySummaryStore(seededWith: [older, other, newer]))

        await viewModel.loadSaved()

        #expect(viewModel.savedSummaries.map(\.id) == ["b", "a"])
        #expect(viewModel.savedLoadFailed == false)
    }

    @Test("Opening a saved summary shows it as saved, with its settings and citation")
    func openShowsTheSavedSummary() async throws {
        let entry = saved(id: "a", createdAt: Date(timeIntervalSince1970: 1_000), showsAIDraftLabel: false)
        let viewModel = model(store: InMemorySummaryStore(seededWith: [entry]))
        await viewModel.loadSaved()

        viewModel.open(entry)

        let summary = try #require(viewModel.summary)
        #expect(viewModel.step == .result)
        #expect(viewModel.isSaved)
        #expect(viewModel.savedSummaryID == "a")
        #expect(summary.title == "Saved a")
        #expect(summary.keyPoints == entry.keyPoints)
        #expect(summary.showsAIDraftLabel == false)
        #expect(summary.source.page == 12)
        #expect(viewModel.length == .short)
        #expect(viewModel.style == .narrative)
        #expect(viewModel.engine == .onDevice)
    }

    @Test("Editing a reopened summary and saving updates it in place, keeping its date")
    func resaveKeepsIdentityAndDate() async throws {
        let created = Date(timeIntervalSince1970: 1_000)
        let entry = saved(id: "a", createdAt: created)
        let store = InMemorySummaryStore(seededWith: [entry])
        let viewModel = model(store: store)
        viewModel.open(entry)

        viewModel.applyEdits(title: "Renamed", tldr: entry.tldr, keyPoints: entry.keyPoints)
        await viewModel.save()

        let stored = try await store.all()
        #expect(stored.count == 1)
        #expect(stored.first?.id == "a")
        #expect(stored.first?.title == "Renamed")
        #expect(stored.first?.createdAt == created)
        #expect(viewModel.savedSummaries.first?.title == "Renamed")
    }

    @Test("A freshly saved summary joins the saved list straight away")
    func saveAddsToTheList() async {
        let viewModel = model(store: InMemorySummaryStore())
        await viewModel.generate()?.value

        await viewModel.save()

        #expect(viewModel.savedSummaries.count == 1)
        #expect(viewModel.savedSummaries.first?.id == viewModel.savedSummaryID)
    }

    @Test("The AI-drafted choice is saved with the summary")
    func savedSummaryKeepsTheLabelChoice() async throws {
        let store = InMemorySummaryStore()
        let viewModel = model(store: store)
        await viewModel.generate()?.value
        let summary = try #require(viewModel.summary)
        viewModel.applyEdits(title: summary.title, tldr: summary.tldr, keyPoints: summary.keyPoints, showsAIDraftLabel: false)

        await viewModel.save()

        let stored = try await store.all()
        #expect(stored.first?.showsAIDraftLabel == false)
    }

    @Test("Deleting a saved summary removes it everywhere and returns to configure")
    func deleteSaved() async throws {
        let entry = saved(id: "a", createdAt: .now)
        let store = InMemorySummaryStore(seededWith: [entry])
        let viewModel = model(store: store)
        await viewModel.loadSaved()
        viewModel.open(entry)

        let deleted = await viewModel.deleteSummary()

        #expect(deleted)
        #expect(viewModel.step == .configure)
        #expect(viewModel.summary == nil)
        #expect(viewModel.savedSummaries.isEmpty)
        #expect(try await store.all().isEmpty)
    }

    @Test("Deleting an unsaved summary just discards it")
    func deleteUnsaved() async throws {
        let entry = saved(id: "keep", createdAt: .now)
        let store = InMemorySummaryStore(seededWith: [entry])
        let viewModel = model(store: store)
        await viewModel.generate()?.value

        let deleted = await viewModel.deleteSummary()

        #expect(deleted)
        #expect(viewModel.step == .configure)
        #expect(try await store.all().map(\.id) == ["keep"])
    }

    @Test("A delete that fails keeps the summary on screen with a retryable error")
    func deleteFailureKeepsTheSummary() async {
        let entry = saved(id: "a", createdAt: .now)
        let store = InMemorySummaryStore(seededWith: [entry])
        let viewModel = model(store: store)
        viewModel.open(entry)
        await store.forceFailure(.storageFailed)

        let deleted = await viewModel.deleteSummary()

        #expect(deleted == false)
        #expect(viewModel.step == .result)
        #expect(viewModel.error != nil)
        #expect(viewModel.resultFailure == .delete)
    }

    @Test("A list that cannot be read says so instead of looking empty")
    func loadFailureIsReported() async {
        let store = InMemorySummaryStore()
        await store.forceFailure(.storageFailed)
        let viewModel = model(store: store)

        await viewModel.loadSaved()

        #expect(viewModel.savedLoadFailed)
        #expect(viewModel.savedSummaries.isEmpty)
    }

    @Test("A saved summary cannot be opened in the middle of a generation")
    func openIsIgnoredWhileGenerating() async {
        let entry = saved(id: "a", createdAt: .now)
        let viewModel = model(store: InMemorySummaryStore(seededWith: [entry]), latency: .seconds(5))
        let task = viewModel.generate()

        viewModel.open(entry)

        #expect(viewModel.step == .generating)
        #expect(viewModel.savedSummaryID == nil)
        viewModel.cancelGeneration()
        await task?.value
    }
}
