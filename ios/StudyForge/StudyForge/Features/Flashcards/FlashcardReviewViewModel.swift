import Foundation

@MainActor
@Observable
final class FlashcardReviewViewModel {

    enum Phase: Equatable {
        case reviewing
        case summary
        case empty
    }

    private(set) var cards: [Flashcard]
    private(set) var currentIndex = 0
    private(set) var isShowingAnswer = false
    private(set) var phase: Phase

    private(set) var reviewedCount = 0
    private(set) var correctCount = 0
    private(set) var hardCount = 0
    private(set) var sessionDuration: TimeInterval = 0
    private(set) var isSaving = false
    private(set) var error: AppError?

    private(set) var sources: [String: FlashcardSource] = [:]

    private var deck: Deck
    private let store: any DeckStore
    private let materials: (any MaterialStore)?
    private let clock: () -> Date
    private var sessionStartedAt: Date
    private var pendingRating: ReviewRating?

    init(
        deck: Deck,
        store: any DeckStore,
        materials: (any MaterialStore)? = nil,
        clock: @escaping () -> Date = { .now }
    ) {
        self.materials = materials
        self.deck = deck
        self.store = store
        self.clock = clock
        self.sessionStartedAt = clock()
        let due = deck.cards.filter { $0.sr.isDue() }
        self.cards = due
        self.phase = due.isEmpty ? .empty : .reviewing
    }

    // MARK: Derived

    var currentCard: Flashcard? {
        cards.indices.contains(currentIndex) ? cards[currentIndex] : nil
    }

    var progress: String {
        L10n.flashcardProgress.string(currentIndex + 1, cards.count)
    }

    var accuracy: Double {
        reviewedCount == 0 ? 0 : Double(correctCount + hardCount) / Double(reviewedCount)
    }

    var accuracyPercent: Int {
        Int((accuracy * 100).rounded())
    }

    // MARK: Copy

    var title: String { L10n.flashcardReviewTitle.string }
    var tapToReveal: String { L10n.flashcardTapToReveal.string }
    var sessionTitle: String { L10n.flashcardSessionTitle.string }
    var reviewedLabel: String { L10n.flashcardSessionReviewed.string }
    var accuracyLabel: String { L10n.flashcardSessionAccuracy.string }
    var doneTitle: String { L10n.flashcardSessionDone.string }
    var keepGoingTitle: String { L10n.flashcardSessionKeepGoing.string }
    var emptyTitle: String { L10n.flashcardEmptyTitle.string }
    var emptyBody: String { L10n.flashcardEmptyBody.string }

    func isReversed(_ card: Flashcard) -> Bool {
        card.cardType == .reversible && card.sr.reps % 2 == 1
    }

    func prompt(for card: Flashcard) -> String {
        isReversed(card) ? card.back : card.front
    }

    func answer(for card: Flashcard) -> String {
        isReversed(card) ? card.front : card.back
    }

    func ratingTitle(_ rating: ReviewRating) -> String {
        switch rating {
        case .again: L10n.flashcardRatingAgain.string
        case .hard: L10n.flashcardRatingHard.string
        case .good: L10n.flashcardRatingGood.string
        case .easy: L10n.flashcardRatingEasy.string
        }
    }

    func intervalLabel(for rating: ReviewRating) -> String {
        guard let card = currentCard else { return "" }
        let next = SpacedRepetition.nextState(card.sr, rating: rating, now: .now)
        return Self.intervalLabel(days: next.interval)
    }

    static func intervalLabel(days: Int) -> String {
        if days <= 0 { return L10n.flashcardIntervalAgain.string }
        if days < 30 { return L10n.flashcardIntervalDays.string(days) }
        return L10n.flashcardIntervalMonths.string(days / 30)
    }

    // MARK: Actions

    func loadSources() async {
        guard let materials else { return }
        sources = await FlashcardSource.sources(for: deck.cards, in: materials)
    }

    func reveal() {
        guard !isSaving else { return }
        isShowingAnswer = true
    }

    func rate(_ rating: ReviewRating) async {
        guard !isSaving, let card = currentCard else { return }

        isSaving = true
        error = nil
        pendingRating = rating
        defer { isSaving = false }

        var updatedDeck = deck

        guard let index = updatedDeck.cards.firstIndex(where: { $0.id == card.id }) else {
            pendingRating = nil
            error = AppError.server(reference: "deck-card-not-found")
            return
        }

        updatedDeck.cards[index].sr = SpacedRepetition.nextState(
            card.sr,
            rating: rating,
            now: .now
        )
        updatedDeck.updatedAt = .now

        do {
            try await store.add(updatedDeck)

            deck = updatedDeck
            reviewedCount += 1

            switch rating {
            case .again:
                break
            case .hard:
                hardCount += 1
            case .good, .easy:
                correctCount += 1
            }

            pendingRating = nil
            isShowingAnswer = false
            currentIndex += 1

            if currentIndex >= cards.count {
                sessionDuration = max(0, clock().timeIntervalSince(sessionStartedAt))
                phase = .summary
            }
        } catch {
            self.error = AppError.from(error)
        }
    }

    func retryPendingRating() async {
        guard let rating = pendingRating, !isSaving else { return }
        await rate(rating)
    }

    func keepGoing() {
        guard !isSaving else { return }

        let due = deck.cards.filter { $0.sr.isDue() }
        cards = due
        currentIndex = 0
        isShowingAnswer = false
        reviewedCount = 0
        correctCount = 0
        hardCount = 0
        sessionDuration = 0
        sessionStartedAt = clock()
        pendingRating = nil
        error = nil
        phase = due.isEmpty ? .empty : .reviewing
    }
}
