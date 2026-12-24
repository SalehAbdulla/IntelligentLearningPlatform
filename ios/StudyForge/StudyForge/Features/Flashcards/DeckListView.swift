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

    private let materialStore: any MaterialStore
    private let deckStore: any DeckStore
    private let router: AIRouter

    /// The student's saved B02 format preference, forwarded to the generator. Was never
    /// passed before — the generator used its `.visual` default whatever the profile said.
    private let learningStyle: LearningStyle

    /// The student's saved target grade from B03, forwarded into the generator's prompt.
    private let targetGrade: TargetGrade?

    init(
        materialStore: any MaterialStore,
        deckStore: any DeckStore,
        router: AIRouter,
        learningStyle: LearningStyle = .visual,
        targetGrade: TargetGrade? = nil
    ) {
        self.materialStore = materialStore
        self.deckStore = deckStore
        self.router = router
        self.learningStyle = learningStyle
        self.targetGrade = targetGrade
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
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isCreating = true } label: {
                    Label(L10n.deckNewDeck.string, systemImage: "plus")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.borderedProminent)
                .tint(ColorTokens.primary)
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
                router: router,
                learningStyle: learningStyle,
                targetGrade: targetGrade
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

            ForEach(viewModel.decks) { deck in
                NavigationLink {
                    DeckDetailView(deckId: deck.id, store: deckStore)
                } label: {
                    row(deck)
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
        .refreshable { await viewModel.load() }
    }

    private func row(_ deck: Deck) -> some View {
        let due = deck.dueCount()
        let studied = DeckListViewModel.studiedFraction(deck)
        return HStack(spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(deck.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)

                Text(FlashcardCopy.cardCount(deck.cards.count))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.s2) {
                        dueBadge(due)
                        lastReviewed(deck)
                    }
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        dueBadge(due)
                        lastReviewed(deck)
                    }
                }
            }

            Spacer(minLength: Spacing.s2)

            ZStack {
                Circle()
                    .stroke(ColorTokens.outline, lineWidth: 4)
                Circle()
                    .trim(from: 0, to: studied)
                    .stroke(ColorTokens.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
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
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: Radius.l, bottomLeadingRadius: Radius.l)
                .fill(due > 0 ? ColorTokens.primary : ColorTokens.outline)
                .frame(width: 4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(ColorTokens.outline)
        )
        .accessibilityElement(children: .combine)
        .accessibilityValue(FlashcardCopy.studied(studied))
    }

    private func dueBadge(_ due: Int) -> some View {
        Text(FlashcardCopy.due(due))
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
