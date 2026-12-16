//
//  PastedLinkTests.swift
//  StudyForgeTests
//
//  F02 C03 — the source picker's fourth source, a pasted link. The decision under test is that a link
//  is kept as a REFERENCE: the URL is the material's text, so the same page pasted twice is a duplicate,
//  and nothing pretends the page was read.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Import pasted link")
@MainActor
struct PastedLinkTests {

    private func model(_ store: InMemoryMaterialStore = InMemoryMaterialStore()) -> ImportMaterialViewModel {
        ImportMaterialViewModel(
            store: store,
            media: InMemoryMediaStorageService(),
            courseId: "CS201",
            courseTitle: "Data Structures"
        )
    }

    @Test("A web link is stored as a reference, not as read text")
    func storesReference() async throws {
        let store = InMemoryMaterialStore()
        let sut = model(store)
        sut.source = .link
        sut.linkText = "https://example.edu/notes/lecture-4-graphs"

        await sut.importPastedLink()

        let stored = try #require(try await store.all().first)
        #expect(stored.source == .link)
        // The URL is the text: the reader shows what the student can open, and the library's duplicate
        // check compares links by address rather than by a fake body.
        #expect(stored.text == "https://example.edu/notes/lecture-4-graphs")
        #expect(stored.courseId == "CS201")
        #expect(sut.linkError == nil)
    }

    @Test("A title is derived when the student does not type one")
    func derivesTitle() async throws {
        let store = InMemoryMaterialStore()
        let sut = model(store)
        sut.linkText = "https://example.edu/notes/lecture-4-graphs"

        await sut.importPastedLink()

        let stored = try #require(try await store.all().first)
        #expect(stored.title == "Lecture 4 graphs")
    }

    @Test("A typed title wins over the derived one")
    func typedTitleWins() async throws {
        let store = InMemoryMaterialStore()
        let sut = model(store)
        sut.linkText = "https://example.edu/notes/lecture-4-graphs"
        sut.title = "Graph theory — week 4"

        await sut.importPastedLink()

        let stored = try #require(try await store.all().first)
        #expect(stored.title == "Graph theory — week 4")
    }

    @Test("Only http and https are accepted")
    func rejectsNonWebSchemes() async {
        let store = InMemoryMaterialStore()
        let sut = model(store)

        for candidate in ["mailto:tutor@example.edu", "javascript:alert(1)", "example.edu/notes", "not a link"] {
            sut.linkText = candidate
            await sut.importPastedLink()

            // Nothing stored and the field explains itself — a silent no-op would read as a broken button.
            #expect(sut.linkError != nil, "\(candidate) should be rejected")
        }
        #expect(try! await store.all().isEmpty)
    }

    @Test("A bare domain derives its title from the host")
    func bareDomainUsesHost() {
        let url = ImportMaterialViewModel.referenceURL(from: "https://example.edu")
        #expect(url != nil)
        #expect(ImportMaterialViewModel.derivedTitle(from: url!) == "example.edu")
    }

    @Test("The same link pasted twice is offered as a duplicate, not added silently")
    func duplicateLinkIsDetected() async throws {
        let store = InMemoryMaterialStore()
        let sut = model(store)
        sut.linkText = "https://example.edu/notes/lecture-4"

        await sut.importPastedLink()
        await sut.importPastedLink()

        // The second attempt is held for the student's decision (replace / keep both), so the library
        // still holds one copy rather than two identical rows.
        #expect(sut.duplicate != nil)
        #expect(try await store.all().count == 1)
    }
}
