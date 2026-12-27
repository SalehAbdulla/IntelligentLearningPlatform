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

    /// The friendly state shown when a bookmark cannot be opened — the artefact is gone, or this
    /// build has no integrator for its type.
    static var unavailableTitle: String { text("bookmark.unavailable.title") }
    static var unavailableBody: String { text("bookmark.unavailable.body") }
}
