//
//  LibrarySortTests.swift
//  StudyForgeTests
//
//  C08's "Newest" control is the one thing the frame asks for that the library did not have. The
//  order has to be real — a control that changes nothing is worse than no control — so these tests
//  pin both orders and the interaction with search.
//

import Testing
@testable import StudyForge

@Suite("C08 library sort")
@MainActor
struct LibrarySortTests {

    private func material(_ title: String, daysAgo: Double) -> Material {
        Material(
            title: title,
            source: .pdf,
            text: "\(title) body",
            createdAt: .now.addingTimeInterval(-86_400 * daysAgo)
        )
    }

    private func loaded(_ materials: [Material]) async -> MaterialLibraryViewModel {
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: materials)
        )
        await viewModel.load()
        return viewModel
    }

    @Test("Newest is the default order")
    func newestIsDefault() async {
        let viewModel = await loaded([
            material("Older", daysAgo: 3),
            material("Newest", daysAgo: 0),
            material("Middle", daysAgo: 1),
        ])
        #expect(viewModel.sort == .newest)
        #expect(viewModel.visibleMaterials.map(\.title) == ["Newest", "Middle", "Older"])
    }

    @Test("Title order reads numbers as numbers")
    func titleUsesStandardComparison() async {
        let viewModel = await loaded([
            material("Lecture 10", daysAgo: 2),
            material("Lecture 9", daysAgo: 1),
            material("Lecture 1", daysAgo: 0),
        ])
        viewModel.sort = .title
        // A code-point sort would put "Lecture 10" before "Lecture 9"; `localizedStandardCompare`
        // is what makes the list read the way the titles do.
        #expect(viewModel.visibleMaterials.map(\.title) == ["Lecture 1", "Lecture 9", "Lecture 10"])
    }

    @Test("Sorting applies to search results, not to the whole library")
    func sortAppliesToMatches() async {
        let viewModel = await loaded([
            material("Trees lecture", daysAgo: 2),
            material("Chemistry notes", daysAgo: 1),
            material("Trees summary", daysAgo: 0),
        ])
        viewModel.query = "Trees"
        #expect(viewModel.visibleMaterials.map(\.title) == ["Trees summary", "Trees lecture"])

        viewModel.sort = .title
        #expect(viewModel.visibleMaterials.map(\.title) == ["Trees lecture", "Trees summary"])
    }
}
