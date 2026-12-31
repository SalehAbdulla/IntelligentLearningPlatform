import SwiftUI

/// F10 — the sheet content for a tap-to-open destination (R2).
///
/// WHY ITS OWN VIEW
/// ----------------
/// `CollectionDetailView` hands the resolved `BookmarkDestination` to a closure it is given; this is
/// the view a presenter (here, `CollectionListView`) puts inside a sheet to render it. Only QUIZ and
/// DECK are built — `BookmarkDestination.isOpenable` gates the tap before this view is ever reached —
/// so the quiz branch loads its `Quiz` from the store and shows `QuizTakeView(quiz:store:)`, and the
/// deck branch shows `DeckDetailView(deckId:store:materialStore:)`. Every other case shows the same
/// friendly "Can't open this item" text the alert uses, so this view can never render an empty sheet.
///
/// A store is OPTIONAL: with no store for a kind, that branch is the friendly text. Nothing crashes.
/// The deck branch needs TWO — the deck itself and the material library `DeckDetailView` reads a
/// card's source from — so it is unavailable unless both are supplied.
struct BookmarkDestinationView: View {

    let destination: BookmarkDestination
    let decks: (any DeckStore)?
    /// The material library `DeckDetailView` needs; F04 shows where each card came from.
    let materials: (any MaterialStore)?
    let quizzes: (any QuizStore)?

    var body: some View {
        switch destination {
        case .deck(let id):
            if let decks, let materials {
                DeckDetailView(deckId: id, store: decks, materialStore: materials)
            } else {
                unavailable
            }
        case .quiz(let id):
            if let quizzes {
                BookmarkQuizLoader(quizId: id, store: quizzes)
            } else {
                unavailable
            }
        case .material, .summary, .folder, .other:
            unavailable
        }
    }

    /// The same "can't open" wording the alert uses, so a sheet and an alert never disagree.
    private var unavailable: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(BookmarkCopy.unavailableTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(BookmarkCopy.unavailableBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
    }
}

/// Loads a quiz by id, then presents `QuizTakeView`. Kept separate so the load is a view's own state.
private struct BookmarkQuizLoader: View {

    let quizId: String
    let store: any QuizStore

    @State private var quiz: Quiz?
    @State private var didFail = false

    var body: some View {
        Group {
            if let quiz {
                QuizTakeView(quiz: quiz, store: store)
            } else if didFail {
                BookmarkDestinationUnavailable()
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            do {
                quiz = try await store.quiz(id: quizId)
                didFail = (quiz == nil)
            } catch {
                didFail = true
            }
        }
    }
}

/// The friendly fallback for a quiz whose document could not be loaded.
private struct BookmarkDestinationUnavailable: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(BookmarkCopy.unavailableTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(BookmarkCopy.unavailableBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
    }
}

// MARK: - Previews

#Preview("F10 destination: unavailable") {
    BookmarkDestinationView(
        destination: .summary(id: "s1"),
        decks: nil,
        materials: nil,
        quizzes: nil
    )
}
