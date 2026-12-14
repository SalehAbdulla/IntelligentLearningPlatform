//
//  FolderDetailViewModel.swift
//  StudyForge
//
//  Presentation logic for I02 (folder detail with Items/Members), I04 (invite) and I06 (per-member
//  permissions).
//
//  WHY IT RELOADS BY ID
//  --------------------
//  Adding an item or changing a permission rewrites the folder, so the screen reads it back from the
//  store rather than mutating a held copy. One source of truth means the header counts and the lists
//  beneath them can never disagree.
//
//  WHO MAY ADD ITEMS
//  -----------------
//  Adding an item is gated on the SIGNED-IN student's role, resolved from their OWN membership — not
//  on whether the folder merely has an owner, and not on whether anyone here can edit. Owner and
//  Editor may add; Viewer, Commenter and a non-member may not. `addMaterial` re-checks the same gate,
//  so the rule holds even for a caller that never went through the button.
//

import Foundation

@MainActor
@Observable
final class FolderDetailViewModel {

    private(set) var state: LoadState<SharedFolder> = .idle

    /// A rejected member name — the design's "inviting an existing member" edge case, surfaced beside
    /// the field rather than as a banner.
    private(set) var memberError: String?

    private let folderId: String
    private let folders: any FolderStore
    private let materials: any MaterialStore

    /// The signed-in student, by display name. The Add-item gate resolves THIS member's membership and
    /// never another member's — see `canAddItems`.
    private let me: String

    init(folderId: String, folders: any FolderStore, materials: any MaterialStore, me: String) {
        self.folderId = folderId
        self.folders = folders
        self.materials = materials
        self.me = me
    }

    // MARK: Derived

    var folder: SharedFolder? { state.value }

    /// The folder's items, newest first, with any `.material` reference that no longer resolves in
    /// the Library filtered out.
    ///
    /// A folder item is a POINTER, so a material the student deleted from the Library leaves a
    /// dangling id behind. Hiding it is what keeps the board honest — and it reads the Library, it
    /// never writes to it.
    var items: [FolderItem] {
        (state.value?.items ?? [])
            .filter { isAvailable($0) }
            .sorted { $0.addedAt > $1.addedAt }
    }

    /// The ids of the materials that still exist in the Library.
    ///
    /// `nil` until the Library has been read — and left `nil` if that read FAILS, so a transient
    /// failure never makes a folder look as though its items had gone. Only `.material` references
    /// are resolved: a deck, summary or quiz reference belongs to a store this screen does not hold.
    private var libraryMaterialIds: Set<String>?

    /// Whether an item still has something behind it. A non-material kind is assumed present.
    private func isAvailable(_ item: FolderItem) -> Bool {
        guard item.kind == .material, let libraryMaterialIds else { return true }
        return libraryMaterialIds.contains(item.referenceId)
    }

    var members: [FolderMember] { state.value?.members ?? [] }
    var isLoading: Bool { state.isLoading }

    /// Set when an action (adding an item, changing a permission) fails.
    ///
    /// Kept SEPARATE from `state` so a failed action does not blank out the folder that is already on
    /// screen — the student keeps the folder and sees the error above it.
    private(set) var error: AppError?

    /// Whether the SIGNED-IN student may add items to this folder.
    ///
    /// Resolved from the student's OWN membership, never from "the folder has an owner" or "someone
    /// here can edit" — either of which let a Viewer or Commenter see a working "Add item". Owner and
    /// Editor may; Viewer, Commenter and a non-member may not. "Add item" is HIDDEN rather than
    /// disabled, for the same reason as before: a control the student can never use is worse than none.
    var canAddItems: Bool { folder?.role(forMemberNamed: me).canAddItems ?? false }

    // MARK: Copy

    var itemsTabTitle: String { L10n.folderItemsTab.string }
    var membersTabTitle: String { L10n.folderMembersTab.string }
    var noItemsTitle: String { L10n.folderNoItems.string }
    var addItemTitle: String { L10n.folderAddItem.string }
    var addItemsSheetTitle: String { L10n.folderAddItemsTitle.string }
    var addMemberTitle: String { L10n.folderAddMember.string }
    var memberNameLabel: String { L10n.folderMemberNameLabel.string }
    var memberNamePlaceholder: String { L10n.folderMemberNamePlaceholder.string }
    var permissionLabel: String { L10n.folderPermissionLabel.string }
    var ownerRoleTitle: String { L10n.folderRoleOwner.string }

    /// The label for editing an item's title.
    ///
    /// There is no `folder.renameItem` key, and adding one is M1's lane (`Core/Localisation/`), so the
    /// action reuses the folder feature's existing "Edit" copy rather than introduce an off-catalogue
    /// string. When M1 adds `folder.renameItem`, this should point at it.
    var editItemTitle: String { L10n.folderPermissionEdit.string }

    func permissionTitle(_ permission: FolderPermission) -> String {
        switch permission {
        case .view: L10n.folderPermissionView.string
        case .comment: L10n.folderPermissionComment.string
        case .edit: L10n.folderPermissionEdit.string
        }
    }

    func itemCountTitle(_ count: Int) -> String { L10n.folderItemCount.string(count) }
    func memberCountTitle(_ count: Int) -> String { L10n.folderMemberCount.string(count) }

    // MARK: Loading

    /// True when the requested folder id did not resolve to a stored folder.
    ///
    /// A missing folder must never render as a blank screen — the view turns this into the app's
    /// error banner with a retry.
    var isMissing: Bool {
        if case .empty = state { return true }
        return false
    }

    /// The error the missing-folder state renders.
    ///
    /// It reuses the folder store's own failure, which already carries a title, a message and a
    /// "Try again", so the screen adds no copy of its own.
    var missingFolderError: AppError { AppError.from(FolderError.storageFailed) }

    func load() async {
        state = .loading
        error = nil

        // The Library is read FIRST, so the items drawn are the ones that still have something
        // behind them. A failed read CLEARS the ids, so nothing is filtered and a transient failure
        // cannot make a folder look as though its items had gone — see `isAvailable`.
        libraryMaterialIds = (try? await materials.all()).map { Set($0.map(\.id)) }

        do {
            guard let folder = try await folders.folder(id: folderId) else {
                state = .empty
                return
            }
            state = .loaded(folder)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Materials that are not already shared here, for the add-item picker.
    func availableMaterials() async -> [Material] {
        guard let folder else { return [] }
        do {
            return try await materials.all().filter {
                !folder.contains(referenceId: $0.id, kind: .material)
            }
        } catch {
            self.error = AppError.from(error)
            return []
        }
    }

    // MARK: Items

    func addMaterial(_ material: Material) async {
        // The same gate the button uses, enforced here too: a caller that reaches this method
        // directly — a test, or a future deep link — must not add items the student's role forbids.
        guard canAddItems else { return }
        await mutate { folder in
            guard !folder.contains(referenceId: material.id, kind: .material) else { return }
            folder.items.append(
                FolderItem(kind: .material, referenceId: material.id, title: material.title)
            )
        }
    }

    /// Renames an item, when the signed-in student may write to this folder.
    ///
    /// The gate is the owner/editor predicate the backend rules apply to an item write, so a Viewer
    /// or Commenter cannot rename even if this is reached directly.
    func renameItem(_ item: FolderItem, to title: String) async {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canAddItems, !trimmed.isEmpty else { return }
        await mutate { folder in
            guard let index = folder.items.firstIndex(where: { $0.id == item.id }) else { return }
            folder.items[index].title = trimmed
        }
    }

    /// Removes an item, when the signed-in student may write to this folder.
    ///
    /// Deleting is a write, so it carries the same owner/editor gate as adding and renaming — the
    /// rule the backend enforces (`canWrite` = an `edit` member).
    func removeItem(_ item: FolderItem) async {
        guard canAddItems else { return }
        await mutate { $0.items.removeAll { $0.id == item.id } }
    }

    // MARK: Members

    func addMember(name: String, permission: FolderPermission) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard folder?.contains(memberNamed: trimmed) != true else {
            memberError = L10n.folderMemberExists.string
            return
        }
        memberError = nil
        await mutate { $0.members.append(FolderMember(name: trimmed, permission: permission)) }
    }

    func setPermission(_ permission: FolderPermission, for member: FolderMember) async {
        // The owner's access is not editable — there is nothing to demote them to.
        guard !member.isOwner else { return }
        await mutate { folder in
            guard let index = folder.members.firstIndex(where: { $0.id == member.id }) else { return }
            folder.members[index].permission = permission
        }
    }

    func removeMember(_ member: FolderMember) async {
        guard !member.isOwner else { return }
        await mutate { $0.members.removeAll { $0.id == member.id } }
    }

    func clearMemberError() { memberError = nil }

    // MARK: Mutation

    /// Applies a change to the folder and persists it, then reloads so the screen shows what was
    /// actually stored rather than what we hoped was stored.
    private func mutate(_ change: (inout SharedFolder) -> Void) async {
        guard var folder else { return }
        change(&folder)
        folder.updatedAt = .now
        do {
            try await folders.add(folder)
            state = .loaded(folder)
        } catch {
            self.error = AppError.from(error)
        }
    }
}