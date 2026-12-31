import Foundation
import Testing
@testable import StudyForge

@Suite("Summary Firestore mapping (F03 · B2)")
struct SummaryFirestoreMapperTests {

    private let createdAt = Date(timeIntervalSince1970: 1_764_000_000)

    private func summary(showsAIDraftLabel: Bool = true) -> Summary {
        Summary(
            id: "summary-1",
            title: "Trees: Summary",
            length: .examReady,
            style: .cornell,
            language: .english,
            tldr: "A tree is a hierarchy with one root.",
            keyPoints: ["Root, parent, child, leaf", "Binary tree: at most two children"],
            glossary: [SummaryTerm(term: "Leaf", definition: "A node with no children.")],
            provenance: AIProvenance(materialId: "material-7", pageNumbers: [12, 14], confidence: .medium),
            tier: .firebaseAI,
            showsAIDraftLabel: showsAIDraftLabel,
            createdAt: createdAt
        )
    }

    @Test("A summary survives the trip to a document and back unchanged")
    func roundTrip() throws {
        let original = summary(showsAIDraftLabel: false)

        let document = SummaryFirestoreMapper.document(original, ownerUid: "uid-1")
        let decoded = try #require(SummaryFirestoreMapper.summary(from: document, id: original.id))

        #expect(decoded == original)
    }

    @Test("The document carries the owner and the material for the owner-only rules")
    func documentCarriesOwnerAndMaterial() {
        let document = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")

        #expect(document[SummaryFirestoreMapper.ownerUidField] as? String == "uid-1")
        #expect(document[SummaryFirestoreMapper.materialIdField] as? String == "material-7")
        #expect(SummaryFirestoreMapper.ownerUid(in: document) == "uid-1")
        #expect(document["createdAt"] as? Double == createdAt.timeIntervalSince1970)
    }

    @Test("Every field is a plain Foundation value, never a Firebase type")
    func fieldsArePlainValues() {
        let document = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")
        let provenance = document["provenance"] as? [String: Any]

        #expect(document["keyPoints"] as? [String] == ["Root, parent, child, leaf", "Binary tree: at most two children"])
        #expect(provenance?["pageNumbers"] as? [Int] == [12, 14])
        #expect(provenance?["confidence"] as? String == "medium")
        #expect(document["tier"] as? String == AITier.firebaseAI.rawValue)
    }

    @Test("A document missing a required field is refused rather than half-read")
    func missingFieldIsRefused() {
        var document = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")
        document["tldr"] = nil

        #expect(SummaryFirestoreMapper.summary(from: document, id: "summary-1") == nil)
    }

    @Test("An unknown tier or length is refused")
    func unknownEnumIsRefused() {
        var badTier = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")
        badTier["tier"] = "quantum"
        var badLength = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")
        badLength["length"] = "epic"

        #expect(SummaryFirestoreMapper.summary(from: badTier, id: "summary-1") == nil)
        #expect(SummaryFirestoreMapper.summary(from: badLength, id: "summary-1") == nil)
    }

    @Test("An older document without the label flag or language still opens")
    func olderDocumentStillDecodes() throws {
        var document = SummaryFirestoreMapper.document(summary(showsAIDraftLabel: false), ownerUid: "uid-1")
        document["showsAIDraftLabel"] = nil
        document["language"] = "arabic"
        document["glossary"] = nil

        let decoded = try #require(SummaryFirestoreMapper.summary(from: document, id: "summary-1"))

        #expect(decoded.showsAIDraftLabel)
        #expect(decoded.language == .english)
        #expect(decoded.glossary.isEmpty)
    }

    @Test("Numbers that come back boxed are still read")
    func boxedNumbersAreRead() throws {
        var document = SummaryFirestoreMapper.document(summary(), ownerUid: "uid-1")
        document["createdAt"] = NSNumber(value: createdAt.timeIntervalSince1970)
        document["provenance"] = [
            "materialId": "material-7",
            "pageNumbers": [NSNumber(value: 3)],
            "confidence": "high",
        ] as [String: Any]

        let decoded = try #require(SummaryFirestoreMapper.summary(from: document, id: "summary-1"))

        #expect(decoded.createdAt == createdAt)
        #expect(decoded.provenance.pageNumbers == [3])
        #expect(decoded.provenance.confidence == .high)
    }

    @Test("A saved file from before the label flag existed still decodes")
    func legacyFileDecodes() throws {
        let encoded = try JSONEncoder().encode(summary(showsAIDraftLabel: false))
        var object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["showsAIDraftLabel"] = nil
        let legacy = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(Summary.self, from: legacy)

        #expect(decoded.showsAIDraftLabel)
        #expect(decoded.title == "Trees: Summary")
    }
}
