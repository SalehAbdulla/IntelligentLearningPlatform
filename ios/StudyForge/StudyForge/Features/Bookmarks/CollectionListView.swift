//
//  CollectionListView.swift
//  StudyForge
//
//  I15 + I18, `95_Bookmarks_Collections_{M4}` and `98_Bookmarks_EmptyState_{M4}`
//  (docs/03 §I, P0/P1). The student's bookmark collections, each card carrying an item count and
//  an offline badge, over a create sheet and a designed empty state.
//

import SwiftUI

// MARK: - Layout

/// Feature-local layout constants for the bookmark screens.
///
/// THE BOTTOM CLEARANCE CONSTANT
/// The custom tab bar (`SFTabBar`, mounted with `.safeAreaInset(edge: .bottom)` in
/// `SignedInShellView`) floats over pushed content and covers the last rows of a scroll view. There is
/// NO shared tab-bar-height / bottom-inset constant anywhere in the repository, so this is a
/// FEATURE-LOCAL stand-in. It should become a `Layout` token so no screen has to carry its own number.
enum BookmarkLayout {

    /// Trailing clearance so the last row of a bookmark scroll view clears the floating tab bar.
    static let tabBarClearance: CGFloat = 88

    /// The tinted icon tile at the leading edge of a collection row (the design's 36–44 pt band).
    static let collectionTile: CGFloat = Spacing.s10
}

/// The trailing spacer that clears the floating tab bar. Placed as the last element inside a scroll
/// view's content, so the last real row can scroll fully above the bar.
struct BookmarkBottomClearance: View {

    var body: some View {
        Color.clear
            .frame(height: BookmarkLayout.tabBarClearance)
            .accessibilityHidden(true)
    }
}

// Accessibility: the create button is named, the empty state is one statement, and each collection is a
// navigation link that reads its name, item count and offline badge together.

struct CollectionListView: View {

    @State private var viewModel: CollectionListViewModel
    @State private var isCreating = false

    private let store: any BookmarkStore

    // Held only so the empty state's "Browse your library" CTA can push the library. Defaulted, so
    // a preview needs nothing but the bookmark store, the same reason the library itself takes
    // stores rather than a container.
    private let materials: any MaterialStore

    /// Held for the same reason as `materials`: the library it pushes needs somewhere to send an
    /// imported file (D29), and defaulting it keeps every preview working.
    private let media: any MediaStorageService

    private let summaries: any SummaryStore
    private let decks: any DeckStore

    /// R2 — the quiz store, OPTIONAL so a call site that has none still compiles and the screen
    /// simply cannot open quiz bookmarks (the friendly state shows instead).
    private let quizzes: (any QuizStore)?

    private let router: AIRouter

    /// R2 — the destination a row tap resolved, presented as a sheet. `nil` when nothing is open.
    @State private var openedDestination: BookmarkDestination?

    init(
        store: any BookmarkStore,
        materials: any MaterialStore = InMemoryMaterialStore(),
        media: any MediaStorageService = InMemoryMediaStorageService(),
        summaries: any SummaryStore = InMemorySummaryStore(),
        decks: any DeckStore = InMemoryDeckStore(),
        quizzes: (any QuizStore)? = nil,
        router: AIRouter = AIRouter.standard(governor: AICostGovernor())
    ) {
        self.store = store
        self.materials = materials
        self.media = media
        self.summaries = summaries
        self.decks = decks
        self.quizzes = quizzes
        self.router = router
        _viewModel = State(initialValue: CollectionListViewModel(store: store))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.isEmpty {
                emptyState
            } else {
                collectionList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isCreating = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(viewModel.newCollectionTitle)
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
        .sheet(item: $openedDestination) { destination in
            BookmarkDestinationView(
                destination: destination,
                decks: decks,
                materials: materials,
                quizzes: quizzes
            )
        }
        .task { await viewModel.load() }
    }

    private var collectionList: some View {
        List {
            ForEach(viewModel.collections) { collection in
                NavigationLink {
                    CollectionDetailView(
                        collectionId: collection.id,
                        store: store,
                        destinations: OpenableBookmarkDestinationProvider(decks: decks, quizzes: quizzes),
                        onOpen: { openedDestination = $0 },
                        exists: StoreBackedBookmarkExistenceChecker(decks: decks, quizzes: quizzes),
                        decks: decks,
                        quizzes: quizzes,
                        summaries: summaries,
                        materials: materials
                    )
                } label: {
                    row(collection)
                }
            }

            // Lets the last collection scroll fully clear of the floating tab bar.
            BookmarkBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func row(_ collection: BookmarkCollection) -> some View {
        HStack(spacing: Spacing.s3) {
            // The collection's own icon on a tinted tile — the mark the create sheet chose, so a
            // collection is recognisable at a glance and the row matches its detail header.
            Image(systemName: BookmarkIcon.named(collection.iconName).symbolName)
                .font(.sfSubhead)
                .foregroundStyle(BookmarkColor.named(collection.colorName).color)
                .frame(width: BookmarkLayout.collectionTile, height: BookmarkLayout.collectionTile)
                .background(
                    BookmarkColor.named(collection.colorName).color.opacity(0.18),
                    in: .rect(cornerRadius: Radius.m)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(collection.name)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(viewModel.itemCount(collection))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            Spacer(minLength: Spacing.s2)

            // The badge is earned, not decorative: it appears only when something here is saved
            // for offline use, so it never lies about the offline-first story I18 tells.
            if collection.hasOffline {
                SFBadge(
                    title: viewModel.offlineBadgeTitle,
                    systemImage: "arrow.down.circle.fill",
                    tint: ColorTokens.onPrimaryContainer,
                    emphasis: .container
                )
            }
        }
        .padding(.vertical, Spacing.s2)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                Task { await viewModel.delete(collection) }
            } label: {
                Label(L10n.commonDelete.string, systemImage: "trash")
            }
        }
    }

    // MARK: Empty state (I18)

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(viewModel.offlineNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                MaterialLibraryView(
                    store: materials,
                    media: media,
                    summaryStore: summaries,
                    deckStore: decks,
                    router: router,
                    bookmarkStore: store
                )
            } label: {
                Text(viewModel.browseLibraryTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .contain)
    }

    // MARK: Create (I15)

    private var createSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        label: viewModel.nameLabel,
                        text: $viewModel.name,
                        placeholder: viewModel.namePlaceholder,
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        onSubmit: { Task { await create() } }
                    )

                    BookmarkColourPicker(label: viewModel.colourLabel, selection: $viewModel.newCollectionColor)
                    BookmarkIconPicker(label: viewModel.iconLabel, selection: $viewModel.newCollectionIcon)

                    SFPrimaryButton(
                        title: viewModel.createTitle,
                        isLoading: viewModel.isCreating,
                        isEnabled: !viewModel.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                        action: { Task { await create() } },
                        loadingTitle: viewModel.creatingTitle
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.newCollectionTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isCreating = false }
                }
            }
        }
    }

    private func create() async {
        await viewModel.create()
        if viewModel.error == nil { isCreating = false }
    }
}

// MARK: - Previews

#Preview("I15 Collections: with collections") {
    NavigationStack {
        CollectionListView(store: InMemoryBookmarkStore(seededWith: [
            BookmarkCollection(
                name: "Exam revision",
                bookmarks: [
                    Bookmark(kind: .material, referenceId: "m1", title: "Lecture 4: Normalisation", savedOffline: true),
                    Bookmark(kind: .deck, referenceId: "d1", title: "Normalisation cards"),
                ]
            ),
        ]))
    }
}

#Preview("I18 Collections: empty") {
    NavigationStack {
        CollectionListView(store: InMemoryBookmarkStore())
    }
}