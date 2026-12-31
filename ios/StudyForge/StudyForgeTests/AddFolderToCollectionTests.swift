//
//  AddFolderToCollectionTests.swift
//  StudyForgeTests
//
//  Verifies that adding a folder to a collection stores one reference with its name snapshot.
//

import Testing
@testable import StudyForge

@Suite("Add folder to collection")
@MainActor
struct AddFolderToCollectionTests {

    @Test("Folder bookmark saves the folder id and name without duplicates")
    func savesFolderAndSkipsDuplicate() async throws {
        let collection = BookmarkCollection(id: "collection-1", name: "Study")
        let store = InMemoryBookmarkStore(seededWith: [collection])
        let viewModel = CollectionDetailViewModel(collectionId: collection.id, store: store)
        let folder = SharedFolder(id: "folder-1", name: "Biology revision")
        await viewModel.load()

        await viewModel.addFolder(folder)
        await viewModel.addFolder(folder)

        let saved = try await store.collection(id: collection.id)?.bookmarks
        #expect(saved?.count == 1)
        #expect(saved?.first?.kind == .folder)
        #expect(saved?.first?.referenceId == folder.id)
        #expect(saved?.first?.title == folder.name)
    }
}
