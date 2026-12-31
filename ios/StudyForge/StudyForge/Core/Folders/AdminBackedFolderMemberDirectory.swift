//
//  AdminBackedFolderMemberDirectory.swift
//  StudyForge
//
//  F08 — the classmate directory the "Add member" picker searches.
//
//  WHERE THE NAMES COME FROM
//  -------------------------
//  `FolderMemberDirectory` is the seam the picker searches, and its default answered with nobody. The
//  only account list the app has on the device is the F12 platform directory (`AdminDirectoryStore`),
//  so this adapter searches that: active students only, matched by name or email. Reading the cohort
//  from Firestore is not possible for a student — `firestore.rules` lets a `users` document be read by
//  its owner, a tutor or an admin — so this stays an on-device directory.
//
//  Each candidate carries the account's id as its uid, never one made up from the name.
//

import Foundation

struct AdminBackedFolderMemberDirectory: FolderMemberDirectory {

    /// One store for the whole run, so an account registered by one screen is found by the next search.
    static let sharedStore = FileAdminDirectoryStore()

    private let store: any AdminDirectoryStore

    init(store: any AdminDirectoryStore = AdminBackedFolderMemberDirectory.sharedStore) {
        self.store = store
    }

    /// Records the signed-in account in the on-device directory, so another account on this device can
    /// find it when adding members. Nothing else in the app writes real accounts there, so without
    /// this the directory stays empty. Failures are ignored: the picker simply shows fewer people.
    static func register(uid: String, name: String, role: AppRole) async {
        let label = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !uid.isEmpty, !label.isEmpty else { return }
        var account = (try? await sharedStore.user(id: uid))
            ?? PlatformUser(id: uid, displayName: label, email: "", role: role)
        account.displayName = label
        account.lastLoginAt = .now
        try? await sharedStore.save(account)
    }

    func candidates(matching query: String) async throws -> [FolderMemberCandidate] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let users: [PlatformUser]
        do {
            users = try await store.users()
        } catch {
            throw AppError.server(reference: "folder-directory-read-failed")
        }

        return users
            .filter { $0.role == .student && $0.status == .active }
            .filter { user in
                needle.isEmpty
                    || user.displayName.lowercased().contains(needle)
                    || user.email.lowercased().contains(needle)
            }
            .map { FolderMemberCandidate(uid: $0.id, name: $0.displayName) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
