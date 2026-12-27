//
//  FolderDiscovery.swift
//  StudyForge
//
//  F08 — the PUBLIC-folder search: which folders a student may FIND.
//
//  LOCAL-ONLY, AND HONEST ABOUT IT
//  -------------------------------
//  Folders are stored LOCALLY (`FileFolderStore`). Discovery here can therefore only ever see the
//  folders on THIS device: it cannot reach another student's account, because there is no Firestore
//  folder store yet. The query is written as the real, protocol-level operation it will become
//  (match by name over discoverable folders, excluding the caller's own), so the day a
//  Firestore-backed `FolderStore` lands the SAME call answers across accounts with no change to a
//  screen. Until then, cross-account discovery does NOT work, and nothing here claims that it does.
//

import Foundation

/// The pure rule behind public-folder search: no store, no I/O, so it is trivially testable.
enum FolderDiscovery {

    /// The folders in `folders` that `query` discovers for a student whose uid is `ownerUid`.
    ///
    /// A folder is returned when ALL of these hold:
    ///   · it is PUBLIC (`visibility.isDiscoverable`) — a Private folder is never discoverable;
    ///   · its name contains `query`, case- and diacritic-insensitively;
    ///   · it is NOT owned by the caller, so a student never finds their own folder in search.
    ///
    /// An empty or whitespace-only query returns nothing: search is a deliberate act, and an empty
    /// box should show no results rather than listing every public folder.
    static func matches(
        in folders: [SharedFolder],
        query: String,
        excludingOwnerUid ownerUid: String?
    ) -> [SharedFolder] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }

        return folders.filter { folder in
            guard folder.visibility.isDiscoverable else { return false }
            guard folder.name.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            else { return false }
            if let ownerUid, folder.owner?.uid == ownerUid { return false }
            return true
        }
    }
}

extension FolderStore {

    /// The PUBLIC folders matching `query` that the student does not own — the store-level half of
    /// the folder-search field.
    ///
    /// A DEFAULT implementation lives here so adding the query does not break any existing
    /// `FolderStore` conformer: a conformer that does not implement it inherits this one, and a
    /// conformer that can answer more cheaply (an index, a server query) overrides it.
    /// `InMemoryFolderStore` and `FileFolderStore` both override it explicitly.
    ///
    /// `async throws` because the stores are actors reading from disk or a network; callers already
    /// handle both.
    func discoverableFolders(
        matching query: String,
        excludingOwnerUid ownerUid: String?
    ) async throws -> [SharedFolder] {
        FolderDiscovery.matches(in: try await all(), query: query, excludingOwnerUid: ownerUid)
    }
}
