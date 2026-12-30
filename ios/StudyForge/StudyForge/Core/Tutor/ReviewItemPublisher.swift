import Foundation

/// Publishes an approved tutor review item to the student-facing local stores.
/// This is intentionally a reusable publication step for both single and bulk approval.
enum ReviewItemPublisher {

    static func publish(
        _ item: ReviewItem,
        summaries: (any SummaryStore)?,
        decks: (any DeckStore)?,
        quizzes: (any QuizStore)?,
        ownerUid: String? = nil
    ) async throws {
        guard item.status == .approved || item.status == .edited,
              let publishedText = item.publishedText else { return }

        let provenance = AIProvenance(
            materialId: item.materialId,
            pageNumbers: [],
            confidence: item.confidence < 0.7 ? .low : (item.confidence < 0.9 ? .medium : .high)
        )

        switch item.kind {
        case .summary:
            guard let summaries else { return }
            let lines = publishedText.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            try await summaries.add(Summary(
                id: item.id,
                title: item.materialTitle,
                length: .standard,
                style: .bullets,
                language: .english,
                tldr: lines.first ?? publishedText,
                keyPoints: lines.dropFirst().map { line in
                    line.hasPrefix("•") ? String(line.dropFirst()).trimmingCharacters(in: .whitespaces) : line
                },
                glossary: [],
                provenance: provenance,
                tier: .onDevice
            ))

        case .flashcards:
            guard let decks else { return }
            let cards = parsedFlashcards(publishedText, item: item, provenance: provenance)
            try await decks.add(Deck(id: item.id, title: item.materialTitle, materialId: item.materialId, cards: cards))

        case .quiz:
            guard let quizzes else { return }
            let questions = parsedQuiz(publishedText, item: item, provenance: provenance)
            try await quizzes.add(Quiz(id: item.id, title: item.materialTitle, materialId: item.materialId, questionType: .multipleChoice, questions: questions, ownerUid: ownerUid))
        }
    }

    private static func parsedFlashcards(_ text: String, item: ReviewItem, provenance: AIProvenance) -> [Flashcard] {
        var cards: [Flashcard] = []
        for block in text.components(separatedBy: "\n\n") {
            var front: String?
            var back: String?
            for line in block.components(separatedBy: .newlines) {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if let range = trimmed.range(of: "Q:") {
                    front = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                } else if let range = trimmed.range(of: "A:") {
                    back = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespaces)
                }
            }
            if let front, let back, !front.isEmpty, !back.isEmpty {
                cards.append(Flashcard(front: front, back: back, provenance: provenance))
            }
        }
        return cards.isEmpty ? [Flashcard(front: item.materialTitle, back: text, provenance: provenance)] : cards
    }

    private static func parsedQuiz(_ text: String, item: ReviewItem, provenance: AIProvenance) -> [QuizQuestion] {
        var questions: [QuizQuestion] = []
        for block in text.components(separatedBy: "\n\n") {
            let lines = block.components(separatedBy: .newlines)
            guard let first = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines), !first.isEmpty else { continue }
            let stem = first.replacingOccurrences(of: "^\\d+\\.\\s*", with: "", options: .regularExpression)
            var options: [String] = []
            var correctIndex = 0
            var explanation = ""

            for line in lines.dropFirst() {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.hasPrefix("[") {
                    let isCorrect = trimmed.hasPrefix("[✓]")
                    let option = trimmed.replacingOccurrences(of: "^\\[.\\]\\s*", with: "", options: .regularExpression)
                    if isCorrect { correctIndex = options.count }
                    if !option.isEmpty { options.append(option) }
                } else if trimmed.hasPrefix("Explanation:") {
                    explanation = String(trimmed.dropFirst("Explanation:".count)).trimmingCharacters(in: .whitespaces)
                }
            }

            if options.count == 4 {
                questions.append(QuizQuestion(stem: stem, options: options, correctOptionIndex: correctIndex, explanation: explanation, topic: item.materialTitle, provenance: provenance))
            }
        }
        return questions.isEmpty
            ? [QuizQuestion(stem: text, options: [text, "", "", ""], correctOptionIndex: 0, explanation: "", topic: item.materialTitle, provenance: provenance)]
            : questions
    }
}
