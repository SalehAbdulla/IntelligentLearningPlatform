//
//  CollectionDetailViewModel.swift
//  StudyForge
//
//  Presentation logic for I16 (`96_Bookmark_Collection_Detail_{M4}`) — the bookmarks in one
//  collection, with move, remove and select-and-share.
//
//  WHY IT RELOADS BY ID
//  --------------------
//  Removing or moving a bookmark rewrites the collection, so the screen reads it back from the
//  store rather than mutating a held copy. One source of truth is what keeps the header counts and
//  the list beneath them from ever disagreeing.
//
//  HOW "OPEN" IS WIRED (WITHOUT TOUCHING OTHER LANES)
//  --------------------------------------------------
//  I16 lists three swipe actions — remove, move and open. Remove and move are here. "Open" is a
//  cross-feature deep link (F02/F03/F04/F05), so it goes through `BookmarkDestinationProviding`:
//  the view model asks the provider whether the artefact still exists and, when it does, hands the
//  resulting `BookmarkDestination` to a closure the presenting screen supplies. That keeps F10 out
//  of other lanes while still offering a real tap-to-open the moment an owner wires the closure. A
//  `nil` answer is the honest "it is gone", rendered as a friendly state, never a crash.
//

import Foundation

@MainActor
@Observable
final class CollectionDetailViewModel {

    private(set) var state: LoadState<BookmarkCollection> = .idle

    /// Kept SEPARATE from `state` so a failed action does not blank out the collection already on
    /// screen — the student keeps the list and sees the error above it.
    private(set) var error: AppError?

    /// The other collections a bookmark can be moved into. Loaded on demand, when the move sheet
    /// opens, rather than on every entry to the screen.
    private(set) var moveTargets: [BookmarkCollection] = []

    /// The bookmark whose target could not be opened, driving the friendly state. `nil` when there
    /// is nothing to report.
    private(set) var unavailableBookmarkTitle: String?

    private let collectionId: String
    private let store: any BookmarkStore

    /// Resolves "where does this bookmark open, and is it still there?". Defaulted to the provider
    /// that resolves nothing, so a screen that has not been wired behaves predictably — it reports
    /// the item as unopenable — rather than depending on an optional seam.
    private let destinations: any BookmarkDestinationProviding

    /// R3 — checks whether a bookmark's source still exists. OPTIONAL and defaulted to `nil`, so a
    /// caller that wires no checker leaves every bookmark alone (nothing is ever pruned on a guess).
    private let exists: (any BookmarkExistenceChecking)?

    init(
        collectionId: String,
        store: any BookmarkStore,
        destinations: any BookmarkDestinationProviding = UnavailableBookmarkDestinationProvider(),
        exists: (any BookmarkExistenceChecking)? = nil
    ) {
        self.collectionId = collectionId
        self.store = store
        self.destinations = destinations
        self.exists = exists
    }

    // MARK: Derived

    var collection: BookmarkCollection? { state.value }
    var bookmarks: [Bookmark] { state.value?.bookmarks.sorted { $0.savedAt > $1.savedAt } ?? [] }
    var isLoading: Bool { state.isLoading }

    // MARK: Copy

    var noItemsTitle: String { L10n.bookmarkNoItems.string }
    var removeTitle: String { L10n.bookmarkRemove.string }
    var moveTitle: String { L10n.bookmarkMove.string }
    var moveSheetTitle: String { L10n.bookmarkMoveTitle.string }
    var shareTitle: String { L10n.bookmarkShare.string }
    var selectTitle: String { L10n.bookmarkSelect.string }
    var offlineBadgeTitle: String { L10n.bookmarkOfflineBadge.string }
    var noMoveTargetsTitle: String { L10n.bookmarkNoCollections.string }

    /// F10's own copy (see `BookmarkCopy`): the strings the open path needs, which the shared
    /// catalogue has no key for yet and which this lane may not add.
    var unavailableTitle: String { BookmarkCopy.unavailableTitle }
    var unavailableBody: String { BookmarkCopy.unavailableBody }

    /// R1 — the empty state for a collection with no items (or a filter that matched nothing).
    var emptyTitle: String { BookmarkCopy.emptyTitle }
    var emptyBody: String { BookmarkCopy.emptyBody }

    /// R4c — the Edit-appearance entry point and its sheet labels.
    var appearanceEditTitle: String { BookmarkCopy.appearanceEditTitle }
    var colourLabel: String { BookmarkCopy.colourLabel }
    var iconLabel: String { BookmarkCopy.iconLabel }

    /// R6 — the offline toggle and its HONEST note: only the list is stored on this device.
    var offlineToggleTitle: String { BookmarkCopy.offlineToggleTitle }
    var offlineHonestHint: String { BookmarkCopy.offlineHonestHint }
    var offlineStorageNote: String { BookmarkCopy.offlineStorageNote }

    func itemCountTitle(_ count: Int) -> String { L10n.bookmarkItemCount.string(count) }
    func offlineCountTitle(_ count: Int) -> String { L10n.bookmarkOfflineCount.string(count) }

    /// "Saved 3 Oct 2026" — the saved-date label I16 lists on each row.
    func savedOnTitle(_ date: Date) -> String {
        L10n.bookmarkSavedOn.string(date.formatted(date: .abbreviated, time: .omitted))
    }

    // MARK: Loading

    func load() async {
        state = .loading
        error = nil
        do {
            guard let collection = try await store.collection(id: collectionId) else {
                state = .empty
                return
            }
            state = .loaded(collection)
            // R3 — after the collection is shown, prune bookmarks whose source is DEFINITELY gone.
            // Done here, on open, because F10 cannot hook another lane's delete.
            await pruneGoneBookmarks()
        } catch {
            self.error = AppError.from(error)
        }
    }

    // MARK: Lazy prune (R3)

    /// How many bookmarks the last load removed because their source no longer exists. Drives the
    /// one-time note; reset by the view once shown.
    private(set) var prunedCount = 0

    /// The note to show, or `nil` when nothing was pruned.
    var prunedNote: String? {
        prunedCount > 0 ? BookmarkCopy.prunedNote(prunedCount) : nil
    }

    func dismissPrunedNote() { prunedCount = 0 }

    /// Removes bookmarks whose artefact is DEFINITELY missing.
    ///
    /// Only a definite `.missing` prunes. A lookup that THROWS, a kind this build cannot check
    /// (material/summary/folder/other), or no checker at all is left entirely alone — a transient
    /// failure must never destroy a bookmark whose target is fine. Cleanup happens when the
    /// collection is OPENED, not the instant the source is deleted elsewhere.
    private func pruneGoneBookmarks() async {
        guard let checker = exists, let collection = state.value, !collection.bookmarks.isEmpty
        else { return }

        var goneIDs: Set<String> = []
        for bookmark in collection.bookmarks where await checker.existence(of: bookmark) == .missing {
            goneIDs.insert(bookmark.id)
        }
        guard !goneIDs.isEmpty else { return }

        await mutate { changed in
            changed.bookmarks.removeAll { goneIDs.contains($0.id) }
        }
        prunedCount = goneIDs.count
    }

    /// The collections this one's bookmarks can be moved into — everything except this one.
    func loadMoveTargets() async {
        do {
            moveTargets = try await store.all().filter { $0.id != collectionId }
        } catch {
            self.error = AppError.from(error)
            moveTargets = []
        }
    }

    // MARK: Open

    /// Where this bookmark opens, or `nil` when the artefact is gone (or cannot be resolved).
    ///
    /// The caller presents the destination; this only answers the question, so the view stays the
    /// one place that knows how navigation is done.
    func destination(for bookmark: Bookmark) async -> BookmarkDestination? {
        await destinations.destination(for: bookmark)
    }

    /// Records that a bookmark could not be opened, so the view can show the friendly state.
    func noteUnavailable(_ bookmark: Bookmark) {
        unavailableBookmarkTitle = bookmark.title
    }

    func dismissUnavailable() {
        unavailableBookmarkTitle = nil
    }

    // MARK: Bookmark actions

    func remove(_ bookmark: Bookmark) async {
        await mutate { $0.bookmarks.removeAll { $0.id == bookmark.id } }
    }

    /// Adds a folder reference to this collection, without duplicating an existing folder bookmark.
    func addFolder(_ folder: SharedFolder) async {
        guard let collection,
              !collection.contains(referenceId: folder.id, kind: .folder)
        else { return }

        await mutate {
            $0.bookmarks.append(
                Bookmark(kind: .folder, referenceId: folder.id, title: folder.name)
            )
        }
    }

    /// Adds any kind of item to this collection, without duplicating one that is already saved.
    func addItem(kind: BookmarkKind, referenceId: String, title: String) async {
        guard let collection,
              !collection.contains(referenceId: referenceId, kind: kind)
        else { return }

        await mutate {
            $0.bookmarks.append(Bookmark(kind: kind, referenceId: referenceId, title: title))
        }
    }

    /// Moves a bookmark to another collection: removed here, appended there.
    ///
    /// Both writes happen before the screen updates, so a move that fails half-way cannot leave the
    /// bookmark filed under the source AND the destination. If the destination already holds the
    /// same reference the bookmark is not duplicated — it is simply removed from here, which is the
    /// honest outcome of "move something to somewhere that already has it".
    func move(_ bookmark: Bookmark, to targetId: String) async {
        guard targetId != collectionId else { return }
        do {
            guard var source = collection,
                  var target = try await store.collection(id: targetId) else {
                return
            }

            source.bookmarks.removeAll { $0.id == bookmark.id }
            source.updatedAt = .now

            if !target.contains(referenceId: bookmark.referenceId, kind: bookmark.kind) {
                target.bookmarks.append(bookmark)
            }
            target.updatedAt = .now

            try await store.add(source)
            try await store.add(target)
            state = .loaded(source)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// The text the share sheet hands out for a selection of bookmarks.
    ///
    /// Composed here rather than in the view so it is testable without a view, and so the format is
    /// one place rather than sprinkled through a `ShareLink`'s builder.
    func shareText(for bookmarks: [Bookmark]) -> String {
        let heading = collection?.name ?? ""
        let lines = bookmarks.map { "• \($0.title)" }
        return ([heading] + lines).filter { !$0.isEmpty }.joined(separator: "\n")
    }

    // MARK: Appearance + offline (R4c, R6)

    /// Changes the collection's colour and icon (R4c). A no-op when neither value changed, so
    /// re-picking the same look does not bump `updatedAt`.
    func setAppearance(color: BookmarkColor, icon: BookmarkIcon) async {
        guard let collection,
              collection.colorName != color.rawValue || collection.iconName != icon.rawValue
        else { return }
        await mutate { changed in
            changed.colorName = color.rawValue
            changed.iconName = icon.rawValue
        }
    }

    /// Toggles one bookmark's offline flag (R6).
    ///
    /// THIS IS THE WHOLE OF OFFLINE: a flag that keeps the bookmark's LIST entry on the device. No
    /// item contents are downloaded — the UI states that plainly rather than implying a cached file.
    func setOffline(_ bookmark: Bookmark, to isOffline: Bool) async {
        guard let collection,
              let current = collection.bookmarks.first(where: { $0.id == bookmark.id }),
              current.savedOffline != isOffline
        else { return }
        await mutate { changed in
            if let index = changed.bookmarks.firstIndex(where: { $0.id == bookmark.id }) {
                changed.bookmarks[index].savedOffline = isOffline
            }
        }
    }

    // MARK: Mutation

    /// Applies a change to the collection and persists it, keeping the screen on what was stored.
    private func mutate(_ change: (inout BookmarkCollection) -> Void) async {
        guard var collection else { return }
        change(&collection)
        collection.updatedAt = .now
        do {
            try await store.add(collection)
            state = .loaded(collection)
        } catch {
            self.error = AppError.from(error)
        }
    }
}
