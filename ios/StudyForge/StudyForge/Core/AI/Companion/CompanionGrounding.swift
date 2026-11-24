import Foundation

struct CompanionSentence: Equatable, Sendable {
    let text: String
    let citationIds: [String]
}

struct CompanionAnswer: Equatable, Sendable {
    let sentences: [CompanionSentence]
    let citations: [Citation]
    let droppedSentences: Int
    let engineTier: String?
    let isOffline: Bool

    var text: String { sentences.map(\.text).joined(separator: " ") }
    var isGrounded: Bool { !sentences.isEmpty && !citations.isEmpty }

    static func ungrounded(engineTier: String?, isOffline: Bool = false) -> CompanionAnswer {
        CompanionAnswer(sentences: [], citations: [], droppedSentences: 0, engineTier: engineTier, isOffline: isOffline)
    }
}

enum CompanionGrounding {

    static let supportThreshold = 0.35
    static let minimumSupportWords = 2

    static func sentences(in text: String) -> [String] {
        var result: [String] = []
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.bySentences, .localized]) { substring, _, _, _ in
            if let sentence = substring?.trimmingCharacters(in: .whitespacesAndNewlines), !sentence.isEmpty {
                result.append(sentence)
            }
        }
        if result.isEmpty {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? [] : [trimmed]
        }
        return result
    }

    static func markers(in sentence: String) -> (clean: String, ids: [String]) {
        var ids: [String] = []
        var clean = ""
        var buffer = ""
        var inside = false
        for character in sentence {
            if character == "[" {
                inside = true
                buffer = ""
            } else if character == "]" && inside {
                inside = false
                ids += buffer.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            } else if inside {
                buffer.append(character)
            } else {
                clean.append(character)
            }
        }
        if inside { clean += "[" + buffer }
        let tidy = clean
            .replacingOccurrences(of: " .", with: ".")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespaces)
        return (tidy, ids)
    }

    static func words(_ text: String) -> Set<String> {
        Set(HashingEmbedder.tokens(in: text))
    }

    static func support(of sentence: String, by passage: String) -> Double {
        let claim = words(sentence)
        guard claim.count >= minimumSupportWords else { return 0 }
        let source = words(passage)
        return Double(claim.intersection(source).count) / Double(claim.count)
    }

    static func compose(
        answer: String,
        citedIds: [String],
        retrieved: [RetrievedChunk],
        titles: [String: String],
        engineTier: String?,
        isOffline: Bool = false
    ) -> CompanionAnswer {
        let supplied = Dictionary(retrieved.map { ($0.chunk.id, $0) }, uniquingKeysWith: { first, _ in first })
        let declared = citedIds.filter { supplied[$0] != nil }
        var kept: [CompanionSentence] = []
        var dropped = 0
        var used: [String] = []

        for raw in sentences(in: answer) {
            let (clean, marked) = markers(in: raw)
            guard !clean.isEmpty else { continue }
            let validMarked = marked.filter { supplied[$0] != nil }
            let candidates = validMarked.isEmpty ? (declared.isEmpty ? Array(supplied.keys) : declared) : validMarked
            let supporting = candidates.filter { id in
                guard let chunk = supplied[id] else { return false }
                return support(of: clean, by: chunk.chunk.text) >= supportThreshold
            }
            if supporting.isEmpty {
                dropped += 1
                continue
            }
            kept.append(CompanionSentence(text: clean, citationIds: supporting))
            for id in supporting where !used.contains(id) { used.append(id) }
        }

        let citations = used.compactMap { id -> Citation? in
            guard let chunk = supplied[id] else { return nil }
            return Citation(chunk: chunk.chunk, materialTitle: titles[chunk.chunk.materialId] ?? "", score: chunk.score)
        }
        guard !kept.isEmpty, !citations.isEmpty else {
            return CompanionAnswer(sentences: [], citations: [], droppedSentences: dropped, engineTier: engineTier, isOffline: isOffline)
        }
        return CompanionAnswer(sentences: kept, citations: citations, droppedSentences: dropped, engineTier: engineTier, isOffline: isOffline)
    }

    static func extractive(
        question: String,
        retrieved: [RetrievedChunk],
        titles: [String: String],
        maxSentences: Int = 3
    ) -> CompanionAnswer {
        let questionWords = words(question)
        var scored: [ScoredSentence] = []
        var order = 0
        for chunk in retrieved {
            for sentence in sentences(in: chunk.chunk.text) {
                let sentenceWords: Set<String> = words(sentence)
                guard !sentenceWords.isEmpty else { continue }
                let overlap = Double(sentenceWords.intersection(questionWords).count)
                let score: Double = overlap + Double(chunk.score)
                scored.append(ScoredSentence(sentence: sentence, chunk: chunk, score: score, order: order))
                order += 1
            }
        }
        scored.sort(by: ScoredSentence.ranksHigher)
        var best: [ScoredSentence] = Array(scored.prefix(maxSentences))
        best.sort { $0.order < $1.order }
        guard !best.isEmpty else { return .ungrounded(engineTier: nil, isOffline: true) }

        var used: [String] = []
        var kept: [CompanionSentence] = []
        for item in best {
            let id = item.chunk.chunk.id
            if !used.contains(id) { used.append(id) }
            kept.append(CompanionSentence(text: item.sentence, citationIds: [id]))
        }
        let byId = Dictionary(retrieved.map { ($0.chunk.id, $0) }, uniquingKeysWith: { first, _ in first })
        let citations = used.compactMap { id -> Citation? in
            guard let chunk = byId[id] else { return nil }
            return Citation(chunk: chunk.chunk, materialTitle: titles[chunk.chunk.materialId] ?? "", score: chunk.score)
        }
        return CompanionAnswer(sentences: kept, citations: citations, droppedSentences: 0, engineTier: nil, isOffline: true)
    }

    private struct ScoredSentence {
        let sentence: String
        let chunk: RetrievedChunk
        let score: Double
        let order: Int

        static func ranksHigher(_ lhs: ScoredSentence, _ rhs: ScoredSentence) -> Bool {
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.order < rhs.order
        }
    }
}
