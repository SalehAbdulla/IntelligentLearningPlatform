//
//  PassageAnswer.swift
//  StudyForge
//
//  F15, the answer when no engine can write one: the sentences of the student's own material that
//  match the question, word for word. It works on every device with no connection, and it cannot
//  be wrong about the source because it adds nothing to it.
//

import Foundation

enum PassageAnswer {

    /// Stored as the message's engine, so the chat can say these are quotes and not a written answer.
    static let engineTier = "passages"

    static let maxSentences = 3
    static let maxSentenceCharacters = 320

    /// The best-matching sentences and the chunks they came from, or `nil` when no sentence shares
    /// a word with the question.
    static func compose(query: String, retrieved: [RetrievedChunk]) -> AICoachAnswer? {
        let wanted = Set(HashingEmbedder.tokens(in: query))

        var candidates: [(sentence: String, chunkId: String, matches: Int)] = []
        for result in retrieved {
            for sentence in sentences(in: result.chunk.text) {
                let matches = wanted.intersection(HashingEmbedder.tokens(in: sentence)).count
                guard matches > 0, !candidates.contains(where: { $0.sentence == sentence }) else { continue }
                candidates.append((sentence, result.chunk.id, matches))
            }
        }

        // Ties keep retrieval order: `sorted` is not guaranteed stable, so the index decides.
        let best = candidates.enumerated()
            .sorted { ($0.element.matches, $1.offset) > ($1.element.matches, $0.offset) }
            .prefix(maxSentences)
            .map(\.element)
        guard !best.isEmpty else { return nil }

        var cited: [String] = []
        for item in best where !cited.contains(item.chunkId) { cited.append(item.chunkId) }

        let quotes = best.map { "• \(clipped($0.sentence))" }.joined(separator: "\n\n")
        return AICoachAnswer(
            answer: "\(L10n.coachPassagesIntro.string)\n\n\(quotes)",
            citedChunkIds: cited
        )
    }

    private static func sentences(in text: String) -> [String] {
        var result: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, _ in
            // A PDF breaks lines mid-sentence, so runs of whitespace are joined back up.
            let joined = (sentence ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if !joined.isEmpty { result.append(joined) }
        }
        return result
    }

    private static func clipped(_ sentence: String) -> String {
        sentence.count <= maxSentenceCharacters
            ? sentence
            : String(sentence.prefix(maxSentenceCharacters)) + "…"
    }
}
