//
//  DisplayName.swift
//  StudyForge
//
//  A greeting-friendly first name from a display name — UI layer only.
//
//  WHY THIS EXISTS
//  ---------------
//  The Tutor Studio greeted "Hello, Dr" because the first word of "Dr Ali Hassan" was taken as
//  the first name. An honorific ("Dr", "Prof", "Eng", "Mr", …) is not a name, so it is skipped:
//  the greeting says "Hello, Ali". A single-word name or an empty/honorific-only name falls back
//  to the whole display name, because there is nothing better to say.
//
//  PURE AND `nonisolated`: it is a string transform with no view or session in it, so the rule is
//  a unit-tested function rather than something a screen re-implements.
//

import Foundation

enum DisplayName {

    /// Leading honorifics that are not a name. Compared case-insensitively and with trailing dots
    /// trimmed, so "Dr", "dr." and "DR." all match.
    static let honorifics: Set<String> = [
        "dr", "prof", "mr", "mrs", "ms", "mx", "eng",
    ]

    /// The greeting name for `displayName`: the first word after any leading honorifics, or the
    /// whole display name when skipping would leave nothing (a one-word name, an empty string, or
    /// a string that is only honorifics).
    nonisolated static func greetingName(from displayName: String) -> String {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return displayName }

        let words = trimmed.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        // Walk past leading honorifics (there may be more than one: "Prof. Dr. X").
        var index = 0
        while index < words.count, isHonorific(words[index]) {
            index += 1
        }
        // Nothing after the honorifics — there is no name to greet, so say the whole thing.
        guard index < words.count else { return trimmed }
        return words[index]
    }

    private nonisolated static func isHonorific(_ word: String) -> Bool {
        let bare = word.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return honorifics.contains(bare.lowercased())
    }
}
