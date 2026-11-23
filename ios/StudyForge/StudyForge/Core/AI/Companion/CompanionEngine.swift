import Foundation

enum CompanionEngineChoice: String, CaseIterable, Identifiable, Sendable {
    case automatic
    case cloud
    case offline

    var id: String { rawValue }
}

protocol CompanionPreferences: AnyObject {
    var engineChoice: CompanionEngineChoice { get set }
    var hasAnsweredFallback: Bool { get set }
}

final class UserDefaultsCompanionPreferences: CompanionPreferences {

    private let defaults: UserDefaults
    private let choiceKey = "companion.engineChoice"
    private let answeredKey = "companion.answeredFallback"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var engineChoice: CompanionEngineChoice {
        get { defaults.string(forKey: choiceKey).flatMap(CompanionEngineChoice.init(rawValue:)) ?? .automatic }
        set { defaults.set(newValue.rawValue, forKey: choiceKey) }
    }

    var hasAnsweredFallback: Bool {
        get { defaults.bool(forKey: answeredKey) }
        set { defaults.set(newValue, forKey: answeredKey) }
    }
}

final class InMemoryCompanionPreferences: CompanionPreferences {
    var engineChoice: CompanionEngineChoice
    var hasAnsweredFallback: Bool

    init(engineChoice: CompanionEngineChoice = .automatic, hasAnsweredFallback: Bool = false) {
        self.engineChoice = engineChoice
        self.hasAnsweredFallback = hasAnsweredFallback
    }
}

@MainActor
@Observable
final class CompanionEngine {

    static let defaultTopK = 4

    let index: CompanionIndex
    private let router: AIRouter
    private let materials: any MaterialStore
    let preferences: any CompanionPreferences
    private(set) var engineChoice: CompanionEngineChoice
    private(set) var hasAnsweredFallback: Bool

    init(
        index: CompanionIndex,
        router: AIRouter,
        materials: any MaterialStore,
        preferences: any CompanionPreferences
    ) {
        self.index = index
        self.router = router
        self.materials = materials
        self.preferences = preferences
        self.engineChoice = preferences.engineChoice
        self.hasAnsweredFallback = preferences.hasAnsweredFallback
    }

    var isOnDeviceAvailable: Bool {
        router.tierStatus.first { $0.tier == .onDevice }?.availability.isAvailable ?? false
    }

    var isCloudAvailable: Bool {
        router.tierStatus.contains { $0.tier != .onDevice && $0.availability.isAvailable }
    }

    var needsFallbackChoice: Bool {
        !isOnDeviceAvailable && engineChoice == .automatic && !hasAnsweredFallback
    }

    var answersOffline: Bool {
        switch engineChoice {
        case .offline: true
        case .cloud: !isCloudAvailable
        case .automatic: !isOnDeviceAvailable
        }
    }

    func choose(_ choice: CompanionEngineChoice) {
        preferences.engineChoice = choice
        preferences.hasAnsweredFallback = true
        engineChoice = choice
        hasAnsweredFallback = true
    }

    func library() async -> [Material] {
        (try? await materials.all()) ?? []
    }

    @discardableResult
    func sync() async -> CompanionSyncResult? {
        try? await index.sync(await library())
    }

    func ask(_ question: String, scope: [String], level: AnswerLevel, topK: Int = defaultTopK) async throws -> CompanionAnswer {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CoachError.emptyQuestion }
        if await index.indexedMaterialIds().isEmpty {
            await sync()
        }
        let retrieved = try await index.retrieve(query: trimmed, scope: scope, topK: topK)
        let titles = Dictionary(await library().map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        guard !retrieved.isEmpty else { return .ungrounded(engineTier: nil, isOffline: answersOffline) }

        if answersOffline {
            return CompanionGrounding.extractive(question: trimmed, retrieved: retrieved, titles: titles)
        }

        let prompt = AICoachPrompt(
            question: trimmed,
            chunks: retrieved.map {
                AICoachChunk(id: $0.chunk.id, materialId: $0.chunk.materialId, text: $0.chunk.text, page: $0.chunk.page)
            },
            depth: level.promptDirective,
            language: level.language
        )
        do {
            let generated = try await router.answer(prompt)
            return CompanionGrounding.compose(
                answer: generated.value.answer,
                citedIds: generated.value.citedChunkIds,
                retrieved: retrieved,
                titles: titles,
                engineTier: generated.tier.rawValue
            )
        } catch let error as AIError {
            if case .unavailable = error {
                return CompanionGrounding.extractive(question: trimmed, retrieved: retrieved, titles: titles)
            }
            throw error
        }
    }
}
