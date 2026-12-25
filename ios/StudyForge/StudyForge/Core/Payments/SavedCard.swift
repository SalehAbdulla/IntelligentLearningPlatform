//
//  SavedCard.swift
//  StudyForge
//
//  F13 — a card the student has saved for a SIMULATED payment.
//
//  WHAT IS NOT HERE, ON PURPOSE
//  ----------------------------
//  No PAN, no CVV, no encrypted blob, not masked: the type has no field to put them in. That is
//  the same choice `PaymentRecord` records, and here it is load-bearing twice over — this value
//  is written to disk by `FileSavedCardStore`, so a pan field would be a pan on disk. The full
//  number and the CVV exist only inside `AddCardDraft`, which is deliberately NOT `Codable`.
//
//  WHY THE DEFAULT IS ON THE CARD
//  ------------------------------
//  "Which card is the default" is a property of the SET, not of one card: exactly one card can
//  hold it while any card exists. Storing it per card is still the right wire format (a card
//  carries its own flag), and `SavedCardRules` below is the single place that keeps the flag
//  consistent across the whole list.
//

import Foundation

/// One saved card, as it is shown and stored: brand, the last four digits, the expiry the card
/// itself carries, the holder's name, and whether it is the default.
struct SavedCard: Identifiable, Equatable, Sendable, Codable {

    let id: String

    /// The network mark shown beside the digits — "Visa", "Mastercard", "American Express" or
    /// "Card". A proper noun, so it is a value rather than a localisation key.
    var brand: String

    /// The LAST FOUR digits only. The only digits of a card this app ever keeps.
    var last4: String

    /// The expiry month, 1…12, as printed on the card.
    var expiryMonth: Int

    /// The expiry year, four digits, as printed on the card.
    var expiryYear: Int

    /// The name printed on the card, trimmed. Whatever the student typed — never a name the app
    /// invented.
    var holderName: String

    /// Whether this is the card a checkout would preselect. At most one card holds it.
    var isDefault: Bool

    init(
        id: String = UUID().uuidString,
        brand: String,
        last4: String,
        expiryMonth: Int,
        expiryYear: Int,
        holderName: String,
        isDefault: Bool = false
    ) {
        self.id = id
        self.brand = brand
        self.last4 = last4
        self.expiryMonth = expiryMonth
        self.expiryYear = expiryYear
        self.holderName = holderName
        self.isDefault = isDefault
    }
}

/// The rules that keep a LIST of saved cards coherent.
///
/// Pure functions over values, so the invariant is asserted in a test rather than trusted to
/// every caller: the two stores write whatever the view model hands them, and the view model
/// only ever hands them a list that came out of here.
enum SavedCardRules {

    /// At most one default, and exactly one whenever the list is not empty.
    ///
    /// The FIRST default in list order wins if a hand-edited file carries two — the later flags
    /// are cleared rather than honoured, because two defaults is not a state any screen can
    /// render honestly.
    static func normalised(_ cards: [SavedCard]) -> [SavedCard] {
        guard !cards.isEmpty else { return [] }

        var result = cards
        let defaultIndex = result.firstIndex(where: \.isDefault) ?? result.startIndex
        for index in result.indices {
            result[index].isDefault = index == defaultIndex
        }
        return result
    }

    /// Appends a card. The first card saved becomes the default, because a list with cards and
    /// no default would leave checkout with nothing to preselect.
    ///
    /// `makingDefault` is for the payment flow: a card the student has just typed in there is the
    /// card they mean to pay with, so it takes the default even when another card already holds
    /// it. Everywhere else the flag stays false, so adding a card never silently demotes the one
    /// a payment would use.
    static func adding(
        _ card: SavedCard,
        to cards: [SavedCard],
        makingDefault: Bool = false
    ) -> [SavedCard] {
        var result = cards
        result.append(card)
        if makingDefault {
            return settingDefault(card.id, in: result)
        }
        if !result.contains(where: \.isDefault) {
            result[result.startIndex].isDefault = true
        }
        return normalised(result)
    }

    /// Moves the default to `id`. Unknown ids change nothing.
    static func settingDefault(_ id: String, in cards: [SavedCard]) -> [SavedCard] {
        guard cards.contains(where: { $0.id == id }) else { return normalised(cards) }
        return normalised(cards.map { card in
            var card = card
            card.isDefault = card.id == id
            return card
        })
    }

    /// Removes a card. Removing the default promotes the first remaining card, so the list is
    /// never left with cards but no default — and leaves no default at all once it is empty.
    static func removing(_ id: String, from cards: [SavedCard]) -> [SavedCard] {
        normalised(cards.filter { $0.id != id })
    }
}
