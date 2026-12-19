import Foundation

enum FlashcardCopy {

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Flashcards")
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }

    static func cardCount(_ count: Int) -> String {
        count == 1 ? text("deck.cardCount.one") : format("deck.cardCount.other", count)
    }

    static func due(_ count: Int) -> String { format("deck.due", count) }

    static func lastReviewed(_ deck: Deck, now: Date = .now) -> String {
        guard deck.updatedAt.timeIntervalSince(deck.createdAt) > 1 else { return text("deck.notReviewed") }
        let relative = RelativeDateTimeFormatter().localizedString(for: deck.updatedAt, relativeTo: now)
        return format("deck.lastReviewed", relative)
    }

    static func studied(_ fraction: Double) -> String {
        format("deck.studied", fraction.formatted(.percent.precision(.fractionLength(0))))
    }

    static var deleteAction: String { text("deck.delete.action") }
    static func deleteTitle(_ deckTitle: String) -> String { format("deck.delete.title", deckTitle) }
    static var deleteMessage: String { text("deck.delete.message") }
    static var deleteConfirm: String { text("deck.delete.confirm") }
    static var deleteHint: String { text("deck.delete.hint") }
    static var cardDue: String { text("deck.card.due") }
    static var cardNotDue: String { text("deck.card.notDue") }
    static var deckMissing: String { text("deck.missing") }
    static var reversed: String { text("flashcard.reversed") }

    static func generateCount(_ count: Int) -> String { format("flashcard.generateCount", count) }

    static var sessionTime: String { text("flashcard.session.time") }
    static func hardNote(_ count: Int) -> String {
        count == 1 ? text("flashcard.session.hard.one") : format("flashcard.session.hard.other", count)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds.rounded()))
        return Duration.seconds(whole).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .narrow, maximumUnitCount: 1))
    }
}
