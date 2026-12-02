//
//  SummaryFirestoreMapperTests.swift
//  StudyForgeTests
//
//  The `summaries/{id}` field layout, proved without a Firebase project, an emulator or the SDK.
//
//  WHY THESE ASSERTIONS MATTER
//  ---------------------------
//  This mapper is the whole of the "only summaries sync" promise: if a field name here disagrees with
//  the document the store writes, the summary still saves and still opens on the device that wrote it,
//  and appears EMPTY on the second device - which is the exact failure a student would report as "sync
//  is broken" with no error message anywhere. So the tests assert the round trip, the fields
//  `firestore.rules` requires on create (`ownerUid`, `materialId` via the citation), every default,
//  and the two deliberately conservative fallbacks (confidence, tier).
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Summary Firestore mapper")
struct SummaryFirestoreMapperTests {

    private let ownerUid = "uid_saleh"

    private func summary(
        id: String = "s1",
        title: String = "Normalisation, short",
        length: SummaryLength = .standard,
        style: SummaryStyle = .bullets,
        language: OutputLanguage = .english,
        tldr: String = "Normalisation removes redundancy to stop update anomalies.",
        keyPoints: [String] = ["1NF removes repeating groups.", "3NF removes transitive dependencies."],
        glossary: [SummaryTerm] = [SummaryTerm(term: "1NF", definition: "Atomic columns only.")],
        materialId: String = "m1",
        pageNumbers: [Int] = [12, 13, 14],
        confidence: AIConfidence = .high,
        tier: AITier = .onDevice,
        createdAt: Date = Date(timeIntervalSince1970: 1_764_100_000)
    ) -> Summary {
        Summary(
            id: id,
            title: title,
            length: length,
            style: style,
            language: language,
            tldr: tldr,
            keyPoints: keyPoints,
            glossary: glossary,
            provenance: AIProvenance(
                materialId: materialId,
                pageNumbers: pageNumbers,
                confidence: confidence
            ),
            tier: tier,
            createdAt: createdAt
        )
    }

    // MARK: - Round trip

    @Test("A summary survives encode then decode unchanged")
    func roundTrip() throws {
        let original = summary()
        let document = SummaryFirestoreMapper.document(for: original, ownerUid: ownerUid)

        let restored = try #require(
            SummaryFirestoreMapper.summary(id: original.id, document: document)
        )

        #expect(restored == original)
        // The citation is what the result screen shows; a lost page number is a broken promise that
        // "every claim is traceable to the source".
        #expect(restored.provenance.citationLabel == "pp.12–14")
        #expect(restored.materialId == "m1")
    }

    @Test("An empty glossary and no page numbers still round-trip")
    func emptyCollections() throws {
        let original = summary(glossary: [], pageNumbers: [])
        let document = SummaryFirestoreMapper.document(for: original, ownerUid: ownerUid)
        let restored = try #require(
            SummaryFirestoreMapper.summary(id: original.id, document: document)
        )

        #expect(restored.glossary.isEmpty)
        #expect(restored.provenance.pageNumbers.isEmpty)
        #expect(restored.provenance.citationLabel == "source")
    }

    // MARK: - What the rules require

    @Test("The document carries the ownerUid the rules check on create")
    func ownerUidIsWritten() {
        let document = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)
        #expect(document["ownerUid"] as? String == ownerUid)
    }

    @Test("Every field the mapper reads is one the mapper writes")
    func fieldNamesAgree() {
        // Written from one side only, this catches a rename that breaks reads on the OTHER device
        // while every test on this device still passes.
        let document = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)

        let written = Set(document.keys)
        let required = Set([
            SummaryDocumentLayout.ownerUid,
            SummaryDocumentLayout.title,
            SummaryDocumentLayout.length,
            SummaryDocumentLayout.style,
            SummaryDocumentLayout.language,
            SummaryDocumentLayout.tldr,
            SummaryDocumentLayout.keyPoints,
            SummaryDocumentLayout.glossary,
            SummaryDocumentLayout.materialId,
            SummaryDocumentLayout.pageNumbers,
            SummaryDocumentLayout.confidence,
            SummaryDocumentLayout.tier,
            SummaryDocumentLayout.createdAt,
        ])

        #expect(written == required)
    }

    @Test("Dates are written as epoch seconds, not as a nested timestamp")
    func datesAreDoubles() {
        let moment = Date(timeIntervalSince1970: 1_764_100_000)
        let document = SummaryFirestoreMapper.document(for: summary(createdAt: moment), ownerUid: ownerUid)
        #expect(document[SummaryDocumentLayout.createdAt] as? Double == 1_764_100_000)
    }

    @Test("Enums are written as their raw values, so the Admin SDK can read them")
    func enumsAreRawValues() {
        let document = SummaryFirestoreMapper.document(
            for: summary(length: .examReady, style: .cornell, tier: .firebaseAI),
            ownerUid: ownerUid
        )
        #expect(document[SummaryDocumentLayout.length] as? String == "examReady")
        #expect(document[SummaryDocumentLayout.style] as? String == "cornell")
        #expect(document[SummaryDocumentLayout.tier] as? String == "firebase-ai")
    }

    // MARK: - Decode robustness

    @Test("A document with no title, no citation or no date is not a summary")
    func malformedDocumentsAreRejected() {
        let complete = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)

        var noTitle = complete
        noTitle.removeValue(forKey: SummaryDocumentLayout.title)
        #expect(SummaryFirestoreMapper.summary(id: "x", document: noTitle) == nil)

        // No materialId means no citation, and a summary that cannot cite is not shown.
        var noMaterial = complete
        noMaterial.removeValue(forKey: SummaryDocumentLayout.materialId)
        #expect(SummaryFirestoreMapper.summary(id: "x", document: noMaterial) == nil)

        var noDate = complete
        noDate.removeValue(forKey: SummaryDocumentLayout.createdAt)
        #expect(SummaryFirestoreMapper.summary(id: "x", document: noDate) == nil)

        #expect(SummaryFirestoreMapper.summary(id: "x", document: [:]) == nil)
    }

    @Test("An unknown confidence reads as low, so it is flagged for review rather than trusted")
    func unknownConfidenceIsConservative() throws {
        var document = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)
        document[SummaryDocumentLayout.confidence] = "very-sure-honestly"

        let restored = try #require(SummaryFirestoreMapper.summary(id: "s1", document: document))
        #expect(restored.provenance.confidence == .low)
        #expect(restored.provenance.confidence.isReviewRecommended)
    }

    @Test("An unlabelled tier reads as on-device, never as cloud")
    func unknownTierIsPrivate() throws {
        var document = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)
        document.removeValue(forKey: SummaryDocumentLayout.tier)

        let restored = try #require(SummaryFirestoreMapper.summary(id: "s1", document: document))
        #expect(restored.tier == .onDevice)
    }

    @Test("An older document missing the settings still decodes with documented defaults")
    func missingSettingsUseDefaults() throws {
        var document = SummaryFirestoreMapper.document(for: summary(), ownerUid: ownerUid)
        document.removeValue(forKey: SummaryDocumentLayout.length)
        document.removeValue(forKey: SummaryDocumentLayout.style)
        document.removeValue(forKey: SummaryDocumentLayout.language)
        document.removeValue(forKey: SummaryDocumentLayout.keyPoints)
        document.removeValue(forKey: SummaryDocumentLayout.glossary)
        document.removeValue(forKey: SummaryDocumentLayout.pageNumbers)

        let restored = try #require(SummaryFirestoreMapper.summary(id: "s1", document: document))
        #expect(restored.length == .standard)
        #expect(restored.style == .bullets)
        #expect(restored.language == .english)
        #expect(restored.keyPoints.isEmpty)
        #expect(restored.glossary.isEmpty)
        #expect(restored.provenance.pageNumbers.isEmpty)
    }

    @Test("A glossary keeps term and definition paired, in order")
    func glossaryKeepsOrder() throws {
        let terms = [
            SummaryTerm(term: "1NF", definition: "Atomic columns only."),
            SummaryTerm(term: "2NF", definition: "No partial dependency on a composite key."),
            SummaryTerm(term: "3NF", definition: "No transitive dependency."),
        ]
        let document = SummaryFirestoreMapper.document(
            for: summary(glossary: terms),
            ownerUid: ownerUid
        )
        let restored = try #require(SummaryFirestoreMapper.summary(id: "s1", document: document))

        #expect(restored.glossary == terms)
    }

    @Test("A glossary entry with no definition keeps its term instead of vanishing")
    func glossaryEntryWithoutDefinitionSurvives() throws {
        var document = SummaryFirestoreMapper.document(
            for: summary(glossary: [SummaryTerm(term: "BCNF", definition: "Every determinant is a key.")]),
            ownerUid: ownerUid
        )
        document[SummaryDocumentLayout.glossary] = [
            [SummaryDocumentLayout.glossaryTerm: "BCNF"],
            [SummaryDocumentLayout.glossaryTerm: "4NF", SummaryDocumentLayout.glossaryDefinition: "No multivalued dependency."],
            [SummaryDocumentLayout.glossaryDefinition: "no term, so not a glossary entry"],
        ]

        let restored = try #require(SummaryFirestoreMapper.summary(id: "s1", document: document))
        #expect(restored.glossary.count == 2)
        #expect(restored.glossary.first == SummaryTerm(term: "BCNF", definition: ""))
        #expect(restored.glossary.last?.term == "4NF")
    }
}
