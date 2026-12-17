//
//  MaterialLibraryView.swift
//  StudyForge
//
//  C08, `31_Library_Materials_List_{M1}` (docs/03 §C, P0). Everything the student has brought
//  in, searchable, with the four states designed rather than improvised.
//
//  WHY IT TAKES A STORE RATHER THAN THE CONTAINER
//  ---------------------------------------------
//  It needs materials and nothing else, so it asks for materials and nothing else. That also lets
//  a preview hand it a seeded `InMemoryMaterialStore` and show a populated library without
//  fabricating a whole signed-in app.
//
//  WHERE THE FILES ARE
//  ------------------
//  Nowhere this screen can see. The store owns that (see `MaterialStore`), which is the point of
//  D24 in code: the screen is written as if the materials were simply there, because on-device is
//  where they are.
//
//  WHY IT ALSO CARRIES A BOOKMARK STORE
//  ------------------------------------
//  I17's save sheet is raised "from any screen", and the library is where a student is most likely
//  to want it, a material they imported is exactly what they bookmark. The store is OPTIONAL so
//  nothing else about the library changes when F10 is not wired: with no store the save action is
//  simply not offered, rather than shown inert.
//

import SwiftUI

// Accessibility: each material row is one element ("title, source"), with the source glyph hidden, so a
// VoiceOver pass reads statements rather than fragments. The summarise and make-cards buttons are named
// by the action they perform, not by their icon.

struct MaterialLibraryView: View {

    @State private var viewModel: MaterialLibraryViewModel
    @State private var isImporting = false

    /// The material the student chose to summarise (F03), presented as a sheet.
    @State private var summaryMaterial: Material?

    /// The material the student chose to turn into flashcards (F04), presented as a sheet.
    @State private var cardsMaterial: Material?

    /// The material the student chose to bookmark (F10), presented as the save sheet.
    @State private var saveMaterial: Material?

    /// The material C06's "Generate now" handed back after an import, shown as C11's action sheet.
    @State private var generateMaterial: Material?

    /// C09's filter sheet. The filter itself lives on the view model (it narrows the list), so
    /// this is only whether the sheet is up.
    @State private var isFiltering = false

    /// Kept because the import sheet needs it. The screen itself only ever asks the view model.
    private let store: any MaterialStore

    /// Where an imported file is sent (D29). Passed through to the import sheet, which is the only
    /// place that has the bytes.
    private let media: any MediaStorageService

    private let summaryStore: any SummaryStore
    private let deckStore: any DeckStore
    private let router: AIRouter
    private let learningStyle: LearningStyle

    /// F10's entry point, optional so the library is unchanged when bookmarks are not wired.
    private let bookmarkStore: (any BookmarkStore)?

    /// Folders (I01), groups (I08) and the quiz store groups need (I07).
    ///
    /// Optional for the same reason `bookmarkStore` is: the library must render identically when a
    /// feature is not wired, and a row that leads nowhere is worse than no row. `docs/03 §5` puts
    /// folders, bookmarks and groups INSIDE the Library tab, so this is where they are reached
    /// from now that Home's index is DEBUG-only.
    private let folderStore: (any FolderStore)?
    private let groupStore: (any GroupStore)?
    private let quizStore: (any QuizStore)?

    /// Who is signed in, passed to the folder and group screens that name a member.
    private let ownerName: String

    /// C08's cover store, kept so the import sheet can render a cover for what it imports.
    private let covers: (any MaterialCoverStore)?

    /// Recent searches, for M05's global search screen.
    ///
    /// Optional like the other stores: the search button appears only when every store the screen
    /// needs is wired, because a magnifier that opens an empty screen is worse than no magnifier.
    /// Search lives HERE rather than on Home: Home's index that used to carry it is gone, and
    /// "find something in my library" is a library question.
    private let recentSearches: (any RecentSearchStore)?

    /// Builds C01's Courses screen.
    ///
    /// A closure rather than the container: this view deliberately takes the stores it needs and
    /// nothing else, and widening it to `AppContainer` so one menu row could be built would undo
    /// that. `nil` simply omits the row, which is what a preview or a test gets.
    private let coursesDestination: (() -> AnyView)?

    /// Builds C10's material viewer for a row. Same reasoning as `coursesDestination`: the caller
    /// owns the container, so the row can open a screen that needs one without this view learning
    /// about it. `nil` leaves the rows without a reader, which is exactly what a preview gets.
    private let materialDestination: ((Material) -> AnyView)?

    /// Builds the "Generate now" destination C06's success state raises: C11's action sheet for
    /// the material that was just imported. Same closure rule as `materialDestination` — `nil`
    /// leaves the import success with `Done` alone, which is what a preview gets.
    private let generateDestination: ((Material) -> AnyView)?

    init(
        store: any MaterialStore,
        media: any MediaStorageService,
        summaryStore: any SummaryStore,
        deckStore: any DeckStore,
        router: AIRouter,
        learningStyle: LearningStyle = .visual,
        bookmarkStore: (any BookmarkStore)? = nil,
        folderStore: (any FolderStore)? = nil,
        groupStore: (any GroupStore)? = nil,
        quizStore: (any QuizStore)? = nil,
        recentSearches: (any RecentSearchStore)? = nil,
        coursesDestination: (() -> AnyView)? = nil,
        materialDestination: ((Material) -> AnyView)? = nil,
        generateDestination: ((Material) -> AnyView)? = nil,
        covers: (any MaterialCoverStore)? = nil,
        ownerName: String = ""
    ) {
        self.store = store
        self.media = media
        self.summaryStore = summaryStore
        self.deckStore = deckStore
        self.router = router
        self.learningStyle = learningStyle
        self.bookmarkStore = bookmarkStore
        self.folderStore = folderStore
        self.groupStore = groupStore
        self.quizStore = quizStore
        self.recentSearches = recentSearches
        self.coursesDestination = coursesDestination
        self.materialDestination = materialDestination
        self.generateDestination = generateDestination
        self.ownerName = ownerName
        self.covers = covers
        _viewModel = State(initialValue: MaterialLibraryViewModel(store: store, media: media, covers: covers))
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
                library
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPrompt))
        // Pull to refresh: the library is the one screen whose content changes from somewhere
        // else — a tutor publishes, another device uploads, a summary finishes generating. The
        // gesture is what a student reaches for before they reach for a reload button.
        .refreshable { await viewModel.load() }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                moreMenu
            }
            ToolbarItem(placement: .topBarTrailing) {
                searchButton
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isFiltering = true
                } label: {
                    Image(systemName: viewModel.hasActiveFilter
                        ? "line.3.horizontal.decrease.circle.fill"
                        : "line.3.horizontal.decrease.circle")
                }
                .accessibilityLabel(L10n.libraryFilter.string)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isImporting = true
                } label: {
                    Label(L10n.importTitle.string, systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isImporting) {
            ImportMaterialView(
                store: store,
                media: media,
                covers: covers,
                onImported: {
                    // Reloaded rather than appended: one path back from the store, so the new material
                    // is where it would be on the next launch too.
                    Task { await viewModel.load() }
                },
                // C06's "Generate now" hands the material back here; the sheet closes and C11's
                // action sheet opens for it. Only offered when a destination closure was wired.
                onGenerate: generateDestination == nil ? nil : { material in generateMaterial = material }
            )
        }
        .sheet(item: $generateMaterial) { material in
            if let generateDestination {
                generateDestination(material)
            }
        }
        .sheet(isPresented: $isFiltering) {
            MaterialFilterSheet(
                filter: $viewModel.filter,
                availableSources: viewModel.availableSources,
                availableTags: viewModel.availableTags
            )
        }
        .sheet(item: $summaryMaterial) { material in
            SummaryScreensView(
                material: material,
                router: router,
                store: summaryStore,
                learningStyle: learningStyle
            )
        }
        .sheet(item: $cardsMaterial) { material in
            FlashcardGenerateView(
                initialMaterial: material,
                materialStore: store,
                deckStore: deckStore,
                router: router,
                learningStyle: learningStyle
            )
        }
        .sheet(item: $saveMaterial) { material in
            if let bookmarkStore {
                // F10, the "save from any screen" entry point, raised here because the library is
                // where a material a student wants to keep is already in front of them.
                BookmarkSaveSheet(
                    store: bookmarkStore,
                    kind: .material,
                    referenceId: material.id,
                    itemTitle: material.title
                )
            }
        }
        .task { await viewModel.load() }
    }

    // MARK: Sections

    /// Global search (M05), beside the import button.
    ///
    /// Shown only when every store it reads is wired — the same rule as the overflow menu. This
    /// is where search lives now: Home's nine-row index that used to carry it is gone, and
    /// "find something in my library" is a library question, not a dashboard one.
    @ViewBuilder
    private var searchButton: some View {
        if let recentSearches, let folderStore, let bookmarkStore, let quizStore {
            NavigationLink {
                GlobalSearchView(
                    materials: store,
                    summaries: summaryStore,
                    decks: deckStore,
                    quizzes: quizStore,
                    folders: folderStore,
                    bookmarks: bookmarkStore,
                    recents: recentSearches
                )
            } label: {
                Image(systemName: "magnifyingglass")
            }
            .accessibilityLabel(L10n.searchTitle.string)
        }
    }

    /// Folders, bookmarks and groups.
    ///
    /// `docs/03 §5` files all three under the Library tab, and until they moved here they were rows
    /// on Home's index — which is DEBUG-only now (`SignedInHomeView`). Rendered only when a store
    /// is wired, so an unwired feature is absent rather than inert.
    @ViewBuilder
    private var moreMenu: some View {
        if folderStore != nil || bookmarkStore != nil || groupStore != nil {
            Menu {
                if let coursesDestination {
                    NavigationLink {
                        coursesDestination()
                    } label: {
                        Label(L10n.libraryCoursesTitle.string, systemImage: "books.vertical")
                    }
                }

                if let folderStore {
                    NavigationLink {
                        FolderListView(
                            store: folderStore,
                            materials: store,
                            ownerName: ownerName
                        )
                    } label: {
                        Label(L10n.folderTitle.string, systemImage: "folder")
                    }
                }

                if let bookmarkStore {
                    NavigationLink {
                        CollectionListView(
                            store: bookmarkStore,
                            materials: store,
                            media: media,
                            summaries: summaryStore,
                            decks: deckStore,
                            router: router
                        )
                    } label: {
                        Label(L10n.bookmarkTitle.string, systemImage: "bookmark")
                    }
                }

                if let groupStore, let quizStore {
                    NavigationLink {
                        GroupListView(
                            store: groupStore,
                            materials: store,
                            quizzes: quizStore,
                            me: ownerName
                        )
                    } label: {
                        Label(L10n.groupTitle.string, systemImage: "person.3")
                    }
                }
            } label: {
                Label(viewModel.moreTitle, systemImage: "ellipsis.circle")
            }
        }
    }

    private var library: some View {
        Group {
            if viewModel.hasNoMatches {
                // A search that finds nothing is a dead end unless it offers the way out. The
                // query is the only thing standing between the student and their library.
                VStack(spacing: Spacing.s4) {
                    notice(title: viewModel.noMatchesTitle, body: viewModel.noMatchesBody, systemImage: "magnifyingglass")

                    SFPrimaryButton(title: L10n.libraryClearSearch.string) {
                        viewModel.query = ""
                    }
                }
            } else {
                VStack(spacing: 0) {
                    sortBar

                    // C09's active-filter row, only when something is narrowing the list. A chip
                    // is the filter's name and tapping it clears that facet.
                    if viewModel.hasActiveFilter {
                        MaterialActiveFilters(
                            filter: viewModel.filter,
                            onClearSource: { viewModel.filter.source = nil },
                            onClearTag: { viewModel.filter.tag = nil }
                        )
                    }

                    List {
                        ForEach(viewModel.visibleMaterials) { material in
                            row(material)
                        }
                    }
                    .listStyle(.plain)
                    // The list draws on our surface, not the system one, so the screen does not
                    // change colour halfway down inside a form.
                    .scrollContentBackground(.hidden)
                    // ...and the ROWS carry a background of their own on this SDK, which
                    // `scrollContentBackground(.hidden)` does not touch: without clearing it the
                    // rows painted a black slab through the middle of a navy screen (seen on
                    // 15 Dec 2026). `.listRowBackground` per row is the only handle on it.
                    .environment(\.defaultMinListRowHeight, 0)
                }
            }
        }
    }

    /// C08's "Newest" control, at the trailing edge of the row the search field sits in.
    ///
    /// A `Menu`-styled `Picker` rather than a segmented control: two options do not need a
    /// full-width bar, and the printed frame's tab-like segment implies a much wider control than
    /// the words "Newest"/"Title" occupy. It carries `sortLabel` as its accessibility label,
    /// because a picker with no visible title otherwise announces only its current value.
    private var sortBar: some View {
        HStack(spacing: Spacing.s2) {
            Spacer(minLength: 0)

            Picker(viewModel.sortLabel, selection: $viewModel.sort) {
                ForEach(MaterialLibraryViewModel.Sort.allCases) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            .pickerStyle(.menu)
            .accessibilityLabel(viewModel.sortLabel)
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.bottom, Spacing.s1)
    }

    /// The empty library, a state worth designing, because it is what every account sees first.
    ///
    /// It carries an action now. An empty library with no next step is a dead end — and for a tutor
    /// it was the whole screen, because a tutor has no materials of another user's and the seed used
    /// to create none of their own.
    private var emptyState: some View {
        VStack(spacing: Spacing.s4) {
            notice(title: viewModel.emptyTitle, body: viewModel.emptyBody, systemImage: "books.vertical")

            SFPrimaryButton(title: L10n.libraryEmptyAction.string) {
                isImporting = true
            }
        }
    }

    private func notice(title: String, body: String, systemImage: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: systemImage)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
            }

            Text(body)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        // One statement, so VoiceOver reads it as an explanation rather than two loose lines.
        .accessibilityElement(children: .combine)
    }

    /// The row's leading block: a cover when the material has one, its type icon when it does not.
    ///
    /// The cover is a fixed 44 pt square in both cases — a screenshot of page 1 is instantly
    /// recognisable in a way "doc.richtext" never was, but only where a cover exists. Text, links and
    /// everything imported before covers existed keep the icon, so no row ever renders a blank block.
    @ViewBuilder
    private func leadingTile(_ material: Material) -> some View {
        if let data = viewModel.cover(for: material), let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .clipShape(.rect(cornerRadius: Radius.s))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.s)
                        .strokeBorder(ColorTokens.outline, lineWidth: 1)
                }
                .accessibilityHidden(true)
        } else {
            Image(systemName: material.source.symbolName)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Layout.minTouchTarget, alignment: .leading)
                .accessibilityHidden(true)
        }
    }

    private func row(_ material: Material) -> some View {
        HStack(spacing: Spacing.s3) {

            // The icon + title + tags read as one statement, so VoiceOver does not announce them
            // as three fragments. The Summarise button stays a separate element beside them.
            HStack(spacing: Spacing.s3) {
                leadingTile(material)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(material.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)

                    // A3: the copy that survives a reinstall. Shown only when the upload really
                    // recorded a path, so the badge cannot claim a copy that does not exist.
                    if material.isInCloud {
                        if viewModel.isDownloading(material) {
                            ProgressView()
                                .controlSize(.mini)
                        } else if viewModel.isDownloaded(material) {
                            // The path exists *and* the bytes are here now, so the badge stops
                            // reading "in the cloud" — which is the whole point of downloading it.
                            SFBadge(
                                title: L10n.libraryOnDevice.string,
                                systemImage: "arrow.down.circle.fill",
                                emphasis: .soft
                            )
                        } else {
                            SFBadge(
                                title: L10n.libraryInCloud.string,
                                systemImage: "icloud",
                                emphasis: .soft
                            )
                        }
                    }

                    if !material.tags.isEmpty {
                        Text(material.tags.map { "#\($0)" }.joined(separator: "  "))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            // The badge is drawn, so a screen reader would miss it entirely: the cloud state is
            // part of the row's label instead.
            .accessibilityLabel(viewModel.accessibilityLabel(for: material))

            Spacer(minLength: 0)

            // C10's reader. The row's whole leading block cannot be the link — a button inside a
            // button never receives its tap, and the two actions below are buttons — so the reader
            // gets its own disclosure control beside them.
            if let materialDestination {
                NavigationLink {
                    materialDestination(material)
                } label: {
                    Image(systemName: "chevron.forward")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(material.title)
                .accessibilityHint(L10n.materialGenerate.string)
            }

            // F03's entry point. The source is the one thing the icon conveys and a screen reader
            // cannot see, so the action is named rather than drawn.
            Button {
                summaryMaterial = material
            } label: {
                Image(systemName: "sparkles")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.librarySummarise.string)

            Button {
                cardsMaterial = material
            } label: {
                Image(systemName: "rectangle.stack")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.libraryMakeCards.string)
        }
        .padding(.vertical, Spacing.s2)
        // Row background cleared so the library's own surface shows through; see the note on the
        // list itself for why `scrollContentBackground(.hidden)` alone was not enough.
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                Task { await viewModel.delete(material) }
            } label: {
                Label(L10n.commonDelete.string, systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading) {
            if bookmarkStore != nil {
                // Offered only when a bookmark store is wired, see the note at the top of the file.
                Button {
                    saveMaterial = material
                } label: {
                    Label(L10n.bookmarkSave.string, systemImage: "bookmark")
                }
                .tint(ColorTokens.primary)
            }

            // The read half of the storage path, reachable at last: pull the source file back
            // down from the media host. Shown only when there is really a file up there.
            if viewModel.canDownload(material) {
                Button {
                    Task { await viewModel.download(material) }
                } label: {
                    Label(L10n.libraryDownload.string, systemImage: "arrow.down.circle")
                }
                .tint(ColorTokens.primary)
            }
        }
    }
}

// MARK: - Previews

#Preview("C08 Library: with materials") {
    NavigationStack {
        MaterialLibraryView(
            store: InMemoryMaterialStore(seededWith: Material.samples),
            media: InMemoryMediaStorageService(),
            summaryStore: InMemorySummaryStore(),
            deckStore: InMemoryDeckStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
    }
}

#Preview("C08 Library: empty") {
    NavigationStack {
        MaterialLibraryView(
            store: InMemoryMaterialStore(),
            media: InMemoryMediaStorageService(),
            summaryStore: InMemorySummaryStore(),
            deckStore: InMemoryDeckStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
    }
}
