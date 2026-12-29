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

    static func strength(_ level: String, _ value: Double) -> String {
        format("strength.value", level, value.formatted(.percent.precision(.fractionLength(0))))
    }
    static var strengthWeak: String { text("strength.weak") }
    static var strengthLearning: String { text("strength.learning") }
    static var strengthStrong: String { text("strength.strong") }
    static var cardNotStudied: String { text("card.notStudied") }
    static func deckNotStudied(_ deck: Deck) -> String {
        deck.newCount == deck.cards.count ? text("deck.notStarted") : format("deck.notStudied", deck.newCount)
    }

    static var deleteAction: String { text("deck.delete.action") }
    static func deleteTitle(_ deckTitle: String) -> String { format("deck.delete.title", deckTitle) }
    static var deleteMessage: String { text("deck.delete.message") }
    static var deleteConfirm: String { text("deck.delete.confirm") }
    static var deleteHint: String { text("deck.delete.hint") }
    static var cardDue: String { text("deck.card.due") }
    static var cardNotDue: String { text("deck.card.notDue") }
    static var deckMissing: String { text("deck.missing") }
    static var editAction: String { text("card.edit.action") }
    static var deleteCardAction: String { text("card.delete.action") }
    static var cardActions: String { text("card.actions") }
    static var editTitle: String { text("card.edit.title") }
    static var editFront: String { text("card.edit.front") }
    static var editBack: String { text("card.edit.back") }
    static var editSave: String { text("card.edit.save") }
    static var editEmpty: String { text("card.edit.empty") }
    static var deleteCardTitle: String { text("card.delete.title") }
    static var deleteCardMessage: String { text("card.delete.message") }
    static var deleteCardConfirm: String { text("card.delete.confirm") }
    static func sourceLabel(_ title: String, page: Int?) -> String {
        page.map { format("card.source.page", title, $0) } ?? title
    }
    static var sourceHint: String { text("card.source.hint") }
    static var sourceTitle: String { text("card.source.title") }
    static var sourceMissing: String { text("card.source.missing") }
    static var sourceNoPassage: String { text("card.source.noPassage") }
    static var sourceNote: String { text("card.source.note") }
    static var deckSearchPrompt: String { text("deck.search.prompt") }
    static var cardSearchPrompt: String { text("card.search.prompt") }
    static var clearSearch: String { text("search.clear") }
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
