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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false
    @State private var editingCard: Flashcard?
    @State private var pendingCardDeletion: Flashcard?
    @State private var sourceCard: Flashcard?

    private let store: any DeckStore
    private let materialStore: any MaterialStore

    init(deckId: String, store: any DeckStore, materialStore: any MaterialStore) {
        self.store = store
        self.materialStore = materialStore
        _viewModel = State(initialValue: DeckDetailViewModel(deckId: deckId, store: store, materials: materialStore))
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
                FlashcardReviewView(deck: deck, store: store, materialStore: materialStore)
            }
        }
        .sheet(item: $editingCard) { card in
            CardEditSheet(card: card) { front, back in
                Task { await viewModel.updateCard(id: card.id, front: front, back: back) }
            }
        }
        .sheet(item: $sourceCard) { card in
            if let source = viewModel.sources[card.id] {
                FlashcardSourceSheet(card: card, source: source)
            }
        }
        .confirmationDialog(
            FlashcardCopy.deleteCardTitle,
            isPresented: isConfirmingCardDeletion,
            titleVisibility: .visible,
            presenting: pendingCardDeletion
        ) { card in
            Button(FlashcardCopy.deleteCardConfirm, role: .destructive) {
                Task { await viewModel.deleteCard(id: card.id) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: { _ in
            Text(FlashcardCopy.deleteCardMessage)
        }
        .task { await viewModel.load() }
        .task(id: viewModel.cards) { await viewModel.loadSources() }
    }

    private var isConfirmingCardDeletion: Binding<Bool> {
        Binding(
            get: { pendingCardDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    pendingCardDeletion = nil
                }
            }
        )
    }

    private func content(_ deck: Deck) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                Text(FlashcardCopy.cardCount(deck.cards.count))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(.bottom, -Spacing.s3)

                counters

                if let error = viewModel.actionError {
                    SFErrorBanner(error: error, onRecover: { viewModel.dismissActionError() }, recoverTitle: L10n.commonDone.string)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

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
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.visibleCards.map(\.id))
            .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.actionError != nil)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private var counters: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.s2))
            : AnyLayout(HStackLayout(spacing: Spacing.s2))
        return layout {
            counter(viewModel.dueLabel, viewModel.dueCount, tint: ColorTokens.accent, valueColor: ColorTokens.accentText, systemImage: "clock.fill")
            counter(viewModel.newLabel, viewModel.newCount, tint: ColorTokens.primary, valueColor: ColorTokens.primary, systemImage: "sparkles")
            counter(viewModel.learningLabel, viewModel.learningCount, tint: ColorTokens.warning, valueColor: ColorTokens.warningText, systemImage: "arrow.triangle.2.circlepath")
            counter(viewModel.masteredLabel, viewModel.masteredCount, tint: ColorTokens.success, valueColor: ColorTokens.successText, systemImage: "star.fill")
        }
        .onAppear {
            withAnimation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion)) {
                hasAppeared = true
            }
        }
    }

    private func counter(_ label: String, _ value: Int, tint: Color, valueColor: Color, systemImage: String) -> some View {
        VStack(spacing: Spacing.s1) {
            Image(systemName: systemImage)
                .font(.sfCaption)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text("\(hasAppeared ? value : 0)")
                .font(.sfTitleS)
                .foregroundStyle(valueColor)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .padding(.vertical, Spacing.s2)
        .background(tint.opacity(0.12), in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(tint.opacity(0.45))
        )
        .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion), value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value)")
    }

    private var cardList: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.cardsHeading)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)

            SFSearchField(
                prompt: FlashcardCopy.cardSearchPrompt,
                clearLabel: FlashcardCopy.clearSearch,
                query: $viewModel.query
            )

            if viewModel.visibleCards.isEmpty {
                ContentUnavailableView.search(text: viewModel.query)
            }

            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(Array(viewModel.visibleCards.enumerated()), id: \.element.id) { index, card in
                    let isDue = card.sr.isDue()
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s3) {
                        Circle()
                            .fill(isDue ? ColorTokens.success : ColorTokens.outline)
                            .frame(width: 8, height: 8)
                            .shadow(color: isDue ? ColorTokens.success.opacity(0.7) : .clear, radius: 4)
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
                            if let source = viewModel.sources[card.id] {
                                FlashcardSourceChip(source: source) { sourceCard = card }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Menu {
                            Button {
                                editingCard = card
                            } label: {
                                Label(FlashcardCopy.editAction, systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                pendingCardDeletion = card
                            } label: {
                                Label(FlashcardCopy.deleteCardAction, systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.sfTitleS)
                                .foregroundStyle(ColorTokens.textSecondary)
                                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                                .contentShape(.rect)
                        }
                        .disabled(viewModel.isUpdating)
                        .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s3)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .overlay(alignment: .leading) {
                        UnevenRoundedRectangle(topLeadingRadius: Radius.m, bottomLeadingRadius: Radius.m)
                            .fill(isDue ? ColorTokens.success : ColorTokens.primary.opacity(0.5))
                            .frame(width: 4)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared || reduceMotion ? 0 : 14)
                    .animation(
                        Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                            .delay(reduceMotion ? 0 : Double(min(index, 12)) * 0.04),
                        value: hasAppeared
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(isDue ? FlashcardCopy.cardDue : FlashcardCopy.cardNotDue)
                    .accessibilityAction(named: FlashcardCopy.editAction) {
                        editingCard = card
                    }
                    .accessibilityAction(named: FlashcardCopy.deleteCardAction) {
                        pendingCardDeletion = card
                    }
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
            ]),
            materialStore: InMemoryMaterialStore(seededWith: Material.samples)
        )
    }
}
