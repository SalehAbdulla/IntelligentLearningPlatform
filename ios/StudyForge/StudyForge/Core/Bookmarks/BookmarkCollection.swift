//
//  BookmarkCollection.swift
//  StudyForge
//
//  F10 — the student's own collections of saved references, and the references in them
//  (docs/03 §I, I15–I18; docs/05 §2.5 `collections` + `bookmarks`).
//
//  WHY THE TYPE IS `BookmarkCollection` AND NOT `Collection`
//  --------------------------------------------------------
//  docs/03 names the screen "Bookmarks / Collections" and docs/05 §2.5 names the Firestore
//  collection `collections`. The Swift type cannot be `Collection`: that is a standard-library
//  PROTOCOL, and a struct shadowing it turns every generic that says `Collection` into a coin
//  toss. `BookmarkCollection` reads as the same thing on screen without the trap.
//
//  WHY THE BOOKMARKS LIVE ON THE COLLECTION
//  ----------------------------------------
//  Exactly the reasoning behind `SharedFolder`. Firestore keeps `bookmarks/{id}` in its own
//  top-level collection keyed by `collectionId` — the composite index in
//  `backend/firestore.indexes.json` (`ownerUid`, `collectionId`, `createdAt`) says so — but the
//  local store has no size limit and every screen needs the whole collection at once, so a
//  `BookmarkCollection` owns its bookmarks here and the store seam hides the future split.
//
//  ONE COLLECTION PER BOOKMARK, ON PURPOSE
//  --------------------------------------
//  I17's save sheet is a picker with a checkmark, and it is a single-select one: a bookmark is
//  filed under exactly one collection, which is what makes `collectionId` a single field in
//  docs/05 §2.5. Filing one reference under several collections is a different data shape
//  (a join document), and inventing it here would put the app ahead of its own schema.
//
//  A BOOKMARK IS A REFERENCE, NOT A COPY
//  -------------------------------------
//  `referenceId` points at the artefact where it already lives; `title` is a snapshot so the list
//  renders without loading the target. Copying would fork the student's deck the moment they
//  bookmarked it — the same mistake F08 avoids for shared-folder items.
//

import Foundation

/// What kind of artefact a bookmark points at, and the source-type icon its row shows (I16).
enum BookmarkKind: String, Sendable, CaseIterable, Codable, Identifiable {
    case material
    case deck
    case summary
    case quiz
    case folder

    /// A reference whose type is genuinely unknown: a document written before the `kind` field
    /// existed, or one carrying a type a later build added that this build has never heard of.
    ///
    /// It exists so decoding can FAIL OPEN on the type alone: a bookmark we cannot classify is
    /// still the student's bookmark, and dropping it (or crashing) would lose their data over a
    /// field they never chose. `BookmarkFirestoreMapper` is where that decision is made.
    case other

    var id: String { rawValue }

    /// The source-type icon I16 calls for.
    ///
    /// Deliberately close to `FolderItemKind.symbolName`, plus the `folder` case a bookmark can
    /// point at but a folder item cannot, and the `other` fallback above. Kept as its own switch
    /// rather than shared, because the two vocabularies are allowed to diverge the moment one
    /// screen gains a kind the other has no business offering.
    var symbolName: String {
        switch self {
        case .material: "doc.richtext"
        case .deck: "rectangle.stack"
        case .summary: "text.alignleft"
        case .quiz: "checklist"
        case .folder: "folder"
        case .other: "bookmark"
        }
    }
}

/// A saved reference the student filed in one of their collections (docs/05 §2.5 `bookmarks/{id}`).
struct Bookmark: Identifiable, Equatable, Sendable, Codable {

    let id: String
    var kind: BookmarkKind

    /// The id of the underlying artefact (a material, deck, summary, quiz or folder).
    var referenceId: String

    /// A copied label, so a collection can list a bookmark without loading the artefact.
    var title: String

    /// Whether the student asked for this one to be available with no connection.
    ///
    /// This is I17's "also save offline" and the whole reason I18 can claim an offline-first
    /// story: the badge on I15 is not decoration, it is this flag aggregated.
    var savedOffline: Bool

    let savedAt: Date

    init(
        id: String = UUID().uuidString,
        kind: BookmarkKind,
        referenceId: String,
        title: String,
        savedOffline: Bool = false,
        savedAt: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.referenceId = referenceId
        self.title = title
        self.savedOffline = savedOffline
        self.savedAt = savedAt
    }
}

/// A named collection of bookmarks the student owns.
struct BookmarkCollection: Identifiable, Equatable, Sendable, Codable {

    let id: String
    var name: String
    var bookmarks: [Bookmark]
    let createdAt: Date
    var updatedAt: Date

    /// The chosen swatch colour's name (e.g. `"blue"`), or `nil` for the default look.
    ///
    /// Stored as a NAME, not a hex value, so a collection's colour can only ever be one the app's
    /// palette defines — the same discipline F08's `FolderColor` follows. OPTIONAL, so every
    /// collection written before this field existed still decodes.
    var colorName: String?

    /// The chosen icon's SF Symbol name, or `nil` for the default. Optional for the same reason.
    var iconName: String?

    init(
        id: String = UUID().uuidString,
        name: String,
        bookmarks: [Bookmark] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now,
        colorName: String? = nil,
        iconName: String? = nil
    ) {
        self.id = id
        self.name = name
        self.bookmarks = bookmarks
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.colorName = colorName
        self.iconName = iconName
    }

    /// Explicit keys plus a hand-written decoder, so the two NEW fields are read with
    /// `decodeIfPresent` and default to `nil`. An older stored collection — or an older Firestore
    /// document — therefore still decodes: no existing data is lost. `encode(to:)` stays
    /// synthesized from these same keys.
    private enum CodingKeys: String, CodingKey {
        case id, name, bookmarks, createdAt, updatedAt, colorName, iconName
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.name = try container.decode(String.self, forKey: .name)
        self.bookmarks = try container.decode([Bookmark].self, forKey: .bookmarks)
        self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        self.updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        self.colorName = try container.decodeIfPresent(String.self, forKey: .colorName)
        self.iconName = try container.decodeIfPresent(String.self, forKey: .iconName)
    }

    /// How many bookmarks are saved for offline use.
    var offlineCount: Int { bookmarks.filter(\.savedOffline).count }

    /// Whether anything here is offline-available — what lights the badge on I15.
    var hasOffline: Bool { offlineCount > 0 }

    /// Whether the collection already holds a reference to the given artefact.
    ///
    /// Guards the duplicate the design's save sheet can otherwise create: saving the same material
    /// twice would list it twice and offer it once. Mirrors `SharedFolder.contains(referenceId:kind:)`.
    func contains(referenceId: String, kind: BookmarkKind) -> Bool {
        bookmarks.contains { $0.referenceId == referenceId && $0.kind == kind }
    }
}