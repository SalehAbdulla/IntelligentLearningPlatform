//
//  FlashcardSource.swift
//  StudyForge
//
//  Where in the student's material a card came from.
//
//  The model does not say which passage it used, so the passage is found by matching the card's
//  words against the material. That keeps the quote real text from the material, never generated
//  text, and it works for decks saved before this existed.
//

import Foundation

struct FlashcardSource: Equatable, Sendable {

    struct Passage: Equatable, Sendable {
        /// `nil` when the material has no pages, such as pasted text.
        let page: Int?
        let before: String
        let quote: String
        let after: String
    }

    /// `nil` when the material is not in this device's library.
    let materialTitle: String?

    /// `nil` when no passage matches the card well enough to be shown as its source.
    let passage: Passage?

    /// The source of every card, by card id. A material that could not be read is left out, so a
    /// failed read is never reported as a missing material.
    static func sources(for cards: [Flashcard], in store: any MaterialStore) async -> [String: FlashcardSource] {
        var result: [String: FlashcardSource] = [:]
        for (materialId, group) in Dictionary(grouping: cards, by: \.provenance.materialId) {
            do {
                if let material = try await store.material(id: materialId) {
                    result.merge(await sources(for: group, in: material)) { $1 }
                } else {
                    for card in group {
                        result[card.id] = FlashcardSource(materialTitle: nil, passage: nil)
                    }
                }
            } catch {
                continue
            }
        }
        return result
    }

    static func sources(for cards: [Flashcard], in material: Material) async -> [String: FlashcardSource] {
        let finder = FlashcardPassageFinder(text: material.text)
        var result: [String: FlashcardSource] = [:]
        for card in cards {
            result[card.id] = FlashcardSource(
                materialTitle: material.title,
                passage: finder.passage(front: card.front, back: card.back)
            )
        }
        return result
    }
}

/// Finds the sentence of a material that best supports a card.
struct FlashcardPassageFinder: Sendable {

    private struct Sentence: Sendable {
        let section: Int
        let range: Range<String.Index>
        let words: Set<String>
    }

    /// Below this share of the card's words, a match is more likely chance than source.
    private static let minimumScore = 0.3
    private static let beforeLength = 220
    private static let afterLength = 500
    private static let questionWords: Set<String> = [
        "what", "which", "why", "how", "when", "where", "who", "whose", "does", "do", "did",
        "define", "explain", "describe", "name",
    ]

    private let sections: [(page: Int?, body: String)]
    private let sentences: [Sentence]
    private let frequency: [String: Int]

    init(text: String) {
        let sections = PageMarker.parse(text).map { (page: $0.page, body: Self.reflowed($0.body)) }
        var sentences: [Sentence] = []
        var frequency: [String: Int] = [:]
        for (index, section) in sections.enumerated() {
            let body = section.body
            body.enumerateSubstrings(in: body.startIndex..., options: .bySentences) { substring, range, _, _ in
                let words = Self.words(in: substring ?? "")
                guard !words.isEmpty else { return }
                sentences.append(Sentence(section: index, range: range, words: words))
                for word in words { frequency[word, default: 0] += 1 }
            }
        }
        self.sections = sections
        self.sentences = sentences
        self.frequency = frequency
    }

    func passage(front: String, back: String) -> FlashcardSource.Passage? {
        let answer = Self.words(in: back)
        let question = Self.words(in: front).subtracting(answer).subtracting(Self.questionWords)

        // Rare words identify a passage, common ones do not, and the answer counts double: the
        // passage has to support the answer, not just share the question's topic. Question words
        // the material never uses are only phrasing, so they do not count against a match.
        var weights: [String: Double] = [:]
        for word in answer { weights[word] = 2 * weight(word) }
        for word in question where frequency[word] != nil { weights[word] = weight(word) }
        let total = weights.values.reduce(0, +)
        guard total > 0 else { return nil }

        var best: (sentence: Sentence, score: Double)?
        for sentence in sentences {
            let score = weights.reduce(0) { $0 + (sentence.words.contains($1.key) ? $1.value : 0) } / total
            guard score >= Self.minimumScore else { continue }
            if let current = best,
               (current.score, -current.sentence.words.count) >= (score, -sentence.words.count) { continue }
            best = (sentence, score)
        }
        guard let match = best?.sentence else { return nil }

        let section = sections[match.section]
        return FlashcardSource.Passage(
            page: section.page,
            before: Self.tail(section.body[..<match.range.lowerBound]),
            quote: section.body[match.range].trimmingCharacters(in: .whitespacesAndNewlines),
            after: Self.head(section.body[match.range.upperBound...])
        )
    }

    private func weight(_ word: String) -> Double {
        log(1 + Double(sentences.count) / Double(frequency[word] ?? 1))
    }

    private static func words(in text: String) -> Set<String> {
        Set(
            text.lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 2 || $0.contains(where: \.isNumber) }
                .map { $0.count > 3 && $0.hasSuffix("s") && !$0.hasSuffix("ss") ? String($0.dropLast()) : $0 }
        )
    }

    /// Joins lines a PDF wrapped mid-sentence, keeping paragraphs, list items and headings apart.
    private static func reflowed(_ text: String) -> String {
        var result = ""
        var previous = ""
        for line in text.components(separatedBy: .newlines) {
            let line = line.trimmingCharacters(in: .whitespaces)
            defer { previous = line }
            guard !line.isEmpty else { continue }
            if result.isEmpty {
                result = line
            } else if previous.isEmpty {
                result += "\n\n" + line
            } else if isListItem(line) || isHeading(previous, before: line) {
                result += "\n" + line
            } else {
                result += " " + line
            }
        }
        return result
    }

    private static func isListItem(_ line: String) -> Bool {
        line.range(of: #"^([•●▪◦‣*–-]|\d+[.)])\s"#, options: .regularExpression) != nil
    }

    private static func isHeading(_ line: String, before next: String) -> Bool {
        line.count < 45 && !".,;:!?".contains(line.last ?? ".") && next.first?.isUppercase == true
    }

    private static func tail(_ text: Substring) -> String {
        guard text.count > beforeLength else {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return "… " + text.suffix(beforeLength).drop { !$0.isWhitespace }
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func head(_ text: Substring) -> String {
        guard text.count > afterLength else {
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let cut = text.prefix(afterLength)
        return cut[..<(cut.lastIndex(where: \.isWhitespace) ?? cut.endIndex)]
            .trimmingCharacters(in: .whitespacesAndNewlines) + " …"
    }
}

enum FlashcardSearch {

    /// Whether the texts together contain every word of the query, in any order or case. An empty
    /// query matches everything.
    static func matches(_ query: String, in texts: [String]) -> Bool {
        let text = texts.joined(separator: "\n")
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { text.localizedStandardContains($0) }
    }
}
