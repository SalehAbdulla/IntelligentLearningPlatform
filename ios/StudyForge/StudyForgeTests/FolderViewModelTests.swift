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
            folder: folder(members: [FolderMember(name: "Omar", permission: .view)])
        )

        await viewModel.addMember(name: "omar", permission: .edit)

        #expect(viewModel.memberError == L10n.folderMemberExists.string)
        #expect(viewModel.members.count == 1, "no duplicate was added")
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