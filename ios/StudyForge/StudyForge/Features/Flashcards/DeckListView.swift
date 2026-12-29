//
//  DeckListView.swift
//  StudyForge
//
//  E01, `42_Decks_List_{M2}` (docs/03 §E, P0). Every deck the student has built, with the four
//  states designed rather than improvised.
//

import SwiftUI

struct DeckListView: View {

    @State private var viewModel: DeckListViewModel
    @State private var isCreating = false
    @State private var pendingDeletion: Deck?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    private let materialStore: any MaterialStore
    private let deckStore: any DeckStore
    private let router: AIRouter

    init(
        materialStore: any MaterialStore,
        deckStore: any DeckStore,
        router: AIRouter
    ) {
        self.materialStore = materialStore
        self.deckStore = deckStore
        self.router = router
        _viewModel = State(initialValue: DeckListViewModel(store: deckStore))
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.decks.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                deckList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isCreating = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(L10n.deckNewDeck.string)
            }
        }
        .sheet(isPresented: $isCreating, onDismiss: {
            Task { await viewModel.load() }
        }) {
            FlashcardGenerateView(
                initialMaterial: nil,
                materialStore: materialStore,
                deckStore: deckStore,
                router: router
            )
        }
        .confirmationDialog(
            FlashcardCopy.deleteTitle(pendingDeletion?.title ?? ""),
            isPresented: isConfirmingDeletion,
            titleVisibility: .visible,
            presenting: pendingDeletion
        ) { deck in
            Button(FlashcardCopy.deleteConfirm, role: .destructive) {
                Task { await viewModel.delete(deck) }
            }
            Button(L10n.commonCancel.string, role: .cancel) {}
        } message: { _ in
            Text(FlashcardCopy.deleteMessage)
        }
        .task { await viewModel.load() }
    }

    private var isConfirmingDeletion: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    pendingDeletion = nil
                }
            }
        )
    }

    private var deckList: some View {
        List {
            if let error = viewModel.deletionError {
                SFErrorBanner(error: error, onRecover: { viewModel.dismissDeletionError() }, recoverTitle: L10n.commonDone.string)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            ForEach(Array(viewModel.visibleDecks.enumerated()), id: \.element.id) { index, deck in
                NavigationLink {
                    DeckDetailView(deckId: deck.id, store: deckStore, materialStore: materialStore)
                } label: {
                    row(deck)
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared || reduceMotion ? 0 : 16)
                        .animation(
                            Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                                .delay(reduceMotion ? 0 : Double(min(index, 10)) * 0.05),
                            value: hasAppeared
                        )
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: Spacing.s1, leading: Layout.screenMargin, bottom: Spacing.s1, trailing: Layout.screenMargin))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        pendingDeletion = deck
                    } label: {
                        Label(FlashcardCopy.deleteAction, systemImage: "trash")
                    }
                }
                .accessibilityAction(named: FlashcardCopy.deleteAction) {
                    pendingDeletion = deck
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .overlay {
            if viewModel.visibleDecks.isEmpty {
                ContentUnavailableView.search(text: viewModel.query)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            SFSearchField(
                prompt: FlashcardCopy.deckSearchPrompt,
                clearLabel: FlashcardCopy.clearSearch,
                query: $viewModel.query
            )
            .padding(.horizontal, Layout.screenMargin)
            .padding(.vertical, Spacing.s2)
            .background(ColorTokens.surface)
        }
        .refreshable { await viewModel.load() }
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.visibleDecks.map(\.id))
        .onAppear {
            hasAppeared = true
        }
    }

    private func row(_ deck: Deck) -> some View {
        let due = deck.dueCount()
        let studied = DeckListViewModel.studiedFraction(deck)
        let tint = ColorTokens.Subject.color(for: deck.id)
        return HStack(spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(deck.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                Text(FlashcardCopy.cardCount(deck.cards.count))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                let meta = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.s1))
                    : AnyLayout(HStackLayout(spacing: Spacing.s2))
                meta {
                    dueBadge(due)
                    lastReviewed(deck)
                }
            }

            Spacer(minLength: Spacing.s2)

            ZStack {
                Circle()
                    .fill(tint.opacity(0.12))
                Circle()
                    .stroke(tint.opacity(0.25), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: hasAppeared ? studied : 0)
                    .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(
                        Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.2),
                        value: hasAppeared
                    )
                    .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion), value: studied)
                Text(studied.formatted(.percent.precision(.fractionLength(0))))
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            .frame(width: 52, height: 52)
            .accessibilityHidden(true)
        }
        .padding(.vertical, Spacing.s3)
        .padding(.leading, Spacing.s4)
        .padding(.trailing, Spacing.s3)
        .background {
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(ColorTokens.surfaceVariant)
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [tint.opacity(0.14), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        }
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: Radius.l, bottomLeadingRadius: Radius.l)
                .fill(tint)
                .frame(width: 5)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(due > 0 ? tint.opacity(0.5) : ColorTokens.outline)
        )
        .accessibilityElement(children: .combine)
        .accessibilityValue(FlashcardCopy.studied(studied))
    }

    private func dueBadge(_ due: Int) -> some View {
        Label(FlashcardCopy.due(due), systemImage: due > 0 ? "flame.fill" : "checkmark")
            .labelStyle(.titleAndIcon)
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(due > 0 ? ColorTokens.onAccent : ColorTokens.textSecondary)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, 2)
            .background(due > 0 ? ColorTokens.warning : ColorTokens.surface, in: .capsule)
    }

    private func lastReviewed(_ deck: Deck) -> some View {
        Text(FlashcardCopy.lastReviewed(deck))
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.textSecondary)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("E01 Decks: empty") {
    NavigationStack {
        DeckListView(
            materialStore: InMemoryMaterialStore(seededWith: Material.samples),
            deckStore: InMemoryDeckStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
    }
}
