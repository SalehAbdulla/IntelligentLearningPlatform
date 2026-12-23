//
//  LibraryBrowseStateStore.swift
//  StudyForge
//
//  F02-e — the library's ORDINARY BUSINESS SURVIVES A RELAUNCH: the search text, the sort and the
//  active filter are kept between launches, so a student who closed the app mid-search does not
//  come back to a blank bar and a list re-sorted to Newest.
//
//  WHY THIS IS A SEAM AND NOT @AppStorage IN THE VIEW
//  --------------------------------------------------
//  Same shape as `RecentSearchStore`: the rule is testable with a `UserDefaults` suite, the
//  view-model never touches `UserDefaults` directly, and a preview/test gets an in-memory double.
//  The store holds ONE small value (`LibraryBrowseState`) so a write re-serialises it once.
//

import Foundation

/// The three pieces of library browsing that survive a relaunch.
struct LibraryBrowseState: Equatable, Sendable, Codable {

    /// The text in the search field, trimmed to what the view model uses.
    var query: String

    /// The sort's raw value (Newest / Title). Empty when unset, so an old value cannot break launch.
    var sortRaw: String

    /// The active facet filter, if any.
    var sourceRaw: String?
    var tag: String?

    /// The default a fresh install has: an empty query, Newest, no filter.
    static let `default` = LibraryBrowseState(query: "", sortRaw: "", sourceRaw: nil, tag: nil)
}

/// Where the library's browsing state is kept between launches.
protocol LibraryBrowseStateStoring: Sendable {

    /// The last saved state, or `nil` when there is none yet.
    func load() -> LibraryBrowseState?

    /// Writes the state. Called on change, not on every keystroke (the VM debounces at the call site).
    func save(_ state: LibraryBrowseState)
}

/// Production store, backed by `UserDefaults` — same `@unchecked Sendable` reasoning as
/// `UserDefaultsRecentSearchStore`.
struct UserDefaultsLibraryBrowseStateStore: LibraryBrowseStateStoring, @unchecked Sendable {

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "studyforge.library.browseState") {
        self.defaults = defaults
        self.key = key
    }

    func load() -> LibraryBrowseState? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LibraryBrowseState.self, from: data)
    }

    func save(_ state: LibraryBrowseState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: key)
    }
}

/// In-memory store for tests and previews.
final class InMemoryLibraryBrowseStateStore: LibraryBrowseStateStoring, @unchecked Sendable {

    private let lock = NSLock()
    private var state: LibraryBrowseState?

    init(state: LibraryBrowseState? = nil) {
        self.state = state
    }

    func load() -> LibraryBrowseState? { lock.withLock { state } }

    func save(_ state: LibraryBrowseState) {
        lock.withLock { self.state = state }
    }
}
