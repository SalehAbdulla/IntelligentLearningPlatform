import Foundation

enum SummaryFirestoreMapper {

    static let collection = "summaries"
    static let ownerUidField = "ownerUid"
    static let materialIdField = "materialId"

    static func document(_ summary: Summary, ownerUid: String, updatedAt: Date = .now) -> [String: Any] {
        var document: [String: Any] = [:]
        document[ownerUidField] = ownerUid
        document[materialIdField] = summary.materialId
        document["title"] = summary.title
        document["length"] = summary.length.rawValue
        document["style"] = summary.style.rawValue
        document["language"] = summary.language.rawValue
        document["tldr"] = summary.tldr
        document["keyPoints"] = summary.keyPoints
        document["glossary"] = glossaryDocuments(summary.glossary)
        document["provenance"] = provenanceDocument(summary.provenance)
        document["tier"] = summary.tier.rawValue
        document["showsAIDraftLabel"] = summary.showsAIDraftLabel
        document["createdAt"] = summary.createdAt.timeIntervalSince1970
        document["updatedAt"] = updatedAt.timeIntervalSince1970
        return document
    }

    static func summary(from data: [String: Any], id: String) -> Summary? {
        guard
            let title = data["title"] as? String,
            let lengthRaw = data["length"] as? String,
            let length = SummaryLength(rawValue: lengthRaw),
            let styleRaw = data["style"] as? String,
            let style = SummaryStyle(rawValue: styleRaw),
            let tldr = data["tldr"] as? String,
            let keyPoints = data["keyPoints"] as? [String],
            let provenance = provenance(from: data["provenance"]),
            let tierRaw = data["tier"] as? String,
            let tier = AITier(rawValue: tierRaw),
            let createdAt = seconds(data["createdAt"])
        else { return nil }

        let languageRaw = data["language"] as? String ?? ""
        let showsAIDraftLabel = data["showsAIDraftLabel"] as? Bool ?? true

        return Summary(
            id: id,
            title: title,
            length: length,
            style: style,
            language: OutputLanguage(rawValue: languageRaw) ?? .english,
            tldr: tldr,
            keyPoints: keyPoints,
            glossary: glossary(from: data["glossary"]),
            provenance: provenance,
            tier: tier,
            showsAIDraftLabel: showsAIDraftLabel,
            createdAt: Date(timeIntervalSince1970: createdAt)
        )
    }

    static func ownerUid(in data: [String: Any]) -> String? {
        data[ownerUidField] as? String
    }

    private static func glossaryDocuments(_ glossary: [SummaryTerm]) -> [[String: Any]] {
        var entries: [[String: Any]] = []
        for item in glossary {
            entries.append(["term": item.term, "definition": item.definition])
        }
        return entries
    }

    private static func provenanceDocument(_ provenance: AIProvenance) -> [String: Any] {
        var document: [String: Any] = [:]
        document["materialId"] = provenance.materialId
        document["pageNumbers"] = provenance.pageNumbers
        document["confidence"] = provenance.confidence.rawValue
        return document
    }

    private static func provenance(from value: Any?) -> AIProvenance? {
        guard
            let document = value as? [String: Any],
            let materialId = document["materialId"] as? String,
            let confidenceRaw = document["confidence"] as? String,
            let confidence = AIConfidence(rawValue: confidenceRaw)
        else { return nil }
        return AIProvenance(materialId: materialId, pageNumbers: pages(document["pageNumbers"]), confidence: confidence)
    }

    private static func glossary(from value: Any?) -> [SummaryTerm] {
        guard let entries = value as? [[String: Any]] else { return [] }
        var terms: [SummaryTerm] = []
        for entry in entries {
            guard let term = entry["term"] as? String, let definition = entry["definition"] as? String else { continue }
            terms.append(SummaryTerm(term: term, definition: definition))
        }
        return terms
    }

    private static func pages(_ value: Any?) -> [Int] {
        guard let list = value as? [Any] else { return [] }
        var pages: [Int] = []
        for item in list {
            if let page = item as? Int {
                pages.append(page)
            } else if let number = item as? NSNumber {
                pages.append(number.intValue)
            }
        }
        return pages
    }

    private static func seconds(_ value: Any?) -> Double? {
        if let seconds = value as? Double {
            return seconds
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }
}
