//
//  DeckListViewModel.swift
//  StudyForge
//
//  Presentation logic for E01 — the student's decks, read from the local store.
//
//  WHY THE LIST IS A `LoadState`
//  -----------------------------
//  Loading, empty and failed are states a screen has to design, exactly as the library does. The
//  deck list shares that shape so the loading and failure affordances come for free.
//

import Foundation

@MainActor
@Observable
final class DeckListViewModel {

    private(set) var state: LoadState<[Deck]> = .idle
    private(set) var deletionError: AppError?
    private(set) var isDeleting = false
    var query = ""

    private let store: any DeckStore

    init(store: any DeckStore) {
        self.store = store
    }

    // MARK: Derived

    var decks: [Deck] { state.value ?? [] }

    /// The decks whose title or cards match the search. All of them when it is empty.
    var visibleDecks: [Deck] {
        decks.filter { deck in
            FlashcardSearch.matches(query, in: [deck.title])
                || deck.cards.contains { FlashcardSearch.matches(query, in: [deck.title, $0.front, $0.back]) }
        }
    }

    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    // MARK: Copy

    var title: String { L10n.deckTitle.string }
    var emptyTitle: String { L10n.deckEmptyTitle.string }
    var emptyBody: String { L10n.deckEmptyBody.string }

    // MARK: Actions

    func load() async {
        if state.value == nil {
            state = .loading
        }
        do {
            let decks = try await store.all()
            state = decks.isEmpty ? .empty : .loaded(decks)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    func delete(_ deck: Deck) async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await store.delete(id: deck.id)
            deletionError = nil
            var remaining = decks
            remaining.removeAll { $0.id == deck.id }
            state = remaining.isEmpty ? .empty : .loaded(remaining)
        } catch {
            deletionError = AppError.from(error)
        }
    }

    func dismissDeletionError() {
        deletionError = nil
    }

    static func studiedFraction(_ deck: Deck) -> Double {
        guard !deck.cards.isEmpty else { return 0 }
        return Double(deck.learningCount + deck.masteredCount) / Double(deck.cards.count)
    }
}
