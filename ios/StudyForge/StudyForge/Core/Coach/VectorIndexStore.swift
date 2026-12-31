//
//  VectorIndexStore.swift
//  StudyForge
//
//  F15, the chunks and vectors on disk: one file per material in Application Support, so an edit
//  rewrites one material and a launch does not embed the whole library again.
//
//  The files stay on this device. They are excluded from backup because they are derived from the
//  materials, and a missing or unreadable one is simply rebuilt.
//

import Foundation

struct VectorIndexStore: Sendable {

    struct Passage: Sendable, Equatable {
        let chunk: TextChunk
        let vector: EmbeddingVector
    }

    private struct Record: Codable {
        let materialID: String
        /// Vectors from two embedders cannot be compared, so a file from another one is ignored.
        let embedder: String
        let chunks: [TextChunk]
        /// Every vector end to end, as raw 32-bit floats: a tenth of the size of a list of numbers.
        let vectors: Data
    }

    let directory: URL
    let embedder: String
    let dimensions: Int

    /// Application Support/StudyForge/CoachIndex.
    static var defaultDirectory: URL {
        URL.applicationSupportDirectory
            .appendingPathComponent("StudyForge", isDirectory: true)
            .appendingPathComponent("CoachIndex", isDirectory: true)
    }

    /// The stored passages, or `nil` when there are none this embedder can use.
    func load(materialID: String) -> [Passage]? {
        guard let data = try? Data(contentsOf: url(for: materialID)),
              let record = try? PropertyListDecoder().decode(Record.self, from: data),
              record.materialID == materialID,
              record.embedder == embedder,
              record.vectors.count == record.chunks.count * dimensions * MemoryLayout<Float>.size
        else { return nil }

        let floats = record.vectors.withUnsafeBytes { raw in
            (0..<record.chunks.count * dimensions).map {
                raw.loadUnaligned(fromByteOffset: $0 * MemoryLayout<Float>.size, as: Float.self)
            }
        }
        return record.chunks.enumerated().map { index, chunk in
            let start = index * dimensions
            return Passage(chunk: chunk, vector: EmbeddingVector(values: Array(floats[start..<start + dimensions])))
        }
    }

    func save(_ passages: [Passage], materialID: String) throws {
        var folder = directory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)

        let record = Record(
            materialID: materialID,
            embedder: embedder,
            chunks: passages.map(\.chunk),
            vectors: passages.flatMap(\.vector.values).withUnsafeBytes { Data($0) }
        )
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(record).write(
            to: url(for: materialID),
            options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        )
    }

    func remove(materialID: String) {
        try? FileManager.default.removeItem(at: url(for: materialID))
    }

    /// Deletes the file of every material not in `materialIDs`.
    func prune(keeping materialIDs: Set<String>) {
        let kept = Set(materialIDs.map { url(for: $0).lastPathComponent })
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where !kept.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    func removeAll() throws {
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try FileManager.default.removeItem(at: directory)
    }

    /// Hashed, because an id is not guaranteed to be a legal file name.
    private func url(for materialID: String) -> URL {
        directory.appendingPathComponent(String(HashingEmbedder.stableHash(materialID), radix: 16) + ".plist")
    }
}
