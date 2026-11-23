import Foundation
import Testing
@testable import StudyForge

@Suite("Study companion index and prompt (F15)")
struct CompanionIndexTests {

    @Test("The saved index syncs only changed materials and drops deleted ones")
    func indexSync() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let index = CompanionIndex(directory: folder)
        let trees = Material(id: "trees", title: "Trees", source: .text, text: PageMarker.forPage(1) + "An AVL tree rebalances with rotations after inserts.")
        let graphs = Material(id: "graphs", title: "Graphs", source: .text, text: "Breadth-first search explores level by level.")

        let first = try await index.sync([trees, graphs])
        #expect(first == CompanionSyncResult(indexed: 2, skipped: 0, removed: 0))

        let second = try await index.sync([trees])
        #expect(second == CompanionSyncResult(indexed: 0, skipped: 1, removed: 1))

        let reopened = CompanionIndex(directory: folder)
        #expect(await reopened.indexedMaterialIds() == ["trees"])
        let results = try await reopened.retrieve(query: "AVL rotations", scope: [], topK: 3)
        #expect(results.first?.chunk.materialId == "trees")
        #expect(await reopened.stats().pages == 1)
    }

    @Test("Retrieval respects the chosen materials")
    func scopedRetrieval() async throws {
        let index = CompanionIndex(persists: false)
        try await index.index(materialID: "a", chunks: TextChunker.chunk("Rotations balance AVL trees after inserts.", materialId: "a"))
        try await index.index(materialID: "b", chunks: TextChunker.chunk("Rotations balance AVL trees after deletes.", materialId: "b"))

        let scoped = try await index.retrieve(query: "AVL rotations", scope: ["b"], topK: 5)
        #expect(scoped.map(\.chunk.materialId) == ["b"])
        #expect(try await index.retrieve(query: "   ", scope: [], topK: 5).isEmpty)
    }

    @Test("The language embedder falls back to hashing when it has nothing to embed")
    func embedderFallback() {
        let embedder = NaturalLanguageEmbedder()
        #expect(embedder.embed("").dimensions == HashingEmbedder().dimensions)
        #expect(EmbeddingProviders.preferred().embed("binary search trees").magnitude > 0.99)
    }

    @Test("The coach prompt lists passages with their ids and asks for markers")
    func prompt() {
        let prompt = AICoachPrompt(
            question: "What is a rotation?",
            chunks: [AICoachChunk(id: "trees#0", materialId: "trees", text: "A rotation restores balance.", page: 12)],
            depth: AnswerLevel.examLevel.promptDirective,
            language: .english
        )
        let text = PromptTemplates.coach(prompt)

        #expect(text.contains("[trees#0] (page 12)"))
        #expect(text.contains("What is a rotation?"))
        #expect(text.contains(AnswerLevel.examLevel.promptDirective))
        #expect(PromptTemplates.coachInstructions(language: .english).contains("square brackets"))
    }
}
