//
//  CoachHistoryTests.swift
//  StudyForgeTests
//
//  The previous-chats list: five on H01, all of them behind "Show more".
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Previous chats (F15)")
struct CoachHistoryTests {

    /// Chat "0" is the newest.
    private func makeViewModel(chats: Int) async throws -> CoachHomeViewModel {
        let store = InMemoryCoachStore()
        for index in 0..<chats {
            try await store.upsert(CoachThread(
                id: "\(index)",
                title: "Chat \(index)",
                updatedAt: Date(timeIntervalSince1970: 1_000_000 - Double(index) * 60)
            ))
        }
        let materials = InMemoryMaterialStore()
        let service = CoachService(
            retrieval: LocalRetrievalService(),
            router: AIRouter(providers: [:], governor: AICostGovernor()),
            materials: materials
        )
        let viewModel = CoachHomeViewModel(store: store, materials: materials, service: service)
        await viewModel.load()
        return viewModel
    }

    @Test("Exactly five chats are all shown, with no Show more")
    func fiveNeedNoMore() async throws {
        let viewModel = try await makeViewModel(chats: 5)

        #expect(viewModel.recentThreads.count == 5)
        #expect(!viewModel.hasMoreThreads)
    }

    @Test("Past five, the newest five are shown and the rest stay reachable")
    func moreThanFive() async throws {
        let viewModel = try await makeViewModel(chats: 7)

        #expect(viewModel.recentThreads.map(\.id) == ["0", "1", "2", "3", "4"])
        #expect(viewModel.hasMoreThreads)
        #expect(viewModel.threads.count == 7)
    }

    @Test("Deleting a recent chat brings the next one up")
    func deletionRefills() async throws {
        let viewModel = try await makeViewModel(chats: 6)

        await viewModel.delete(try #require(viewModel.threads.first))

        #expect(viewModel.recentThreads.map(\.id) == ["1", "2", "3", "4", "5"])
        #expect(!viewModel.hasMoreThreads)
    }

    @Test("Deleting the last chat leaves the empty state")
    func deletingLast() async throws {
        let viewModel = try await makeViewModel(chats: 1)

        await viewModel.delete(try #require(viewModel.threads.first))

        #expect(viewModel.isEmpty)
    }
}
