//
//  LocalRetrievalService.swift
//  StudyForge
//
//  F15 — the on-device retrieval index (docs/02 §5, technique 1).
//
//  WHY THE VECTORS NEVER LEAVE THE DEVICE
//  --------------------------------------
//  docs/05 §2 says the vectors stay on-device while the chunks sync. That is a privacy decision,
//  not a storage one: a vector is derived from the student's own material, and shipping it to a
//  server would leak the shape of a document the student never agreed to upload. So the index
//  lives here, in memory while the app runs and in `VectorIndexStore`'s files between launches.
//
//  WHY AN ACTOR
//  ------------
//  Indexing walks a whole library and embedding is CPU work; retrieval happens while the student
//  types. An actor keeps both off the main thread and serialises them against each other, so a
//  query can never read a half-built index.
//

import Foundation

/// Forgetting materials that have left the library. Separate from `RetrievalService`, which is frozen.
protocol RetrievalIndexPruning: Sendable {
    func prune(keeping materialIDs: Set<String>) async
}

actor LocalRetrievalService: RetrievalService, RetrievalIndexPruning {

    /// One stored passage: its text, where it came from, and its vector.
    private typealias Entry = VectorIndexStore.Passage

    /// materialID → its passages. Keyed by material so re-indexing replaces atomically.
    private var index: [String: [Entry]] = [:]

    private let embedder: any EmbeddingProvider

    private let store: VectorIndexStore?

    /// How many passages have been embedded rather than reused, for tests and diagnostics.
    private(set) var embeddedPassageCount = 0

    /// - Parameter directory: where the vectors are saved. `nil` keeps them in memory only.
    init(embedder: any EmbeddingProvider = HashingEmbedder(), directory: URL? = nil) {
        self.embedder = embedder
        self.store = directory.map {
            VectorIndexStore(directory: $0, embedder: embedder.identifier, dimensions: embedder.dimensions)
        }
    }

    // MARK: RetrievalService

    func index(materialID: String, chunks: [TextChunk]) async throws {
        guard !chunks.isEmpty else {
            // An empty re-index is a deletion in disguise: the material no longer has retrievable
            // text, so leaving the old vectors would let it keep answering questions.
            remove(materialID: materialID)
            return
        }

        // Unchanged text keeps its vectors. Comparing the chunks themselves means an edit, or a
        // change to how text is chunked, can never leave an old vector in use.
        if let known = index[materialID] ?? store?.load(materialID: materialID),
           known.map(\.chunk) == chunks {
            index[materialID] = known
            return
        }

        let entries = chunks.map { chunk in
            Entry(chunk: chunk, vector: embedder.embed(chunk.text))
        }
        embeddedPassageCount += entries.count
        index[materialID] = entries
        // Best effort: a full disk costs a rebuild next launch, not an answer now.
        try? store?.save(entries, materialID: materialID)
    }

    func retrieve(query: String, scope: [String], topK: Int) async throws -> [RetrievedChunk] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, topK > 0 else { return [] }

        let candidates = scope.isEmpty
            ? index.values.flatMap { $0 }
            : scope.flatMap { index[$0] ?? [] }

        guard !candidates.isEmpty else { return [] }

        let queryVector = embedder.embed(trimmed)

        // WHY THIS IS FOUR STATEMENTS AND NOT ONE CHAIN
        // As a single chained expression — map → filter → sorted → prefix → map — the Swift
        // type-checker cannot infer the result type in reasonable time on Xcode 26.x, and the
        // build fails with "the compiler is unable to type-check this expression in reasonable
        // time". It happens to compile on Xcode 27, which is a **preview** release, so the
        // failure was invisible on the machine it was written on and only appeared on CI.
        // Splitting the chain with explicit types builds on both. Do not re-chain it.
        let scored: [RetrievedChunk] = candidates.map { entry in
            RetrievedChunk(
                chunk: entry.chunk,
                score: queryVector.cosineSimilarity(to: entry.vector)
            )
        }

        let relevant = scored.filter { $0.isRelevant }

        let ranked = relevant.sorted { left, right in
            // Tie-break on reading order, so an unchanged library returns a stable answer
            // rather than reshuffling on every keystroke.
            left.score == right.score
                ? left.chunk.ordinal < right.chunk.ordinal
                : left.score > right.score
        }

        return Array(ranked.prefix(topK))
    }

    // MARK: Beyond the frozen contract

    /// Drops one material from the index.
    ///
    /// Offered as a concrete method rather than a protocol requirement: docs/02 §5 freezes the
    /// protocol at two methods, and a caller that needs removal is a caller that already holds
    /// this type.
    func remove(materialID: String) {
        index[materialID] = nil
        store?.remove(materialID: materialID)
    }

    /// Drops every material that is no longer in the library, in memory and on disk, so a deleted
    /// document or a previous account's cannot be quoted.
    func prune(keeping materialIDs: Set<String>) {
        index = index.filter { materialIDs.contains($0.key) }
        store?.prune(keeping: materialIDs)
    }

    /// The saved passages are copies of the account's text, so "remove my copies" takes them too.
    func clearCurrentAccountCopies() throws {
        index.removeAll()
        try store?.removeAll()
    }

    /// How many passages are indexed for a material — for tests and diagnostics.
    func indexedChunkCount(materialID: String) -> Int {
        index[materialID]?.count ?? 0
    }

    /// How many materials are indexed.
    var indexedMaterialCount: Int { index.count }
}
