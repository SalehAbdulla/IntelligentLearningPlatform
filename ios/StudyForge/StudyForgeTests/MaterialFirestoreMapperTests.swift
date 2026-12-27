//
//  MaterialFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `materials/{id}` field layout, proved without a Firebase project, an emulator or the SDK.
//
//  WHY THESE ASSERTIONS MATTER
//  ---------------------------
//  The mapper is the only place that knows which document field holds which property. A mistake
//  here does not crash: it writes a document that looks fine and reads back as a material with no
//  text, or a date in 1970, on a *different device* - the one place nobody is watching during a
//  demo. So the tests cover the round trip, the two fields `firestore.rules` requires on create
//  (`textHash`, `ownerUid`), every optional field, and the 1 MiB boundary where the text stops
//  being inlined.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Material Firestore mapper")
struct MaterialFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func material(
        id: String = "m1",
        title: String = "Lecture 4: Normalisation",
        courseId: String? = "cs201",
        source: MaterialSource = .pdf,
        text: String = "Normalisation removes redundancy.",
        pageCount: Int? = 22,
        tags: [String] = ["databases"],
        createdAt: Date = Date(timeIntervalSince1970: 1_764_000_000),
        storagePath: String? = nil
    ) -> Material {
        Material(
            id: id,
            title: title,
            courseId: courseId,
            source: source,
            text: text,
            pageCount: pageCount,
            tags: tags,
            createdAt: createdAt,
            storagePath: storagePath
        )
    }

    // MARK: Encode

    @Test("The document carries every field the rules and the cache require")
    func documentHasRequiredFields() {
        let material = material(storagePath: "studyforge/lecture-4-ab12cd34")

        let document = MaterialFirestoreMapper.document(
            for: material,
            ownerUid: ownerUid,
            updatedAt: Date(timeIntervalSince1970: 1_764_000_500)
        )

        #expect(document[MaterialDocumentLayout.ownerUid] as? String == ownerUid)
        #expect(document[MaterialDocumentLayout.byUid] as? String == ownerUid)
        #expect(document[MaterialDocumentLayout.title] as? String == material.title)
        #expect(document[MaterialDocumentLayout.sourceType] as? String == "pdf")
        #expect(document[MaterialDocumentLayout.textHash] as? String == material.textHash)
        #expect(document[MaterialDocumentLayout.extractedChars] as? Int == material.text.count)
        #expect(document[MaterialDocumentLayout.visibility] as? String == "private")
        #expect(document[MaterialDocumentLayout.storagePath] as? String == "studyforge/lecture-4-ab12cd34")
        #expect(document[MaterialDocumentLayout.pageCount] as? Int == 22)
        #expect((document[MaterialDocumentLayout.tags] as? [String]) == ["databases"])
    }

    @Test("Dates are written as seconds, not as a Firebase Timestamp")
    func datesAreFoundationTypes() {
        let material = material(createdAt: Date(timeIntervalSince1970: 1_764_000_000))

        let document = MaterialFirestoreMapper.document(
            for: material,
            ownerUid: ownerUid,
            updatedAt: Date(timeIntervalSince1970: 1_764_000_500)
        )

        #expect(document[MaterialDocumentLayout.createdAt] as? Double == 1_764_000_000)
        #expect(document[MaterialDocumentLayout.updatedAt] as? Double == 1_764_000_500)
    }

    @Test("An absent optional field is omitted, not written as null")
    func nilOptionalsAreOmitted() {
        let material = material(courseId: nil, pageCount: nil, storagePath: nil)

        let document = MaterialFirestoreMapper.document(for: material, ownerUid: ownerUid)

        #expect(document[MaterialDocumentLayout.courseId] == nil)
        #expect(document[MaterialDocumentLayout.pageCount] == nil)
        #expect(document[MaterialDocumentLayout.storagePath] == nil)
    }

    // MARK: Decode

    @Test("A document round-trips back to the material it came from")
    func roundTrip() throws {
        let original = material(storagePath: "studyforge/lecture-4-ab12cd34")

        let document = MaterialFirestoreMapper.document(for: original, ownerUid: ownerUid)
        let decoded = try #require(MaterialFirestoreMapper.material(id: "m1", document: document))

        #expect(decoded.id == original.id)
        #expect(decoded.title == original.title)
        #expect(decoded.courseId == original.courseId)
        #expect(decoded.source == original.source)
        #expect(decoded.text == original.text)
        #expect(decoded.pageCount == original.pageCount)
        #expect(decoded.tags == original.tags)
        #expect(decoded.storagePath == original.storagePath)
        #expect(decoded.createdAt == original.createdAt)
        #expect(decoded.textHash == original.textHash)
    }

    @Test("A document missing a field a material cannot exist without is dropped, not guessed")
    func malformedDocumentReturnsNil() {
        #expect(MaterialFirestoreMapper.material(id: "m1", document: [:]) == nil)
        // An unknown source is refused rather than mapped to a default.
        let unknownSource: [String: Any] = [
            MaterialDocumentLayout.title: "x",
            MaterialDocumentLayout.sourceType: "hologram",
            MaterialDocumentLayout.createdAt: 0.0,
        ]
        #expect(MaterialFirestoreMapper.material(id: "m1", document: unknownSource) == nil)
    }

    // MARK: The 1 MiB boundary

    @Test("Text that fits is inlined and marked as stored")
    func smallTextIsInlined() {
        let material = material(text: String(repeating: "a", count: 40_000))

        let document = MaterialFirestoreMapper.document(for: material, ownerUid: ownerUid)

        #expect(document[MaterialDocumentLayout.text] as? String == material.text)
        #expect(MaterialFirestoreMapper.storesTextLocallyOnly(document) == false)
        #expect(
            MaterialFirestoreMapper.material(id: "m1", document: document)?.text == material.text
        )
    }

    @Test("Text over the limit is omitted and flagged, never truncated")
    func oversizedTextIsOmittedAndFlagged() throws {
        // One byte over the ceiling, so the test sits exactly on the boundary rather than near it.
        let oversized = String(repeating: "a", count: MaterialDocumentLayout.maxInlineTextBytes + 1)
        let material = material(text: oversized)

        let document = MaterialFirestoreMapper.document(for: material, ownerUid: ownerUid)

        #expect(document[MaterialDocumentLayout.text] == nil, "truncating would ground the model in half a lecture")
        #expect(MaterialFirestoreMapper.storesTextLocallyOnly(document))
        let decoded = try #require(MaterialFirestoreMapper.material(id: "m1", document: document))
        #expect(decoded.text.isEmpty)
        // The hash still describes the REAL text, so the AI cache and duplicate detection stay correct.
        #expect(document[MaterialDocumentLayout.textHash] as? String == ContentHash.sha256Hex(of: oversized))
    }

    // MARK: The source wire format

    @Test("Every source survives the wire format in both directions")
    func sourceWireFormatRoundTrips() throws {
        for source in MaterialSource.allCases {
            let decoded = try #require(MaterialSource(storageValue: source.storageValue))
            #expect(decoded == source)
        }
        #expect(MaterialSource(storageValue: "hologram") == nil)
    }

    // MARK: F02-g — the recycle-bin stamp

    @Test("A live material writes no archivedAt, and one deleted does")
    func archivedAtIsWrittenOnlyWhenArchived() throws {
        let live = material()
        let liveDocument = MaterialFirestoreMapper.document(for: live, ownerUid: ownerUid)
        #expect(liveDocument[MaterialDocumentLayout.archivedAt] == nil)

        let deleted = Material(
            id: "m2",
            title: "Lecture 5: Indexes",
            source: .pdf,
            text: "An index is a lookup structure.",
            archivedAt: Date(timeIntervalSince1970: 1_765_000_000)
        )
        let document = MaterialFirestoreMapper.document(for: deleted, ownerUid: ownerUid)
        #expect(document[MaterialDocumentLayout.archivedAt] as? Double == 1_765_000_000)
    }

    @Test("archivedAt round-trips, so a deleted Firestore material leaves the library")
    func archivedAtRoundTrips() throws {
        let archivedAt = Date(timeIntervalSince1970: 1_765_000_000)
        let original = Material(
            id: "m3",
            title: "Lecture 5: Indexes",
            source: .pdf,
            text: "An index is a lookup structure.",
            archivedAt: archivedAt
        )

        let document = MaterialFirestoreMapper.document(for: original, ownerUid: ownerUid)
        let decoded = try #require(MaterialFirestoreMapper.material(id: "m3", document: document))
        #expect(decoded.archivedAt == archivedAt)
        #expect(MaterialTrash.isArchived(decoded))

        // A live one decodes back to nil — the field's absence is not a date.
        let live = try #require(MaterialFirestoreMapper.material(id: "m4", document: [
            MaterialDocumentLayout.title: "Live",
            MaterialDocumentLayout.sourceType: "text",
            MaterialDocumentLayout.createdAt: 1_764_000_000.0,
            MaterialDocumentLayout.text: "Body",
        ]))
        #expect(live.archivedAt == nil)
        #expect(!MaterialTrash.isArchived(live))
    }
}
