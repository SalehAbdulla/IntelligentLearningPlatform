//
//  AIProvider.swift
//  StudyForge
//
//  The contract every AI engine conforms to, plus the request vocabulary.
//
//  WHY A PROTOCOL
//  --------------
//  Three engines must be swappable behind one interface: on-device (tier 0),
//  Firebase AI Logic (tier 1), and a Cloud Function (tier 2). A protocol also lets
//  every feature be developed and previewed against a mock, which is how the app
//  stays buildable in the Simulator, where tier 0 cannot run.
//

import Foundation

// MARK: - Output shaping

/// Output language. The app ships English only.
enum OutputLanguage: String, Sendable, CaseIterable, Codable {
    case english

    /// Old summaries may still carry a language that is no longer supported. Decoding falls
    /// back to English rather than failing the whole document.
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = OutputLanguage(rawValue: raw) ?? .english
    }
}

// NOTE: `LearningStyle` lives in `Core/Profile/LearningStyle.swift`. It moved there when
// B02 made it something the student chooses and the app stores, that file explains why the
// profile owns it and this layer reads it. It is NOT defined here any more, so a prompt
// change that needs the style should import it from Core/Profile.
enum SummaryLength: String, Sendable, CaseIterable, Codable {
    case short, standard, examReady
}

enum SummaryStyle: String, Sendable, CaseIterable, Codable {
    case bullets, narrative, cornell
}

enum FlashcardDifficulty: String, Sendable, CaseIterable {
    case recall, understanding, mixed
}

enum QuizQuestionType: String, Sendable, CaseIterable, Codable {
    case multipleChoice, trueFalse, shortAnswer, mixed
}

/// A mastery score for one topic, produced by the assessment engine (F05/F07).
struct TopicScore: Sendable, Equatable {
    let topic: String
    /// 0…1, where 1 is fully mastered. Drives the weakness radar and, in turn, the
    /// adaptive study path for the advanced feature F15.
    let mastery: Double
}

// MARK: - Requests

/// Context shared by every generation request.
struct AIGenerationContext: Sendable {
    let materialId: String
    /// The extracted TEXT. Never the file, tier 0 cannot see images, which is why
    /// multimodal tasks skip it in the router.
    let text: String
    let language: OutputLanguage
    let learningStyle: LearningStyle

    /// The grade the student is aiming for (B03), if they set one.
    ///
    /// `nil` (the default, and what a student who skipped B03 has) means the prompt is
    /// exactly what it was — the directive is only added when a target exists, so the
    /// behaviour of every existing generation is unchanged.
    let targetGrade: TargetGrade?

    /// A memberwise init whose `targetGrade` defaults to `nil`, so the four existing call
    /// sites and every test that builds a context need no change to keep their behaviour.
    init(materialId: String, text: String, language: OutputLanguage,
         learningStyle: LearningStyle, targetGrade: TargetGrade? = nil) {
        self.materialId = materialId
        self.text = text
        self.language = language
        self.learningStyle = learningStyle
        self.targetGrade = targetGrade
    }

    var isTooShortToGenerate: Bool { text.count < 200 }
}

struct SummaryRequest: Sendable {
    let context: AIGenerationContext
    let length: SummaryLength
    let style: SummaryStyle

    /// D01's focus-topics field: what the student wants the summary to dwell on.
    ///
    /// Empty by default, which means "cover the material evenly", so a request that omits it keeps
    /// the behaviour the app shipped with. `var` rather than `let` for the reason `FlashcardRequest`
    /// documents: a `let` with a default is dropped from the memberwise initialiser.
    var focusTopics: String = ""
}

struct FlashcardRequest: Sendable {
    let context: AIGenerationContext
    let count: Int
    let difficulty: FlashcardDifficulty

    /// The shape the student asked for (E02's card-type selector).
    ///
    /// Defaulted to `.qa`, so a request that omits it produces the question-and-answer cards the
    /// app shipped with, and every existing call site keeps its behaviour. `var` rather than `let`
    /// on purpose: a `let` with a default is dropped from the memberwise initialiser, which would
    /// leave no way to ask for any other shape.
    var cardType: CardType = .qa
}

struct QuizRequest: Sendable {
    let context: AIGenerationContext
    let questionCount: Int
    let questionType: QuizQuestionType
}

struct StudyPathRequest: Sendable {
    let weakTopics: [TopicScore]
    let minutesAvailable: Int
    let language: OutputLanguage
    let learningStyle: LearningStyle
}

// MARK: - Result wrapper

/// A generated value plus the metadata needed to explain it.
///
/// Carrying `tier` and `duration` means the UI can honestly show "On-device · 1.2 s",
/// and the spike report can be produced from real measurements rather than guesses.
struct AIGenerated<Value: Sendable & Equatable>: Sendable, Equatable {
    let value: Value
    let provenance: AIProvenance
    let tier: AITier
    let duration: Duration
}

// MARK: - Errors

enum AIError: Error, Equatable {
    /// The engine cannot run, carries the exhaustive reason, not a string.
    case unavailable(AIUnavailableReason)
    /// The engine ran but failed.
    case generationFailed(String)
    /// Nothing worth generating from.
    case emptySource
    /// The source exceeds the engine's context window.
    case sourceTooLong(tokens: Int, limit: Int)
    /// The model returned something structurally invalid.
    case invalidOutput(String)
    case cancelled

    /// Maps onto the app's single user-facing error type, so no raw AI error ever
    /// reaches a screen (docs/04 §8).
    var asAppError: AppError {
        switch self {
        case .unavailable(.quotaExhausted):
            .aiQuotaExceeded(resetsAt: Self.nextMidnight())
        case .unavailable(.simulatorUnsupported),
             .unavailable(.deviceNotEligible),
             .unavailable(.appleIntelligenceNotEnabled),
             .unavailable(.modelNotReady):
            .onDeviceAIUnavailable
        case .unavailable(.offline):
            .offline
        // A policy that forbids the cloud while the task needs it is an access decision, not a
        // device fault: the student is not being told their phone is incapable, they are being told
        // the institution has not enabled this. `.notPermitted` is that sentence.
        case .unavailable(.policyOfflineOnly):
            .notPermitted
        case .unavailable(.notImplemented), .generationFailed, .invalidOutput:
            .server(reference: "ai-\(UUID().uuidString.prefix(6))")
        case .emptySource:
            .materialUnreadable(reason: "There wasn't enough text in that material to work with.")
        case .sourceTooLong:
            .materialUnreadable(reason: "That material is longer than this engine can take in one go.")
        case .cancelled:
            .unknown
        }
    }

    private static func nextMidnight() -> Date {
        Calendar.current.startOfDay(for: Date()).addingTimeInterval(86_400)
    }
}

// MARK: - The provider contract

/// An AI engine. Conformers are `Sendable`, so generation can move off the main
/// actor without data races.
protocol AIProvider: Sendable {

    /// Which tier this engine represents.
    var tier: AITier { get }

    /// Whether it can run right now. The router checks this before every call, so a
    /// dead engine is skipped rather than allowed to fail mid-generation.
    var availability: AIAvailability { get }

    func summarize(_ request: SummaryRequest) async throws -> AIGenerated<AISummary>

    func makeFlashcards(_ request: FlashcardRequest) async throws -> AIGenerated<[AIFlashcard]>

    func makeQuiz(_ request: QuizRequest) async throws -> AIGenerated<[AIQuizQuestion]>

    func makeStudyPath(_ request: StudyPathRequest) async throws -> AIGenerated<[AIStudyStep]>

    /// Answers a question grounded in retrieved passages (F15).
    ///
    /// Added to the protocol with a default implementation so no existing tier had to change to
    /// keep compiling, see the extension below for why the default refuses rather than guesses.
    func answer(_ prompt: AICoachPrompt) async throws -> AIGenerated<AICoachAnswer>
}

extension AIProvider {

    /// Default guard so every engine fails the same honest way on empty input,
    /// instead of each inventing its own behaviour.
    func validate(_ context: AIGenerationContext) throws {
        guard !context.isTooShortToGenerate else { throw AIError.emptySource }
    }

    /// Builds provenance. Deliberately centralised: if provenance were assembled
    /// per engine, one engine would eventually forget it, and the citation feature
    /// would become unreliable exactly where it matters most.
    func provenance(for context: AIGenerationContext,
                    pageNumbers: [Int] = [],
                    confidence: AIConfidence) -> AIProvenance {
        AIProvenance(materialId: context.materialId,
                     pageNumbers: pageNumbers,
                     confidence: confidence)
    }

    // MARK: Defaults

    /// A tier that has not wired grounded answering refuses rather than improvising.
    ///
    /// The alternative, a default that returns an ungrounded prose answer, would be the single
    /// worst failure this feature could ship: the coach would sound confident about something no
    /// material supports, and the citation chips that exist to prove grounding would be empty
    /// under an answer that looked complete. The router logs the refusal, tries the next tier, and
    /// `H08` is what the student sees if none of them can help.
    func answer(_ prompt: AICoachPrompt) async throws -> AIGenerated<AICoachAnswer> {
        throw AIError.unavailable(.notImplemented)
    }
}

