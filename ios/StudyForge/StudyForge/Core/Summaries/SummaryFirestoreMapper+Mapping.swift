import Foundation

extension SummaryFirestoreMapper {

    // MARK: - Encode

    /// The document to write for a summary.
    ///
    /// `ownerUid` is passed in rather than read from the summary, because a `Summary` does not carry
    /// one: ownership is a property of the row, not of the artefact, and `firestore.rules` requires
    /// `request.resource.data.ownerUid == uid()` on create. Taking it as a parameter means the store
    /// cannot write a document the server will reject.
    static func document(for summary: Summary, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [
            SummaryDocumentLayout.ownerUid: ownerUid,
            SummaryDocumentLayout.title: summary.title,
            SummaryDocumentLayout.length: summary.length.rawValue,
            SummaryDocumentLayout.style: summary.style.rawValue,
            SummaryDocumentLayout.language: summary.language.rawValue,
            SummaryDocumentLayout.tldr: summary.tldr,
            SummaryDocumentLayout.keyPoints: summary.keyPoints,
            SummaryDocumentLayout.materialId: summary.provenance.materialId,
            SummaryDocumentLayout.pageNumbers: summary.provenance.pageNumbers,
            SummaryDocumentLayout.confidence: summary.provenance.confidence.rawValue,
            SummaryDocumentLayout.tier: summary.tier.rawValue,
            SummaryDocumentLayout.createdAt: summary.createdAt.timeIntervalSince1970,
        ]

        document[SummaryDocumentLayout.glossary] = summary.glossary.map {
            [
                SummaryDocumentLayout.glossaryTerm: $0.term,
                SummaryDocumentLayout.glossaryDefinition: $0.definition,
            ]
        }

        return document
    }

    // MARK: - Decode

    /// Rebuilds a summary from a document, or `nil` when the document is not one.
    ///
    /// `nil` on a malformed row rather than a throw, matching `MaterialFirestoreMapper`: one bad
    /// document must not empty a student's summaries. The fields a summary cannot exist without are
    /// `title`, `tldr`, `materialId` and `createdAt` — without the material id there is no citation,
    /// and a summary that cannot cite its source is exactly what this app refuses to show.
    ///
    /// Everything else has a documented default so a document written before a field existed still
    /// decodes. Two defaults are deliberately conservative:
    ///
    /// - `confidence` falls back to `.low`, not `.medium`, because an unknown confidence should be
    ///   visible as review-recommended rather than quietly trusted (`AIConfidence.isReviewRecommended`).
    /// - `tier` falls back to `.onDevice`, the privacy-preserving claim, because an unlabelled
    ///   summary must not be presented as having gone to the cloud.
    static func summary(id: String, document: [String: Any]) -> Summary? {
        guard
            let title = document[SummaryDocumentLayout.title] as? String,
            let tldr = document[SummaryDocumentLayout.tldr] as? String,
            let materialId = document[SummaryDocumentLayout.materialId] as? String,
            let createdSeconds = document[SummaryDocumentLayout.createdAt] as? Double
        else {
            return nil
        }

        let glossary = (document[SummaryDocumentLayout.glossary] as? [[String: Any]] ?? [])
            .compactMap { entry -> SummaryTerm? in
                guard let term = entry[SummaryDocumentLayout.glossaryTerm] as? String else {
                    return nil
                }
                let definition = entry[SummaryDocumentLayout.glossaryDefinition] as? String ?? ""
                return SummaryTerm(term: term, definition: definition)
            }

        return Summary(
            id: id,
            title: title,
            length: SummaryLength(rawValue: document[SummaryDocumentLayout.length] as? String ?? "")
                ?? .standard,
            style: SummaryStyle(rawValue: document[SummaryDocumentLayout.style] as? String ?? "")
                ?? .bullets,
            language: OutputLanguage(
                rawValue: document[SummaryDocumentLayout.language] as? String ?? ""
            ) ?? .english,
            tldr: tldr,
            keyPoints: document[SummaryDocumentLayout.keyPoints] as? [String] ?? [],
            glossary: glossary,
            provenance: AIProvenance(
                materialId: materialId,
                pageNumbers: document[SummaryDocumentLayout.pageNumbers] as? [Int] ?? [],
                confidence: AIConfidence(
                    rawValue: document[SummaryDocumentLayout.confidence] as? String ?? ""
                ) ?? .low
            ),
            tier: AITier(rawValue: document[SummaryDocumentLayout.tier] as? String ?? "") ?? .onDevice,
            createdAt: Date(timeIntervalSince1970: createdSeconds)
        )
    }
}
