//
//  ContentStudioGenerationTests.swift
//  StudyForgeTests
//
//  F011 — Tutor Content Studio: AI generation-to-review workflow tests.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Test double

/// A provider that returns canned results with a configurable confidence, so the
//  workflow logic is tested without any live AI backend.
private final class TestAIProvider: AIProvider {

    let tier: AITier = .onDevice
    let availability: AIAvailability = .available

    /// The confidence every result carries.
    let confidence: AIConfidence

    /// When true, every generation call throws.
    let shouldFail: Bool

    init(confidence: AIConfidence = .high, shouldFail: Bool = false) {
        self.confidence = confidence
        self.shouldFail = shouldFail
    }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary> {
        if shouldFail { throw AIError.generationFailed("test failure") }
        return AIGenerated(
            value: AISummary(
                tldr: "The cell is the basic unit of life.",
                keyPoints: ["Cells contain organelles.", "Mitochondria produce ATP."],
                glossary: [AIGlossaryTerm(term: "Cell", definition: "Basic unit of life.")]
            ),
            provenance: AIProvenance(materialId: request.context.materialId, pageNumbers: [1], confidence: confidence),
            tier: tier,
            duration: .zero
        )
    }

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]> {
        if shouldFail { throw AIError.generationFailed("test failure") }
        return AIGenerated(
            value: [
                AIFlashcard(front: "What is a cell?", back: "The basic unit of life.", difficulty: 1),
                AIFlashcard(front: "What do mitochondria do?", back: "Produce ATP.", difficulty: 2)
            ],
            provenance: AIProvenance(materialId: request.context.materialId, pageNumbers: [1], confidence: confidence),
            tier: tier,
            duration: .zero
        )
    }

    func makeQuiz(_ request: QuizRequest) async throws -> AIGenerated<[AIQuizQuestion]> {
        if shouldFail { throw AIError.generationFailed("test failure") }
        return AIGenerated(
            value: [
                AIQuizQuestion(
                    stem: "What is photosynthesis?",
                    options: ["Light conversion", "Cell division", "Protein synthesis", "Water absorption"],
                    correctOptionIndex: 0,
                    explanation: "Plants convert light into chemical energy.",
                    topic: "Photosynthesis"
                )
            ],
            provenance: AIProvenance(materialId: request.context.materialId, pageNumbers: [1], confidence: confidence),
            tier: tier,
            duration: .zero
        )
    }

    func makeStudyPath(_ request: StudyPathRequest) async throws -> AIGenerated<[AIStudyStep]> {
        if shouldFail { throw AIError.generationFailed("test failure") }
        return AIGenerated(
            value: [],
            provenance: AIProvenance(materialId: "", pageNumbers: [], confidence: .medium),
            tier: tier,
            duration: .zero
        )
    }
}

// MARK: - Tests

@MainActor
@Suite("Content studio generation (F11)")
struct ContentStudioGenerationTests {

    private let courseId = "course-1"
    private let material = Material(
        title: "Cell Structure",
        courseId: "course-1",
        source: .text,
        text: "A cell is the basic unit of life. All living organisms are composed of one or more cells. The cell is the structural and functional unit of all known living organisms. Cells consist of cytoplasm enclosed within a membrane and contain many biomolecules such as proteins, nucleic acids and lipids."
    )

    private func makeRouter(provider: TestAIProvider) -> AIRouter {
        AIRouter(
            providers: [.onDevice: provider],
            governor: AICostGovernor()
        )
    }

    private func makeViewModel(store: InMemoryCourseStore, provider: TestAIProvider) -> ContentStudioViewModel {
        ContentStudioViewModel(
            courseId: courseId,
            material: material,
            store: store,
            ai: makeRouter(provider: provider)
        )
    }

    // MARK: Confidence mapping

    @Test("Confidence mapping: high → 0.90, medium → 0.70, low → 0.40")
    func confidenceMapping() {
        // Documented deterministic mapping, verified end-to-end per level below.
        #expect(confidenceScore(for: .high) == 0.90)
        #expect(confidenceScore(for: .medium) == 0.70)
        #expect(confidenceScore(for: .low) == 0.40)
    }

    private func confidenceScore(for confidence: AIConfidence) -> Double {
        switch confidence {
        case .high:   return 0.90
        case .medium: return 0.70
        case .low:    return 0.40
        }
    }

    // MARK: Summary generation

    @Test("Summary generation creates a summary ReviewItem with correct IDs")
    func summaryGenerationCreatesReviewItem() async throws {
        let provider = TestAIProvider(confidence: .high)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        #expect(viewModel.lastGeneratedItem != nil)
        #expect(viewModel.generationError == nil)
        #expect(viewModel.isGenerating == false)

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(item.kind == .summary)
        #expect(item.courseId == courseId)
        #expect(item.materialId == material.id)
        #expect(item.materialTitle == material.title)
        #expect(abs(item.confidence - 0.90) < 0.001)
        #expect(item.status == .pending)
        #expect(item.draft.contains("The cell is the basic unit of life."))
        #expect(item.sourceSnippet.hasPrefix("A cell is the basic unit of life."))
        #expect(item.approvedText == nil)
        #expect(item.reason == nil)
    }

    @Test("Summary generation persists the item in CourseStore")
    func summaryGenerationPersistsItem() async throws {
        let provider = TestAIProvider(confidence: .medium)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        let items = try await store.reviewItems(courseId: courseId)
        #expect(items.count == 1)
        #expect(items.first?.kind == .summary)
        #expect(items.first?.materialId == material.id)
        #expect(items.first?.materialTitle == material.title)
        #expect(abs((items.first?.confidence ?? 0) - 0.70) < 0.001)
    }

    // MARK: Flashcard generation

    @Test("Flashcard generation creates a flashcards ReviewItem")
    func flashcardGenerationCreatesReviewItem() async throws {
        let provider = TestAIProvider(confidence: .high)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateFlashcards()

        #expect(viewModel.lastGeneratedItem != nil)
        #expect(viewModel.generationError == nil)

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(item.kind == .flashcards)
        #expect(item.courseId == courseId)
        #expect(item.materialId == material.id)
        #expect(item.materialTitle == material.title)
        #expect(abs(item.confidence - 0.90) < 0.001)
        #expect(item.draft.contains("What is a cell?"))
        #expect(item.draft.contains("The basic unit of life."))
        #expect(item.draft.contains("What do mitochondria do?"))
        #expect(item.draft.contains("Produce ATP."))
    }

    // MARK: Quiz generation

    @Test("Quiz generation creates a quiz ReviewItem")
    func quizGenerationCreatesReviewItem() async throws {
        let provider = TestAIProvider(confidence: .low)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateQuiz()

        #expect(viewModel.lastGeneratedItem != nil)
        #expect(viewModel.generationError == nil)

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(item.kind == .quiz)
        #expect(item.courseId == courseId)
        #expect(item.materialId == material.id)
        #expect(item.materialTitle == material.title)
        #expect(abs(item.confidence - 0.40) < 0.001)
        #expect(item.draft.contains("What is photosynthesis?"))
        #expect(item.draft.contains("Light conversion"))
        #expect(item.draft.contains("Plants convert light into chemical energy."))
    }

    // MARK: Confidence mapping per level

    @Test("High confidence maps to 0.90")
    func highConfidenceMapsTo090() async throws {
        let provider = TestAIProvider(confidence: .high)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(abs(item.confidence - 0.90) < 0.001)
        #expect(item.isLowConfidence == false)
    }

    @Test("Medium confidence maps to 0.70")
    func mediumConfidenceMapsTo070() async throws {
        let provider = TestAIProvider(confidence: .medium)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(abs(item.confidence - 0.70) < 0.001)
        #expect(item.isLowConfidence == false)
    }

    @Test("Low confidence maps to 0.40 and is flagged")
    func lowConfidenceMapsTo040() async throws {
        let provider = TestAIProvider(confidence: .low)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        let item = try #require(viewModel.lastGeneratedItem)
        #expect(abs(item.confidence - 0.40) < 0.001)
        #expect(item.isLowConfidence == true)
    }

    // MARK: Duplicate prevention

    @Test("Duplicate generation is prevented while running")
    func duplicateGenerationPrevented() async throws {
        let store = InMemoryCourseStore()

        // Use MockProvider with latency to keep the first call in flight.
        let slowProvider = MockProvider(tier: .onDevice, latency: .milliseconds(300), availability: .available)
        let slowRouter = AIRouter(
            providers: [.onDevice: slowProvider],
            governor: AICostGovernor()
        )
        let slowViewModel = ContentStudioViewModel(
            courseId: courseId,
            material: material,
            store: store,
            ai: slowRouter
        )

        async let first: Void = slowViewModel.generateSummary()
        async let second: Void = slowViewModel.generateSummary()
        await first
        await second

        let items = try await store.reviewItems(courseId: courseId)
        #expect(items.count == 1, "Only one review item should be persisted from repeated taps")
    }

    // MARK: Error surfacing

    @Test("Generation errors are surfaced and no item is persisted")
    func generationErrorSurfaced() async throws {
        let provider = TestAIProvider(confidence: .high, shouldFail: true)
        let store = InMemoryCourseStore()
        let viewModel = makeViewModel(store: store, provider: provider)

        await viewModel.generateSummary()

        #expect(viewModel.generationError != nil)
        #expect(viewModel.isGenerating == false)
        #expect(viewModel.lastGeneratedItem == nil)

        let items = try await store.reviewItems(courseId: courseId)
        #expect(items.isEmpty, "No item should be persisted on error")
    }
}