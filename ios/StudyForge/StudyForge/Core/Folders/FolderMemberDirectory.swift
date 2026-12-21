//
//  FolderMemberDirectory.swift
//  StudyForge
//
//  F08 — the seam the "invite classmates" picker searches, and the honest default for a build
//  that has no classmate source to search.
//
//  WHY A SEAM, AND WHY IT STARTS EMPTY
//  ----------------------------------
//  Inviting by typed display name is what F08 shipped with, and it is the wrong shape: a typed
//  name is not an identity, so two students called "Omar" are one row, and the invited member has
//  no uid for the rules to key a `folders/{id}/members/{uid}` document on (docs/05 §2.4). A real
//  picker needs the app's classmate directory — the cohort-wide `users` query. That query is not
//  this lane's: the F12 platform directory (`Core/Admin/`, `AdminDirectoryStore`) is a local
//  stand-in for it, and a real cohort read is an M1/backend capability.
//
//  So this protocol is the F08-owned INTERFACE, and the default implementation deliberately
//  returns nothing rather than inventing classmates. The picker then shows its honest "no
//  classmates to show" state instead of hardcoded sample users, which is the difference between a
//  seam and a lie. Swapping in the real provider is one initialiser argument.
//

import Foundation

/// A classmate the picker can offer: a real uid, and the name to show beside it.
///
/// `uid` is required and is never derived from the name — the whole point of replacing free-text
/// invitations is that the member this creates can be keyed by a stable identity.
struct FolderMemberCandidate: Identifiable, Equatable, Sendable {

    /// The person's Firebase Auth uid.
    let uid: String

    /// The name to display.
    let name: String

    var id: String { uid }

    init(uid: String, name: String) {
        self.uid = uid
        self.name = name
    }
}

/// Searches the classmate directory a folder can be shared with.
///
/// One method rather than "all" plus "search": an empty query means "show everyone", which is what
/// the picker shows before the student types, and leaves the decision of how to search (index,
/// prefix, fuzzy) to the implementation rather than fixing it in the protocol.
protocol FolderMemberDirectory: Sendable {

    /// Classmates matching `query`. An empty query returns the whole available directory.
    ///
    /// Throws an `AppError`, which is the app's single user-facing error type, so the picker has
    /// a title, a message and a recovery action without adding copy of its own.
    func candidates(matching query: String) async throws -> [FolderMemberCandidate]
}

/// The directory a build with no classmate source has: nobody.
///
/// Returning an empty list — rather than, say, a list of sample students — is the point. A picker
/// over this directory shows its empty state, and a folder therefore gains no member from it.
struct UnavailableFolderMemberDirectory: FolderMemberDirectory {
    func candidates(matching query: String) async throws -> [FolderMemberCandidate] { [] }
}

/// A `FolderMemberDirectory` held in memory: previews, tests, and a future seeded demo.
///
/// A real conformance rather than a stub, mirroring `InMemoryFolderStore` — a picker driven by it
/// behaves exactly as it does against a live directory, including its failure path.
actor InMemoryFolderMemberDirectory: FolderMemberDirectory {

    private var directory: [FolderMemberCandidate]

    /// When set, every search fails with it until cleared.
    private var failure: AppError?

    init(seededWith directory: [FolderMemberCandidate] = []) {
        self.directory = directory
    }

    func candidates(matching query: String) async throws -> [FolderMemberCandidate] {
        if let failure { throw failure }

        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = needle.isEmpty
            ? directory
            : directory.filter { $0.name.lowercased().contains(needle) }

        // Sorted by name so the list does not reshuffle between two identical searches.
        return matches.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Test and preview controls

    /// Forces every search to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: AppError?) {
        failure = error
    }
}
