//
//  MirroredFolderStoreTests.swift
//  StudyForgeTests
//
//  The mirror must behave exactly like the local store. With nobody signed in there is nothing to copy,
//  so these tests never reach Firestore.
//

import Testing
import Foundation
@testable import StudyForge

struct MirroredFolderStoreTests {

    private func makeStore() -> MirroredFolderStore {
        MirroredFolderStore(
            local: InMemoryFolderStore(),
            auth: MockAuthService(initialState: .signedOut, latency: .zero)
        )
    }

    @Test func addedFolderIsReadBack() async throws {
        let store = makeStore()
        let folder = SharedFolder(name: "Mobile notes")

        try await store.add(folder)

        let all = try await store.all()
        #expect(all.map(\.id) == [folder.id])
        #expect(try await store.folder(id: folder.id)?.name == "Mobile notes")
    }

    @Test func savingAgainReplacesTheFolder() async throws {
        let store = makeStore()
        var folder = SharedFolder(name: "Before")
        try await store.add(folder)

        folder.name = "After"
        try await store.add(folder)

        let all = try await store.all()
        #expect(all.count == 1)
        #expect(all.first?.name == "After")
    }

    @Test func deletedFolderIsGone() async throws {
        let store = makeStore()
        let folder = SharedFolder(name: "Delete me")
        try await store.add(folder)

        try await store.delete(id: folder.id)

        #expect(try await store.all().isEmpty)
        #expect(try await store.folder(id: folder.id) == nil)
    }
}
