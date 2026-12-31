//
//  MaterialEditTests.swift
//  StudyForgeTests
//
//  C10's edit sheet: renaming a material, retagging it and refiling it under a course — without
//  disturbing anything the student did not edit.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Material edit")
@MainActor
struct MaterialEditTests {

    private func material(
        id: String = "m1",
        title: String = "Lecture 4",
        courseId: String? = "cs201",
        tags: [String] = ["databases"],
        pageCount: Int? = 22,
        storagePath: String? = "pub_123"
    ) -> Material {
        Material(
            id: id,
            title: title,
            courseId: courseId,
            source: .pdf,
            text: "Normalisation removes redundancy.",
            pageCount: pageCount,
            tags: tags,
            storagePath: storagePath
        )
    }

    @Test("The editor opens pre-filled from the material")
    func opensPrefilled() {
        let vm = MaterialEditViewModel(material: material(), store: InMemoryMaterialStore())

        #expect(vm.title == "Lecture 4")
        #expect(vm.tagsText == "databases")
        #expect(vm.courseId == "cs201")
        #expect(vm.hasChanges == false)
        #expect(vm.canSave == false)
    }

    @Test("The title is required: blank or spaces-only is refused")
    func titleRequired() {
        let vm = MaterialEditViewModel(material: material(), store: InMemoryMaterialStore())

        vm.title = "   "
        #expect(vm.titleError == L10n.materialEditTitleRequired.string)
        #expect(vm.canSave == false)

        vm.title = "  New name  "
        #expect(vm.titleError == nil)
        #expect(vm.trimmedTitle == "New name")
        #expect(vm.hasChanges)
        #expect(vm.canSave)
    }

    @Test("Tags are comma-separated, trimmed, de-duplicated case-insensitively")
    func tagsAreParsed() {
        let vm = MaterialEditViewModel(material: material(), store: InMemoryMaterialStore())

        vm.tagsText = " databases ,  SQL,, SQL , indexing "
        #expect(vm.tags == ["databases", "SQL", "indexing"])
    }

    @Test("An empty course field means a loose material (nil), not an empty id")
    func emptyCourseIsNil() {
        let vm = MaterialEditViewModel(material: material(), store: InMemoryMaterialStore())

        vm.courseId = "   "
        #expect(vm.trimmedCourseId == nil)
        #expect(vm.hasChanges)
    }

    @Test("Saving writes the new title, tags and course, and leaves everything else alone")
    func saveWritesAndPreservesRest() async throws {
        let store = InMemoryMaterialStore(seededWith: [material()])
        let vm = MaterialEditViewModel(material: material(), store: store)

        vm.title = "  Renamed lecture  "
        vm.tagsText = "databases, sql"
        vm.courseId = "cs204"

        let saved = await vm.save()
        #expect(saved?.id == "m1")
        #expect(saved?.title == "Renamed lecture")
        #expect(saved?.tags == ["databases", "sql"])
        #expect(saved?.courseId == "cs204")
        // Untouched fields survive the write.
        #expect(saved?.pageCount == 22)
        #expect(saved?.storagePath == "pub_123")
        #expect(saved?.text == "Normalisation removes redundancy.")

        let stored = try await store.material(id: "m1")
        #expect(stored == saved)
    }

    @Test("Nothing to change means nothing to save")
    func saveIsNoOpWithoutChanges() async {
        let store = InMemoryMaterialStore(seededWith: [material()])
        let vm = MaterialEditViewModel(material: material(), store: store)

        let result = await vm.save()
        #expect(result == nil)
    }

    @Test("A store failure surfaces as the app's error and leaves the material as it was")
    func saveFailure() async throws {
        let store = InMemoryMaterialStore(seededWith: [material()])
        await store.forceFailure(.storageFailed)
        let vm = MaterialEditViewModel(material: material(), store: store)
        vm.title = "Changed"

        let result = await vm.save()
        #expect(result == nil)
        #expect(vm.error != nil)

        await store.forceFailure(nil)
        let stored = try await store.material(id: "m1")
        #expect(stored?.title == "Lecture 4")
    }
}
