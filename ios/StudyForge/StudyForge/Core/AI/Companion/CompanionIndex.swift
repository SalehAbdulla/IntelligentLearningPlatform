import Foundation

struct CompanionIndexStats: Equatable, Sendable {
    let materials: Int
    let pages: Int
    let chunks: Int
}

struct CompanionSyncResult: Equatable, Sendable {
    let indexed: Int
    let skipped: Int
    let removed: Int
}

actor CompanionIndex: RetrievalService {

    static let shared = CompanionIndex(embedder: EmbeddingProviders.preferred())

    private struct StoredChunk: Codable, Sendable {
        let chunk: TextChunk
        let vector: EmbeddingVector
    }

    private struct StoredMaterial: Codable, Sendable {
        let fingerprint: String
        let pages: Int
        let chunks: [StoredChunk]
    }

    private let embedder: any EmbeddingProvider
    private let fileURL: URL?
    private var materials: [String: StoredMaterial]?

    init(embedder: any EmbeddingProvider = HashingEmbedder(), directory: URL? = nil, persists: Bool = true) {
        self.embedder = embedder
        self.fileURL = persists ? (directory ?? Self.defaultDirectory).appendingPathComponent("companion-index.json") : nil
    }

    func index(materialID: String, chunks: [TextChunk]) async throws {
        var current = load()
        if chunks.isEmpty {
            current[materialID] = nil
        } else {
            let text = chunks.map(\.text).joined(separator: "\n")
            current[materialID] = StoredMaterial(
                fingerprint: ContentHash.sha256Hex(of: text),
                pages: Set(chunks.compactMap(\.page)).count,
                chunks: chunks.map { StoredChunk(chunk: $0, vector: embedder.embed($0.text)) }
            )
        }
        try save(current)
    }

    func retrieve(query: String, scope: [String], topK: Int) async throws -> [RetrievedChunk] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, topK > 0 else { return [] }
        let current = load()
        let pool = scope.isEmpty
            ? current.values.flatMap(\.chunks)
            : scope.flatMap { current[$0]?.chunks ?? [] }
        guard !pool.isEmpty else { return [] }

        let queryVector = embedder.embed(trimmed)
        return pool
            .map { RetrievedChunk(chunk: $0.chunk, score: queryVector.cosineSimilarity(to: $0.vector)) }
            .filter(\.isRelevant)
            .sorted { $0.score == $1.score ? $0.chunk.ordinal < $1.chunk.ordinal : $0.score > $1.score }
            .prefix(topK)
            .map { $0 }
    }

    func sync(_ library: [Material]) async throws -> CompanionSyncResult {
        var current = load()
        var indexed = 0
        var skipped = 0
        let readable = library.filter { !$0.hasNoText }
        let ids = Set(readable.map(\.id))
        let stale = current.keys.filter { !ids.contains($0) }
        for id in stale { current[id] = nil }

        for material in readable {
            let fingerprint = ContentHash.sha256Hex(of: material.text)
            if current[material.id]?.fingerprint == fingerprint {
                skipped += 1
                continue
            }
            let chunks = TextChunker.chunk(material.text, materialId: material.id)
            current[material.id] = StoredMaterial(
                fingerprint: fingerprint,
                pages: max(1, Set(chunks.compactMap(\.page)).count),
                chunks: chunks.map { StoredChunk(chunk: $0, vector: embedder.embed($0.text)) }
            )
            indexed += 1
        }
        try save(current)
        return CompanionSyncResult(indexed: indexed, skipped: skipped, removed: stale.count)
    }

    func stats(scope: [String] = []) -> CompanionIndexStats {
        let current = load()
        let chosen = scope.isEmpty ? Array(current.values) : scope.compactMap { current[$0] }
        return CompanionIndexStats(
            materials: chosen.count,
            pages: chosen.reduce(0) { $0 + $1.pages },
            chunks: chosen.reduce(0) { $0 + $1.chunks.count }
        )
    }

    func indexedMaterialIds() -> Set<String> {
        Set(load().keys)
    }

    func chunk(id: String) -> TextChunk? {
        for material in load().values {
            if let match = material.chunks.first(where: { $0.chunk.id == id }) { return match.chunk }
        }
        return nil
    }

    func clear() throws {
        try save([:])
    }

    private func load() -> [String: StoredMaterial] {
        if let materials { return materials }
        guard let fileURL,
              let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: StoredMaterial].self, from: data) else {
            materials = [:]
            return [:]
        }
        materials = decoded
        return decoded
    }

    private func save(_ value: [String: StoredMaterial]) throws {
        materials = value
        guard let fileURL else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(value).write(to: fileURL, options: .atomic)
        } catch {
            throw CoachStoreError.storageFailed
        }
    }

    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
