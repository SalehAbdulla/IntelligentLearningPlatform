import Foundation

/// F10's feature-local copy table.
///
/// WHY THIS IS NOT IN `L10n`
/// -------------------------
/// `Core/Localisation/L10n.swift` and `Resources/*/Localizable.strings` belong to M1's lane. A
/// feature that cannot add its own strings would either ship hard-coded English or block on
/// someone else's commit, so F10 keeps its three new strings here and loads them from the
/// feature's own `Bookmarks.strings` — the exact arrangement `SummaryCopy` uses for F03
/// (`Summaries.strings`). When M1 is ready, these keys can move into `L10n` and this file can
/// shrink to nothing.
enum BookmarkCopy {

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Bookmarks")
    }

    /// The label the reusable save control announces (its icon is decorative).
    static var saveAction: String { text("bookmark.action.save") }
    static var addFolderTitle: String { text("bookmark.folder.add.title") }
    static var addFolderEmptyTitle: String { text("bookmark.folder.add.empty.title") }
    static var addFolderEmptyBody: String { text("bookmark.folder.add.empty.body") }
    static var cancelTitle: String { text("bookmark.action.cancel") }

    /// The friendly state shown when a bookmark cannot be opened — the artefact is gone, or this
    /// build has no integrator for its type.
    static var unavailableTitle: String { text("bookmark.unavailable.title") }
    static var unavailableBody: String { text("bookmark.unavailable.body") }

    /// R4c — the appearance vocabulary and the Edit-appearance entry point.
    static var appearanceEditTitle: String { text("bookmark.appearance.edit") }
    static var colourLabel: String { text("bookmark.appearance.colour") }
    static var iconLabel: String { text("bookmark.appearance.icon") }

    /// R1 — a collection with no items (or a filter that matched nothing) is never a blank screen.
    static var emptyTitle: String { text("bookmark.empty.title") }
    static var emptyBody: String { text("bookmark.empty.body") }

    /// R6 — offline is HONEST: a flag that keeps the list on the device, not the item's contents.
    static var offlineToggleTitle: String { text("bookmark.offline.label") }
    static var offlineHonestHint: String { text("bookmark.offline.hint") }
    static var offlineStorageNote: String { text("bookmark.offline.storage") }

    /// R3 — the one-time note when the lazy prune removed bookmarks whose source is definitely gone.
    static func prunedNote(_ count: Int) -> String {
        String(format: text("bookmark.pruned"), count)
    }

    /// The kind-filter row's "show everything" chip.
    static var filterAll: String { text("bookmark.filter.all") }

    /// A bookmark kind's display name, for the kind chip on a row and the filter chips.
    ///
    /// `BookmarkKind` lives in `Core/` and is deliberately copy-free, so the mapping from its cases
    /// to words lives here with the rest of the feature's wording — the same arrangement
    /// `AdminCopy.auditOutcome` uses for `AuditOutcome`.
    static func kindTitle(_ kind: BookmarkKind) -> String {
        switch kind {
        case .material: text("bookmark.kind.material")
        case .deck:     text("bookmark.kind.deck")
        case .summary:  text("bookmark.kind.summary")
        case .quiz:     text("bookmark.kind.quiz")
        case .folder:   text("bookmark.kind.folder")
        case .other:    text("bookmark.kind.other")
        }
    }
}
