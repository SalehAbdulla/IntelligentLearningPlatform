import Foundation

struct DeckCardEntry: Equatable {
    let position: Int
    let card: Flashcard
}

enum DeckFirestoreMapper {

    static let collection = "decks"
    static let cardsCollection = "cards"
    static let ownerUidField = "ownerUid"

    static func document(_ deck: Deck, ownerUid: String) -> [String: Any] {
        var document: [String: Any] = [:]
        document[ownerUidField] = ownerUid
        document["title"] = deck.title
        if let materialId = deck.materialId {
            document["materialId"] = materialId
        }
        document["cardCount"] = deck.cards.count
        document["createdAt"] = deck.createdAt.timeIntervalSince1970
        document["updatedAt"] = deck.updatedAt.timeIntervalSince1970
        return document
    }

    static func cardDocument(_ card: Flashcard, position: Int) -> [String: Any] {
        var document: [String: Any] = [:]
        document["position"] = position
        document["front"] = card.front
        document["back"] = card.back
        document["cardType"] = card.cardType.rawValue
        document["tags"] = card.tags
        document["aiDrafted"] = card.aiDrafted
        document["provenance"] = provenanceDocument(card.provenance)
        document["sr"] = scheduleDocument(card.sr)
        document["createdAt"] = card.createdAt.timeIntervalSince1970
        return document
    }

    static func deck(from data: [String: Any], id: String, cards: [Flashcard]) -> Deck? {
        guard
            let title = data["title"] as? String,
            let createdAt = seconds(data["createdAt"]),
            let updatedAt = seconds(data["updatedAt"])
        else { return nil }
        return Deck(
            id: id,
            title: title,
            materialId: data["materialId"] as? String,
            cards: cards,
            createdAt: Date(timeIntervalSince1970: createdAt),
            updatedAt: Date(timeIntervalSince1970: updatedAt)
        )
    }

    static func card(from data: [String: Any], id: String) -> DeckCardEntry? {
        guard
            let front = data["front"] as? String,
            let back = data["back"] as? String,
            let provenance = provenance(from: data["provenance"]),
            let schedule = schedule(from: data["sr"]),
            let createdAt = seconds(data["createdAt"])
        else { return nil }
        let typeRaw = data["cardType"] as? String ?? ""
        let card = Flashcard(
            id: id,
            front: front,
            back: back,
            cardType: CardType(rawValue: typeRaw) ?? .qa,
            tags: data["tags"] as? [String] ?? [],
            provenance: provenance,
            aiDrafted: data["aiDrafted"] as? Bool ?? true,
            sr: schedule,
            createdAt: Date(timeIntervalSince1970: createdAt)
        )
        let position = integer(data["position"]) ?? Int.max
        return DeckCardEntry(position: position, card: card)
    }

    static func ownerUid(in data: [String: Any]) -> String? {
        data[ownerUidField] as? String
    }

    static func ordered(_ entries: [DeckCardEntry]) -> [Flashcard] {
        let sorted = entries.sorted(by: isBefore)
        var cards: [Flashcard] = []
        for entry in sorted {
            cards.append(entry.card)
        }
        return cards
    }

    private static func isBefore(_ lhs: DeckCardEntry, _ rhs: DeckCardEntry) -> Bool {
        if lhs.position != rhs.position {
            return lhs.position < rhs.position
        }
        return lhs.card.createdAt < rhs.card.createdAt
    }

    private static func provenanceDocument(_ provenance: AIProvenance) -> [String: Any] {
        var document: [String: Any] = [:]
        document["materialId"] = provenance.materialId
        document["pageNumbers"] = provenance.pageNumbers
        document["confidence"] = provenance.confidence.rawValue
        return document
    }

    private static func scheduleDocument(_ schedule: SpacedRepetitionState) -> [String: Any] {
        var document: [String: Any] = [:]
        document["ease"] = schedule.ease
        document["interval"] = schedule.interval
        document["dueAt"] = schedule.dueAt.timeIntervalSince1970
        document["reps"] = schedule.reps
        document["lapses"] = schedule.lapses
        return document
    }

    private static func provenance(from value: Any?) -> AIProvenance? {
        guard
            let document = value as? [String: Any],
            let materialId = document["materialId"] as? String,
            let confidenceRaw = document["confidence"] as? String,
            let confidence = AIConfidence(rawValue: confidenceRaw)
        else { return nil }
        return AIProvenance(materialId: materialId, pageNumbers: integers(document["pageNumbers"]), confidence: confidence)
    }

    private static func schedule(from value: Any?) -> SpacedRepetitionState? {
        guard
            let document = value as? [String: Any],
            let ease = seconds(document["ease"]),
            let interval = integer(document["interval"]),
            let dueAt = seconds(document["dueAt"]),
            let reps = integer(document["reps"]),
            let lapses = integer(document["lapses"])
        else { return nil }
        return SpacedRepetitionState(
            ease: ease,
            interval: interval,
            dueAt: Date(timeIntervalSince1970: dueAt),
            reps: reps,
            lapses: lapses
        )
    }

    private static func integers(_ value: Any?) -> [Int] {
        guard let list = value as? [Any] else { return [] }
        var numbers: [Int] = []
        for item in list {
            if let number = integer(item) {
                numbers.append(number)
            }
        }
        return numbers
    }

    private static func integer(_ value: Any?) -> Int? {
        if let number = value as? Int {
            return number
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return nil
    }

    private static func seconds(_ value: Any?) -> Double? {
        if let number = value as? Double {
            return number
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }
}
