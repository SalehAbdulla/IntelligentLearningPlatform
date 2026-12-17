//
//  LibraryFilterTests.swift
//  StudyForgeTests
//
//  C09's filter: narrowing by type and tag, on top of the search query.
//
//  The important cases are the interaction with search (a filter narrows; it does not replace the
//  query), the facets being derived from what the library holds, and the empty filter leaving a
//  library nobody has filtered exactly as it was.
//

import Testing
@testable import StudyForge

@Suite("C09 library filter")
@MainActor
struct LibraryFilterTests {

    private func material(
        _ title: String,
        source: MaterialSource = .pdf,
        tags: [String] = [],
        text: String? = nil
    ) -> Material {
        Material(
            title: title,
            source: source,
            text: text ?? "\(title) body",
            tags: tags
        )
    }

    private func loaded(_ materials: [Material]) async -> MaterialLibraryViewModel {
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: materials)
        )
        await viewModel.load()
        return viewModel
    }

    @Test("An empty filter narrows nothing")
    func emptyFilterIsIdentity() async {
        let viewModel = await loaded([
            material("A", source: .pdf),
            material("B", source: .image),
        ])
        #expect(viewModel.hasActiveFilter == false)
        #expect(viewModel.visibleMaterials.count == 2)
    }

    @Test("A type filter keeps only that source")
    func sourceFilter() async {
        let viewModel = await loaded([
            material("Lecture", source: .pdf),
            material("Photo", source: .image),
        ])
        viewModel.filter.source = .image
        #expect(viewModel.visibleMaterials.map(\.title) == ["Photo"])
        #expect(viewModel.hasActiveFilter)
    }

    @Test("A tag filter keeps only materials carrying that tag, and both facets AND together")
    func tagAndSourceFiltersCombine() async {
        let viewModel = await loaded([
            material("Tagged PDF", source: .pdf, tags: ["databases"]),
            material("Tagged Image", source: .image, tags: ["databases"]),
            material("Untagged PDF", source: .pdf),
        ])
        viewModel.filter.tag = "databases"
        #expect(Set(viewModel.visibleMaterials.map(\.title)) == ["Tagged PDF", "Tagged Image"])

        viewModel.filter.source = .pdf
        #expect(viewModel.visibleMaterials.map(\.title) == ["Tagged PDF"])
    }

    @Test("The filter narrows the search results rather than replacing the query")
    func filterANDsWithQuery() async {
        let viewModel = await loaded([
            material("Normalisation notes", source: .pdf),
            material("Normalisation slides", source: .image),
            material("Databases", source: .pdf),
        ])
        viewModel.query = "normalisation"
        viewModel.filter.source = .image

        #expect(viewModel.visibleMaterials.map(\.title) == ["Normalisation slides"])
    }

    @Test("The facets offered are the ones the library actually holds")
    func availableFacetsComeFromTheLibrary() async {
        let viewModel = await loaded([
            material("A", source: .pdf, tags: ["databases"]),
            material("B", source: .text, tags: ["unix", "databases"]),
        ])
        #expect(viewModel.availableSources == [.pdf, .text])
        #expect(viewModel.availableTags == ["databases", "unix"])
    }

    @Test("Filtering to nothing is reported, and clearing brings the library back")
    func noMatchesWhenFilterEmptiesTheList() async {
        let viewModel = await loaded([material("PDF only", source: .pdf)])
        viewModel.filter.tag = "no-such-tag"

        #expect(viewModel.visibleMaterials.isEmpty)
        #expect(viewModel.hasNoMatches)

        viewModel.filter = MaterialFilter()
        #expect(viewModel.visibleMaterials.count == 1)
    }
}
