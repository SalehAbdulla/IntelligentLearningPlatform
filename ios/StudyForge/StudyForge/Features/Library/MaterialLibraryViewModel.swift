//
//  MaterialLibraryViewModel.swift
//  StudyForge
//
//  Presentation logic for C08 (`31_Library_Materials_List_{M1}`, docs/03 §C, P0) — the student's
//  own materials, read from the local store.
//
//  WHY THE LIST IS A `LoadState` AND NOT AN ARRAY
//  ---------------------------------------------
//  Loading, empty and failed are states a screen has to design (docs/04 §8), and an array can
//  only express one of them. Reaching for `LoadState` also keeps this screen shaped like every
//  other data-driven screen in the app, so the loading and failure affordances come for free
//  rather than being improvised here.
//
//  WHY SEARCH FILTERS IN MEMORY
//  ---------------------------
//  The library is local and small — it is the student's own imports — so it is already in hand
//  when the search field is typed into. A predicate over an in-memory array is honest at this
//  size; when the library can be paged (a remote or indexed store), the filtering moves behind
//  `MaterialStore`, which is what the protocol boundary is for.
//

import Foundation

@MainActor
@Observable
final class MaterialLibraryViewModel {

    /// The library, as a lifecycle.
    private(set) var state: LoadState<[Material]> = .idle

    /// What the student typed into the search field.
    var query = ""

    /// How the list is ordered — C08's "Newest" control, drawn beside the search field.
    ///
    /// Two orders, both real: newest first (the default, because a just-imported PDF is what a
    /// student is looking for) and title A–Z (because "I know what it's called" is the other
    /// reason someone scans a list). Sorted in memory for the same reason the search filters in
    /// memory: the library is already in hand, and the store boundary is where paging will go.
    var sort: Sort = .newest

    /// The two orders the control offers.
    enum Sort: String, CaseIterable, Identifiable, Sendable {
        case newest
        case title

        var id: String { rawValue }

        var title: String {
            switch self {
            case .newest: return L10n.librarySortNewest.string
            case .title: return L10n.librarySortTitle.string
            }
        }
    }

    /// The control's own accessibility name, since a `Picker` with no visible label reads as
    /// "Newest, button" and never says what it sorts.
    var sortLabel: String { L10n.librarySortLabel.string }

    /// C09's active filters, applied on top of the search query. Empty by default, so a library
    /// nobody has filtered behaves exactly as before.
    var filter = MaterialFilter()

    var moreTitle: String { L10n.libraryMore.string }

    private let store: any MaterialStore

    /// The media host, when one is wired. Optional because the library is usable without a cloud
    /// configuration (D29): without it, every item is already on this device.
    private let media: (any MediaStorageService)?

    /// Materials whose bytes are being fetched right now.
    private(set) var downloadingIds: Set<String> = []

    /// Materials fetched during this session. Deliberately in-memory: the on-disk cache is the
    /// next piece of work, and claiming a download that a relaunch loses would be a lie.
    private(set) var downloadedIds: Set<String> = []

    /// Why the last download failed, if it did.
    private(set) var downloadError: AppError?

    /// C08's cover images, if this build has any. `nil` in previews and tests, which fall back to the
    /// type icon.
    private let covers: (any MaterialCoverStore)?

    /// Covers already read, so a row does not re-hit the disk on every redraw.
    private(set) var coversById: [String: Data] = [:]

    /// F02-e — where the search text, sort and filter are kept between launches. Optional so a
    /// preview or a test that does not care gets no persistence and no `UserDefaults` touch.
    private let browseState: (any LibraryBrowseStateStoring)?

    init(
        store: any MaterialStore,
        media: (any MediaStorageService)? = nil,
        covers: (any MaterialCoverStore)? = nil,
        browseState: (any LibraryBrowseStateStoring)? = nil
    ) {
        self.store = store
        self.media = media
        self.covers = covers
        self.browseState = browseState
    }

    // MARK: Derived

    /// What to draw: everything, or whatever matched the query and filters — in the chosen order.
    var visibleMaterials: [Material] {
        guard let all = state.value else { return [] }

        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches: [Material] = all.filter { material in
            // Search matches the title, the tags AND the extracted text — the three things a
            // student would look for by, and the words INSIDE the document are what makes the
            // library "searchable" in the sense the brief means.
            let matchesQuery: Bool
            if needle.isEmpty {
                matchesQuery = true
            } else {
                matchesQuery = material.title.lowercased().contains(needle)
                    || material.tags.contains { $0.lowercased().contains(needle) }
                    || material.text.lowercased().contains(needle)
            }
            // C09's filters sit ON TOP of the query, not instead of it: narrowing to "PDF" and
            // then typing "normalisation" is exactly the search a student does before an exam.
            return matchesQuery && filter.matches(material)
        }

        switch sort {
        case .newest:
            return matches.sorted { $0.createdAt > $1.createdAt }
        case .title:
            // `localizedStandardCompare` so "Lecture 9" precedes "Lecture 10" and accented titles
            // sort where a reader expects them, rather than by code point.
            return matches.sorted {
                $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
        }
    }

    /// Whether any filter is narrowing the list — what lights the filter button.
    var hasActiveFilter: Bool { !filter.isEmpty }

    /// The tags the library actually holds, sorted, for C09's tag picker.
    ///
    /// Derived from the materials themselves rather than a fixed list: offering a tag nobody has
    /// used would be a filter that can only ever empty the screen.
    var availableTags: [String] {
        guard let all = state.value else { return [] }
        return Set(all.flatMap(\.tags)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// The sources the library actually holds, in the enum's own order, for the type picker.
    var availableSources: [MaterialSource] {
        guard let all = state.value else { return [] }
        let held = Set(all.map(\.source))
        return MaterialSource.allCases.filter(held.contains)
    }

    var clearFiltersTitle: String { L10n.libraryFilterClear.string }

    /// True when there ARE materials but none matched.
    ///
    /// Distinct from an empty library on purpose: telling a student who mistyped that they have
    /// no materials would read as though their library had been wiped.
    var hasNoMatches: Bool {
        guard let all = state.value else { return false }
        return !all.isEmpty && visibleMaterials.isEmpty
    }

    var isEmpty: Bool {
        if case .empty = state { return true }
        return false
    }

    var isLoading: Bool { state.isLoading }

    var error: AppError? {
        if case .failed(let error) = state { return error }
        return nil
    }

    // MARK: Copy

    var title: String { L10n.libraryTitle.string }
    var searchPrompt: String { L10n.librarySearchPlaceholder.string }
    var emptyTitle: String { L10n.libraryEmptyTitle.string }
    var emptyBody: String { L10n.libraryEmptyBody.string }
    var noMatchesTitle: String { L10n.libraryNoMatchesTitle.string }
    var noMatchesBody: String { L10n.libraryNoMatchesBody.string }

    /// F02-f — the delete confirmation's title and message, kept here so the copy is testable
    /// (the view builds the dialog from these rather than string literals).
    func deleteConfirmTitle(for material: Material) -> String {
        L10n.libraryDeleteConfirmTitle.string(material.title)
    }

    func deleteConfirmMessage(for material: Material) -> String {
        L10n.libraryDeleteConfirmMessage.string(material.title)
    }

    /// The confirmation button's title and the cancel it pairs with.
    var deleteConfirmAction: String { L10n.commonDelete.string }
    var deleteConfirmCancel: String { L10n.commonCancel.string }

    /// How many visible materials have a cloud copy.
    ///
    /// Computed from the same array the list draws, so the count cannot disagree with the badges
    /// beside it — the same rule the collections screen follows for its offline badge.
    var cloudCopyCount: Int {
        visibleMaterials.filter(\.isInCloud).count
    }

    /// The row's spoken label, including the state a screen reader cannot see.
    ///
    /// Kept here rather than assembled in the view so the sentence is testable: the cloud note is
    /// invisible in the layout, which is exactly the kind of detail that silently stops being
    /// included.
    func accessibilityLabel(for material: Material) -> String {
        let base = "\(material.title), \(material.source.title)"
        guard material.isInCloud else { return base }
        return "\(base), \(L10n.libraryInCloudA11y.string)"
    }

    // MARK: Actions

    /// F02-e — restores the search text, sort and filter a previous launch left, so the library
    /// comes back the way the student left it. Safe to call more than once (load calls it too).
    func restoreBrowseState() {
        guard let saved = browseState?.load() else { return }
        query = saved.query
        if let restoredSort = Sort(rawValue: saved.sortRaw) { sort = restoredSort }
        filter = MaterialFilter(
            source: saved.sourceRaw.flatMap(MaterialSource.init(rawValue:)),
            tag: saved.tag
        )
    }

    /// F02-e — writes the current search text, sort and filter, so the next launch restores them.
    func saveBrowseState() {
        browseState?.save(LibraryBrowseState(
            query: query,
            sortRaw: sort.rawValue,
            sourceRaw: filter.source?.rawValue,
            tag: filter.tag
        ))
    }

    /// F02-g — the materials that are in **Recently deleted** (deleted, restorable until 14 days
    /// are up). Kept beside the live list so the library can show a "Recently deleted (N)" entry
    /// and the trash screen can list them.
    private(set) var archivedMaterials: [Material] = []

    /// How many deleted materials are waiting in Recently deleted.
    var archivedCount: Int { archivedMaterials.count }

    func load() async {
        restoreBrowseState()
        state = .loading
        do {
            // F02-g — purge first: a deleted material whose 14 days are up is really deleted before
            // anything is read, so it neither shows in Recently deleted nor in the library.
            await purgeExpired()
            let all = try await store.all()
            let live = MaterialTrash.live(all)
            archivedMaterials = MaterialTrash.archived(all)
            state = live.isEmpty ? .empty : .loaded(live)
            await loadCovers(for: live)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// F02-g — really deletes every archived material whose 14 days are up. Idempotent: it only
    /// touches ones `MaterialTrash.isExpired` says are due, so calling it on every load is cheap.
    @discardableResult
    private func purgeExpired(now: Date = .now) async -> Int {
        let all: [Material]
        do { all = try await store.all() } catch { return 0 }
        let expired = MaterialTrash.expiredIds(in: all, now: now)
        for id in expired {
            try? await store.delete(id: id)
            await covers?.deleteCover(id: id)
        }
        return expired.count
    }

    /// Reads every cover in one pass, after the list is in hand.
    ///
    /// Per row rather than per body: a row's cover is decoded once and kept, because re-reading a JPEG
    /// from disk on every scroll pass is the classic way a list starts stuttering.
    private func loadCovers(for materials: [Material]) async {
        guard let covers else { return }
        var found: [String: Data] = [:]
        for material in materials {
            if let data = await covers.cover(id: material.id) {
                found[material.id] = data
            }
        }
        coversById = found
    }

    /// The cover to draw for a material, or `nil` to fall back to its type icon.
    func cover(for material: Material) -> Data? {
        coversById[material.id]
    }

    /// F02-g — **delete = move to Recently deleted.** Sets `archivedAt` and reloads, so the row
    /// leaves the library and appears in Recently deleted, restorable for `MaterialTrash.retentionDays`
    /// (14) days. Renamed in behaviour only: the menu action is still the red Delete.
    func delete(_ material: Material, now: Date = .now) async {
        do {
            var archived = material
            archived.archivedAt = now
            try await store.add(archived)
            // Reloaded rather than removed locally, so the empty state appears when the last
            // material goes — the one transition a local mutation would get wrong.
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// F02-g — brings a deleted material back to the library (clears `archivedAt`).
    func restore(_ material: Material) async {
        do {
            var live = material
            live.archivedAt = nil
            try await store.add(live)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// F02-g — really deletes now, skipping the rest of the 14 days (the trash screen's
    /// "Delete now"). A cover is removed too, so no orphan image is left behind.
    func deleteNow(_ material: Material) async {
        do {
            try await store.delete(id: material.id)
            await covers?.deleteCover(id: material.id)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    // MARK: Cloud copy

    /// Whether this material can be pulled down from the media host.
    ///
    /// False for pasted text and links: there is no file behind them, so offering a download would
    /// promise bytes that do not exist.
    func canDownload(_ material: Material) -> Bool {
        media != nil && material.isInCloud && !isDownloaded(material)
    }

    func isDownloaded(_ material: Material) -> Bool {
        downloadedIds.contains(material.id)
    }

    func isDownloading(_ material: Material) -> Bool {
        downloadingIds.contains(material.id)
    }

    /// Fetches an item's bytes from the media host.
    ///
    /// This is the read half of F02's storage path: until now the app could upload and never
    /// fetch, so the `fetch(_:kind:)` implementations and their tests were unreachable from the
    /// UI. Downloading proves the round trip — the same object the upload wrote comes back.
    func download(_ material: Material) async {
        guard let media, let path = material.storagePath, let kind = Self.mediaKind(for: material) else {
            return
        }
        guard !downloadingIds.contains(material.id) else { return }

        downloadError = nil
        downloadingIds.insert(material.id)
        defer { downloadingIds.remove(material.id) }

        do {
            _ = try await media.fetch(path, kind: kind)
            downloadedIds.insert(material.id)
        } catch {
            downloadError = AppError.from(error)
        }
    }

    /// The media host's word for this material's file type.
    ///
    /// `link` and `text` have no file, which is why this is optional rather than a default: a
    /// guessed kind would ask the host for the wrong resource and fail with a confusing 404.
    static func mediaKind(for material: Material) -> MediaKind? {
        switch material.source {
        case .pdf, .scan: .document
        case .image: .image
        case .link, .text: nil
        }
    }
}

// MARK: - C09 filter

/// What the library is narrowed to beyond the search query.
///
/// Two facets, and both are derived from the library itself (`availableTags`, `availableSources`
/// on the view model): offering a tag or a type nobody holds would be a control that can only
/// ever empty the screen. Single value per facet, like every other picker in this app — a
/// student narrowing to "PDF" and the tag "databases" is the common case, and multi-select
/// would be a different control than the design's chips.
struct MaterialFilter: Equatable, Sendable {

    /// Only materials of this source. `nil` means every type.
    var source: MaterialSource?

    /// Only materials carrying this tag. `nil` means every tag.
    var tag: String?

    var isEmpty: Bool { source == nil && tag == nil }

    /// Whether a material passes every active facet. Both facets AND together.
    func matches(_ material: Material) -> Bool {
        if let source, material.source != source { return false }
        if let tag, !material.tags.contains(tag) { return false }
        return true
    }
}
