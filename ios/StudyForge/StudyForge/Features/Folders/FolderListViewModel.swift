//
//  FolderListViewModel.swift
//  StudyForge
//
//  Presentation logic for I01 — the shared folders the student manages.
//
//  WHO IS "ME"
//  -----------
//  There is no server yet, so every folder on this device was created by the signed-in student, and
//  the role pill reads "Owner". A folder the student was INVITED to — where their own role would be
//  Viewer or Editor — only exists once a real backend grants it, and the UI is already written to
//  show whatever `SharedFolder` records rather than assuming ownership.
//

import Foundation

@MainActor
@Observable
final class FolderListViewModel {

    // MARK: Bound state

    /// The new folder's name, bound to the create sheet's field.
    var name = ""

    private(set) var isCreating = false

    private(set) var state: LoadState<[SharedFolder]> = .idle

    private let store: any FolderStore

    /// The signed-in student, by display name. Renaming and deleting a folder resolve THIS member's
    /// role — see `canManage(_:)`.
    private let me: String

    init(store: any FolderStore, me: String) {
        self.store = store
        self.me = me
    }

    // MARK: Derived

    var folders: [SharedFolder] { state.value ?? [] }
    var isEmpty: Bool { if case .empty = state { return true }; return false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { if case .failed(let error) = state { return error }; return nil }

    // MARK: Copy

    var title: String { L10n.folderTitle.string }
    var newFolderTitle: String { L10n.folderNewFolder.string }
    var emptyTitle: String { L10n.folderEmptyTitle.string }
    var emptyBody: String { L10n.folderEmptyBody.string }
    var nameLabel: String { L10n.folderNameLabel.string }
    var namePlaceholder: String { L10n.folderNamePlaceholder.string }
    var createTitle: String { L10n.folderCreate.string }
    var creatingTitle: String { L10n.folderCreating.string }
    /// The signed-in student's role in `folder`, for the row's badge.
    ///
    /// Resolved from the student's OWN membership entry through `FolderRole` — never inferred from
    /// whether they can write, and never defaulted to Owner. A folder the student is not a member of
    /// has no role to show, so this returns `nil` and the badge is simply absent rather than wrong.
    func roleTitle(for folder: SharedFolder) -> String? {
        switch folder.role(forMemberNamed: me) {
        case .owner: L10n.folderRoleOwner.string
        case .editor: L10n.folderRoleEditor.string
        case .viewer: L10n.folderRoleViewer.string
        case .commenter: L10n.folderRoleCommenter.string
        case .none: nil
        }
    }

    /// The selection-mode toggle, the rename alert's title, and the confirm label.
    ///
    /// "Select"/"Done" reuse the F10 collection-list copy, and the rename action reuses the folder
    /// feature's own "Edit": there is no `folder.select` / `folder.rename` /
    /// `folder.deleteFolderTitle` key, and adding one is M1's lane (`Core/Localisation/`), so the
    /// actions borrow the closest existing strings rather than introduce off-catalogue copy. M1
    /// should add those keys and these should point at them.
    var selectTitle: String { L10n.bookmarkSelect.string }
    var doneTitle: String { L10n.commonDone.string }
    var renameTitle: String { L10n.folderPermissionEdit.string }

    func itemCount(_ folder: SharedFolder) -> String {
        L10n.folderItemCount.string(folder.items.count)
    }

    func memberCount(_ folder: SharedFolder) -> String {
        L10n.folderMemberCount.string(folder.members.count)
    }

    // MARK: Actions

    func load() async {
        state = .loading
        do {
            let folders = try await store.all()
            state = folders.isEmpty ? .empty : .loaded(folders)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Creates a folder owned by `ownerName`. The owner is always an `edit` member, which is what
    /// makes the permission rows below them meaningful.
    func create(ownerName: String) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isCreating else { return }

        isCreating = true
        defer { isCreating = false }

        let folder = SharedFolder(
            name: trimmed,
            members: [FolderMember(name: ownerName, permission: .edit, isOwner: true)]
        )

        do {
            try await store.add(folder)
            name = ""
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Whether the signed-in student may write to `folder` — rename or delete it.
    ///
    /// Owner and editor may; viewer, commenter and a non-member may not. That is the same predicate
    /// the backend rules call `canWrite`, so the row's actions and the rules agree. The actions are
    /// shown only when this is true, and each action re-checks it.
    func canManage(_ folder: SharedFolder) -> Bool {
        folder.role(forMemberNamed: me).canWrite
    }

    /// Renames a folder the signed-in student may write to. The name is trimmed, and a blank one is
    /// refused rather than stored.
    func rename(_ folder: SharedFolder, to newName: String) async {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canManage(folder), !trimmed.isEmpty else { return }

        var updated = folder
        updated.name = trimmed
        updated.updatedAt = .now

        do {
            try await store.add(updated)
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Deletes one folder, gated on the write permission.
    func delete(_ folder: SharedFolder) async {
        await delete([folder])
    }

    /// Deletes several folders in one pass.
    ///
    /// Each folder is gated on the same write permission, and the existing `FolderStore.delete(id:)`
    /// does the work — the protocol is unchanged. A folder this member may not write is skipped
    /// rather than deleted, so a stray selection can never widen their access.
    func delete(_ folders: [SharedFolder]) async {
        let ids = folders.filter { canManage($0) }.map(\.id)
        guard !ids.isEmpty else { return }

        do {
            for id in ids {
                try await store.delete(id: id)
            }
            await load()
        } catch {
            state = .failed(AppError.from(error))
        }
    }
}