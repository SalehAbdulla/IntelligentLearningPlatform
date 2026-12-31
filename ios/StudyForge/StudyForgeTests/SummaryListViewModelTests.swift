import Foundation
import Testing
@testable import StudyForge

@Suite("Saved summaries list (F03)")
@MainActor
struct SummaryListViewModelTests {

    private func summary(_ id: String, materialID: String) -> Summary {
        Summary(
            id: id, title: "\(id): Summary", length: .standard, style: .bullets, language: .english,
            tldr: "A binary tree has at most two children per node, which keeps search fast.",
            keyPoints: ["A leaf has no children", "The root is at the top"], glossary: [],
            provenance: AIProvenance(materialId: materialID, pageNumbers: [], confidence: .medium), tier: .firebaseAI
        )
    }

    private let trees = Material(id: "m1", title: "Trees", source: .pdf, text: "A leaf has no children.")

    @Test("The list holds saved summaries from every material, and none when nothing is saved")
    func listsSavedOnly() async throws {
        let store = InMemorySummaryStore()
        let viewModel = SummaryListViewModel(store: store, materials: InMemoryMaterialStore(seededWith: [trees]))

        await viewModel.load()
        #expect(viewModel.isLoading == false)
        #expect(viewModel.summaries.isEmpty, "a material on its own is not a summary")

        try await store.add(summary("a", materialID: "m1"))
        try await store.add(summary("b", materialID: "gone"))
        await viewModel.load()
        #expect(Set(viewModel.summaries.map(\.id)) == ["a", "b"])
    }

    @Test("Search matches every word, in any order and case, across the title and key points")
    func search() async throws {
        let store = InMemorySummaryStore()
        try await store.add(summary("Trees", materialID: "m1"))
        try await store.add(summary("Databases", materialID: "m2"))
        let viewModel = SummaryListViewModel(store: store, materials: InMemoryMaterialStore(seededWith: []))
        await viewModel.load()

        viewModel.query = "  "
        #expect(viewModel.visibleSummaries.count == 2)
        viewModel.query = "LEAF trees"
        #expect(viewModel.visibleSummaries.map(\.id) == ["Trees"])
        viewModel.query = "photosynthesis"
        #expect(viewModel.visibleSummaries.isEmpty)
        #expect(viewModel.summaries.count == 2)
    }

    @Test("A summary opens with its material, or read-only when the material was deleted")
    func materialLookup() async throws {
        let store = InMemorySummaryStore()
        let orphan = summary("b", materialID: "gone")
        try await store.add(orphan)
        let viewModel = SummaryListViewModel(store: store, materials: InMemoryMaterialStore(seededWith: [trees]))
        await viewModel.load()

        #expect(viewModel.material(for: summary("a", materialID: "m1")) == trees)

        let screens = SummaryScreensViewModel(
            material: viewModel.material(for: orphan),
            router: AIRouter(providers: [:], governor: AICostGovernor()),
            store: store
        )
        screens.open(orphan)
        #expect(screens.step == .result)
        #expect(screens.summary?.keyPoints == orphan.keyPoints)
        #expect(screens.regenerate(.all) == nil)
    }
}
