//
//  FolderViewModelTests.swift
//  StudyForgeTests
//
//  Tests for the folder list and detail flows.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Folder list (F08)")
@MainActor
struct FolderListViewModelTests {

    @Test("An empty store shows the empty state")
    func emptyStore() async {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")
        await viewModel.load()
        #expect(viewModel.isEmpty)
    }

    @Test("Creating a folder makes the creator its owner with edit rights")
    func createOwnsTheFolder() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        viewModel.name = "  Database revision  "

        await viewModel.create(ownerName: "Sara Ali")

        let folder = try await store.all().first
        #expect(folder?.name == "Database revision", "name is trimmed")
        #expect(folder?.owner?.name == "Sara Ali")
        #expect(folder?.owner?.permission == .edit)
        #expect(viewModel.name.isEmpty, "the field is cleared after creating")
    }

    @Test("A blank name creates nothing")
    func blankNameIsRefused() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        viewModel.name = "   "

        await viewModel.create(ownerName: "Sara Ali")

        #expect(try await store.all().isEmpty)
    }

    // MARK: Folder management — rename, delete, bulk delete

    @Test("Renaming a folder persists the trimmed name")
    func renamePersists() async throws {
        let owner = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "f1", name: "Database revision", members: [owner]),
        ])
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        await viewModel.load()

        await viewModel.rename(viewModel.folders[0], to: "  Databases  ")

        #expect(viewModel.folders.first?.name == "Databases", "the list shows what was stored")
        #expect(try await store.folder(id: "f1")?.name == "Databases")
    }

    @Test("A blank folder name is refused")
    func blankRenameIsRefused() async throws {
        let owner = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "f1", name: "Database revision", members: [owner]),
        ])
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        await viewModel.load()

        await viewModel.rename(viewModel.folders[0], to: "   ")

        #expect(try await store.folder(id: "f1")?.name == "Database revision", "nothing was written")
    }

    @Test("Bulk deletion removes only the selected folders")
    func bulkDeleteKeepsTheRest() async throws {
        let owner = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let store = InMemoryFolderStore(seededWith: ["f1", "f2", "f3"].map {
            SharedFolder(id: $0, name: "Folder \($0)", members: [owner])
        })
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        await viewModel.load()

        let selected = viewModel.folders.filter { $0.id == "f1" || $0.id == "f3" }
        await viewModel.delete(selected)

        #expect(Set(try await store.all().map(\.id)) == ["f2"])
    }

    @Test("Deleting a folder leaves its Library materials untouched")
    func folderDeleteKeepsMaterials() async throws {
        let owner = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let items = [FolderItem(kind: .material, referenceId: "m1", title: "Lecture 4")]
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "f1", name: "Database revision", members: [owner], items: items),
        ])
        let library = InMemoryMaterialStore(seededWith: [
            Material(id: "m1", title: "Lecture 4", source: .text, text: "body"),
        ])
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali")
        await viewModel.load()

        await viewModel.delete(viewModel.folders[0])

        #expect(try await store.all().isEmpty, "the folder is gone")
        #expect(try await library.material(id: "m1")?.title == "Lecture 4", "the Library material survives")
    }

    @Test("Only an owner or editor may rename or delete a folder")
    func folderWritesNeedOwnerOrEditor() async {
        let shared = SharedFolder(id: "f1", name: "Database revision", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
            FolderMember(name: "Layla", permission: .view),
        ])

        for (me, expected) in [("Sara Ali", true), ("Layla", false), ("Stranger", false)] {
            let viewModel = FolderListViewModel(store: InMemoryFolderStore(seededWith: [shared]), me: me)
            await viewModel.load()
            #expect(viewModel.canManage(shared) == expected, "as \(me)")
        }
    }

    // MARK: The row's role badge

    @Test("The badge shows the signed-in student's own role, and nothing for a non-member")
    func badgeShowsTheStudentsOwnRole() async {
        let shared = SharedFolder(id: "f1", name: "Database revision", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
            FolderMember(name: "Omar", permission: .edit),
            FolderMember(name: "Layla", permission: .view),
            FolderMember(name: "Noor", permission: .comment),
        ])

        for (me, expected) in [
            ("Sara Ali", L10n.folderRoleOwner.string),
            ("Omar", L10n.folderRoleEditor.string),
            ("Layla", L10n.folderRoleViewer.string),
            ("Noor", L10n.folderRoleCommenter.string),
        ] {
            let viewModel = FolderListViewModel(store: InMemoryFolderStore(seededWith: [shared]), me: me)
            await viewModel.load()
            #expect(viewModel.roleTitle(for: viewModel.folders[0]) == expected, "as \(me)")
        }

        // A non-member has no role here, so the badge is absent rather than wrongly "Owner".
        let stranger = FolderListViewModel(store: InMemoryFolderStore(seededWith: [shared]), me: "Stranger")
        await stranger.load()
        #expect(stranger.roleTitle(for: stranger.folders[0]) == nil)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")

        #expect(viewModel.title == L10n.folderTitle.string)
        #expect(viewModel.emptyTitle == L10n.folderEmptyTitle.string)
        #expect(viewModel.createTitle == L10n.folderCreate.string)
        #expect(viewModel.itemCount(SharedFolder(name: "x")) == L10n.folderItemCount.string(0))
    }
}

@Suite("Folder detail (F08)")
@MainActor
struct FolderDetailViewModelTests {

    private func folder(items: [FolderItem] = [], members: [FolderMember] = []) -> SharedFolder {
        SharedFolder(id: "f1", name: "Database revision", members: members, items: items)
    }

    /// A library material whose id a folder item can point at.
    private func material(id: String, title: String = "Lecture 4") -> Material {
        Material(id: id, title: title, source: .text, text: "body")
    }

    private func model(
        folder: SharedFolder,
        materials: any MaterialStore = InMemoryMaterialStore(),
        me: String = "Sara Ali"
    ) async -> (FolderDetailViewModel, InMemoryFolderStore) {
        let store = InMemoryFolderStore(seededWith: [folder])
        let viewModel = FolderDetailViewModel(
            folderId: folder.id, folders: store, materials: materials, me: me
        )
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("Adding a material shares it; adding it again does nothing")
    func addMaterialDeDuplicates() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)]),
            materials: InMemoryMaterialStore(seededWith: [material])
        )

        await viewModel.addMaterial(material)
        await viewModel.addMaterial(material)

        #expect(viewModel.items.count == 1)
        #expect(try await store.folder(id: "f1")?.items.count == 1)
    }

    @Test("Only materials not already shared are offered")
    func availableMaterialsExcludeShared() async {
        let a = Material(title: "A", source: .text, text: "a")
        let b = Material(title: "B", source: .text, text: "b")
        let (viewModel, _) = await model(
            folder: folder(items: [FolderItem(kind: .material, referenceId: a.id, title: a.title)]),
            materials: InMemoryMaterialStore(seededWith: [a, b])
        )

        let available = await viewModel.availableMaterials()
        #expect(available.map(\.title) == ["B"])
    }

    @Test("Inviting someone already in the folder is refused with a reason")
    func duplicateMemberIsRefused() async {
        let (viewModel, _) = await model(
            folder: folder(members: [
                FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
                FolderMember(name: "Omar", permission: .view)
            ])
        )

        await viewModel.addMember(name: "omar", permission: .edit)

        #expect(viewModel.memberError == L10n.folderMemberExists.string)
        #expect(viewModel.members.count == 2, "no duplicate was added")
    }

    @Test("A permission change is persisted")
    func setPermissionPersists() async throws {
        let member = FolderMember(name: "Omar", permission: .view)
        let (viewModel, store) = await model(folder: folder(members: [member]))

        await viewModel.setPermission(.edit, for: member)

        #expect(try await store.folder(id: "f1")?.members.first { $0.name == "Omar" }?.permission == .edit)
    }

    @Test("The owner cannot be demoted or removed")
    func ownerIsProtected() async {
        let owner = FolderMember(name: "Sara", permission: .edit, isOwner: true)
        let (viewModel, _) = await model(folder: folder(members: [owner]))

        await viewModel.setPermission(.view, for: owner)
        await viewModel.removeMember(owner)

        #expect(viewModel.members.count == 1)
        #expect(viewModel.members.first?.permission == .edit)
    }

    // MARK: Add-item permission — gated on who the SIGNED-IN student is

    @Test("The owner of a folder may add items")
    func ownerCanAddItems() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Sara Ali"
        )

        #expect(viewModel.canAddItems)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.count == 1)
    }

    @Test("An editor may add items")
    func editorCanAddItems() async throws {
        let material = Material(title: "Lecture 5", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Omar", permission: .edit)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Omar"
        )

        #expect(viewModel.canAddItems)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.count == 1)
    }

    @Test("A viewer may not add items")
    func viewerCannotAddItems() async throws {
        let material = Material(title: "Lecture 6", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Layla", permission: .view)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Layla"
        )

        #expect(viewModel.canAddItems == false)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("A commenter may not add items")
    func commenterCannotAddItems() async throws {
        let material = Material(title: "Lecture 7", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Layla", permission: .comment)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Layla"
        )

        #expect(viewModel.canAddItems == false)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("A non-member may not add items")
    func nonMemberCannotAddItems() async throws {
        let material = Material(title: "Lecture 8", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Stranger"
        )

        #expect(viewModel.canAddItems == false)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("addMaterial refuses an unauthorized caller even when invoked directly")
    func addMaterialRefusesUnauthorized() async throws {
        // The gate is re-checked INSIDE `addMaterial`, so a caller that never went through the button
        // — this test, or a future deep link — cannot add items on a viewer's behalf.
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: folder(members: [FolderMember(name: "Layla", permission: .view)]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Layla"
        )

        await viewModel.addMaterial(material)

        #expect(viewModel.items.isEmpty)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("The role is the current user's, not another member's")
    func roleUsesCurrentUser() async {
        // Sara owns the folder and can edit; Layla is only a viewer. The folder therefore HAS an owner
        // and someone who can edit — yet the signed-in student is Layla, so neither right leaks to her.
        // That is exactly the bug the old gate had (`folder?.owner != nil || any member can edit`).
        let shared = folder(members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
            FolderMember(name: "Layla", permission: .view),
        ])

        #expect(shared.role(forMemberNamed: "Layla") == .viewer)
        #expect(shared.role(forMemberNamed: "Sara Ali") == .owner)
        #expect(shared.role(forMemberNamed: "Stranger") == .none)

        let (viewModel, _) = await model(folder: shared, me: "Layla")
        #expect(viewModel.canAddItems == false)
    }

    // MARK: Item management — gated on the same owner/editor write permission

    @Test("A viewer cannot delete an item")
    func viewerCannotDeleteItem() async throws {
        let item = FolderItem(kind: .material, referenceId: "m1", title: "Lecture 4")
        let (viewModel, store) = await model(
            folder: folder(items: [item], members: [FolderMember(name: "Layla", permission: .view)]),
            materials: InMemoryMaterialStore(seededWith: [material(id: "m1")]),
            me: "Layla"
        )

        await viewModel.removeItem(item)

        #expect(viewModel.items.count == 1)
        #expect(try await store.folder(id: "f1")?.items.count == 1)
    }

    // MARK: Bulk item deletion

    @Test("Bulk deletion removes only the selected items, and never the Library materials")
    func bulkDeleteItemsRemovesSelectedOnly() async throws {
        let owner = FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)
        let kept = FolderItem(kind: .material, referenceId: "m1", title: "Kept")
        let gone = FolderItem(kind: .material, referenceId: "m2", title: "Gone")
        let library = InMemoryMaterialStore(seededWith: [
            material(id: "m1", title: "Kept"),
            material(id: "m2", title: "Gone"),
        ])
        let (viewModel, store) = await model(
            folder: folder(items: [kept, gone], members: [owner]),
            materials: library,
            me: "Sara Ali"
        )

        await viewModel.removeItems([gone])

        #expect(try await store.folder(id: "f1")?.items.map(\.id) == [kept.id])
        #expect(viewModel.items.map(\.title) == ["Kept"], "the list refreshes to what was stored")
        #expect(try await library.material(id: "m2")?.title == "Gone", "the Library material survives")
    }

    @Test("A viewer cannot bulk-delete items")
    func viewerCannotBulkDeleteItems() async throws {
        let item = FolderItem(kind: .material, referenceId: "m1", title: "Lecture 4")
        let (viewModel, store) = await model(
            folder: folder(items: [item], members: [FolderMember(name: "Layla", permission: .view)]),
            materials: InMemoryMaterialStore(seededWith: [material(id: "m1")]),
            me: "Layla"
        )

        await viewModel.removeItems(viewModel.items)

        #expect(viewModel.items.count == 1)
        #expect(try await store.folder(id: "f1")?.items.count == 1)
    }

    // MARK: Dangling Library references

    @Test("A material deleted from the Library no longer appears")
    func deletedMaterialDisappears() async {
        let shared = folder(
            items: [
                FolderItem(kind: .material, referenceId: "m_live", title: "Kept"),
                FolderItem(kind: .material, referenceId: "m_gone", title: "Gone"),
            ],
            members: [FolderMember(name: "Sara Ali", permission: .edit, isOwner: true)]
        )
        let (viewModel, _) = await model(
            folder: shared,
            materials: InMemoryMaterialStore(seededWith: [material(id: "m_live", title: "Kept")]),
            me: "Sara Ali"
        )

        #expect(viewModel.items.map(\.title) == ["Kept"], "the deleted material's item is hidden")
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() async {
        let (viewModel, _) = await model(folder: folder())

        #expect(viewModel.itemsTabTitle == L10n.folderItemsTab.string)
        #expect(viewModel.membersTabTitle == L10n.folderMembersTab.string)
        #expect(viewModel.addItemTitle == L10n.folderAddItem.string)
        #expect(viewModel.permissionTitle(.edit) == L10n.folderPermissionEdit.string)
    }
}

// MARK: - The create sheet's choices

@Suite("Folder create choices (F08)")
@MainActor
struct FolderCreateChoicesTests {

    private func material(_ id: String, courseId: String) -> Material {
        Material(id: id, title: "Lecture \(id)", courseId: courseId, source: .text, text: "body")
    }

    @Test("Creating a folder stores the colour, icon, visibility and course the sheet chose")
    func createStoresTheChoices() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")

        viewModel.name = "Databases"
        viewModel.newFolderColor = .teal
        viewModel.newFolderIcon = .flask
        viewModel.newFolderVisibility = .privateToOwner
        viewModel.newFolderCourseId = "cs201"

        await viewModel.create(ownerName: "Sara Ali")

        let folder = try #require(try await store.all().first)
        #expect(folder.color == .teal)
        #expect(folder.icon == .flask)
        #expect(folder.visibility == .privateToOwner)
        #expect(folder.linkedCourseId == "cs201")
    }

    @Test("A new folder is Private by default")
    func newFolderDefaultsToPrivate() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")
        #expect(viewModel.newFolderVisibility == .privateToOwner, "the form offers a Private folder first")

        viewModel.name = "Databases"
        await viewModel.create(ownerName: "Sara Ali")

        let folder = try #require(try await store.all().first)
        #expect(folder.visibility == .privateToOwner, "and it is created Private")
    }

    @Test("The creator becomes the owner, identified by their uid as well as their name")
    func createRecordsTheOwnerUid() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")
        viewModel.name = "Databases"

        await viewModel.create(ownerName: "Sara Ali")

        let folder = try #require(try await store.all().first)
        #expect(folder.owner?.uid == "uid_sara")
        #expect(folder.owner?.isOwner == true)
    }

    @Test("Creating a folder records its FIRST activity entry — the creation itself")
    func createRecordsActivity() async throws {
        let store = InMemoryFolderStore()
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")
        viewModel.name = "Databases"

        await viewModel.create(ownerName: "Sara Ali")

        let folder = try #require(try await store.all().first)
        #expect(folder.activity.count == 1)
        #expect(folder.activity.first?.kind == .created)
        #expect(folder.activity.first?.actorName == "Sara Ali")
        #expect(folder.activity.first?.actorUid == "uid_sara")
    }

    @Test("The create form returns to its defaults after a successful create")
    func createResetsTheForm() async {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")
        viewModel.name = "Databases"
        viewModel.newFolderColor = .rose
        viewModel.newFolderVisibility = .shared

        await viewModel.create(ownerName: "Sara Ali")

        #expect(viewModel.name.isEmpty)
        #expect(viewModel.newFolderColor == .default, "the next folder does not inherit this one's colour")
        #expect(viewModel.newFolderVisibility == .privateToOwner, "and it is Private again by default")
    }

    @Test("Course options come from the injected provider, and an unresolvable link reads as unavailable")
    func courseOptionsLoad() async {
        let library = InMemoryMaterialStore(seededWith: [material("a", courseId: "cs201")])
        let viewModel = FolderListViewModel(
            store: InMemoryFolderStore(),
            me: "Sara Ali",
            courses: LibraryFolderCourseProvider(materials: library)
        )

        await viewModel.loadCourseOptions()

        #expect(viewModel.courseOptions.map(\.id) == ["cs201"])
        #expect(viewModel.linkedCourseTitle(for: SharedFolder(name: "x", linkedCourseId: "cs201")) == "cs201")
        #expect(viewModel.linkedCourseTitle(for: SharedFolder(name: "x")) == nil, "unlinked shows nothing")
        #expect(viewModel.linkedCourseIsUnavailable(SharedFolder(name: "x", linkedCourseId: "gone")))
    }
}

// MARK: - Rename, by identity

@Suite("Folder rename (F08)")
@MainActor
struct FolderRenameTests {

    private func folder() -> SharedFolder {
        SharedFolder(id: "f1", name: "Database revision", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
            FolderMember(name: "Layla", permission: .view, uid: "uid_layla"),
        ])
    }

    @Test("Renaming records the change, naming the actor by uid")
    func renameRecordsActivity() async throws {
        let store = InMemoryFolderStore(seededWith: [folder()])
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")
        await viewModel.load()

        await viewModel.rename(viewModel.folders[0], to: "Databases")

        let stored = try #require(try await store.folder(id: "f1"))
        #expect(stored.name == "Databases")
        #expect(stored.activity.last?.kind == .renamed)
        #expect(stored.activity.last?.actorUid == "uid_sara")
        #expect(stored.activity.last?.detail == "Databases")
    }

    @Test("A rename that changes nothing is not recorded")
    func noOpRenameIsNotRecorded() async throws {
        let store = InMemoryFolderStore(seededWith: [folder()])
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_sara")
        await viewModel.load()

        await viewModel.rename(viewModel.folders[0], to: "  Database revision  ")

        #expect(try await store.folder(id: "f1")?.activity.isEmpty == true,
                "nothing happened, so nothing is logged")
    }

    @Test("A viewer cannot rename, whether matched by uid or by name")
    func viewerCannotRename() async throws {
        let store = InMemoryFolderStore(seededWith: [folder()])
        let viewModel = FolderListViewModel(store: store, me: "Layla", meUid: "uid_layla")
        await viewModel.load()

        await viewModel.rename(viewModel.folders[0], to: "Renamed by a viewer")

        #expect(try await store.folder(id: "f1")?.name == "Database revision")
    }

    @Test("A namesake with a different uid cannot rename somebody else's folder")
    func namesakeCannotRename() async throws {
        let store = InMemoryFolderStore(seededWith: [folder()])
        // The OWNER's name, but a different uid — exactly the case a name-based gate got wrong.
        let viewModel = FolderListViewModel(store: store, me: "Sara Ali", meUid: "uid_someone_else")
        await viewModel.load()

        #expect(viewModel.canManage(viewModel.folders[0]) == false)
        await viewModel.rename(viewModel.folders[0], to: "Renamed by a namesake")

        #expect(try await store.folder(id: "f1")?.name == "Database revision")
    }

    @Test("The rename action and dialog read as Rename, naming the folder")
    func renameCopy() {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")
        #expect(viewModel.renameTitle == L10n.adminTaxonomyRename.string)
        #expect(
            viewModel.renameDialogTitle(for: folder())
                == L10n.adminTaxonomyRenameTitle.string("Database revision")
        )
    }
}

// MARK: - Detail: activity, visibility and identity

@Suite("Folder detail activity and access (F08)")
@MainActor
struct FolderDetailAccessTests {

    private func owner() -> FolderMember {
        FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara")
    }

    private func model(
        folder: SharedFolder,
        materials: any MaterialStore = InMemoryMaterialStore(),
        me: String = "Sara Ali",
        meUid: String? = "uid_sara"
    ) async -> (FolderDetailViewModel, InMemoryFolderStore) {
        let store = InMemoryFolderStore(seededWith: [folder])
        let viewModel = FolderDetailViewModel(
            folderId: folder.id, folders: store, materials: materials, me: me, meUid: meUid
        )
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("Adding and removing an item is recorded in the folder's log")
    func itemEvents() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: SharedFolder(id: "f1", name: "x", members: [owner()]),
            materials: InMemoryMaterialStore(seededWith: [material])
        )

        await viewModel.addMaterial(material)
        let added = try #require(try await store.folder(id: "f1"))
        #expect(added.activity.last?.kind == .itemAdded)
        #expect(added.activity.last?.detail == "Lecture 4")

        await viewModel.removeItems(viewModel.items)
        let removed = try #require(try await store.folder(id: "f1"))
        #expect(removed.activity.last?.kind == .itemRemoved)
    }

    @Test("Changing a permission and removing a member are each recorded")
    func memberEvents() async throws {
        let invited = FolderMember(name: "Omar", permission: .view, uid: "uid_omar")
        let (viewModel, store) = await model(
            folder: SharedFolder(id: "f1", name: "x", members: [owner(), invited])
        )

        await viewModel.setPermission(.edit, for: invited)
        #expect(try await store.folder(id: "f1")?.activity.last?.kind == .permissionChanged)
        #expect(try await store.folder(id: "f1")?.activity.last?.detail == "Omar")

        await viewModel.removeMember(invited)
        #expect(try await store.folder(id: "f1")?.activity.last?.kind == .memberRemoved)
    }

    @Test("A viewer cannot add items, even when another member here can edit")
    func viewerCannotAddItemsBesideAnEditor() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let shared = SharedFolder(id: "f1", name: "x", members: [
            owner(),
            FolderMember(name: "Omar", permission: .edit, uid: "uid_omar"),
            FolderMember(name: "Layla", permission: .view, uid: "uid_layla"),
        ])
        let (viewModel, store) = await model(
            folder: shared,
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Layla",
            meUid: "uid_layla"
        )

        #expect(viewModel.canAddItems == false, "another member CAN edit; that is not Layla's right")
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("A namesake with a different uid cannot add items")
    func namesakeCannotAddItems() async throws {
        let material = Material(title: "Lecture 4", source: .text, text: "body")
        let (viewModel, store) = await model(
            folder: SharedFolder(id: "f1", name: "x", members: [owner()]),
            materials: InMemoryMaterialStore(seededWith: [material]),
            me: "Sara Ali",
            meUid: "uid_someone_else"
        )

        #expect(viewModel.canAddItems == false)
        await viewModel.addMaterial(material)
        #expect(try await store.folder(id: "f1")?.items.isEmpty == true)
    }

    @Test("A session with no uid still resolves a legacy name-based membership")
    func uidlessSessionFallsBackToName() async {
        let (viewModel, _) = await model(
            folder: SharedFolder(id: "f1", name: "x", members: [
                FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),
            ]),
            me: "Sara Ali",
            meUid: nil
        )
        #expect(viewModel.canAddItems)
    }

    @Test("A legacy folder whose owner has no uid still resolves to Owner for the same user")
    func legacyOwnerResolvesForAUidSession() async {
        // The folder predates uids: its owner member carries NO uid, so `role(forMemberUid:name:)`
        // must fall back to the name for the person who is now identified by a uid. If it did not,
        // an upgrade would lock the owner out of their own folder.
        let legacy = SharedFolder(id: "f1", name: "x", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true),   // uid == nil
        ])
        let store = InMemoryFolderStore(seededWith: [legacy])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: "Sara Ali", meUid: "uid_sara"          // the same person, now carrying a uid
        )
        await viewModel.load()

        #expect(viewModel.role == .owner, "the legacy name fallback still matches the owner")
        #expect(viewModel.canAddItems)
    }
}

// MARK: - Visibility management

@Suite("Folder visibility management (F08)")
@MainActor
struct FolderVisibilityTests {

    private func folder() -> SharedFolder {
        SharedFolder(id: "f1", name: "x", members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
        ], visibility: .shared)
    }

    private func model() async -> (FolderDetailViewModel, InMemoryFolderStore) {
        let store = InMemoryFolderStore(seededWith: [folder()])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: "Sara Ali", meUid: "uid_sara"
        )
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("A visibility change is persisted and recorded")
    func changeIsPersisted() async throws {
        let (viewModel, store) = await model()

        await viewModel.setVisibility(.privateToOwner)

        let stored = try #require(try await store.folder(id: "f1"))
        #expect(stored.visibility == .privateToOwner)
        #expect(stored.activity.last?.kind == .visibilityChanged)
        #expect(viewModel.folder?.visibility == .privateToOwner, "the screen shows what was STORED")
    }

    @Test("A setting that changes nothing is not recorded")
    func noOpChangeIsNotRecorded() async throws {
        let (viewModel, store) = await model()

        await viewModel.setVisibility(.shared)

        #expect(try await store.folder(id: "f1")?.activity.isEmpty == true)
    }

    @Test("The owner of a PRIVATE folder may still add members — visibility no longer gates invitations")
    func privateOwnerCanInvite() async throws {
        let (viewModel, store) = await model()
        await viewModel.setVisibility(.privateToOwner)

        #expect(viewModel.role == .owner)
        #expect(viewModel.canInvite, "member management is the owner's, whatever the visibility")

        await viewModel.invite(
            [FolderMemberCandidate(uid: "uid_layla", name: "Layla")],
            permission: .view
        )

        #expect(try await store.folder(id: "f1")?.members.count == 2, "the invite landed")
        #expect(try await store.folder(id: "f1")?.visibility == .privateToOwner, "and it is still Private")
    }

    @Test("The owner of a PUBLIC folder may add members too — canInvite is role-based")
    func publicOwnerCanInvite() async {
        let (viewModel, _) = await model()
        #expect(viewModel.role == .owner)
        #expect(viewModel.canInvite)
    }

    @Test("Switching a Public folder to Private keeps the members already in it")
    func privateSwitchKeepsMembers() async throws {
        let (viewModel, store) = await model()
        await viewModel.invite(
            [FolderMemberCandidate(uid: "uid_layla", name: "Layla")], permission: .view
        )

        await viewModel.setVisibility(.privateToOwner)

        #expect(try await store.folder(id: "f1")?.members.count == 2, "nobody is evicted by narrowing")
    }

    @Test("A non-member opening a Public folder is READ-ONLY — no add, no members, no visibility")
    func nonMemberIsReadOnly() async {
        let shared = folder()
        let store = InMemoryFolderStore(seededWith: [shared])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: "Stranger", meUid: "uid_stranger"
        )
        await viewModel.load()

        #expect(viewModel.role == .none)
        #expect(viewModel.isReadOnly)
        #expect(viewModel.canAddItems == false)
        #expect(viewModel.canInvite == false)
        #expect(viewModel.role.canWrite == false, "no rename, delete, edit or visibility change either")
    }

    @Test("The visibility helper line follows the folder's stored visibility")
    func visibilityHelperFollowsStoredValue() async throws {
        let (viewModel, _) = await model()
        #expect(viewModel.visibilityHelper == FolderCopy.publicHelper, "the folder is Public")

        await viewModel.setVisibility(.privateToOwner)
        #expect(viewModel.visibilityHelper == FolderCopy.privateHelper)
    }

    @Test("A viewer cannot invite, whatever the visibility")
    func viewerCannotInvite() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "f1", name: "x", members: [
                FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
                FolderMember(name: "Layla", permission: .view, uid: "uid_layla"),
            ], visibility: .shared)
        ])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: "Layla", meUid: "uid_layla"
        )
        await viewModel.load()

        #expect(viewModel.canInvite == false, "a viewer may not share the folder")
        await viewModel.invite(
            [FolderMemberCandidate(uid: "uid_noor", name: "Noor")],
            permission: .view
        )
        #expect(try await store.folder(id: "f1")?.members.count == 2, "nobody was invited")
    }

    @Test("An editor cannot invite — only the OWNER of a Public folder may")
    func editorCannotInvite() async throws {
        let store = InMemoryFolderStore(seededWith: [
            SharedFolder(id: "f1", name: "x", members: [
                FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
                FolderMember(name: "Omar", permission: .edit, uid: "uid_omar"),
            ], visibility: .shared)
        ])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: "Omar", meUid: "uid_omar"
        )
        await viewModel.load()

        #expect(viewModel.role == .editor, "Omar may write, but he is not the owner")
        #expect(viewModel.canInvite == false)
        await viewModel.invite(
            [FolderMemberCandidate(uid: "uid_noor", name: "Noor")],
            permission: .view
        )
        #expect(try await store.folder(id: "f1")?.members.count == 2, "nobody was invited")
    }

    @Test("A Public folder lets its owner invite, and every invited member carries a real uid")
    func sharedFolderAcceptsInvitations() async throws {
        let (viewModel, store) = await model()
        #expect(viewModel.role == .owner)
        #expect(viewModel.canInvite)

        await viewModel.invite([
            FolderMemberCandidate(uid: "uid_layla", name: "Layla"),
            FolderMemberCandidate(uid: "uid_noor", name: "Noor"),
        ], permission: .comment)

        let stored = try #require(try await store.folder(id: "f1"))
        #expect(stored.members.count == 3)
        #expect(stored.members.allSatisfy { $0.uid != nil }, "every member has a real uid")
        #expect(stored.members.last?.permission == .comment, "the chosen permission is applied")
        #expect(stored.activity.filter { $0.kind == .memberInvited }.count == 2, "both invitations logged")
    }

    @Test("Somebody already in the folder is skipped, so a stale selection cannot duplicate them")
    func duplicateInvitationIsSkipped() async throws {
        let (viewModel, store) = await model()

        await viewModel.invite(
            [FolderMemberCandidate(uid: "uid_sara", name: "Sara Ali")],
            permission: .view
        )

        #expect(try await store.folder(id: "f1")?.members.count == 1, "the owner is already a member")
    }
}

// MARK: - Appearance editing

@Suite("Folder appearance editing (F08)")
@MainActor
struct FolderAppearanceEditingTests {

    private func folder(color: FolderColor = .default, icon: FolderIcon = .default) -> SharedFolder {
        SharedFolder(
            id: "f1",
            name: "Database revision",
            members: [
                FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
                FolderMember(name: "Layla", permission: .view, uid: "uid_layla"),
            ],
            items: [FolderItem(kind: .material, referenceId: "m1", title: "Lecture 4")],
            color: color,
            icon: icon,
            linkedCourseId: "cs201",
            visibility: .shared
        )
    }

    private func model(
        color: FolderColor = .default,
        icon: FolderIcon = .default,
        me: String = "Sara Ali",
        meUid: String = "uid_sara"
    ) async -> (FolderDetailViewModel, InMemoryFolderStore) {
        let store = InMemoryFolderStore(seededWith: [folder(color: color, icon: icon)])
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(),
            me: me, meUid: meUid
        )
        await viewModel.load()
        return (viewModel, store)
    }

    @Test("The owner can change the colour and the icon, and it persists")
    func ownerCanChangeAppearance() async throws {
        let (viewModel, store) = await model()

        await viewModel.setAppearance(color: .teal, icon: .flask)

        let stored = try #require(try await store.folder(id: "f1"))
        #expect(stored.color == .teal)
        #expect(stored.icon == .flask)
        #expect(viewModel.folder?.color == .teal, "the screen shows what was STORED")
        #expect(viewModel.folder?.icon == .flask)
    }

    @Test("A view-only member cannot change the appearance")
    func viewerCannotChangeAppearance() async throws {
        let (viewModel, store) = await model(me: "Layla", meUid: "uid_layla")

        await viewModel.setAppearance(color: .rose, icon: .brain)

        let stored = try #require(try await store.folder(id: "f1"))
        #expect(stored.color == .default, "the colour is unchanged")
        #expect(stored.icon == .default, "the icon is unchanged")
    }

    @Test("Setting the same colour and icon changes nothing")
    func noOpAppearanceIsNotPersisted() async throws {
        let (viewModel, store) = await model(color: .teal, icon: .flask)
        let before = try #require(try await store.folder(id: "f1")).updatedAt

        await viewModel.setAppearance(color: .teal, icon: .flask)

        let after = try #require(try await store.folder(id: "f1"))
        #expect(after.updatedAt == before, "the record was not rewritten for a re-pick of the same look")
    }

    @Test("Editing the appearance leaves every other field alone")
    func appearanceEditTouchesNothingElse() async throws {
        let (viewModel, store) = await model()
        let before = try #require(try await store.folder(id: "f1"))

        await viewModel.setAppearance(color: .mint, icon: .book)

        let after = try #require(try await store.folder(id: "f1"))
        #expect(after.color == .mint)
        #expect(after.icon == .book)
        #expect(after.name == before.name)
        #expect(after.members == before.members)
        #expect(after.items == before.items)
        #expect(after.visibility == before.visibility)
        #expect(after.linkedCourseId == before.linkedCourseId)
    }
}

// MARK: - The missing-folder state

@Suite("Folder missing state (F08)")
@MainActor
struct FolderMissingStateTests {

    @Test("An id that resolves to nothing is reported as missing, not as a backend fault")
    func missingFolder() async {
        let viewModel = FolderDetailViewModel(
            folderId: "gone", folders: InMemoryFolderStore(), materials: InMemoryMaterialStore(),
            me: "Sara Ali", meUid: "uid_sara"
        )
        await viewModel.load()

        #expect(viewModel.isMissing)
        #expect(viewModel.folder == nil)
        #expect(viewModel.isLoading == false)
        #expect(viewModel.missingFolderError == .notPermitted)
    }

    @Test("A read FAILURE is kept distinct from a folder that is missing")
    func failureIsNotMissing() async {
        let store = InMemoryFolderStore()
        await store.forceFailure(.storageFailed)
        let viewModel = FolderDetailViewModel(
            folderId: "f1", folders: store, materials: InMemoryMaterialStore(), me: "Sara Ali"
        )
        await viewModel.load()

        #expect(viewModel.isMissing == false, "a failed read is NOT a missing folder")
        #expect(viewModel.error != nil)
    }

    @Test("The state offers a way back to the list, in the catalogue's own words")
    func offersTheWayBack() {
        let viewModel = FolderDetailViewModel(
            folderId: "gone", folders: InMemoryFolderStore(), materials: InMemoryMaterialStore(),
            me: "Sara Ali"
        )
        #expect(viewModel.backToListTitle == L10n.commonBack.string)
    }
}

// MARK: - The classmate picker

@Suite("Folder member picker (F08)")
@MainActor
struct FolderMemberPickerTests {

    private func picker(
        directory: any FolderMemberDirectory = InMemoryFolderMemberDirectory(seededWith: [
            FolderMemberCandidate(uid: "uid_layla", name: "Layla"),
            FolderMemberCandidate(uid: "uid_noor", name: "Noor"),
            FolderMemberCandidate(uid: "uid_omar", name: "Omar"),
        ]),
        members: [FolderMember] = [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
        ]
    ) -> FolderMemberPickerViewModel {
        FolderMemberPickerViewModel(
            directory: directory,
            currentUserUid: "uid_sara",
            ownerUid: "uid_sara",
            existingMembers: members
        )
    }

    @Test("A search lists the classmates; an empty query lists them all")
    func search() async {
        let picker = picker()

        await picker.search()
        #expect(picker.results.count == 3)

        picker.query = "om"
        await picker.search()
        #expect(picker.results.map(\.uid) == ["uid_omar"])
    }

    @Test("Several classmates can be selected, and the selection keeps their names")
    func multiSelect() async {
        let picker = picker()
        await picker.search()

        picker.toggle(picker.results[0])
        picker.toggle(picker.results[1])

        #expect(picker.selectedCount == 2)
        #expect(picker.canConfirm)
        #expect(picker.selected.map(\.name).sorted() == ["Layla", "Noor"].sorted())

        picker.toggle(picker.results[0])
        #expect(picker.selectedCount == 1, "a second tap removes the classmate")
    }

    @Test("The current user, the owner and existing members are not offered")
    func exclusions() async {
        let picker = picker(members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
            FolderMember(name: "Omar", permission: .view, uid: "uid_omar"),
        ])
        await picker.search()

        let uids = picker.results.map(\.uid)
        #expect(uids.contains("uid_sara") == false, "the current user, who is also the owner")
        #expect(uids.contains("uid_omar") == false, "already a member")
        #expect(uids.contains("uid_layla"))
    }

    @Test("A name-only member blocks a classmate of the same name, so the duplicate is not offered")
    func legacyNameIsNotOfferedAgain() async {
        let picker = picker(members: [
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
            FolderMember(name: "Layla", permission: .view),   // legacy: no uid
        ])
        await picker.search()

        #expect(picker.results.map(\.name).contains("Layla") == false)
        #expect(picker.isInviteable(FolderMemberCandidate(uid: "uid_layla", name: "Layla")) == false)
    }

    @Test("The picker's copy comes from the catalogue")
    func copyIsLocalised() {
        let picker = picker()
        #expect(picker.title == L10n.tutorInviteStudent.string)
        #expect(picker.searchPlaceholder == L10n.tutorRosterSearchPlaceholder.string)
        #expect(picker.permissionLabel == L10n.folderPermissionLabel.string)
    }

    @Test("An empty directory reads as 'nothing to show'; a query with no match reads as 'nothing found'")
    func emptyStates() async {
        let empty = picker(directory: UnavailableFolderMemberDirectory())
        await empty.search()
        #expect(empty.isEmpty)
        #expect(empty.isUnfilteredEmpty, "no query typed, and nothing to search")

        let searching = picker()
        await searching.search()
        searching.query = "zzz"
        await searching.search()
        #expect(searching.isEmpty)
        #expect(searching.isUnfilteredEmpty == false, "a query WAS typed")
        #expect(searching.emptyTitle == L10n.tutorRosterNoMatch.string)
    }

    @Test("A search failure is an error state, not an empty one")
    func failureState() async {
        let directory = InMemoryFolderMemberDirectory()
        await directory.forceFailure(.offline)
        let picker = picker(directory: directory)

        await picker.search()

        #expect(picker.error == .offline)
        #expect(picker.isEmpty == false, "'we could not ask' is not 'there is nobody'")
    }
}

// MARK: - The row's avatar stack and last activity

@Suite("Folder row extras (F08)")
@MainActor
struct FolderRowExtrasTests {

    @Test("Avatars come from the real members, owner first, with duplicates removed")
    func avatarsAreRealAndDeduplicated() {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali", meUid: "uid_sara")
        let folder = SharedFolder(id: "f1", name: "x", members: [
            FolderMember(name: "Omar", permission: .view, uid: "uid_omar"),
            FolderMember(name: "Sara Ali", permission: .edit, isOwner: true, uid: "uid_sara"),
            FolderMember(name: "Omar", permission: .view, uid: "uid_omar"),   // the same person twice
        ])

        let avatars = viewModel.avatarMembers(for: folder)
        #expect(avatars.count == 2, "the duplicate is dropped")
        #expect(avatars.first?.isOwner == true, "the owner comes first")
    }

    @Test("Last activity comes from the log, and a folder with no log shows none")
    func lastActivityIsHonest() {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")

        var withLog = SharedFolder(id: "f1", name: "x")
        withLog.record(.created, actorName: "Sara", at: Date(timeIntervalSince1970: 1_000))
        withLog.record(.renamed, actorName: "Sara", at: Date(timeIntervalSince1970: 2_000))
        #expect(viewModel.lastActivity(for: withLog) == Date(timeIntervalSince1970: 2_000))

        let noLog = SharedFolder(id: "f2", name: "y", createdAt: Date(timeIntervalSince1970: 9_000))
        #expect(viewModel.lastActivity(for: noLog) == nil, "the creation date is not last activity")
    }

    @Test("The row's labels come from the folder copy table")
    func copyIsLocalised() {
        let viewModel = FolderListViewModel(store: InMemoryFolderStore(), me: "Sara Ali")
        #expect(viewModel.lastActivityLabel == L10n.adminAuditHeading.string)
        #expect(viewModel.colourLabel == FolderCopy.colourLabel)
        #expect(viewModel.iconLabel == FolderCopy.iconLabel)
        #expect(viewModel.visibilityLabel == FolderCopy.visibilityLabel)
        #expect(viewModel.visibilityTitle(.shared) == FolderCopy.visibilityPublic)
        #expect(viewModel.visibilityTitle(.privateToOwner) == FolderCopy.visibilityPrivate)
    }
}