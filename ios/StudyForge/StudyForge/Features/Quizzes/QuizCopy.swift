import Foundation

enum QuizCopy {

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Quizzes")
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }

    static var skip: String { text("quiz.skip") }
    static var next: String { text("quiz.next") }
    static var finish: String { text("quiz.finish") }
    static var why: String { text("quiz.why") }
    static var timeTaken: String { text("quiz.timeTaken") }
    static var skipped: String { text("quiz.skipped") }
    static var notAnswered: String { text("quiz.notAnswered") }
    static var weakTitle: String { text("quiz.weak.title") }
    static var weakBody: String { text("quiz.weak.body") }
    static var weakNone: String { text("quiz.weak.none") }
    static var retakeWeak: String { text("quiz.retakeWeak") }
    static var done: String { text("quiz.done") }
    static var missed: String { text("quiz.missed") }
    static var notTaken: String { text("quiz.notTaken") }
    static var grounded: String { text("quiz.grounded") }
    static var remove: String { text("quiz.remove") }
    static var deleteMessage: String { text("quiz.delete.message") }
    static var deleteConfirm: String { text("quiz.delete.confirm") }

    static func deleteTitle(_ quizTitle: String) -> String { format("quiz.delete.title", quizTitle) }

    static func questionCount(_ count: Int) -> String {
        count == 1 ? text("quiz.questions.one") : format("quiz.questions.other", count)
    }

    static func attemptCount(_ count: Int) -> String {
        count == 1 ? text("quiz.attempts.one") : format("quiz.attempts.other", count)
    }

    static func optionLetter(_ index: Int) -> String {
        guard index >= 0, index < 26 else { return "\(index + 1)" }
        return String(UnicodeScalar(UInt8(65 + index)))
    }

    static func optionLabel(_ index: Int) -> String { format("quiz.option.letter", optionLetter(index)) }

    static func duration(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .narrow))
    }

    static func relativeDate(_ date: Date, now: Date = .now) -> String {
        RelativeDateTimeFormatter().localizedString(for: date, relativeTo: now)
    }
}
