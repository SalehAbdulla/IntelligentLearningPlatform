//
//  BookmarkDebugSeedTests.swift
//  StudyForgeTests
//
//  Tests for the `-seedBookmarks` launch argument's samples (F10, Batch D).
//
//  The argument itself (`ProcessInfo.processInfo.arguments`) cannot be set from inside a running
//  test host, so what is asserted here is the SEED's contract: the two collections it offers and the
//  fact that applying them twice adds nothing. That is the part a later edit could break silently —
//  the argument check is a one-line `contains`, exercised by launching the app with the flag.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Bookmark debug seed")
struct BookmarkDebugSeedTests {

    @Test("The seed is two distinct collections — one empty, one with a quiz, a deck and a summary — and applying it twice adds no duplicates")
    func seedContract() async throws {
        let seeded = BookmarkDebugSeed.collections

        // Shape: one empty collection, one holding exactly the three reference kinds.
        #expect(seeded.count == 2)
        let empty = try #require(seeded.first { $0.bookmarks.isEmpty })
        let populated = try #require(seeded.first { !$0.bookmarks.isEmpty })
        #expect(Set(populated.bookmarks.map(\.kind)) == [.quiz, .deck, .summary])
        #expect(empty.name != populated.name)

        // A different colour AND a different icon on each, both drawn from the app's own vocabulary
        // — so a renamed swatch or symbol on the Features side fails here rather than drifting.
        #expect(empty.colorName != populated.colorName)
        #expect(empty.iconName != populated.iconName)
        for name in [empty.colorName, populated.colorName] {
            #expect(name.flatMap(BookmarkColor.init(rawValue:)) != nil)
        }
        for name in [empty.iconName, populated.iconName] {
            #expect(name.flatMap(BookmarkIcon.init(rawValue:)) != nil)
        }

        // Safe to run twice: fixed ids mean a second application replaces, never appends.
        let store = InMemoryBookmarkStore()
        for collection in seeded { try await store.add(collection) }
        for collection in seeded { try await store.add(collection) }
        #expect(try await store.all().count == 2)
    }
}
