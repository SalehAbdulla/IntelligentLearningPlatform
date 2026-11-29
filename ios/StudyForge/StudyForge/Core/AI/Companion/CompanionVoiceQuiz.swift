import Foundation

enum CompanionCredit: String, Equatable, Sendable {
    case full
    case half
    case zero

    var points: Double {
        switch self {
        case .full: 1
        case .half: 0.5
        case .zero: 0
        }
    }
}

enum CompanionAnswerMarker {

    static let fullRecall = 0.8
    static let halfRecall = 0.5
    static let minimumPrecision = 0.5

    private static let ignored: Set<String> = [
        "a", "an", "the", "of", "to", "in", "on", "is", "are", "was", "were", "and", "or", "it", "its", "by", "for"
    ]

    static func words(_ text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && !ignored.contains($0) }
    }

    static func credit(for answer: String, expected: String) -> CompanionCredit {
        let trimmed = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .zero }

        let given = words(trimmed)
        let wanted = words(expected)
        guard !wanted.isEmpty else {
            return trimmed.lowercased() == expected.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ? .full : .zero
        }
        guard !given.isEmpty else { return .zero }
        if given == wanted { return .full }

        let givenSet = Set(given)
        let wantedSet = Set(wanted)
        let shared = Double(givenSet.intersection(wantedSet).count)
        let recall = shared / Double(wantedSet.count)
        let precision = shared / Double(givenSet.count)

        if recall >= fullRecall && precision >= minimumPrecision { return .full }
        if recall >= halfRecall { return .half }
        return .zero
    }
}

struct VoiceQuizItem: Identifiable, Equatable, Sendable {
    let id: String
    let prompt: String
    let answer: String
    let topic: String
}

enum VoiceCommand: Equatable, Sendable {
    case repeatQuestion
    case next
    case stop
    case answer(String)

    static func parse(_ text: String) -> VoiceCommand {
        let cleaned = text
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        switch cleaned {
        case "repeat", "again", "say again", "كرر", "أعد": return .repeatQuestion
        case "next", "skip", "التالي", "تخطَّ", "تخط": return .next
        case "stop", "end", "quit", "توقف", "قف": return .stop
        default: return .answer(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}

enum VoiceQuizBuilder {

    static let limit = 10

    static func items(from quizzes: [Quiz], limit: Int = limit) -> [VoiceQuizItem] {
        var seen = Set<String>()
        var result: [VoiceQuizItem] = []
        for quiz in quizzes {
            for question in quiz.questions {
                guard question.options.indices.contains(question.correctOptionIndex) else { continue }
                let isTrueFalse = question.options.count == 2
                let answer = question.options[question.correctOptionIndex]
                let prompt = question.stem.components(separatedBy: "\n").first ?? question.stem
                let key = prompt.lowercased()
                guard !isTrueFalse, !answer.isEmpty, seen.insert(key).inserted else { continue }
                result.append(VoiceQuizItem(id: question.id, prompt: prompt, answer: answer, topic: question.topic))
                if result.count >= limit { return result }
            }
        }
        return result
    }
}

@MainActor
@Observable
final class CompanionVoiceQuizModel {

    enum Phase: Equatable {
        case idle
        case asking
        case feedback(CompanionCredit)
        case finished
    }

    private(set) var items: [VoiceQuizItem] = []
    private(set) var index = 0
    private(set) var phase: Phase = .idle
    private(set) var score = 0.0
    private(set) var lastSpoken = ""
    private(set) var hasLoaded = false
    var transcript = ""

    private let quizzes: any QuizStore
    private let speak: (String) -> Void

    init(quizzes: any QuizStore, speak: @escaping (String) -> Void = { _ in }) {
        self.quizzes = quizzes
        self.speak = speak
    }

    var current: VoiceQuizItem? { items.indices.contains(index) ? items[index] : nil }
    var isEmpty: Bool { hasLoaded && items.isEmpty }
    var progressText: String { CompanionCopy.voiceProgress(min(index + 1, max(items.count, 1)), items.count) }
    var scoreText: String {
        let earned = score.rounded() == score ? Int(score).formatted() : score.formatted(.number.precision(.fractionLength(1)))
        return "\(earned)/\(items.count.formatted())"
    }

    func load() async {
        items = VoiceQuizBuilder.items(from: (try? await quizzes.all()) ?? [])
        hasLoaded = true
    }

    func start() {
        guard !items.isEmpty else { return }
        index = 0
        score = 0
        ask()
    }

    func submit() {
        let text = transcript
        transcript = ""
        handle(VoiceCommand.parse(text))
    }

    func handle(_ command: VoiceCommand) {
        switch command {
        case .repeatQuestion:
            if let current { say(current.prompt) }
        case .next:
            advance()
        case .stop:
            finish()
        case .answer(let text):
            guard phase == .asking, let current, !text.isEmpty else { return }
            let credit = CompanionAnswerMarker.credit(for: text, expected: current.answer)
            score += credit.points
            phase = .feedback(credit)
            switch credit {
            case .full: say(CompanionCopy.voiceCorrect)
            case .half: say(CompanionCopy.voicePartial(current.answer))
            case .zero: say(CompanionCopy.voiceWrong(current.answer))
            }
        }
    }

    func stop() {
        finish()
    }

    private func ask() {
        guard let current else {
            finish()
            return
        }
        phase = .asking
        say(current.prompt)
    }

    private func advance() {
        guard phase != .finished, phase != .idle else { return }
        index += 1
        if index >= items.count {
            finish()
        } else {
            ask()
        }
    }

    private func finish() {
        guard phase != .finished else { return }
        phase = .finished
        say(CompanionCopy.voiceFinished(scoreText))
    }

    private func say(_ text: String) {
        lastSpoken = text
        speak(text)
    }
}
