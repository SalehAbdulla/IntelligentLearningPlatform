import Foundation

enum PromptTemplateKey: String, CaseIterable, Sendable {
    case persona
    case groundingRule
    case flashcardRules
    case quizRules
    case studyPathRules
}

struct PromptTemplateSet: Equatable, Sendable {

    static let standard = PromptTemplateSet()

    private let overrides: [PromptTemplateKey: String]

    init(overrides: [PromptTemplateKey: String] = [:]) {
        var cleaned: [PromptTemplateKey: String] = [:]
        for (key, value) in overrides {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                cleaned[key] = trimmed
            }
        }
        self.overrides = cleaned
    }

    var isStandard: Bool { overrides.isEmpty }

    func text(_ key: PromptTemplateKey, default fallback: String) -> String {
        overrides[key] ?? fallback
    }
}

protocol PromptTemplateStore: Sendable {
    func templates() async -> PromptTemplateSet
}

struct StaticPromptTemplateStore: PromptTemplateStore {
    func templates() async -> PromptTemplateSet { .standard }
}
