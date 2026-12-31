//
//  CollectionDetailView.swift
//  StudyForge
//
//  I16, `96_Bookmark_Collection_Detail_{M4}` (docs/03 §I, P0). The bookmarks in one collection,
//  each with a source-type icon and saved date, under swipe actions (remove / move) and a
//  select-and-share toolbar mode.
//

import SwiftUI

// Accessibility: each bookmark row hides its source glyph and reads its title and saved date together; in
// select-and-share mode the row is a toggle that announces whether it is chosen. The move sheet offers a
// labelled button per destination.

struct CollectionDetailView: View {

    @State private var viewModel: CollectionDetailViewModel

    /// Select-and-share mode. Off by default so a row tap is inert rather than silently selecting.
    @State private var isSelecting = false
    @State private var selection: Set<String> = []

    /// The bookmark being moved, which drives the move sheet.
    @State private var movingBookmark: Bookmark?

    /// The kind filter. `nil` shows every bookmark in the collection. Held here, not in the view
    /// model, because it is presentation state over the already-loaded list.
    @State private var kindFilter: BookmarkKind?

    /// R4c — whether the Edit-appearance sheet is up, and the two draft values it edits.
    @State private var isEditingAppearance = false
    @State private var appearanceColor: BookmarkColor = .default
    @State private var appearanceIcon: BookmarkIcon = .default
    @State private var isAddingFolder = false

    /// Presents a resolved destination. `nil` means this build has no integrator yet, and a tap
    /// then falls back to the friendly unopenable state rather than doing nothing visible. The
    /// screens that live in other lanes — the material viewer, deck detail, summary and quiz —
    /// supply this one closure; F10 never reaches into their files.
    private let onOpen: (@MainActor (BookmarkDestination) -> Void)?

    /// The stores the Add item sheet reads from. Defaulted, so a preview needs only the bookmark store.
    private let decks: any DeckStore
    private let quizzes: (any QuizStore)?
    private let summaries: any SummaryStore
    private let materials: any MaterialStore

    init(
        collectionId: String,
        store: any BookmarkStore,
        destinations: any BookmarkDestinationProviding = UnavailableBookmarkDestinationProvider(),
        onOpen: (@MainActor (BookmarkDestination) -> Void)? = nil,
        exists: (any BookmarkExistenceChecking)? = nil,
        decks: any DeckStore = InMemoryDeckStore(),
        quizzes: (any QuizStore)? = nil,
        summaries: any SummaryStore = InMemorySummaryStore(),
        materials: any MaterialStore = InMemoryMaterialStore()
    ) {
        self.onOpen = onOpen
        self.decks = decks
        self.quizzes = quizzes
        self.summaries = summaries
        self.materials = materials
        _viewModel = State(initialValue: CollectionDetailViewModel(
            collectionId: collectionId,
            store: store,
            destinations: destinations,
            exists: exists
        ))
    }

    private var selectedBookmarks: [Bookmark] {
        viewModel.bookmarks.filter { selection.contains($0.id) }
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if let collection = viewModel.collection {
                content(collection)
            } else {
                // Draws something while idle, so the .task below can fire and start the load.
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.collection?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // R4c — Edit appearance is a write to the collection's look, offered unless selecting.
            if !isSelecting {
                ToolbarItem(placement: .primaryAction) {
                    Button { beginEditingAppearance() } label: {
                        Image(systemName: "paintpalette")
                    }
                    .accessibilityLabel(viewModel.appearanceEditTitle)
                }
            }

            if !isSelecting {
                ToolbarItem(placement: .primaryAction) {
                    Button { isAddingFolder = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(String(localized: "Add item"))
                }
            }

            if !viewModel.bookmarks.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(isSelecting ? L10n.commonDone.string : viewModel.selectTitle) {
                        isSelecting.toggle()
                        selection.removeAll()
                    }
                }
            }
            if isSelecting && !selection.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: viewModel.shareText(for: selectedBookmarks)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(viewModel.shareTitle)
                }
            }
        }
        .task { await viewModel.load() }
        .sheet(item: $movingBookmark) { bookmark in moveSheet(bookmark) }
        .sheet(isPresented: $isEditingAppearance) { appearanceSheet }
        .sheet(isPresented: $isAddingFolder) {
            AddItemToCollectionSheet(
                decks: decks,
                quizzes: quizzes,
                summaries: summaries,
                materials: materials,
                folders: FileFolderStore(),
                alreadyAdded: Set(viewModel.bookmarks.map { "\($0.kind.rawValue):\($0.referenceId)" })
            ) { kind, referenceId, title in
                await viewModel.addItem(kind: kind, referenceId: referenceId, title: title)
            }
        }
        .alert(viewModel.unavailableTitle, isPresented: isShowingUnavailable) {
            Button(L10n.commonDone.string, role: .cancel) { viewModel.dismissUnavailable() }
        } message: {
            Text(viewModel.unavailableBody)
        }
    }

    /// Binds the alert to the view model's "could not open" state, so the view model stays a plain
    /// observable rather than a `Binding` source.
    private var isShowingUnavailable: Binding<Bool> {
        Binding(
            get: { viewModel.unavailableBookmarkTitle != nil },
            set: { if !$0 { viewModel.dismissUnavailable() } }
        )
    }

    private func content(_ collection: BookmarkCollection) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                // R3 — a one-time note when a load pruned bookmarks whose source is definitely gone.
                if let note = viewModel.prunedNote {
                    Text(note)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .combine)
                }

                HStack(spacing: Spacing.s3) {
                    // The collection's own icon on a tinted 52 pt tile, so the detail screen reads as
                    // the same object as its list row.
                    Image(systemName: BookmarkIcon.named(collection.iconName).symbolName)
                        .font(.sfTitleM)
                        .foregroundStyle(BookmarkColor.named(collection.colorName).color)
                        .frame(width: 52, height: 52)
                        .background(
                            BookmarkColor.named(collection.colorName).color.opacity(0.18),
                            in: .rect(cornerRadius: Radius.l)
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(collection.name)
                            .font(.sfTitleS)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("\(viewModel.itemCountTitle(collection.bookmarks.count)) · \(viewModel.offlineCountTitle(collection.offlineCount))")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        // R6 — the honest line: offline saves the LIST only, not the item's contents.
                        if collection.hasOffline {
                            Text(viewModel.offlineStorageNote)
                                .font(.sfCaption)
                                .foregroundStyle(ColorTokens.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Spacer(minLength: Spacing.s2)

                    if collection.hasOffline {
                        SFBadge(
                            title: viewModel.offlineBadgeTitle,
                            systemImage: "arrow.down.circle.fill",
                            tint: ColorTokens.onPrimaryContainer,
                            emphasis: .container
                        )
                    }
                }

                // The kind filter: one row of chips, horizontally scrollable so it never clips — at the
                // default size or at accessibility sizes.
                if !viewModel.bookmarks.isEmpty {
                    kindFilterRow
                }

                if visibleBookmarks.isEmpty {
                    emptyState
                } else {
                    ForEach(visibleBookmarks) { bookmark in
                        bookmarkRow(bookmark)
                    }
                }

                // Lets the last bookmark scroll fully clear of the floating tab bar.
                BookmarkBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The bookmarks the current kind filter leaves visible.
    private var visibleBookmarks: [Bookmark] {
        guard let kindFilter else { return viewModel.bookmarks }
        return viewModel.bookmarks.filter { $0.kind == kindFilter }
    }

    /// The kinds that actually appear, so the filter never offers an empty chip.
    private var kindsPresent: [BookmarkKind] {
        BookmarkKind.allCases.filter { kind in
            viewModel.bookmarks.contains { $0.kind == kind }
        }
    }

    /// One row of kind chips over the collection: an "All" chip plus a chip per kind present. It
    /// scrolls horizontally rather than wrapping, so the row is always a single line and never clips.
    private var kindFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s2) {
                SFChoiceChip(title: BookmarkCopy.filterAll, isSelected: kindFilter == nil) {
                    kindFilter = nil
                }
                ForEach(kindsPresent) { kind in
                    SFChoiceChip(
                        title: BookmarkCopy.kindTitle(kind),
                        isSelected: kindFilter == kind
                    ) {
                        kindFilter = kind
                    }
                }
            }
            .padding(.vertical, Spacing.s1)
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func bookmarkRow(_ bookmark: Bookmark) -> some View {
        if isSelecting {
            Button { toggleSelection(bookmark) } label: {
                rowContent(bookmark)
            }
            .buttonStyle(.plain)
            // In select-and-share mode the row is a toggle, so it has to say whether it is chosen; the
            // checkmark that shows it on screen is decorative and hidden.
            .accessibilityAddTraits(selection.contains(bookmark.id) ? .isSelected : [])
        } else {
            Button {
                open(bookmark)
            } label: {
                rowContent(bookmark)
            }
            .buttonStyle(.plain)
            .swipeActions(edge: .trailing) {
                Button(role: .destructive) {
                    Task { await viewModel.remove(bookmark) }
                } label: {
                    Label(viewModel.removeTitle, systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading) {
                // R6 — the offline toggle. It keeps the LIST entry on the device; the item's own
                // contents are not downloaded, and the header says so.
                Button {
                    Task { await viewModel.setOffline(bookmark, to: !bookmark.savedOffline) }
                } label: {
                    Label(viewModel.offlineToggleTitle, systemImage: "arrow.down.circle")
                }
                .tint(ColorTokens.successText)

                Button {
                    movingBookmark = bookmark
                    Task { await viewModel.loadMoveTargets() }
                } label: {
                    Label(viewModel.moveTitle, systemImage: "folder")
                }
                .tint(ColorTokens.primary)
            }
        }
    }

    /// Opens one bookmark: resolve what it points at, then either hand the destination to the
    /// injected presenter or show the friendly state. Never crashes on a missing artefact.
    private func open(_ bookmark: Bookmark) {
        Task {
            if let destination = await viewModel.destination(for: bookmark),
               destination.isOpenable,
               let onOpen {
                onOpen(destination)
                return
            }
            // The artefact is gone, this build cannot present that kind, or no presenter is wired:
            // all three are the honest "cannot open this" state rather than a dead tap.
            viewModel.noteUnavailable(bookmark)
        }
    }

    private func rowContent(_ bookmark: Bookmark) -> some View {
        HStack(spacing: Spacing.s3) {
            // In selection mode the leading glyph becomes the checkmark; otherwise it is the
            // source-type icon I16 lists. One slot, so the row does not jump when mode changes.
            Image(systemName: isSelecting
                  ? (selection.contains(bookmark.id) ? "checkmark.circle.fill" : "circle")
                  : bookmark.kind.symbolName)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Spacing.s6, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(bookmark.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(BookmarkCopy.kindTitle(bookmark.kind)) · \(viewModel.savedOnTitle(bookmark.savedAt))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: Spacing.s2)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    private func toggleSelection(_ bookmark: Bookmark) {
        if selection.contains(bookmark.id) {
            selection.remove(bookmark.id)
        } else {
            selection.insert(bookmark.id)
        }
    }

    // MARK: Empty state (R1)

    /// A tidy empty state for a collection with no items — an icon, a short title and one helpful
    /// line, so the screen is never blank.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Image(systemName: "bookmark")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.s6)
        .accessibilityElement(children: .combine)
    }

    // MARK: Edit appearance (R4c)

    /// The appearance sheet: the SAME pickers the create sheet draws, so a collection's look is
    /// chosen the one way on both screens.
    private var appearanceSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    BookmarkColourPicker(label: viewModel.colourLabel, selection: $appearanceColor)
                    BookmarkIconPicker(label: viewModel.iconLabel, selection: $appearanceIcon)

                    SFPrimaryButton(title: L10n.commonDone.string) {
                        Task { await saveAppearance() }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.appearanceEditTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { isEditingAppearance = false }
                }
            }
        }
    }

    /// Seeds the draft from the collection as it is NOW, so the sheet opens on the current look.
    private func beginEditingAppearance() {
        guard let collection = viewModel.collection else { return }
        appearanceColor = BookmarkColor.named(collection.colorName)
        appearanceIcon = BookmarkIcon.named(collection.iconName)
        isEditingAppearance = true
    }

    private func saveAppearance() async {
        await viewModel.setAppearance(color: appearanceColor, icon: appearanceIcon)
        guard viewModel.error == nil else { return }
        isEditingAppearance = false
    }

    // MARK: Move sheet

    private func moveSheet(_ bookmark: Bookmark) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    if viewModel.moveTargets.isEmpty {
                        Text(viewModel.noMoveTargetsTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                    } else {
                        ForEach(viewModel.moveTargets) { target in
                            Button {
                                Task { await viewModel.move(bookmark, to: target.id) }
                                movingBookmark = nil
                            } label: {
                                HStack(spacing: Spacing.s3) {
                                    Image(systemName: "folder")
                                        .font(.sfBody)
                                        .foregroundStyle(ColorTokens.primary)
                                    Text(target.name)
                                        .font(.sfBodyEmph)
                                        .foregroundStyle(ColorTokens.textPrimary)
                                        .lineLimit(2)
                                    Spacer(minLength: 0)
                                }
                                .padding(Spacing.s3)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.moveSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { movingBookmark = nil }
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("I16 Collection detail") {
    NavigationStack {
        CollectionDetailView(
            collectionId: "preview",
            store: InMemoryBookmarkStore(seededWith: [
                BookmarkCollection(
                    id: "preview",
                    name: "Exam revision",
                    bookmarks: [
                        Bookmark(kind: .material, referenceId: "m1", title: "Lecture 4: Normalisation", savedOffline: true),
                        Bookmark(kind: .summary, referenceId: "s1", title: "Big-O summary"),
                        Bookmark(kind: .quiz, referenceId: "q1", title: "Databases quiz"),
                    ]
                ),
            ])
        )
    }
}
