//
//  MaterialLibraryTests.swift
//  StudyForgeTests
//
//  Tests for C08, the library screen.
//
//  The load-bearing one is `noMatchesIsNotEmptiness`: telling a student who mistyped that they
//  have no materials would read as though their library had been wiped, so "nothing matched" and
//  "nothing stored" are kept as different states.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Material library (C08)")
@MainActor
struct MaterialLibraryTests {

    private func material(
        title: String,
        text: String = "body text",
        tags: [String] = [],
        createdAt: Date = .now
    ) -> Material {
        Material(title: title, source: .pdf, text: text, tags: tags, createdAt: createdAt)
    }

    @Test("An empty store shows the empty state, not a failed one")
    func emptyLibrary() async {
        let viewModel = MaterialLibraryViewModel(store: InMemoryMaterialStore())

        await viewModel.load()

        #expect(viewModel.isEmpty)
        #expect(viewModel.error == nil)
        #expect(viewModel.visibleMaterials.isEmpty)
        #expect(viewModel.hasNoMatches == false)
    }

    @Test("A populated store shows the materials, newest first")
    func loadedLibrary() async {
        let store = InMemoryMaterialStore(seededWith: [
            material(title: "Older", createdAt: .now.addingTimeInterval(-3600)),
            material(title: "Newer"),
        ])
        let viewModel = MaterialLibraryViewModel(store: store)

        await viewModel.load()

        #expect(viewModel.visibleMaterials.map(\.title) == ["Newer", "Older"])
        #expect(viewModel.isEmpty == false)
    }

    @Test("Search matches the title, the tags and the extracted text")
    func searchMatchesTitleTagsAndText() async {
        let store = InMemoryMaterialStore(seededWith: [
            material(
                title: "Lecture 4",
                text: "normalisation removes redundancy",
                tags: ["databases"]
            ),
            material(
                title: "Big-O sheet",
                text: "binary search is logarithmic",
                tags: ["complexity"]
            ),
        ])
        let viewModel = MaterialLibraryViewModel(store: store)
        await viewModel.load()

        viewModel.query = "lecture"
        #expect(viewModel.visibleMaterials.map(\.title) == ["Lecture 4"])

        // A tag.
        viewModel.query = "complex"
        #expect(viewModel.visibleMaterials.map(\.title) == ["Big-O sheet"])

        // A word INSIDE the document — which is what "searchable" means in the brief.
        viewModel.query = "redundancy"
        #expect(viewModel.visibleMaterials.map(\.title) == ["Lecture 4"])
    }

    @Test("Search is case-insensitive and ignores surrounding whitespace")
    func searchIsForgiving() async {
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: [material(title: "Lecture 4")])
        )
        await viewModel.load()

        viewModel.query = "  LECTURE  "

        #expect(viewModel.visibleMaterials.count == 1)
    }

    @Test("No matches is a different state from an empty library")
    func noMatchesIsNotEmptiness() async {
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: [material(title: "Lecture 4")])
        )
        await viewModel.load()

        viewModel.query = "nothing matches this"

        #expect(viewModel.hasNoMatches)
        #expect(viewModel.isEmpty == false)
    }

    @Test("Deleting the last material leaves the library empty")
    func deletingTheLastMaterialEmptiesTheLibrary() async {
        let store = InMemoryMaterialStore(seededWith: [material(title: "Only one")])
        let viewModel = MaterialLibraryViewModel(store: store)
        await viewModel.load()
        let only = viewModel.visibleMaterials[0]

        await viewModel.delete(only)

        // The view model reloads rather than mutating its array, so the empty state appears.
        #expect(viewModel.isEmpty)
    }

    @Test("F02-f: the delete confirmation names the material, and offers Delete and Cancel")
    func deleteConfirmationCopyNamesTheMaterial() {
        let viewModel = MaterialLibraryViewModel(store: InMemoryMaterialStore())
        let item = material(title: "Organic Chemistry Notes")

        let title = viewModel.deleteConfirmTitle(for: item)
        let message = viewModel.deleteConfirmMessage(for: item)

        #expect(title.contains("Organic Chemistry Notes"))
        #expect(message.contains("Organic Chemistry Notes"))
        // The destructive choice is labelled Delete; the escape is Cancel.
        #expect(viewModel.deleteConfirmAction == L10n.commonDelete.string)
        #expect(viewModel.deleteConfirmCancel == L10n.commonCancel.string)
    }

    @Test("F02-f: deleting a confirmed material removes exactly that one and keeps the rest")
    func deleteConfirmedRemovesOnlyThatMaterial() async {
        let first = material(title: "Keep me")
        let second = material(title: "Delete me")
        let store = InMemoryMaterialStore(seededWith: [first, second])
        let viewModel = MaterialLibraryViewModel(store: store)
        await viewModel.load()
        let target = try? viewModel.visibleMaterials.first { $0.id == second.id }

        await viewModel.delete(try! #require(target))

        #expect(viewModel.visibleMaterials.count == 1)
        #expect(viewModel.visibleMaterials.first?.id == first.id)
    }

    @Test("A store failure is reported rather than swallowed")
    func failureIsReported() async {
        let store = InMemoryMaterialStore()
        await store.forceFailure(.storageFailed)
        let viewModel = MaterialLibraryViewModel(store: store)

        await viewModel.load()

        #expect(viewModel.error == AppError.server(reference: "material-store-failed"))
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = MaterialLibraryViewModel(store: InMemoryMaterialStore())

        #expect(viewModel.title == L10n.libraryTitle.string)
        #expect(viewModel.searchPrompt == L10n.librarySearchPlaceholder.string)
        #expect(viewModel.emptyTitle == L10n.libraryEmptyTitle.string)
        #expect(viewModel.emptyBody == L10n.libraryEmptyBody.string)
        #expect(viewModel.noMatchesTitle == L10n.libraryNoMatchesTitle.string)
        #expect(viewModel.noMatchesBody == L10n.libraryNoMatchesBody.string)
    }

    @Test("Every source has a name and an icon")
    func everySourceIsNamed() {
        for source in MaterialSource.allCases {
            #expect(!source.title.isEmpty, "\(source) has no name")
            #expect(!source.symbolName.isEmpty, "\(source) has no icon")
        }
    }

    // MARK: - A3: cloud state

    @Test("A material with no stored path is not in the cloud, and says nothing about it")
    func localMaterialIsNotInCloud() {
        let viewModel = MaterialLibraryViewModel(store: InMemoryMaterialStore())
        let local = material(title: "A Brief History of Unix")

        #expect(local.isInCloud == false)
        #expect(
            viewModel.accessibilityLabel(for: local) == "A Brief History of Unix, PDF",
            "a material with no cloud copy must not claim one"
        )
    }

    @Test("A material with a stored path is in the cloud, and the row says so to VoiceOver")
    func cloudMaterialSpeaksItsCopy() {
        let viewModel = MaterialLibraryViewModel(store: InMemoryMaterialStore())
        let stored = Material(
            title: "A Brief History of Unix",
            source: .pdf,
            text: "body",
            storagePath: "studyforge/studyforge/unix.pdf"
        )

        #expect(stored.isInCloud)
        #expect(
            viewModel.accessibilityLabel(for: stored)
                == "A Brief History of Unix, PDF, \(L10n.libraryInCloudA11y.string)"
        )
    }

    @Test("An empty storage path is not a cloud copy — a blank string proves nothing")
    func emptyStoragePathIsNotCloud() {
        let blank = Material(title: "Empty path", source: .pdf, text: "body", storagePath: "")
        #expect(blank.isInCloud == false)
    }

    @Test("Downloading fetches back the object the upload wrote")
    func downloadFetchesTheStoredObject() async throws {
        let media = InMemoryMediaStorageService()
        let stored = try await media.upload(
            Data("pdf bytes".utf8),
            fileName: "unix.pdf",
            kind: .document
        )
        let material = Material(
            title: "A Brief History of Unix",
            source: .pdf,
            text: "body",
            storagePath: stored.path
        )
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: [material]),
            media: media
        )

        #expect(viewModel.canDownload(material))
        await viewModel.download(material)

        // A full round trip: the path came from a real upload, so a wrong object or a wrong kind
        // would 404 and leave `downloadError` set.
        #expect(viewModel.isDownloaded(material))
        #expect(viewModel.downloadError == nil)
        #expect(viewModel.canDownload(material) == false)
    }

    @Test("A missing cloud object fails loudly, and does not claim to be downloaded")
    func downloadFailureIsReported() async {
        let media = InMemoryMediaStorageService()
        let ghost = Material(
            title: "Deleted upstream",
            source: .pdf,
            text: "body",
            storagePath: "studyforge/studyforge/gone.pdf"
        )
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(seededWith: [ghost]),
            media: media
        )

        await viewModel.download(ghost)

        #expect(viewModel.isDownloaded(ghost) == false)
        #expect(viewModel.downloadError != nil)
        // Still offered, so the student can retry once the object is back.
        #expect(viewModel.canDownload(ghost))
    }

    @Test("Pasted text has no file, so it offers no download")
    func textMaterialHasNothingToDownload() {
        let pasted = Material(title: "Notes", source: .text, text: "typed in")
        let viewModel = MaterialLibraryViewModel(
            store: InMemoryMaterialStore(),
            media: InMemoryMediaStorageService()
        )

        #expect(pasted.isInCloud == false)
        #expect(viewModel.canDownload(pasted) == false)
        // And the kind mapping refuses to guess one, which is what stops a 404 from the host.
        #expect(MaterialLibraryViewModel.mediaKind(for: pasted) == nil)
    }

    @Test("The cloud count follows the VISIBLE materials, not the whole library")
    func cloudCountFollowsTheFilter() async {
        let store = InMemoryMaterialStore(seededWith: [
            Material(title: "Unix history", source: .pdf, text: "a", storagePath: "p1"),
            Material(title: "Unix tools", source: .pdf, text: "b", storagePath: "p2"),
            Material(title: "Databases", source: .pdf, text: "c"),
        ])
        let viewModel = MaterialLibraryViewModel(store: store)
        await viewModel.load()

        #expect(viewModel.cloudCopyCount == 2)

        // Filtering to the one local material must move the count with it, so a summary line
        // built on this can never disagree with the badges on screen.
        viewModel.query = "Databases"
        #expect(viewModel.cloudCopyCount == 0)
    }
}
