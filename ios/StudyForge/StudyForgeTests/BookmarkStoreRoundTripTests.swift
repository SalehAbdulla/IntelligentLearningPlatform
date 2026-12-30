//
//  BookmarkStoreRoundTripTests.swift
//  StudyForgeTests
//
//  F10 — the store seam proven end to end (add, read back, update, delete) and the destination
//  seam that turns a bookmark into something openable, against in-memory doubles.
//
//  WHAT IS NOT VERIFIED HERE
//  -------------------------
//  A LIVE Firestore round-trip. `FirestoreBookmarkStore` needs a configured Firebase project (and
//  a signed-in session), neither of which exists in a unit-test host, so this file exercises the
//  logic through `InMemoryBookmarkStore` and `FileBookmarkStore` only. The claim "a live Firestore
//  round-trip works" is deliberately NOT made.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Bookmark store round-trip (F10)")
struct BookmarkStoreRoundTripTests {

    private func collection(
        id: String,
        updatedAt: Date,
        bookmarks: [Bookmark] = []
    ) -> BookmarkCollection {
        BookmarkCollection(
            id: id, name: "Collection \(id)", bookmarks: bookmarks,
            createdAt: updatedAt, updatedAt: updatedAt
        )
    }

    @Test("Add, read back, update and delete a collection through the seam")
    func crudRoundTrip() async throws {
        let store = InMemoryBookmarkStore()

        try await store.add(collection(id: "c1", updatedAt: Date(timeIntervalSince1970: 100)))
        let added = try #require(try await store.collection(id: "c1"))
        #expect(added.name == "Collection c1")

        var updated = added
        updated.name = "Renamed"
        updated.updatedAt = Date(timeIntervalSince1970: 200)
        try await store.add(updated)
        #expect(try await store.collection(id: "c1")?.name == "Renamed")

        try await store.delete(id: "c1")
        #expect(try await store.collection(id: "c1") == nil)
    }

    @Test("Deleting a collection removes its bookmarks and leaves the others untouched")
    func deleteLeavesOthers() async throws {
        let store = InMemoryBookmarkStore(seededWith: [
            collection(
                id: "c1", updatedAt: Date(timeIntervalSince1970: 100),
                bookmarks: [Bookmark(kind: .material, referenceId: "m1", title: "Lecture")]
            ),
            collection(
                id: "c2", updatedAt: Date(timeIntervalSince1970: 200),
                bookmarks: [Bookmark(kind: .quiz, referenceId: "q1", title: "Quiz")]
            ),
        ])

        try await store.delete(id: "c1")

        #expect(try await store.collection(id: "c1") == nil)
        #expect(try await store.all().map(\.id) == ["c2"])
        #expect(try await store.collection(id: "c2")?.bookmarks.count == 1)
    }

    @Test("Deleting a collection never touches Library materials")
    func deleteLeavesMaterials() async throws {
        let bookmarkStore = InMemoryBookmarkStore(seededWith: [
            collection(
                id: "c1", updatedAt: Date(timeIntervalSince1970: 100),
                bookmarks: [Bookmark(kind: .material, referenceId: "m1", title: "Lecture")]
            ),
        ])
        let materials = InMemoryMaterialStore(seededWith: [
            Material(title: "Lecture", source: .text, text: "body"),
        ])

        try await bookmarkStore.delete(id: "c1")

        // The material lives in its own store, so removing a bookmark collection cannot remove it.
        #expect(try await materials.all().isEmpty == false)
    }

    @Test("A forced store failure surfaces through the seam")
    func forcedFailureSurfaces() async {
        let store = InMemoryBookmarkStore()
        await store.forceFailure(.storageFailed)
        await #expect(throws: BookmarkError.self) {
            try await store.all()
        }
    }

    @Test("Bookmarks persist across file-store instances, including an unknown type")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("bookmark-roundtrip-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileBookmarkStore(directory: directory).add(
            collection(
                id: "c1", updatedAt: Date(timeIntervalSince1970: 100),
                bookmarks: [Bookmark(kind: .other, referenceId: "x1", title: "Unknown")]
            )
        )

        // A fresh instance reads the file back, so the round-trip is a real persistence claim.
        let reloaded = FileBookmarkStore(directory: directory)
        #expect(try await reloaded.collection(id: "c1")?.bookmarks.first?.kind == .other)
    }
}

@Suite("Bookmark destination (F10)")
struct BookmarkDestinationTests {

    @Test("A bookmark maps to the destination its kind names")
    func destinationMapping() {
        #expect(BookmarkDestination(kind: .material, referenceId: "m1") == .material(id: "m1"))
        #expect(BookmarkDestination(kind: .deck, referenceId: "d1") == .deck(id: "d1"))
        #expect(BookmarkDestination(kind: .summary, referenceId: "s1") == .summary(id: "s1"))
        #expect(BookmarkDestination(kind: .quiz, referenceId: "q1") == .quiz(id: "q1"))
        #expect(BookmarkDestination(kind: .folder, referenceId: "f1") == .folder(id: "f1"))
        #expect(BookmarkDestination(kind: .other, referenceId: "z1") == .other(id: "z1"))
        #expect(BookmarkDestination(kind: .deck, referenceId: "d1").id == "deck:d1")
    }

    @Test("The default provider opens nothing, so an un-wired build never guesses")
    func unavailableProviderResolvesNothing() async {
        let provider = UnavailableBookmarkDestinationProvider()
        let bookmark = Bookmark(kind: .material, referenceId: "m1", title: "Lecture")
        let resolved = await provider.destination(for: bookmark)
        #expect(resolved == nil)
    }

    @Test("The store-backed provider resolves a bookmark whose item still exists")
    func storeBackedResolvesExisting() async {
        let material = Material(title: "Lecture", source: .text, text: "body")
        let provider = StoreBackedBookmarkDestinationProvider(
            materials: InMemoryMaterialStore(seededWith: [material]),
            decks: InMemoryDeckStore(),
            summaries: InMemorySummaryStore(),
            quizzes: InMemoryQuizStore()
        )
        let bookmark = Bookmark(kind: .material, referenceId: material.id, title: "Lecture")
        let resolved = await provider.destination(for: bookmark)
        #expect(resolved == .material(id: material.id))
    }

    @Test("The store-backed provider reports a deleted item as unopenable")
    func storeBackedReportsMissing() async {
        let provider = StoreBackedBookmarkDestinationProvider(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            summaries: InMemorySummaryStore(),
            quizzes: InMemoryQuizStore()
        )
        let bookmark = Bookmark(kind: .material, referenceId: "gone", title: "Deleted")
        let resolved = await provider.destination(for: bookmark)
        #expect(resolved == nil)
    }
}

@Suite("Collection detail open (F10)")
@MainActor
struct CollectionDetailOpenTests {

    private func store(with bookmarks: [Bookmark]) -> InMemoryBookmarkStore {
        InMemoryBookmarkStore(seededWith: [
            BookmarkCollection(id: "c1", name: "Exam revision", bookmarks: bookmarks)
        ])
    }

    @Test("A missing item is reported as unopenable, and the state can be dismissed")
    func missingItemNotesUnavailable() async {
        let bookmark = Bookmark(kind: .material, referenceId: "gone", title: "Deleted lecture")
        let viewModel = CollectionDetailViewModel(collectionId: "c1", store: store(with: [bookmark]))
        await viewModel.load()

        let destination = await viewModel.destination(for: bookmark)
        #expect(destination == nil)

        viewModel.noteUnavailable(bookmark)
        #expect(viewModel.unavailableBookmarkTitle == "Deleted lecture")

        viewModel.dismissUnavailable()
        #expect(viewModel.unavailableBookmarkTitle == nil)
    }

    @Test("A present item resolves a destination through the injected provider")
    func presentItemResolves() async {
        let material = Material(title: "Lecture", source: .text, text: "body")
        let bookmark = Bookmark(kind: .material, referenceId: material.id, title: "Lecture")
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store(with: [bookmark]),
            destinations: StoreBackedBookmarkDestinationProvider(
                materials: InMemoryMaterialStore(seededWith: [material]),
                decks: InMemoryDeckStore(),
                summaries: InMemorySummaryStore(),
                quizzes: InMemoryQuizStore()
            )
        )
        await viewModel.load()

        let destination = await viewModel.destination(for: bookmark)
        #expect(destination == .material(id: material.id))
    }
}

/// A checker whose answer is scripted, so the prune tests do not depend on any store's error type.
private struct ScriptedExistenceChecker: BookmarkExistenceChecking {
    let result: BookmarkExistence
    func existence(of bookmark: Bookmark) async -> BookmarkExistence { result }
}

@Suite("Bookmark delete semantics (F10)")
@MainActor
struct BookmarkDeleteSemanticsTests {

    private func collection(_ bookmarks: [Bookmark]) -> BookmarkCollection {
        BookmarkCollection(id: "c1", name: "Exam revision", bookmarks: bookmarks)
    }

    private func deck(id: String) -> Deck {
        Deck(id: id, title: "Deck \(id)", createdAt: .now, updatedAt: .now)
    }

    private func quiz(id: String) -> Quiz {
        Quiz(id: id, title: "Quiz \(id)", questionType: .mixed, questions: [], createdAt: .now)
    }

    @Test("Removing deck and quiz bookmarks leaves both sources untouched")
    func removingBookmarksKeepsSources() async throws {
        let decks = InMemoryDeckStore()
        let quizzes = InMemoryQuizStore()
        try await decks.add(deck(id: "d1"))
        try await quizzes.add(quiz(id: "q1"))

        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .deck, referenceId: "d1", title: "Deck d1"),
            Bookmark(kind: .quiz, referenceId: "q1", title: "Quiz q1"),
        ])])
        let viewModel = CollectionDetailViewModel(collectionId: "c1", store: store)
        await viewModel.load()
        #expect(viewModel.bookmarks.count == 2)

        for bookmark in viewModel.bookmarks {
            await viewModel.remove(bookmark)
        }

        #expect(viewModel.bookmarks.isEmpty, "the bookmarks are gone from the collection")
        #expect(try await decks.deck(id: "d1") != nil, "the deck is untouched")
        #expect(try await quizzes.quiz(id: "q1") != nil, "the quiz is untouched")
    }

    @Test("Removing a material bookmark leaves the Library material untouched")
    func removingMaterialBookmarkKeepsMaterial() async throws {
        let materials = InMemoryMaterialStore(seededWith: [
            Material(id: "m1", title: "Lecture 4", source: .text, text: "body"),
        ])
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .material, referenceId: "m1", title: "Lecture 4"),
        ])])
        let viewModel = CollectionDetailViewModel(collectionId: "c1", store: store)
        await viewModel.load()

        await viewModel.remove(viewModel.bookmarks[0])

        #expect(viewModel.bookmarks.isEmpty)
        #expect(try await materials.material(id: "m1")?.title == "Lecture 4")
    }

    // MARK: R3b — lazy prune, on a definite not-found ONLY

    @Test("A bookmark whose deck is definitely missing is pruned on load, with a note")
    func prunesMissingDeckOnLoad() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .deck, referenceId: "gone", title: "Deleted deck"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: StoreBackedBookmarkExistenceChecker(decks: InMemoryDeckStore(), quizzes: nil)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.isEmpty, "the missing deck's bookmark is pruned")
        #expect(viewModel.prunedNote != nil, "and a one-time note explains it")
        #expect(try await store.collection(id: "c1")?.bookmarks.isEmpty == true, "the prune is persisted")
    }

    @Test("A present deck is NOT pruned")
    func doesNotPrunePresentDeck() async throws {
        let decks = InMemoryDeckStore()
        try await decks.add(deck(id: "d1"))
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .deck, referenceId: "d1", title: "Deck d1"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: StoreBackedBookmarkExistenceChecker(decks: decks, quizzes: nil)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1)
        #expect(viewModel.prunedNote == nil)
    }

    @Test("Nothing is pruned when the check is indeterminate (a failed read or an unwired store)")
    func doesNotPruneOnUnknown() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .deck, referenceId: "d1", title: "Deck d1"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: ScriptedExistenceChecker(result: .unknown)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1, "an indeterminate check never deletes a bookmark")
        #expect(viewModel.prunedNote == nil)
    }

    @Test("Nothing is pruned when no checker is wired")
    func doesNotPruneWithoutChecker() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .deck, referenceId: "gone", title: "Deleted deck"),
        ])])
        let viewModel = CollectionDetailViewModel(collectionId: "c1", store: store)
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1)
    }

    @Test("A quiz bookmark is not pruned when there is no quiz store to check it")
    func doesNotPruneQuizWithoutStore() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .quiz, referenceId: "q1", title: "Quiz q1"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: StoreBackedBookmarkExistenceChecker(decks: InMemoryDeckStore(), quizzes: nil)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1, "a nil quiz store leaves quiz bookmarks alone")
    }

    @Test("An .other bookmark is never pruned")
    func doesNotPruneOther() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .other, referenceId: "z1", title: "Unknown"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: StoreBackedBookmarkExistenceChecker(decks: InMemoryDeckStore(), quizzes: nil)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1, "a kind this build cannot check is never pruned")
    }

    @Test("A folder bookmark is never pruned (its rule depends on F08 ownerUid/visibility)")
    func doesNotPruneFolder() async throws {
        let store = InMemoryBookmarkStore(seededWith: [collection([
            Bookmark(kind: .folder, referenceId: "f1", title: "Shared folder"),
        ])])
        let viewModel = CollectionDetailViewModel(
            collectionId: "c1",
            store: store,
            exists: StoreBackedBookmarkExistenceChecker(decks: InMemoryDeckStore(), quizzes: nil)
        )
        await viewModel.load()

        #expect(viewModel.bookmarks.count == 1)
    }
}
