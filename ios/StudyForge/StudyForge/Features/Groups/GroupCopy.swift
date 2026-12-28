//
//  GroupCopy.swift
//  StudyForge
//
//  F09's feature-local copy table.
//
//  WHY THIS EXISTS
//  ---------------
//  `Core/Localisation/L10n.swift` and `Resources/*/Localizable.strings` belong to M1's lane. The
//  restyle adds one word the shared catalogue has no key for — a quiz's question count, shown under a
//  quiz's title in the host's start-quiz picker — so it lives here, read from the feature's own
//  `Groups.strings`. This is the same arrangement `FolderCopy` (F08), `SummaryCopy` (F03) and
//  `BookmarkCopy` (F10) already use, and M1 can fold it into `L10n` later.
//

import Foundation

/// F09's feature-local copy, resolved from the `Groups` table in the main bundle.
enum GroupCopy {

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Groups")
    }

    /// "12 questions" — the question count beside a quiz in the host's start-quiz picker.
    static func questionCount(_ count: Int) -> String {
        String(format: text("group.quiz.questions"), count)
    }
}
