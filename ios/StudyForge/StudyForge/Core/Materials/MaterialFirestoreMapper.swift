//
//  MaterialFirestoreMapper.swift
//  StudyForge
//
//  `materials/{id}` ⇄ `Material` (docs/05 §2.2 and §3), the first store of the D34 pattern.
//
//  WHY THIS IS PURE FOUNDATION
//  --------------------------
//  Every value here is a String, Int, Double, Bool or [String]. Nothing imports FirebaseFirestore,
//  because the test target deliberately links no Firebase product (docs/04 §8, D23) and because a
//  mapper that cannot be tested without an emulator is a mapper nobody tests. Dates are
//  `timeIntervalSince1970` Doubles for the same reason, following `BookmarkFirestoreMapper`.
//
//  WHAT IS STORED, AND WHAT DELIBERATELY IS NOT
//  --------------------------------------------
//  docs/05 §3 splits a material into a **document** (metadata, provenance, hash) and an optional
//  `chunks` subcollection (the text). This mapper keeps that split with one addition the plan did
//  not anticipate: the extracted `text` is written **inline when it fits**, because the AI story
//  reads that text on the device holding it, and a second device with only metadata could not
//  summarise or make cards from a material it can see. Firestore's hard limit is 1 MiB per
//  document, so text is inlined up to `MaterialDocumentLayout.maxInlineTextBytes` and, when larger,
//  omitted with an explicit `textStoredLocallyOnly` flag. A flag beats a truncated copy: truncation
//  would ground the model in half a lecture, silently, which is the failure provenance exists to
//  prevent.
//
//  WHY `textHash` IS ALWAYS WRITTEN
//  -------------------------------
//  `firestore.rules` requires it on create, the AI response cache keys on it, and the import screen
//  uses it to detect a duplicate. It is computed from the text (`Material.textHash`), so it cannot
//  drift, and the mapper never accepts a caller-supplied hash.
//

import Foundation

/// Field names and limits for `materials/{id}`.
///
/// A namespace rather than scattered literals, so the store and its tests assert against the same
/// spelling. Every name matches docs/05 §3; renaming one is a schema change.
enum MaterialDocumentLayout {

    /// The collection path, used by the store and its rules tests.
    static let collection = "materials"

    static let ownerUid = "ownerUid"
    static let byUid = "byUid"
    static let title = "title"
    static let courseId = "courseId"
    static let sourceType = "sourceType"
    static let storagePath = "storagePath"
    static let pageCount = "pageCount"
    static let extractedChars = "extractedChars"
    static let textHash = "textHash"
    static let tags = "tags"
    static let visibility = "visibility"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"

    /// F02-g — when the owner deleted the material, so it sits in **Recently deleted** until
    /// `archivedAt + 14 days`. Absent means a live material.
    ///
    /// Without this field on the document the recycle bin could never exist for a Firestore-backed
    /// library: a delete would write `archivedAt` locally, read the row back without it, and the
    /// material would reappear in the library exactly where it was. See `Material.archivedAt`.
    static let archivedAt = "archivedAt"

    /// The inline text and the flag that says whether it is there.
    ///
    /// Neither is in docs/05 §3's document shape, which assumes the `chunks` subcollection; the
    /// header explains why this app inlines instead.
    static let text = "text"
    static let textStoredLocallyOnly = "textStoredLocallyOnly"

    /// The largest text that may be inlined, in UTF-8 bytes.
    ///
    /// 700 KB against Firestore's 1 MiB document limit leaves headroom for every other field, so a
    /// write cannot fail late for a reason the student cannot act on. A typical lecture extraction
    /// is ~40 KB, so this is a ceiling, not a target.
    static let maxInlineTextBytes = 700_000

    /// The only visibility this app writes today: a material belongs to its owner.
    ///
    /// `folder` and `course` exist in the schema for F08/F11. Writing `private` until sharing is
    /// wired keeps the rules honest rather than claiming a visibility nothing enforces.
    static let defaultVisibility = "private"
}

/// Converts `Material` to and from a `materials/{id}` document.
struct MaterialFirestoreMapper {

    /// A namespace, not a value: mirrors `BookmarkFirestoreMapper`.
    private init() {}

    // MARK: - Encode

    /// The document data for one material.
    ///
    /// - Parameters:
    ///   - material: the domain value.
    ///   - ownerUid: the signed-in student's uid. Passed in rather than read from auth, so the
    ///     mapper stays pure and a test never needs a session.
    ///   - updatedAt: supplied so encoding is deterministic in tests; callers pass `.now`.
    static func document(
        for material: Material,
        ownerUid: String,
        updatedAt: Date = .now
    ) -> [String: Any] {
        var document: [String: Any] = [
            MaterialDocumentLayout.ownerUid: ownerUid,
            MaterialDocumentLayout.byUid: ownerUid,
            MaterialDocumentLayout.title: material.title,
            MaterialDocumentLayout.sourceType: material.source.storageValue,
            MaterialDocumentLayout.extractedChars: material.characterCount,
            MaterialDocumentLayout.textHash: material.textHash,
            MaterialDocumentLayout.tags: material.tags,
            MaterialDocumentLayout.visibility: MaterialDocumentLayout.defaultVisibility,
            MaterialDocumentLayout.createdAt: material.createdAt.timeIntervalSince1970,
            MaterialDocumentLayout.updatedAt: updatedAt.timeIntervalSince1970,
        ]

        // Optional fields are OMITTED rather than written as NSNull: a missing field costs nothing
        // and reads as absent on decode, while a null has to be unwrapped on both sides.
        if let courseId = material.courseId, !courseId.isEmpty {
            document[MaterialDocumentLayout.courseId] = courseId
        }
        if let storagePath = material.storagePath, !storagePath.isEmpty {
            document[MaterialDocumentLayout.storagePath] = storagePath
        }
        // F02-g: the recycle-bin stamp. Omitted while it is live (the same rule as the other
        // optional fields), written as seconds when the owner has deleted it.
        if let archivedAt = material.archivedAt {
            document[MaterialDocumentLayout.archivedAt] = archivedAt.timeIntervalSince1970
        }

        if let pageCount = material.pageCount {
            document[MaterialDocumentLayout.pageCount] = pageCount
        }

        if material.text.utf8.count <= MaterialDocumentLayout.maxInlineTextBytes {
            document[MaterialDocumentLayout.text] = material.text
            document[MaterialDocumentLayout.textStoredLocallyOnly] = false
        } else {
            document[MaterialDocumentLayout.textStoredLocallyOnly] = true
        }

        return document
    }

    // MARK: - Decode

    /// Rebuilds a material from a document, or `nil` when the document is not one.
    ///
    /// `nil` rather than a throw on a malformed document, because one bad row must not fail a whole
    /// library read: the store drops it and shows the rest. The fields a material cannot exist
    /// without are `title`, `sourceType` and `createdAt`; everything else has a documented default,
    /// which is what lets an older document (written before a field existed) still decode.
    ///
    /// - Parameter id: the document id, which Firestore stores outside the data.
    static func material(id: String, document: [String: Any]) -> Material? {
        guard
            let title = document[MaterialDocumentLayout.title] as? String,
            let rawSource = document[MaterialDocumentLayout.sourceType] as? String,
            let source = MaterialSource(storageValue: rawSource),
            let createdSeconds = document[MaterialDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let text = document[MaterialDocumentLayout.text] as? String ?? ""
        // F02-g: absent for a live material (a document written before this field existed decodes
        // exactly as it did), seconds when the material is in Recently deleted.
        let archivedSeconds = document[MaterialDocumentLayout.archivedAt] as? Double

        return Material(
            id: id,
            title: title,
            courseId: document[MaterialDocumentLayout.courseId] as? String,
            source: source,
            text: text,
            pageCount: document[MaterialDocumentLayout.pageCount] as? Int,
            tags: document[MaterialDocumentLayout.tags] as? [String] ?? [],
            createdAt: Date(timeIntervalSince1970: createdSeconds),
            storagePath: document[MaterialDocumentLayout.storagePath] as? String,
            archivedAt: archivedSeconds.map { Date(timeIntervalSince1970: $0) }
        )
    }

    /// Whether a document says its text lives only on the device that wrote it.
    ///
    /// Read separately from `material(id:document:)` because the flag is about *why* the text is
    /// empty, and a screen may want to explain that without reconstructing the whole material.
    static func storesTextLocallyOnly(_ document: [String: Any]) -> Bool {
        document[MaterialDocumentLayout.textStoredLocallyOnly] as? Bool ?? false
    }
}
