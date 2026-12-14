//
//  DeckDetailView.swift
//  StudyForge
//
//  E04 — `45_Deck_Detail_{M2}` (docs/03 §E, P0). One deck's counters and cards, with the "Study
//  now" entry into the review session.
//

import SwiftUI

struct DeckDetailView: View {

    @State private var viewModel: DeckDetailViewModel
    @State private var isStudying = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let store: any DeckStore

    init(deckId: String, store: any DeckStore) {
        self.store = store
        _viewModel = State(initialValue: DeckDetailViewModel(deckId: deckId, store: store))
    }

    var body: some View {
        // Every state draws a view. A `Group` with no child applies none of its modifiers, so
        // before this switch covered `.idle` the screen rendered nothing, its `.task` never ran,
        // and the push landed on a black page that never loaded.
        ZStack {
            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let error):
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            case .empty:
                Text(FlashcardCopy.deckMissing)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            case .loaded(let deck):
                content(deck)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.deck?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isStudying, onDismiss: {
            Task { await viewModel.load() }
        }) {
            if let deck = viewModel.deck {
                FlashcardReviewView(deck: deck, store: store)
            }
        }
        .task { await viewModel.load() }
    }

    private func content(_ deck: Deck) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                Text(FlashcardCopy.cardCount(deck.cards.count))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(.bottom, -Spacing.s3)

                counters

                SFPrimaryButton(
                    title: viewModel.studyNowTitle,
                    isEnabled: !deck.cards.isEmpty,
                    action: { isStudying = true }
                )

                if deck.cards.isEmpty {
                    Text(L10n.deckEmptyBody.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    cardList
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var counters: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.s2))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            counter(viewModel.dueLabel, viewModel.dueCount)
            counter(viewModel.newLabel, viewModel.newCount)
            counter(viewModel.learningLabel, viewModel.learningCount)
            counter(viewModel.masteredLabel, viewModel.masteredCount)
        }
    }

    private func counter(_ label: String, _ value: Int) -> some View {
        VStack(spacing: Spacing.s1) {
            Text("\(value)")
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .padding(.vertical, Spacing.s2)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
        .accessibilityElement(children: .combine)
    }

    private var cardList: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.cardsHeading)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(viewModel.cards) { card in
                    let isDue = card.sr.isDue()
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                        Circle()
                            .fill(isDue ? ColorTokens.success : ColorTokens.outline)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(card.front)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(card.back)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textSecondary)
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s3)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(isDue ? FlashcardCopy.cardDue : FlashcardCopy.cardNotDue)
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("E04 Deck detail") {
    NavigationStack {
        DeckDetailView(
            deckId: "preview",
            store: InMemoryDeckStore(seededWith: [
                Deck(
                    id: "preview",
                    title: "Normalisation",
                    cards: [
                        Flashcard(front: "What is 3NF?", back: "No transitive dependencies.",
                                  provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)),
                        Flashcard(front: "What is 1NF?", back: "Atomic values.",
                                  provenance: AIProvenance(materialId: "m", pageNumbers: [1], confidence: .high)),
                    ]
                )
            ])
        )
    }
}
