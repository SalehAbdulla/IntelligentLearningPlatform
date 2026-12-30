//  ContentStudioViewModel.swift
//  StudyForge
//
//  F011 — Tutor Content Studio: the AI generation-to-review workflow.
//
//  A tutor selects a course material and asks the AI to produce a summary,
//  flashcards, or a quiz. Each result is converted into a `ReviewItem` and
//  persisted through `CourseStore.upsert`, where it lands in the existing
//  review queue for the tutor to approve, edit, or reject.
//
//  WHY A SEPARATE VIEW MODEL
//  -------------------------
//  CourseDetailViewModel already owns J04/J05/J10 (roster, publishing,
//  gradebook). Adding generation here would make it responsible for five
//  unrelated jobs. A dedicated view model keeps the seam clean and makes the
//  generation flow testable without loading a whole course.
//
//  WHY `isGenerating` BLOCKS DUPLICATE TAPS
//  ----------------------------------------
//  Generation is async and can take seconds. A double-tap would otherwise fire
//  two router calls and create two review items from one material. `isGenerating`
//  is checked at the start of every generation method, so only the first call
//  proceeds while a generation is in flight.

import Foundation

@MainActor
@Observable
final class ContentStudioViewModel {

    // MARK: Generation state

    /// `true` while a generation call is in flight. The view uses this to
    /// disable the generate buttons, preventing duplicate submissions.
    private(set) var isGenerating = false

    /// Set when a generation call fails; cleared at the start of the next call.
    private(set) var generationError: AppError?

    /// The most recently generated and persisted review item, shown in a
    /// success banner so the tutor knows what landed in the queue.
    private(set) var lastGeneratedItem: ReviewItem?

    /// Whether the generate buttons are enabled.
    var canGenerate: Bool { !isGenerating }
/// Clears the generation error and returns to the content studio.
func clearGenerationError() {
    generationError = nil
}
    // MARK: Inputs

    let courseId: String
    let material: Material

    private let store: any CourseStore
    private let ai: AIRouter

    /// Creates a view model for generating review drafts from one material.
    init(courseId: String, material: Material, store: any CourseStore, ai: AIRouter) {
        self.courseId = courseId
        self.material = material
        self.store = store
        self.ai = ai
    }

    // MARK: Generation entry points

    /// Generates a summary review draft from the selected material.
    func generateSummary() async {
        await generate(kind: .summary) {
            try await ai.summarize(summaryRequest)
        }
    }

    /// Generates flashcard review drafts from the selected material.
    func generateFlashcards() async {
        await generate(kind: .flashcards) {
            try await ai.makeFlashcards(flashcardRequest)
        }
    }

    /// Generates a quiz review draft from the selected material.
    func generateQuiz() async {
        await generate(kind: .quiz) {
            try await ai.makeQuiz(quizRequest)
        }
    }

    // MARK: - Private

    /// Shared generation flow: guard against duplicates, call the router,
    /// convert the result to a `ReviewItem`, and persist it.
    ///
    /// - Parameter kind: The `ReviewKind` the result maps to.
    /// - Parameter produce: The async router call that produces the AI result.
    private func generate<T: Sendable & Equatable>(
        kind: ReviewKind,
        produce: () async throws -> AIGenerated<T>
    ) async {
        guard !isGenerating else { return }

        isGenerating = true
        generationError = nil
        lastGeneratedItem = nil

        do {
            let generated = try await produce()
            let item = try makeReviewItem(kind: kind, from: generated.value, confidence: generated.provenance.confidence)
            try await store.upsert(item)
            lastGeneratedItem = item
        } catch {
            generationError = AppError.from(error)
        }

        isGenerating = false
    }

    /// The summary request built from the selected material.
    private var summaryRequest: SummaryRequest {
        SummaryRequest(
            context: generationContext,
            length: .standard,
            style: .bullets
        )
    }

    /// The flashcard request built from the selected material.
    private var flashcardRequest: FlashcardRequest {
        FlashcardRequest(
            context: generationContext,
            count: 6,
            difficulty: .understanding,
            cardType: .qa
        )
    }

    /// The quiz request built from the selected material.
    private var quizRequest: QuizRequest {
        QuizRequest(
            context: generationContext,
            questionCount: 6,
            questionType: .multipleChoice
        )
    }

    /// The shared generation context for this material.
    private var generationContext: AIGenerationContext {
        AIGenerationContext(
            materialId: material.id,
            text: material.text,
            language: .english,
            learningStyle: .readWrite
        )
    }

    /// Converts an AI generation result into a `ReviewItem`.
    ///
    /// No generated content is silently discarded: answers, explanations, and
    /// key points are all retained in the draft. The source snippet preserves
    /// the passage the draft was grounded in.
    private func makeReviewItem<T>(
        kind: ReviewKind,
        from value: T,
        confidence: AIConfidence
    ) throws -> ReviewItem {
        let sourceSnippet = String(material.text.prefix(200))
        let confidenceScore = confidenceScore(for: confidence)

        switch kind {
        case .summary:
            guard let summary = value as? AISummary else {
                throw AppError.unknown
            }
            let draft = summaryDraft(from: summary)
            return ReviewItem(
                courseId: courseId,
                materialId: material.id,
                materialTitle: material.title,
                kind: .summary,
                draft: draft,
                sourceSnippet: sourceSnippet,
                confidence: confidenceScore
            )

        case .flashcards:
            guard let cards = value as? [AIFlashcard] else {
                throw AppError.unknown
            }
            let draft = flashcardsDraft(from: cards)
            return ReviewItem(
                courseId: courseId,
                materialId: material.id,
                materialTitle: material.title,
                kind: .flashcards,
                draft: draft,
                sourceSnippet: sourceSnippet,
                confidence: confidenceScore
            )

        case .quiz:
            guard let questions = value as? [AIQuizQuestion] else {
                throw AppError.unknown
            }
            let draft = quizDraft(from: questions)
            return ReviewItem(
                courseId: courseId,
                materialId: material.id,
                materialTitle: material.title,
                kind: .quiz,
                draft: draft,
                sourceSnippet: sourceSnippet,
                confidence: confidenceScore
            )
        }
    }

    /// Maps `AIConfidence` to a deterministic `ReviewItem.confidence` value
    /// (0…1). Documented here so the mapping never drifts:
    ///
    /// - `.high`   → 0.90
    /// - `.medium` → 0.70  (the `isLowConfidence` threshold — not flagged)
    /// - `.low`    → 0.40
    private func confidenceScore(for confidence: AIConfidence) -> Double {
        switch confidence {
        case .high:   return 0.90
        case .medium: return 0.70
        case .low:    return 0.40
        }
    }

    /// Formats a summary into a single draft string.
    private func summaryDraft(from summary: AISummary) -> String {
        var parts: [String] = []
        if !summary.tldr.isEmpty { parts.append(summary.tldr) }
        if !summary.keyPoints.isEmpty {
            parts.append("")
            parts.append(contentsOf: summary.keyPoints.map { "• \($0)" })
        }
        if !summary.glossary.isEmpty {
            parts.append("")
            parts.append("Key terms:")
            parts.append(contentsOf: summary.glossary.map { "• \($0.term): \($0.definition)" })
        }
        return parts.joined(separator: "\n")
    }

    /// Formats flashcards into a single draft string.
    private func flashcardsDraft(from cards: [AIFlashcard]) -> String {
        cards.enumerated().map { index, card in
            "\(index + 1). Q: \(card.front)\n   A: \(card.back)"
        }.joined(separator: "\n\n")
    }

        // Formats quiz questions into a single draft string.
     private func quizDraft(from questions: [AIQuizQuestion]) -> String {   questions.enumerated().map { index, question in
            var lines: [String] = []
            lines.append("\(index + 1). \(question.stem)")

            for (optionIndex, option) in question.options.enumerated() {
                let marker = optionIndex == question.correctOptionIndex ? "✓" : " "
                lines.append("   [\(marker)] \(option)")
            }

            if !question.explanation.isEmpty {
                lines.append("   Explanation: \(question.explanation)")
            }

            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n")
    }

}
