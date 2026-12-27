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

    /// Presents a resolved destination. `nil` means this build has no integrator yet, and a tap
    /// then falls back to the friendly unopenable state rather than doing nothing visible. The
    /// screens that live in other lanes — the material viewer, deck detail, summary and quiz —
    /// supply this one closure; F10 never reaches into their files.
    private let onOpen: (@MainActor (BookmarkDestination) -> Void)?

    init(
        collectionId: String,
        store: any BookmarkStore,
        destinations: any BookmarkDestinationProviding = UnavailableBookmarkDestinationProvider(),
        onOpen: (@MainActor (BookmarkDestination) -> Void)? = nil
    ) {
        self.onOpen = onOpen
        _viewModel = State(initialValue: CollectionDetailViewModel(
            collectionId: collectionId,
            store: store,
            destinations: destinations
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
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.collection?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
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
                HStack(spacing: Spacing.s3) {
                    Text("\(viewModel.itemCountTitle(collection.bookmarks.count)) · \(viewModel.offlineCountTitle(collection.offlineCount))")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    if collection.hasOffline {
                        SFBadge(
                            title: viewModel.offlineBadgeTitle,
                            systemImage: "arrow.down.circle.fill",
                            tint: ColorTokens.onPrimaryContainer,
                            emphasis: .container
                        )
                    }
                }

                if viewModel.bookmarks.isEmpty {
                    Text(viewModel.noItemsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    ForEach(viewModel.bookmarks) { bookmark in
                        bookmarkRow(bookmark)
                    }
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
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
            if let destination = await viewModel.destination(for: bookmark), let onOpen {
                onOpen(destination)
                return
            }
            // Either the artefact is gone, or no presenter is wired in this build: both are the
            // honest "cannot open this" state rather than a dead tap.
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
                    .lineLimit(2)

                Text(viewModel.savedOnTitle(bookmark.savedAt))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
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