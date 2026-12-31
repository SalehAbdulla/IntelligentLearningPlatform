//
//  BookmarkFirestoreMapperTests.swift
//  StudyForgeTests
//
//  F10 — the Firestore document <-> model mapping, for every bookmark type, plus the
//  backward-compatibility rules that keep an old or unrecognised document decodable.
//
//  The mapper is pure Foundation (no FirebaseFirestore import), which is why a round-trip can be
//  proven here on any machine, with no project and no emulator. A LIVE Firestore round-trip is a
//  different claim and is NOT made by this file.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Bookmark Firestore mapper (F10)")
struct BookmarkFirestoreMapperTests {

    private let owner = "uid_sara"

    // MARK: Every bookmark type

    @Test("Every bookmark type survives encode then decode", arguments: BookmarkKind.allCases)
    func everyKindRoundTrips(kind: BookmarkKind) throws {
        let savedAt = Date(timeIntervalSince1970: 1_700_000_000)
        let bookmark = Bookmark(
            id: "b1",
            kind: kind,
            referenceId: "ref-\(kind.rawValue)",
            title: "Title for \(kind.rawValue)",
            savedOffline: true,
            savedAt: savedAt
        )

        let document = BookmarkFirestoreMapper.bookmarkDocument(
            bookmark, collectionId: "c1", ownerUid: owner
        )

        // The document carries the owner, the collection and the type it was filed under.
        #expect(document["ownerUid"] as? String == owner)
        #expect(document["collectionId"] as? String == "c1")
        #expect(document["kind"] as? String == kind.rawValue)

        let decoded = try #require(BookmarkFirestoreMapper.bookmark(from: document, id: "b1"))
        #expect(decoded == bookmark)
        #expect(decoded.kind == kind)
        #expect(decoded.referenceId == bookmark.referenceId)
        #expect(decoded.title == bookmark.title)
        #expect(decoded.savedAt == savedAt)
    }

    @Test("Each bookmark type has a distinct source icon")
    func everyKindHasASymbol() {
        let symbols = BookmarkKind.allCases.map(\.symbolName)
        #expect(symbols.allSatisfy { !$0.isEmpty })
        // `Swift.Set` qualified on purpose: Swift Testing exports its own `Set`, which would
        // otherwise shadow the standard library's here.
        #expect(Swift.Set(symbols).count == BookmarkKind.allCases.count)
    }

    @Test("A collection document round-trips its name, owner and dates")
    func collectionRoundTrips() throws {
        let created = Date(timeIntervalSince1970: 1_600_000_000)
        let updated = Date(timeIntervalSince1970: 1_600_003_600)
        let collection = BookmarkCollection(
            id: "c1", name: "Exam revision", createdAt: created, updatedAt: updated
        )

        let document = BookmarkFirestoreMapper.collectionDocument(collection, ownerUid: owner)
        #expect(document["name"] as? String == "Exam revision")
        #expect(document["ownerUid"] as? String == owner)

        let decoded = try #require(BookmarkFirestoreMapper.collection(from: document, id: "c1"))
        #expect(decoded == collection)
    }

    // MARK: Appearance (colour + icon) — R4

    @Test("A collection's colour and icon round-trip through the mapper")
    func collectionAppearanceRoundTrips() throws {
        let collection = BookmarkCollection(
            id: "c1", name: "Exam revision",
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            updatedAt: Date(timeIntervalSince1970: 1_700_000_000),
            colorName: "teal", iconName: "flask"
        )

        let document = BookmarkFirestoreMapper.collectionDocument(collection, ownerUid: owner)
        #expect(document["colorName"] as? String == "teal")
        #expect(document["iconName"] as? String == "flask")

        let decoded = try #require(BookmarkFirestoreMapper.collection(from: document, id: "c1"))
        #expect(decoded.colorName == "teal")
        #expect(decoded.iconName == "flask")
        #expect(decoded == collection)
    }

    @Test("Appearance fields are written only when a look was chosen")
    func appearanceWritesOnlyWhenChosen() {
        let document = BookmarkFirestoreMapper.collectionDocument(
            BookmarkCollection(id: "c1", name: "Plain"), ownerUid: owner
        )
        #expect(document["colorName"] == nil)
        #expect(document["iconName"] == nil)
    }

    // MARK: Backward compatibility — R4

    @Test("A collection document written before the appearance fields still decodes")
    func legacyCollectionDocumentDecodes() throws {
        let document: [String: Any] = [
            "name": "Old collection",
            "ownerUid": owner,
            "createdAt": 1_600_000_000.0,
            "updatedAt": 1_600_003_600.0,
        ]

        let decoded = try #require(BookmarkFirestoreMapper.collection(from: document, id: "c1"))
        #expect(decoded.name == "Old collection")
        #expect(decoded.colorName == nil)
        #expect(decoded.iconName == nil)
    }

    @Test("Old stored JSON without the appearance keys still decodes")
    func legacyCollectionJSONDecodes() throws {
        let json = Data("""
        { "id": "c1", "name": "Old", "bookmarks": [], "createdAt": 0, "updatedAt": 0 }
        """.utf8)

        let decoded = try JSONDecoder().decode(BookmarkCollection.self, from: json)
        #expect(decoded.name == "Old")
        #expect(decoded.colorName == nil)
        #expect(decoded.iconName == nil)
    }

    @Test("The offline flag defaults to false when the field is absent")
    func savedOfflineDefaultsFalse() throws {
        let document: [String: Any] = [
            "kind": "material",
            "referenceId": "m1",
            "title": "Lecture 4",
            "savedAt": 1_700_000_000.0,
        ]
        let decoded = try #require(BookmarkFirestoreMapper.bookmark(from: document, id: "b1"))
        #expect(decoded.savedOffline == false)
    }

    // MARK: Backward compatibility

    @Test("A document written before the type field decodes as .other, not dropped")
    func missingKindDecodesAsOther() throws {
        let document: [String: Any] = [
            "referenceId": "m1",
            "title": "Old bookmark",
            "savedAt": 1_500_000_000.0,
        ]
        let decoded = try #require(BookmarkFirestoreMapper.bookmark(from: document, id: "b1"))
        #expect(decoded.kind == .other)
        #expect(decoded.referenceId == "m1")
        #expect(decoded.title == "Old bookmark")
    }

    @Test("A type this build does not know decodes as .other rather than crashing")
    func unknownKindDecodesAsOther() throws {
        let document: [String: Any] = [
            "kind": "hologram",
            "referenceId": "h1",
            "title": "From the future",
            "savedAt": 1_500_000_000.0,
        ]
        let decoded = try #require(BookmarkFirestoreMapper.bookmark(from: document, id: "b1"))
        #expect(decoded.kind == .other)
    }

    // MARK: Missing fields

    @Test("A document missing the reference itself is refused, not invented")
    func bookmarkMissingReferenceIsNil() {
        let document: [String: Any] = [
            "kind": "material",
            "title": "No id here",
            "savedAt": 1_500_000_000.0,
        ]
        #expect(BookmarkFirestoreMapper.bookmark(from: document, id: "b1") == nil)
    }

    @Test("A document missing its title is refused")
    func bookmarkMissingTitleIsNil() {
        let document: [String: Any] = [
            "kind": "quiz",
            "referenceId": "q1",
            "savedAt": 1_500_000_000.0,
        ]
        #expect(BookmarkFirestoreMapper.bookmark(from: document, id: "b1") == nil)
    }

    @Test("A collection missing a required field is refused")
    func collectionMissingFieldIsNil() {
        let document: [String: Any] = ["name": "Half a collection"]
        #expect(BookmarkFirestoreMapper.collection(from: document, id: "c1") == nil)
    }
}
