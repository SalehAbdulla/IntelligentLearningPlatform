//
//  LibraryBrowseStateTests.swift
//  StudyForgeTests
//
//  F02-e — the library's search text, sort and filter survive a relaunch.
//
//  The failure these guard: a student closes the app on a filtered search and comes back to a
//  blank search bar and a list re-sorted to Newest, i.e. the view is lost on every relaunch.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Library browse state persistence (F02-e)")
@MainActor
struct LibraryBrowseStateTests {

    private func material(_ title: String, source: MaterialSource = .pdf) -> Material {
        Material(title: title, source: source, text: "body")
    }

    @Test("A relaunch with the same store restores the query, sort and filter")
    func roundTripRestoresOnRelaunch() async {
        let stateStore = InMemoryLibraryBrowseStateStore()
        let materials = InMemoryMaterialStore(seededWith: [material("A"), material("B")])

        // First launch: the student searches, sorts by title, filters to image.
        let first = MaterialLibraryViewModel(store: materials, browseState: stateStore)
        await first.load()
        first.query = "chem"
        first.sort = .title
        first.filter = MaterialFilter(source: .image, tag: "exam")
        first.saveBrowseState()

        // Second launch: a NEW view model over the SAME store.
        let second = MaterialLibraryViewModel(store: materials, browseState: stateStore)
        await second.load()

        #expect(second.query == "chem")
        #expect(second.sort == .title)
        #expect(second.filter.source == .image)
        #expect(second.filter.tag == "exam")
    }

    @Test("A fresh install has no saved state, so it starts blank with the default sort")
    func freshInstallStartsClean() async {
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(),
            browseState: InMemoryLibraryBrowseStateStore()
        )
        await viewModel.load()

        #expect(viewModel.query == "")
        #expect(viewModel.sort == .newest)
        #expect(viewModel.filter.isEmpty)
    }

    @Test("A stored value that is no longer a valid sort is ignored rather than crashing")
    func staleSortRawIsIgnored() async {
        let stateStore = InMemoryLibraryBrowseStateStore(
            state: LibraryBrowseState(query: "x", sortRaw: "made-up", sourceRaw: nil, tag: nil)
        )
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(),
            browseState: stateStore
        )
        await viewModel.load()

        #expect(viewModel.query == "x")
        #expect(viewModel.sort == .newest)   // fell back to the default
    }

    @Test("The production store round-trips through UserDefaults")
    func userDefaultsRoundTrip() {
        let defaults = UserDefaults(suiteName: "test.library.browse.\(UUID().uuidString)")!
        let store = UserDefaultsLibraryBrowseStateStore(defaults: defaults)
        #expect(store.load() == nil)

        let state = LibraryBrowseState(query: "algebra", sortRaw: "title", sourceRaw: "pdf", tag: "math")
        store.save(state)

        #expect(store.load() == state)
    }
}
