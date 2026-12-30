//
//  CardStrength.swift
//  StudyForge
//
//  How well a card is known, from 0 to 1, read from its review schedule.
//

import Foundation

enum StrengthLevel: Equatable {
    case weak
    case learning
    case strong

    init(_ strength: Double) {
        switch strength {
        case ..<0.35: self = .weak
        case ..<0.75: self = .learning
        default: self = .strong
        }
    }
}

extension Flashcard {

    var isStudied: Bool { sr.reps > 0 || sr.lapses > 0 }

    /// `nil` until the card has been studied, so "not studied" is never shown as "known badly".
    ///
    /// The interval sets the base: a longer gap means the card has been remembered for longer, up
    /// to the 30 days that count as mastered. Ease then adjusts it, because the first review gives
    /// a one-day interval whether it was Hard, Good or Easy, and only ease tells them apart.
    var strength: Double? {
        guard isStudied else { return nil }
        guard sr.interval > 0 else { return 0.1 }
        let base = 0.4 + 0.6 * min(1, log(Double(sr.interval)) / log(30))
        let ease = min(max(1 + (sr.ease - 2.5) * 2.5, 0.5), 1.25)
        return min(1, base * ease)
    }
}

extension Deck {

    /// The average strength of the cards studied so far, or `nil` when none have been.
    var strength: Double? {
        let known = cards.compactMap(\.strength)
        return known.isEmpty ? nil : known.reduce(0, +) / Double(known.count)
    }
}
