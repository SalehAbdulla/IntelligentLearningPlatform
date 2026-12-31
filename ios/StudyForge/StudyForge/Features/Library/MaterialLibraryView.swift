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

    /// Step 7: the zoom namespace for card → reader. One namespace, one id per row (the
    /// material's id), so the right card grows into the reader.
    @Namespace private var zoomNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// H-5 — at accessibility sizes the library row's title clipped to "Big-O cheat s…" / "Data
    /// Structu…": the fixed-width tile, the `fixedSize` status chip and the menu squeezed the
    /// text column to a third of the row. At AX sizes the row stacks instead (tile + title, the
    /// subtitle, then the chip) so the title wraps in full.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The material the student chose to summarise (F03), presented as a sheet.
    @State private var summaryMaterial: Material?

    /// The material the student chose to turn into flashcards (F04), presented as a sheet.
    @State private var cardsMaterial: Material?

    /// The material the student chose to bookmark (F10), presented as the save sheet.
    @State private var saveMaterial: Material?

    /// The material C06's "Generate now" handed back after an import, shown as C11's action sheet.
    @State private var generateMaterial: Material?

    /// The material the student chose to edit (rename, retag or refile), presented as a sheet.
    @State private var editMaterial: Material?

    /// F02-f — the material whose delete was chosen from the row menu and is waiting for the
    /// student to confirm. Delete is destructive and irreversible, so it is two taps: the menu
    /// arms this, the confirmation dialog commits or cancels it.
    @State private var pendingDelete: Material?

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

    /// The student's saved target grade from B03, forwarded into the generators.
    private let targetGrade: TargetGrade?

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
        targetGrade: TargetGrade? = nil,
        bookmarkStore: (any BookmarkStore)? = nil,
        folderStore: (any FolderStore)? = nil,
        groupStore: (any GroupStore)? = nil,
        quizStore: (any QuizStore)? = nil,
        recentSearches: (any RecentSearchStore)? = nil,
        coursesDestination: (() -> AnyView)? = nil,
        materialDestination: ((Material) -> AnyView)? = nil,
        generateDestination: ((Material) -> AnyView)? = nil,
        covers: (any MaterialCoverStore)? = nil,
        browseState: (any LibraryBrowseStateStoring)? = nil,
        ownerName: String = ""
    ) {
        self.store = store
        self.media = media
        self.summaryStore = summaryStore
        self.deckStore = deckStore
        self.router = router
        self.learningStyle = learningStyle
        self.targetGrade = targetGrade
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
        _viewModel = State(initialValue: MaterialLibraryViewModel(
            store: store, media: media, covers: covers, browseState: browseState
        ))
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
        // The tab bar already names the screen ("Library"), so the large nav title is gone. The
        // bar keeps its leading/trailing actions (overflow · filter · "+") and stays named for
        // VoiceOver via `sfRootScreenTitle` (inline, centre slot cleared). The first content
        // element — the search field — starts `Layout.rootTopInset` below the fade.
        .sfRootScreenTitle(viewModel.title)
        // The ONLY search: `.searchable` is the system search field. The old toolbar magnifier
        // duplicated it and opened a separate screen; that screen is still reachable from the
        // menu below, but the field above is what "search your library" means.
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPrompt))
        // F02-e: the search text, sort and filter persist across launches, so a student who
        // closed the app mid-search comes back to the same view rather than a reset one.
        .onChange(of: viewModel.query) { _, _ in viewModel.saveBrowseState() }
        .onChange(of: viewModel.sort) { _, _ in viewModel.saveBrowseState() }
        .onChange(of: viewModel.filter) { _, _ in viewModel.saveBrowseState() }
        // Pull to refresh: the library is the one screen whose content changes from somewhere
        // else — a tutor publishes, another device uploads, a summary finishes generating. The
        // gesture is what a student reaches for before they reach for a reload button.
        .refreshable { await viewModel.load() }
        .toolbar {
            // One overflow menu: sort and the secondary destinations merged into a single
            // "..." so the bar is no longer five controls wide (menu · search · filter · +).
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    sortMenuItems
                    Divider()
                    secondaryDestinations
                } label: {
                    Label(L10n.libraryMore.string, systemImage: "ellipsis.circle")
                }
                .accessibilityLabel(L10n.libraryMore.string)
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
        .sheet(item: $editMaterial) { material in
            MaterialEditView(material: material, store: store) { _ in
                // Reloaded after a save so the row shows the new title, tags and course; the
                // sheet dismisses itself, and `load` is the one path back from the store.
                Task { await viewModel.load() }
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
                learningStyle: learningStyle,
                targetGrade: targetGrade
            )
        }
        .sheet(item: $cardsMaterial) { material in
            FlashcardGenerateView(
                initialMaterial: material,
                materialStore: store,
                deckStore: deckStore,
                router: router,
                learningStyle: learningStyle,
                targetGrade: targetGrade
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
        // F02-f — a delete is destructive and cannot be undone, so the row menu only ARMS it;
        // this dialog commits or cancels. `presenting:` keeps the title naming the material so
        // the student confirms the right one.
        .confirmationDialog(
            pendingDelete.map { viewModel.deleteConfirmTitle(for: $0) } ?? "",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { material in
            Button(viewModel.deleteConfirmAction, role: .destructive) {
                Task { await viewModel.delete(material) }
                pendingDelete = nil
            }
            Button(viewModel.deleteConfirmCancel, role: .cancel) { pendingDelete = nil }
        } message: { material in
            Text(viewModel.deleteConfirmMessage(for: material))
        }
        .task { await viewModel.load() }
        // F02-g — re-read on every appearance: a material restored from Recently deleted (in
        // Profile, or from this screen's "…" menu) is written to the store while the library is
        // still on the stack behind it. `.task` runs once per view identity, so without this the
        // restored row would only show after a relaunch or a pull-to-refresh.
        .onAppear {
            Task { await viewModel.load() }
        }
        #if DEBUG
        // Seeding or clearing demo data re-runs the library's own load (see DemoDataCenter).
        .onReceive(NotificationCenter.default.publisher(for: .studyForgeDemoDataChanged)) { _ in
            Task { await viewModel.load() }
        }
        #endif
    }

    // MARK: Sections

    /// C08's sort, moved from the in-list bar into the "..." menu (step 2): one place for
    /// "how is this list ordered", beside the things that also change the list.
    @ViewBuilder
    private var sortMenuItems: some View {
        Picker(viewModel.sortLabel, selection: $viewModel.sort) {
            ForEach(MaterialLibraryViewModel.Sort.allCases) { sort in
                Text(sort.title).tag(sort)
            }
        }
    }

    /// The secondary destinations that used to be their own toolbar buttons: courses, folders,
    /// bookmarks, groups — and the M05 global search when its stores are wired.
    ///
    /// `docs/03 §5` files these under the Library tab. Rendered only when a store is wired, so an
    /// unwired feature is absent rather than inert.
    @ViewBuilder
    private var secondaryDestinations: some View {
                // F02-g — Recently deleted: where a deleted material waits for 14 days before it is
                // really deleted, restorable from there. Shown only when there is something in it.
                if viewModel.archivedCount > 0 {
                    NavigationLink {
                        RecentlyDeletedView(store: store, covers: covers, onChanged: {
                            Task { await viewModel.load() }
                        })
                    } label: {
                        Label(
                            L10n.libraryRecentlyDeletedWithCount.string(viewModel.archivedCount),
                            systemImage: "trash"
                        )
                    }
                }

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
                        Label(L10n.searchTitle.string, systemImage: "magnifyingglass")
                    }
                }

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
                    // C09's active-filter row, only when something is narrowing the list. A chip
                    // is the filter's name and tapping it clears that facet.
                    if viewModel.hasActiveFilter {
                        MaterialActiveFilters(
                            filter: viewModel.filter,
                            onClearSource: { viewModel.filter.source = nil },
                            onClearTag: { viewModel.filter.tag = nil }
                        )
                    }

                    ScrollView {
                        LazyVStack(spacing: Spacing.s3) {
                            ForEach(viewModel.visibleMaterials) { material in
                                row(material)
                            }
                        }
                        .padding(.horizontal, Layout.screenMargin)
                        .padding(.top, Layout.rootTopInset)
                        .padding(.bottom, Spacing.s6)
                        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    /// The empty library, a state worth designing, because it is what every account sees first.
    ///
    /// It carries an action now. An empty library with no next step is a dead end — and for a tutor
    /// it was the whole screen, because a tutor has no materials of another user's and the seed used
    /// to create none of their own.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Image(systemName: "books.vertical")
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Spacing.s12, height: Spacing.s12)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l, style: .continuous))
                    .accessibilityHidden(true)

                Text(viewModel.emptyTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            SFPrimaryButton(title: L10n.libraryEmptyAction.string) {
                isImporting = true
            }
        }
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .padding(Layout.screenMargin)
        .sfElevation(.card, radius: Radius.l)
        .padding(Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

    /// One material, as a card (step 2).
    ///
    /// WHAT WAS WRONG BEFORE
    /// ----------------------
    /// The old row was an `HStack` of six competing things: a cover, a title/tag column, a cloud
    /// badge *inside* that column, a chevron link, and two icon buttons. The text column was the
    /// only flexible child, so everything else took its width first — the title truncated to
    /// "Data Struc…" and the tag to "#hash…". It also showed two chevrons and three separate tap
    /// targets for one item.
    ///
    /// WHAT IT IS NOW
    /// ---------------
    /// · the leading tile (a cover if there is one, else the file-type icon);
    /// · a title of at most two lines and ONE line of subtitle (tags, else source type);
    /// · one trailing status chip that is `fixedSize` so it can never be compressed;
    /// · one "..." menu holding every action that used to be its own button;
    /// · the whole card pushes to the reader.
    private func row(_ material: Material) -> some View {
        HStack(spacing: Spacing.s3) {
            // The reader is the whole card EXCEPT the menu: a button inside a button never
            // receives its tap, so the menu is a sibling after the label, not a child of it.
            if let materialDestination {
                NavigationLink {
                    // Step 7: a zoom from the card into the reader where the OS supports it
                    // (iOS 18+); plain push on older systems and under Reduce Motion, which
                    // loses the flourish and nothing else.
                    if reduceMotion {
                        materialDestination(material)
                    } else {
                        materialDestination(material)
                            .navigationTransition(.zoom(sourceID: material.id, in: zoomNamespace))
                    }
                } label: {
                    if reduceMotion {
                        rowContent(material)
                    } else {
                        rowContent(material)
                            .matchedTransitionSource(id: material.id, in: zoomNamespace)
                    }
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(viewModel.accessibilityLabel(for: material))
                .accessibilityHint(L10n.materialOpen.string)
            } else {
                rowContent(material)
            }

            rowMenu(material)
        }
        .padding(Spacing.s3)
        .sfElevation(.card, radius: Radius.l)
    }

    /// The card's content: tile, title, one-line subtitle, status chip. At accessibility sizes
    /// the tile+title and the subtitle stack over the chip so the title is not squeezed.
    @ViewBuilder
    private func rowContent(_ material: Material) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s3) {
                    leadingTile(material)
                    Text(material.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                subtitleText(material)
                statusChip(material)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: Spacing.s3) {
                leadingTile(material)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(material.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    // One line, and only one: the tags when it has any, else the source type. The old
                    // row put a badge in this column and the tags beside it — both in one line — so the
                    // column could shrink to a character per line.
                    subtitleText(material)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                statusChip(material)
            }
        }
    }

    /// The one-line subtitle: the tags when the material has any, else the source type.
    @ViewBuilder
    private func subtitleText(_ material: Material) -> some View {
        Text(subtitle(for: material))
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.textSecondary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .truncationMode(.tail)
    }

    /// The single-line subtitle: "#databases #unix", or the type when there are no tags.
    private func subtitle(for material: Material) -> String {
        material.tags.isEmpty
            ? material.source.title
            : material.tags.map { "#\($0)" }.joined(separator: " ")
    }

    /// The one trailing status chip — cloud, on-device, or a spinner while downloading.
    ///
    /// `fixedSize` is the load-bearing word: without it the chip is another flexible child and
    /// SwiftUI may compress it to nothing (or, worse, compress the title beside it) when the row
    /// is tight. It is a short label and never needs to shrink.
    @ViewBuilder
    private func statusChip(_ material: Material) -> some View {
        if material.isInCloud {
            if viewModel.isDownloading(material) {
                ProgressView()
                    .controlSize(.mini)
            } else if viewModel.isDownloaded(material) {
                SFBadge(title: L10n.libraryOnDevice.string, systemImage: "arrow.down.circle.fill", emphasis: .soft)
                    .fixedSize()
            } else {
                SFBadge(title: L10n.libraryInCloud.string, systemImage: "icloud", emphasis: .soft)
                    .fixedSize()
            }
        }
    }

    /// The "..." menu: every action the old row gave its own icon button to, plus download and
    /// delete, so the card has ONE tap target for acting on it.
    private func rowMenu(_ material: Material) -> some View {
        Menu {
            if let generateDestination {
                Button {
                    generateMaterial = material
                } label: {
                    Label(L10n.materialGenerate.string, systemImage: "sparkles")
                }
            }

            Button {
                editMaterial = material
            } label: {
                Label(L10n.materialEditAction.string, systemImage: "pencil")
            }

            Button {
                summaryMaterial = material
            } label: {
                Label(L10n.librarySummarise.string, systemImage: "doc.text")
            }

            Button {
                cardsMaterial = material
            } label: {
                Label(L10n.libraryMakeCards.string, systemImage: "rectangle.stack")
            }

            if bookmarkStore != nil {
                Button {
                    saveMaterial = material
                } label: {
                    Label(L10n.bookmarkSave.string, systemImage: "bookmark")
                }
            }

            if viewModel.canDownload(material) {
                Button {
                    Task { await viewModel.download(material) }
                } label: {
                    Label(L10n.libraryDownload.string, systemImage: "arrow.down.circle")
                }
            }

            Divider()

            Button(role: .destructive) {
                // F02-f: arm the confirmation, do not delete here — the dialog commits it.
                pendingDelete = material
            } label: {
                Label(L10n.commonDelete.string, systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(L10n.libraryRowMenu.string)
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

#Preview("C08 Library: long text at AX3") {
    NavigationStack {
        MaterialLibraryView(
            store: InMemoryMaterialStore(seededWith: [
                Material(
                    title: "A very long lecture title that must wrap across two lines and not truncate the subtitle",
                    source: .pdf,
                    text: "Body",
                    tags: ["databases", "normalisation", "relational-algebra", "exam-revision"]
                ),
                Material(
                    title: "Short title",
                    source: .text,
                    text: "Body"
                ),
            ]),
            media: InMemoryMediaStorageService(),
            summaryStore: InMemorySummaryStore(),
            deckStore: InMemoryDeckStore(),
            router: AIRouter.standard(governor: AICostGovernor())
        )
    }
    .dynamicTypeSize(.accessibility3)
}
