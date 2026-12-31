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

    /// The signed-in student's Firebase uid, when the app knows it. See
    /// `SharedFolder.role(forMemberUid:name:)` for how the two are combined.
    private let meUid: String?

    /// The classmate directory the invitation picker searches. Defaults to the provider that
    /// offers nobody, so a build with no cohort query cannot invent classmates.
    private let directory: any FolderMemberDirectory

    /// Where a linked course's title comes from, so the detail header names the course the same way
    /// the list row does.
    private let courses: any FolderCourseProvider

    /// The courses on offer, resolved once on load for the header's course line.
    private(set) var courseOptions: [FolderCourse] = []

    init(
        folderId: String,
        folders: any FolderStore,
        materials: any MaterialStore,
        me: String,
        meUid: String? = nil,
        directory: any FolderMemberDirectory = UnavailableFolderMemberDirectory(),
        courses: any FolderCourseProvider = UnavailableFolderCourseProvider()
    ) {
        self.folderId = folderId
        self.folders = folders
        self.materials = materials
        self.me = me
        self.meUid = meUid
        self.directory = directory
        self.courses = courses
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

    /// The folder's activity, newest first, for the Activity tab.
    ///
    /// Read straight from the folder's own log — nothing is derived, re-ordered by anything but its
    /// timestamps, or synthesised. A log-less (legacy) folder yields an empty list and the tab shows
    /// its empty state rather than a made-up history.
    var activity: [FolderActivityEvent] { folder?.activityNewestFirst ?? [] }

    /// Whether there is anything to show in the Activity tab.
    var hasActivity: Bool { !activity.isEmpty }

    /// Set when an action (adding an item, changing a permission) fails.
    ///
    /// Kept SEPARATE from `state` so a failed action does not blank out the folder that is already on
    /// screen — the student keeps the folder and sees the error above it.
    private(set) var error: AppError?

    /// The signed-in student's role in this folder — the one answer the screen gates on.
    ///
    /// Resolved by uid where the app knows the student's uid, falling back to a name match only for
    /// LEGACY members that carry no uid. See `SharedFolder.role(forMemberUid:name:)`.
    var role: FolderRole { folder?.role(forMemberUid: meUid, name: me) ?? .none }

    /// Whether the SIGNED-IN student may add items to this folder.
    ///
    /// Resolved from the student's OWN membership, never from "the folder has an owner" or "someone
    /// here can edit" — either of which let a Viewer or Commenter see a working "Add item". Owner and
    /// Editor may; Viewer, Commenter and a non-member may not. "Add item" is HIDDEN rather than
    /// disabled, for the same reason as before: a control the student can never use is worse than none.
    var canAddItems: Bool { role.canAddItems }

    /// Whether this student may add or remove members, and change the visibility.
    ///
    /// ONE condition: the student must be the OWNER (not merely an editor). Under the F08 rules
    /// member management belongs to the owner alone and applies to BOTH visibilities — a Private
    /// folder no longer refuses invitations, because adding people it then keeps out of search is
    /// exactly what Private means. `invite(_:permission:)`, `addMember(name:permission:)` and the
    /// member menu all re-check this gate, so the control and the actions agree.
    var canInvite: Bool { role == .owner }

    /// Whether the student is a NON-member, so the folder is a READ-ONLY preview — the case for a
    /// Public folder opened from search by somebody the owner has not added. Every write gate is
    /// already false for `.none`; this names the state so the screen can say so.
    var isReadOnly: Bool { role == .none }

    /// The read-only chip's label, for the preview case above.
    var readOnlyTitle: String { FolderCopy.readOnly }

    /// The helper line for the visibility currently selected — Public explains discoverability,
    /// Private explains invisibility. Shown under the visibility picker.
    var visibilityHelper: String {
        switch folder?.visibility ?? .default {
        case .shared: FolderCopy.publicHelper
        case .privateToOwner: FolderCopy.privateHelper
        }
    }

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

    /// The edit-appearance entry point and its sheet title.
    ///
    /// "Edit appearance" lives in the feature-local `Folders.strings` table (see `FolderCopy`); M1
    /// should move it to the `folder.editAppearance` key.
    var appearanceEditTitle: String { FolderCopy.editAppearance }

    /// The appearance rows' labels — the same two the create sheet's pickers use.
    ///
    /// From the feature-local `Folders.strings` table (see `FolderCopy`); M1 should move them to
    /// the `folder.colorLabel` key / the `folder.iconLabel` key.
    var colourLabel: String { FolderCopy.colourLabel }
    var iconLabel: String { FolderCopy.iconLabel }

    // MARK: Copy — the Activity tab, the rename, and the course line
    //
    // Every string here REUSES an existing catalogue key, because the shared catalogue has no
    // `folder.activityTab` / `folder.rename` / `folder.courseLabel` yet and adding keys is M1's lane
    // (`Core/Localisation/`). Each reuse is the nearest honest fit and names the key M1 should add.

    /// The Activity tab's label.
    ///
    /// `admin.auditHeading` ("Recent changes") rather than a bare "Activity": it is the catalogue's
    /// own name for a list of recorded changes, and it promises no more than the log holds. M1
    /// should add `folder.activityTab`.
    var activityTabTitle: String { L10n.adminAuditHeading.string }

    /// The Activity tab's empty state.
    ///
    /// `search.emptyTitle` ("Nothing found") is deliberately neutral: a folder created before the log
    /// existed has nothing recorded, and the screen says exactly that rather than explaining a
    /// failure. M1 should add `folder.activityEmpty`.
    var activityEmptyTitle: String { L10n.searchEmptyTitle.string }

    /// What an activity row says the actor DID, in the catalogue's own words.
    ///
    /// One verb per kind, each borrowed from the control that performs the same action — "Add item",
    /// "Delete", "Add member", "Rename" — so the log and the buttons use one vocabulary. M1 should
    /// add `folder.activity.*` and these should point at them.
    func activityActionTitle(_ kind: FolderActivityKind) -> String {
        switch kind {
        case .created: L10n.folderCreate.string
        case .renamed: L10n.adminTaxonomyRename.string
        case .itemAdded: L10n.folderAddItem.string
        case .itemRemoved: L10n.commonDelete.string
        case .memberInvited: L10n.folderAddMember.string
        case .memberRemoved: L10n.commonDelete.string
        case .permissionChanged: L10n.folderPermissionLabel.string
        case .visibilityChanged: L10n.folderPermissionLabel.string
        }
    }

    /// The rename action and its dialog title — "Rename" and "Rename '<name>'".
    ///
    /// Both reuse the taxonomy rename's copy, for the same reason as the list screen's. See
    /// `FolderListViewModel.renameTitle`.
    var renameTitle: String { L10n.adminTaxonomyRename.string }

    func renameDialogTitle(for folder: SharedFolder) -> String {
        L10n.adminTaxonomyRenameTitle.string(folder.name)
    }

    /// The missing-folder state's way back to the list.
    var backToListTitle: String { L10n.commonBack.string }

    /// The visibility row's label and its two option titles.
    ///
    /// "Visibility" / "Private" / "Public" come from the feature-local `Folders.strings` table (see
    /// `FolderCopy`); M1 should move them to the `folder.visibility*` keys. Only the VISIBILITY words are
    /// changed here — the Members TAB and a member's ROLE still use the catalogue.
    var visibilityLabel: String { FolderCopy.visibilityLabel }

    func visibilityTitle(_ visibility: FolderVisibility) -> String {
        switch visibility {
        case .shared: FolderCopy.visibilityPublic
        case .privateToOwner: FolderCopy.visibilityPrivate
        }
    }

    /// The header's linked-course row: the label, and the "unavailable" note.
    ///
    /// `profile.academic.courses` ("Enrolled courses") is the catalogue's name for a student's course
    /// list; `folderNoItems` ("Nothing shared here yet.") is NOT reused here — the unavailable note
    /// borrows `search.emptyTitle` ("Nothing found") instead, which is honest about a link the app
    /// can no longer resolve. M1 should add `folder.courseLabel` / `folder.courseUnavailable`.
    var courseLabel: String { L10n.profileAcademicCourses.string }
    var courseUnavailableTitle: String { L10n.searchEmptyTitle.string }

    /// The title of the course this folder is linked to, or `nil` when it is not linked — or when the
    /// link cannot be resolved, which `linkedCourseIsUnavailable` reports separately.
    func linkedCourseTitle(for folder: SharedFolder) -> String? {
        guard let id = folder.linkedCourseId else { return nil }
        return courseOptions.first { $0.id == id }?.title
    }

    /// Whether the folder is linked to a course that can no longer be resolved.
    func linkedCourseIsUnavailable(for folder: SharedFolder) -> Bool {
        guard let id = folder.linkedCourseId else { return false }
        return !courseOptions.contains { $0.id == id }
    }

    /// The item-selection toggle, and the confirmation label beside it.
    ///
    /// "Select"/"Done" reuse the F10 collection-list copy, as the folder list does: there is no
    /// `folder.select` key, and adding one is M1's lane (`Core/Localisation/`).
    var selectTitle: String { L10n.bookmarkSelect.string }
    var doneTitle: String { L10n.commonDone.string }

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
    /// A folder that no longer resolves was DELETED or is no longer accessible — from the client's
    /// side the two are the same denial, and both are a permissions fact rather than a fault on our
    /// side. So the state renders the catalogue's own `.notPermitted` copy ("You don't have access to
    /// this") rather than the generic "Something went wrong on our side", which would blame the
    /// backend for a folder the student (or a teammate) deleted. It carries no default recovery
    /// action, which is why the screen supplies its own "Back" — the one useful thing to offer.
    var missingFolderError: AppError { .notPermitted }

    func load() async {
        state = .loading
        error = nil

        // The Library is read FIRST, so the items drawn are the ones that still have something
        // behind them. A failed read CLEARS the ids, so nothing is filtered and a transient failure
        // cannot make a folder look as though its items had gone — see `isAvailable`.
        libraryMaterialIds = (try? await materials.all()).map { Set($0.map(\.id)) }

        // Resolved once. Only used for the header's course line, so a failure leaves it empty and the
        // header simply shows no course rather than blocking the folder.
        if courseOptions.isEmpty {
            courseOptions = (try? await courses.linkedCourseOptions()) ?? []
        }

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
            folder.record(.itemAdded, actorName: me, actorUid: meUid, detail: material.title)
        }
    }

    /// Removes one item, gated on the same write permission as the rest of the folder.
    func removeItem(_ item: FolderItem) async {
        await removeItems([item])
    }

    /// Removes several items in one pass.
    ///
    /// Deleting is a write, so it carries the same owner/editor gate the Add-item button uses — the
    /// rule the backend enforces (`canWrite` = an `edit` member) — and the gate is re-checked HERE,
    /// not only in the UI, so selection mode cannot widen anyone's access.
    ///
    /// Only the folder's OWN references go: the Library materials the items point at live in a
    /// different store this screen never writes to.
    func removeItems(_ items: [FolderItem]) async {
        guard canAddItems else { return }
        let ids = Set(items.map(\.id))
        guard !ids.isEmpty else { return }
        // The detail names the item when exactly one goes, and stays silent for a multi-delete: a
        // log line that listed a partial selection would be guessing which of them the student meant.
        let detail = items.count == 1 ? items[0].title : nil
        await mutate { folder in
            folder.items.removeAll { ids.contains($0.id) }
            folder.record(.itemRemoved, actorName: me, actorUid: meUid, detail: detail)
        }
    }

    // MARK: Members

    /// Adds a member by TYPED NAME. The legacy path, kept for a folder whose invitee is not in the
    /// classmate directory (and for the fixtures the existing tests use).
    ///
    /// Such a member has NO uid — see `FolderMember` — and this method does not invent one. Where the
    /// person can be chosen from the directory, `invite(_:permission:)` is the path that records a
    /// real identity.
    ///
    /// Carries the SAME `canInvite` gate as `invite(_:permission:)` — the OWNER, whatever the
    /// visibility — so the typed-name path can never add a member the owner could not.
    func addMember(name: String, permission: FolderPermission) async {
        guard canInvite else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard folder?.contains(memberNamed: trimmed) != true else {
            memberError = L10n.folderMemberExists.string
            return
        }
        memberError = nil
        await mutate { folder in
            folder.members.append(FolderMember(name: trimmed, permission: permission))
            folder.record(.memberInvited, actorName: me, actorUid: meUid, detail: trimmed)
        }
    }

    /// Invites classmates the picker selected, with one permission for all of them.
    ///
    /// Each invitation is written with the candidate's REAL uid, which is what makes the member
    /// identifiable and what lets the mapper key a `folders/{id}/members/{uid}` document for them.
    /// Anyone already in the folder is skipped, so a stale selection cannot produce a duplicate —
    /// and the whole action carries the `canInvite` gate (the OWNER, whatever the visibility), so a
    /// caller who may not add members refuses even when it reaches this method directly.
    func invite(_ candidates: [FolderMemberCandidate], permission: FolderPermission) async {
        guard canInvite, !candidates.isEmpty else { return }
        memberError = nil
        await mutate { folder in
            for candidate in candidates {
                guard !folder.contains(memberWithUid: candidate.uid) else { continue }
                guard !folder.contains(memberNamed: candidate.name) else { continue }
                folder.members.append(
                    FolderMember(name: candidate.name, permission: permission, uid: candidate.uid)
                )
                folder.record(.memberInvited, actorName: me, actorUid: meUid, detail: candidate.name)
            }
        }
    }

    func setPermission(_ permission: FolderPermission, for member: FolderMember) async {
        // The owner's access is not editable — there is nothing to demote them to.
        guard !member.isOwner else { return }
        await mutate { folder in
            guard let index = folder.members.firstIndex(where: { $0.id == member.id }) else { return }
            guard folder.members[index].permission != permission else { return }
            folder.members[index].permission = permission
            folder.record(.permissionChanged, actorName: me, actorUid: meUid, detail: member.name)
        }
    }

    func removeMember(_ member: FolderMember) async {
        guard !member.isOwner else { return }
        await mutate { folder in
            folder.members.removeAll { $0.id == member.id }
            folder.record(.memberRemoved, actorName: me, actorUid: meUid, detail: member.name)
        }
    }

    /// Changes the folder's visibility.
    ///
    /// Narrowing to owner-only deliberately does NOT evict the members already in the folder: they
    /// are still members under the rules, so removing them would be a data change nobody asked for.
    /// What it does change is whether NEW invitations are allowed — and that is the only thing the
    /// visibility field was ever able to enforce (see `FolderVisibility`).
    func setVisibility(_ visibility: FolderVisibility) async {
        guard folder?.visibility != visibility else { return }
        let title = visibilityTitle(visibility)
        await mutate { folder in
            folder.visibility = visibility
            folder.record(.visibilityChanged, actorName: me, actorUid: meUid, detail: title)
        }
    }

    /// Changes the folder's colour and icon, for a member who may write.
    ///
    /// A no-op unless the student may write, and a no-op when neither value changed — re-picking the
    /// same colour must not bump `updatedAt` or rewrite the record for nothing. NOTHING is recorded in
    /// the activity log: there is no `FolderActivityKind` for an appearance change, and stretching the
    /// log to name an action it has no word for would make it less honest, not more. (M1 could add
    /// `FolderActivityKind.appearanceChanged` if the log should carry it.)
    func setAppearance(color: FolderColor, icon: FolderIcon) async {
        guard role.canWrite else { return }
        guard let folder, folder.color != color || folder.icon != icon else { return }
        await mutate { folder in
            folder.color = color
            folder.icon = icon
        }
    }

    /// Builds the classmate picker, seeded with who may NOT be invited.
    ///
    /// The exclusions are resolved HERE, from the folder's own members and the signed-in identity, so
    /// the picker cannot offer the current user, the folder's owner, or anybody already in the folder.
    func makeMemberPicker() -> FolderMemberPickerViewModel {
        FolderMemberPickerViewModel(
            directory: directory,
            currentUserUid: meUid,
            ownerUid: folder?.owner?.uid,
            existingMembers: members
        )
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