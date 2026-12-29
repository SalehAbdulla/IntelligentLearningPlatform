//
//  ReviewDetailViewModel.swift
//  StudyForge
//
//  F11 — presentation logic for J07 (`105_Tutor_AI_Content_EditApprove_{M2}`).
//
//  WHY THE REJECT BUTTON IS NOT DISABLED UNTIL A REASON IS TYPED
//  ------------------------------------------------------------
//  A greyed-out button teaches nothing. The tutor taps Reject, and the MODEL refuses — the
//  message on screen names the rule ("a reason is required"). That is the difference between a
//  rule the app enforces and a rule the interface merely hints at, and it mirrors
//  `firestore.rules`, where the same rejection is refused server-side.
//

import Foundation

@MainActor
@Observable
final class ReviewDetailViewModel {

    // MARK: State

    private(set) var item: ReviewItem

    /// The editable draft. Seeded from the model's output, which the tutor may change.
    var editedDraft: String

    /// J07's mandatory reason, used only on a rejection.
    var rejectReason = ""

    private(set) var isDeciding = false
    private(set) var error: AppError?

    /// A rule violation the tutor can fix (an empty reason, an empty edit). Distinct from
    /// `error`, which is a fault of ours.
    private(set) var validationMessage: String?

    private let store: any CourseStore
    private let summaries: (any SummaryStore)?
    private let decks: (any DeckStore)?
    private let quizzes: (any QuizStore)?

    init(
        item: ReviewItem,
        store: any CourseStore,
        summaries: (any SummaryStore)? = nil,
        decks: (any DeckStore)? = nil,
        quizzes: (any QuizStore)? = nil
    ) {
        self.item = item
        self.editedDraft = item.draft
        self.store = store
        self.summaries = summaries
        self.decks = decks
        self.quizzes = quizzes
    }

    // MARK: Derived

    var isPending: Bool { item.status.isPending }
    var draft: String { item.draft }
    var sourceSnippet: String { item.sourceSnippet }
    var materialTitle: String { item.materialTitle }
    var isLowConfidence: Bool { item.isLowConfidence }

    /// Whether the tutor has actually changed the draft, which is what "Edit & approve" means.
    var hasEdited: Bool {
        editedDraft.trimmingCharacters(in: .whitespacesAndNewlines) != draft
    }

    var publishedText: String? { item.publishedText }

    /// The outcome banner shown once a decision exists.
    var bannerText: String? {
        switch item.status {
        case .approved: L10n.tutorApprovedBanner.string
        case .edited: L10n.tutorEditedBanner.string
        case .rejected: L10n.tutorRejectedBanner.string
        case .pending: nil
        }
    }

    var canDecide: Bool { isPending && !isDeciding }

    // MARK: Copy

    var title: String { L10n.tutorReviewDetailTitle.string }
    var draftHeading: String { L10n.tutorDraftHeading.string }
    var sourceHeading: String { L10n.tutorSourceHeading.string }
    var approveTitle: String { L10n.tutorApprove.string }
    var editAndApproveTitle: String { L10n.tutorEditAndApprove.string }
    var rejectTitle: String { L10n.tutorReject.string }
    var rejectReasonLabel: String { L10n.tutorRejectReasonLabel.string }
    var rejectReasonPlaceholder: String { L10n.tutorRejectReasonPlaceholder.string }
    var publishedTextHeading: String { L10n.tutorPublishedTextHeading.string }

    func confidenceLabel() -> String {
        L10n.tutorConfidenceValue.string(item.confidencePercent)
    }

    func kindName() -> String {
        switch item.kind {
        case .summary: L10n.summaryTitle.string
        case .flashcards: L10n.deckTitle.string
        case .quiz: L10n.quizTitle.string
        }
    }

    // MARK: Actions

    func approve() async { await decide(.approve) }
    func editAndApprove() async { await decide(.editAndApprove) }
    func reject() async { await decide(.reject) }

    /// Records a decision through the model, which is where the rules live.
    private func decide(_ decision: ReviewDecision) async {
        guard isPending, !isDeciding else { return }

        isDeciding = true
        defer { isDeciding = false }
        error = nil
        validationMessage = nil

        do {
            var updated = item
            try updated.decide(decision, editedText: editedDraft, reason: rejectReason)
            try await store.upsert(updated)
            try await publish(updated)
            item = updated
        } catch let reviewError as ReviewError {
            validationMessage = message(for: reviewError)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Publishes approved or edited content to the student's local stores.
    private func publish(_ item: ReviewItem) async throws {
        guard item.status == .approved || item.status == .edited,
              let publishedText = item.publishedText else { return }

        let provenance = AIProvenance(
            materialId: item.materialId,
            pageNumbers: [],
            confidence: confidence(for: item.confidence)
        )

        switch item.kind {
        case .summary:
            guard let summaries else { return }
            let lines = publishedText
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            let tldr = lines.first ?? publishedText
            let keyPoints = lines
                .dropFirst()
                .map { $0.hasPrefix("•") ? String($0.dropFirst()).trimmingCharacters(in: .whitespaces) : $0 }
            try await summaries.add(Summary(
                id: item.id,
                title: item.materialTitle,
                length: .standard,
                style: .bullets,
                language: .english,
                tldr: tldr,
                keyPoints: keyPoints,
                glossary: [],
                provenance: provenance,
                tier: .onDevice
            ))

        case .flashcards:
            guard let decks else { return }
            let cards = parsedFlashcards(publishedText, provenance: provenance)
            try await decks.add(Deck(
                id: item.id,
                title: item.materialTitle,
                materialId: item.materialId,
                cards: cards
            ))

        case .quiz:
            guard let quizzes else { return }
            let questions = parsedQuizQuestions(publishedText, provenance: provenance)
            try await quizzes.add(Quiz(
                id: item.id,
                title: item.materialTitle,
                materialId: item.materialId,
                questionType: .multipleChoice,
                questions: questions
            ))
        }
    }

    private func confidence(for score: Double) -> AIConfidence {
        if score < 0.7 { return .low }
        if score < 0.9 { return .medium }
        return .high
    }

    private func parsedFlashcards(_ text: String, provenance: AIProvenance) -> [Flashcard] {
        let blocks = text.components(separatedBy: "\n\n")
        var cards: [Flashcard] = []

        for block in blocks {
            let lines = block.components(separatedBy: .newlines)
            var front: String?
            var back: String?

            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if let value = trimmed.range(of: "Q:") {
                    front = String(trimmed[value.upperBound...]).trimmingCharacters(in: .whitespaces)
                } else if let value = trimmed.range(of: "A:") {
                    back = String(trimmed[value.upperBound...]).trimmingCharacters(in: .whitespaces)
                }
            }

            if let front, let back, !front.isEmpty, !back.isEmpty {
                cards.append(Flashcard(
                    front: front,
                    back: back,
                    provenance: provenance
                ))
            }
        }

        if cards.isEmpty {
            cards.append(Flashcard(
                front: item.materialTitle,
                back: text,
                provenance: provenance
            ))
        }
        return cards
    }

    private func parsedQuizQuestions(_ text: String, provenance: AIProvenance) -> [QuizQuestion] {
        let blocks = text.components(separatedBy: "\n\n")
        var questions: [QuizQuestion] = []

        for block in blocks {
            let lines = block.components(separatedBy: .newlines)
            guard let first = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !first.isEmpty else { continue }

            let stem = first.replacingOccurrences(of: "^\\d+\\.\\s*", with: "", options: .regularExpression)
            var options: [String] = []
            var correctIndex = 0
            var explanation: String?

            for line in lines.dropFirst() {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.hasPrefix("[") {
                    let isCorrect = trimmed.hasPrefix("[✓]")
                    let option = trimmed
                        .replacingOccurrences(of: "^\\[.\\]\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if isCorrect { correctIndex = options.count }
                    if !option.isEmpty { options.append(option) }
                } else if trimmed.hasPrefix("Explanation:") {
                    explanation = String(trimmed.dropFirst("Explanation:".count)).trimmingCharacters(in: .whitespaces)
                }
            }

            if options.count == 4 {
                questions.append(QuizQuestion(
                    stem: stem,
                    options: options,
                    correctOptionIndex: correctIndex,
                    explanation: explanation ?? "",
                    topic: item.materialTitle,
                    provenance: provenance
                ))
            }
        }

        if questions.isEmpty {
            questions.append(QuizQuestion(
                stem: text,
                options: [text, "", "", ""],
                correctOptionIndex: 0,
                explanation: "",
                topic: item.materialTitle,
                provenance: provenance
            ))
        }
        return questions
    }

    /// Turns a model-level rule violation into the sentence the tutor reads.
    private func message(for error: ReviewError) -> String {
        switch error {
        case .reasonRequired: L10n.tutorRejectReasonRequired.string
        case .editedTextRequired: L10n.tutorEditRequired.string
        }
    }
}
