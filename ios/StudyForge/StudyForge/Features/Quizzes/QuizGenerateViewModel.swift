//
//  QuizGenerateViewModel.swift
//  StudyForge
//
//  Presentation logic for F05's generation path — F02's config, F03's generating, and the
//  "review your questions" step in one stateful sheet, mirroring the flashcard flow.
//
//  WHY THE SOURCE IS OPTIONAL
//  --------------------------
//  The quizzes list's "new quiz" button opens with nothing chosen (a material picker first), while
//  a future "make quiz" library shortcut would open with a material already chosen.
//

import Foundation

@MainActor
@Observable
final class QuizGenerateViewModel {

    enum Phase: Equatable {
        case choosingSource
        case configuring
        case generating
        case review
        case saved
    }

    private(set) var materials: [Material] = []
    private(set) var selectedMaterial: Material?

    /// Optional because `SFSegmentedField` models "nothing chosen yet" as `nil`.
    var questionType: QuizQuestionType? = .mixed
    var count: Int? = 10

    /// E02's timer toggle and minutes.
    ///
    /// Off by default, because a quiz the student did not ask to be timed should not put them
    /// against a clock. The minutes default to 10 so flipping the toggle on is immediately usable.
    var timerEnabled = false
    var timerMinutes: Int? = 10

    /// The quiz name the student can edit before saving. Empty means "use the material's title".
    var quizTitle = ""

    private(set) var isGenerating = false
    private(set) var isSaving = false
    private(set) var error: AppError?
    private(set) var questions: [QuizQuestion] = []
    private(set) var savedQuiz: Quiz?

    private let materialStore: any MaterialStore
    private let quizStore: any QuizStore
    private let router: AIRouter
    private let learningStyle: LearningStyle
    private let ownerUid: String?

    init(
        initialMaterial: Material?,
        materialStore: any MaterialStore,
        quizStore: any QuizStore,
        router: AIRouter,
        learningStyle: LearningStyle = .visual,
        ownerUid: String? = nil
    ) {
        self.materialStore = materialStore
        self.quizStore = quizStore
        self.router = router
        self.learningStyle = learningStyle
        self.selectedMaterial = initialMaterial
        self.ownerUid = ownerUid
    }

    // MARK: Phase

    var phase: Phase {
        if savedQuiz != nil { return .saved }
        if !questions.isEmpty { return .review }
        if isGenerating { return .generating }
        if selectedMaterial != nil { return .configuring }
        return .choosingSource
    }

    // MARK: Copy

    var title: String { L10n.quizGenerateTitle.string }
    var sourceLabel: String { L10n.quizSourceLabel.string }
    var sourcePrompt: String { L10n.quizSourcePrompt.string }
    var typeLabel: String { L10n.quizTypeLabel.string }
    var countLabel: String { L10n.quizCountLabel.string }
    var timerLabel: String { L10n.quizTimerLabel.string }
    var timerToggleTitle: String { L10n.quizTimerToggle.string }

    func minutesTitle(_ minutes: Int) -> String { L10n.quizMinutes.string(minutes) }
    var generateTitle: String { L10n.quizGenerate.string }
    var generatingTitle: String { L10n.quizGeneratingTitle.string }
    var generatingBody: String { L10n.quizGeneratingBody.string }
    var reviewHeading: String { L10n.quizReviewHeading.string }
    var nameLabel: String { L10n.quizNameLabel.string }
    var namePlaceholder: String { selectedMaterial?.title ?? "" }
    var saveTitle: String { L10n.quizSave.string }
    var savingTitle: String { L10n.quizSaving.string }
    var savedTitle: String { L10n.quizSavedTitle.string }
    var savedBody: String { L10n.quizSavedBody.string }

    func typeTitle(_ type: QuizQuestionType) -> String {
        switch type {
        case .multipleChoice: L10n.quizTypeMultipleChoice.string
        case .trueFalse: L10n.quizTypeTrueFalse.string
        case .shortAnswer: L10n.quizTypeShortAnswer.string
        case .mixed: L10n.quizTypeMixed.string
        }
    }

    // MARK: Actions

    func loadMaterials() async {
        guard materials.isEmpty else { return }
        do {
            materials = try await materialStore.all()
        } catch {
            self.error = AppError.from(error)
        }
    }

    func choose(_ material: Material) {
        selectedMaterial = material
        quizTitle = ""
    }

    func generate() async {
        guard !isGenerating, let material = selectedMaterial, let count, let questionType else { return }
        error = nil
        questions = []
        isGenerating = true
        defer { isGenerating = false }

        let context = AIGenerationContext(
            materialId: material.id,
            text: material.text,
            language: .english,
            learningStyle: learningStyle
        )

        do {
            let generated = try await router.makeQuiz(
                QuizRequest(context: context, questionCount: count, questionType: questionType)
            )
            var usable: [QuizQuestion] = []
            for item in generated.value {
                let stem = item.stem.trimmingCharacters(in: .whitespacesAndNewlines)
                let options = item.options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                guard !stem.isEmpty,
                      options.count >= 2,
                      !options.contains(where: \.isEmpty),
                      options.indices.contains(item.correctOptionIndex) else { continue }
                let topic = item.topic.trimmingCharacters(in: .whitespacesAndNewlines)
                usable.append(QuizQuestion(
                    stem: stem,
                    options: options,
                    correctOptionIndex: item.correctOptionIndex,
                    explanation: item.explanation.trimmingCharacters(in: .whitespacesAndNewlines),
                    topic: topic.isEmpty ? (material.title) : topic,
                    provenance: generated.provenance
                ))
            }
            if usable.isEmpty {
                error = AppError.from(AIError.invalidOutput("no usable quiz questions"))
            }
            questions = usable
        } catch {
            self.error = AppError.from(error)
        }
    }

    func removeQuestion(id: String) {
        questions.removeAll { $0.id == id }
    }

    func saveQuiz() async {
        guard !questions.isEmpty, savedQuiz == nil, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }

        let name = quizTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let quiz = Quiz(
            title: name.isEmpty ? (selectedMaterial?.title ?? title) : name,
            materialId: selectedMaterial?.id,
            questionType: questionType ?? .mixed,
            questions: questions,
            timerMinutes: timerEnabled ? timerMinutes : nil,
            ownerUid: ownerUid
        )

        do {
            try await quizStore.add(quiz)
            savedQuiz = quiz
        } catch {
            self.error = AppError.from(error)
        }
    }
}
