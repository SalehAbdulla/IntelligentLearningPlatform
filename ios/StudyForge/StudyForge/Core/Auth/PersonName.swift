//
//  PersonName.swift
//  StudyForge
//
//  A05 collected ONE "full name" field until Sprint 2. This splits it into the two parts a
//  person actually has, because the single string forced every caller to guess where the
//  first name ended: `users/{uid}` stored one opaque string, a roster sorted on it, and
//  "Sara Al Ali" could be a first name of three words or a family name of two.
//
//  WHY THE DISPLAY NAME IS STILL ONE STRING
//  ---------------------------------------
//  Nine screens read `UserSession.displayName`, and the Auth record's `displayName` is what
//  the tutor roster and every other surface already show. `PersonName` therefore COMPOSES
//  that string rather than replacing it, so splitting the form costs nothing outside sign-up.
//
//  WHY THE FIELDS ARE VALIDATED, NOT JUST TRIMMED
//  ---------------------------------------------
//  A name field that accepts anything produces a directory nobody can use: "Sara 1", "@sara",
//  or a single space. The rules here are deliberately permissive about SCRIPT — `isLetter` is
//  true for Arabic, Greek and Cyrillic, so this is not an English-only rule — and strict only
//  about the characters that cannot appear in a person's name: digits, punctuation other than
//  the hyphen and apostrophe that real names use, and control characters.
//

import Foundation

/// A person's name, split into the parts a form collects.
struct PersonName: Sendable, Equatable, Hashable {

    /// Which half of the name a message is about, so a screen can place the error on the field
    /// the student has to fix rather than above the whole form.
    enum Field: Sendable, Equatable, Hashable {
        case firstName
        case lastName
    }

    /// Longest accepted half. Long enough for compound names ("Abdulla Al-Mansoori"), short
    /// enough that a paste of an entire document into the field is refused rather than stored.
    static let maximumFieldLength = 50

    let firstName: String
    let lastName: String

    /// The single string every existing screen reads as `displayName`.
    var displayName: String { "\(firstName) \(lastName)" }

    /// Builds a name, or explains which half is wrong.
    ///
    /// Throws `AuthError.invalidName` so the caller keeps one error vocabulary for all
    /// credentials; the message names the field so a form can still point at it.
    static func validated(firstName rawFirst: String, lastName rawLast: String) throws -> PersonName {
        if let problem = problem(in: rawFirst, field: .firstName) {
            throw AuthError.invalidName(reason: problem)
        }
        if let problem = problem(in: rawLast, field: .lastName) {
            throw AuthError.invalidName(reason: problem)
        }

        return PersonName(
            firstName: normalise(rawFirst),
            lastName: normalise(rawLast)
        )
    }

    /// The message for one field, or `nil` when it is acceptable.
    ///
    /// Shared by `validated(...)` and by the view model's live validation, so the screen and the
    /// service can never disagree about what a valid name is.
    static func problem(in rawValue: String, field: Field) -> String? {
        let value = normalise(rawValue)

        guard !value.isEmpty else {
            return field == .firstName ? "Enter your first name." : "Enter your last name."
        }

        guard value.count <= maximumFieldLength else {
            return "Keep it under \(maximumFieldLength) characters."
        }

        // Letters of ANY script, plus the space, hyphen and apostrophe that real names contain
        // ("Al-Ali", "O'Brien", and the U+2019 typographic apostrophe iOS substitutes for ').
        let allowed = value.allSatisfy { character in
            character.isLetter
                || character == " "
                || character == "-"
                || character == "'"
                || character == "\u{2019}"
        }

        guard allowed else {
            return "Names can contain letters, spaces, hyphens and apostrophes."
        }

        return nil
    }

    /// Trims the ends and collapses runs of internal whitespace, so a pasted "  Sara   Ali "
    /// is stored as "Sara Ali" rather than with the gaps the paste carried.
    static func normalise(_ rawValue: String) -> String {
        rawValue.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Best-effort split of a single display name, for names this form never saw.
    ///
    /// Two callers need it: an account created in the Firebase console, and any account that
    /// signed up before Sprint 2, where the only stored name is one string. The first token
    /// becomes the first name and the remainder the family name — which is right for
    /// "Sara Ali" and wrong for "Sara Al Ali" only in where it puts the boundary, never in what
    /// it loses. It never throws: a missing family name is `""` rather than a reason to refuse
    /// to bootstrap an existing account.
    static func split(_ displayName: String) -> PersonName {
        let tokens = normalise(displayName).split(separator: " ")
        guard let first = tokens.first else {
            return PersonName(firstName: "", lastName: "")
        }
        return PersonName(
            firstName: String(first),
            lastName: tokens.dropFirst().joined(separator: " ")
        )
    }
}
