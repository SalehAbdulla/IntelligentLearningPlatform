//
//  BookmarkDebugSeed.swift
//  StudyForge
//
//  F10 — the `-seedBookmarks` launch argument: the debug hatch that puts two collections on the
//  Bookmarks screen without saving anything by hand (I15/I16, docs/03 §I).
//
//  WHY THE `#if DEBUG` LIVES IN HERE AND NOT IN AppContainer
//  --------------------------------------------------------
//  `AppContainer.live(environment:)` is a SHARED file (CONTRIBUTING §7.1): every member's change to
//  it is a conflict waiting to happen, so the protocol asks for the smallest possible edit. The
//  other hatches (`-seedLibrary`, `-seedDemo`) wrap their `#if DEBUG` around the argument check at
//  the CALL SITE, which costs AppContainer a four-line block each. This helper inverts that: it
//  decides everything — the guard, the argument and the store — and hands the call site a single
//  value, so the whole AppContainer change is one line,
//
//      bookmarks: BookmarkDebugSeed.store() ?? FirestoreBookmarkStore(auth: auth),
//
//  and the DEBUG guard cannot be forgotten at a call site, because there is nothing to guard there.
//
//  WHY THE COLOUR AND ICON ARE LITERAL NAMES
//  -----------------------------------------
//  `BookmarkColor` and `BookmarkIcon` live in `Features/Bookmarks/`, and Core must not depend on
//  Features (docs/21 §4, D30: dependencies point inward). So this file stores the same NAMES those
//  enums do — "teal", "book", "rose", "star" — as plain strings, which is exactly the form
//  `BookmarkCollection.colorName`/`iconName` persist. `BookmarkDebugSeedTests` checks each name is a
//  real member of the enum, so a rename on the Features side fails the suite rather than drifting.
//
//  A BOOKMARK IS A REFERENCE (see `BookmarkCollection`), so the artefact ids below need not exist on
//  this device: the destination seam already turns a missing target into the honest "Can't open this
//  item" state rather than a dead tap.
//

import Foundation

/// The sample collections `-seedBookmarks` shows, and the store the app runs on when it is passed.
///
/// DEBUG only, like `Material.samples` and the app's other launch hatches: a shipping build must
/// never fabricate a student's data.
enum BookmarkDebugSeed {

    /// The bookmark store `AppContainer` should use, or `nil` when the launch argument is absent —
    /// in which case the caller falls back to the real store with `??`.
    ///
    /// `nil` (rather than an empty store) is what keeps this a genuine opt-in: a normal launch must
    /// reach `FirestoreBookmarkStore`, not a silently empty in-memory one.
    static func store() -> (any BookmarkStore)? {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-seedBookmarks") else { return nil }
        return InMemoryBookmarkStore(seededWith: collections)
        #else
        // Compiled out of Release: the argument is inert and a shipping build keeps the real store.
        return nil
        #endif
    }

    #if DEBUG
    /// Two collections for the signed-in student: one EMPTY, one holding a quiz, a deck and a
    /// summary.
    ///
    /// The empty one is not padding — it is the only way to reach I15's designed empty state on a
    /// simulator without deleting everything by hand, and the mixed one exercises the three
    /// reference kinds the collection screen draws.
    ///
    /// The ids are FIXED rather than `UUID()`-fresh, which is what makes seeding SAFE TO RUN TWICE:
    /// applying the same collections again replaces them by id instead of appending a second pair.
    /// Each collection also carries a different colour AND a different icon, so the list renders two
    /// visibly distinct rows and the appearance round-trip is obvious on screen.
    ///
    /// The names and titles are literal English because this is DEBUG sample content, the same
    /// reason `Material.samples` is not run through `L10n`.
    static let collections: [BookmarkCollection] = [
        empty,
        examRevision,
    ]

    /// The empty collection: I15's empty state, with a colour and icon chosen so it is not also a
    /// test of the default look.
    private static let empty = BookmarkCollection(
        id: "seed-bookmarks-empty",
        name: "Reading list",
        createdAt: .now.addingTimeInterval(-86_400 * 2),
        updatedAt: .now.addingTimeInterval(-86_400 * 2),
        colorName: "teal",
        iconName: "book"
    )

    /// The populated collection: a quiz, a deck and a summary — every reference kind F10 can open or
    /// honestly refuse. One bookmark is saved for offline use, so the offline badge has something to
    /// light.
    private static let examRevision = BookmarkCollection(
        id: "seed-bookmarks-mixed",
        name: "Exam revision",
        bookmarks: [
            Bookmark(
                id: "seed-bookmark-quiz",
                kind: .quiz,
                referenceId: "seed-quiz-1",
                title: "Normalisation — 10 questions",
                savedAt: .now.addingTimeInterval(-3_600)
            ),
            Bookmark(
                id: "seed-bookmark-deck",
                kind: .deck,
                referenceId: "seed-deck-1",
                title: "Normalisation cards",
                savedOffline: true,
                savedAt: .now.addingTimeInterval(-1_800)
            ),
            Bookmark(
                id: "seed-bookmark-summary",
                kind: .summary,
                referenceId: "seed-summary-1",
                title: "Lecture 4 summary",
                savedAt: .now
            ),
        ],
        createdAt: .now.addingTimeInterval(-86_400 * 3),
        updatedAt: .now,
        colorName: "rose",
        iconName: "star"
    )
    #endif
}
