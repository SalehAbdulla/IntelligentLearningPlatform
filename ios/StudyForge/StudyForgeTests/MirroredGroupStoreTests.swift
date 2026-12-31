
//
//  MirroredGroupStoreTests.swift
//  StudyForgeTests
//
//  The mirror must behave exactly like the local store. With nobody signed in there is nothing to copy,
//  so these tests never reach Firestore.
//

import Testing
import Foundation
@testable import StudyForge

struct MirroredGroupStoreTests {

    private func makeStore() -> MirroredGroupStore {
        MirroredGroupStore(
            local: InMemoryGroupStore(),
            auth: MockAuthService(initialState: .signedOut, latency: .zero)
        )
    }

    @Test func addedGroupIsReadBack() async throws {
        let store = makeStore()
        let group = StudyGroup(name: "Mobile revision")

        try await store.add(group)

        let all = try await store.all()
        #expect(all.map(\.id) == [group.id])
        #expect(try await store.group(id: group.id)?.name == "Mobile revision")
    }

    @Test func groupIsFoundByItsInviteCode() async throws {
        let store = makeStore()
        let group = StudyGroup(name: "Swift", inviteCode: "ABC234")

        try await store.add(group)

        #expect(try await store.group(withInviteCode: " abc234 ")?.id == group.id)
    }

    @Test func deletedGroupIsGone() async throws {
        let store = makeStore()
        let group = StudyGroup(name: "Delete me")
        try await store.add(group)

        try await store.delete(id: group.id)

        #expect(try await store.all().isEmpty)
    }
}
