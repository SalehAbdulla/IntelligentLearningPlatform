//
//  FolderCopy.swift
//  StudyForge
//
//  F08 — the folder screens' visibility and appearance copy, held in a FEATURE-LOCAL table
//  (`Folders.strings`) rather than the shared `L10n` catalogue.
//
//  TEMPORARY, AND DELIBERATELY SO
//  ------------------------------
//  The words "Private", "Public", "Visibility", "Edit appearance", "Colour" and "Icon" do not exist
//  in the shared catalogue, and `L10n.swift` / `Localizable.strings` are M1's files. This mirrors
//  `Features/Summaries/SummaryCopy.swift`, which is the precedent in this repo for a feature-local
//  table resolved the same way `L10n` resolves its own.
//
//  NOTHING HERE IS HARD-CODED: the strings live in `Features/Folders/en.lproj/Folders.strings`, and
//  this enum is the one typed accessor in front of them, so no screen holds a bare key or a literal.
//
//  M1 SHOULD MIGRATE THESE to `L10n` + `Localizable.strings` as
//  `folder.visibilityPrivate` / `folder.visibilityPublic` / `folder.visibilityLabel` /
//  `folder.editAppearance` / `folder.colorLabel` / `folder.iconLabel` / `folder.privateNoMembersHint`,
//  and this file should then be deleted and the call sites pointed at `L10n`.
//

import Foundation

/// The folder screens' feature-local copy, resolved from the `Folders` table in the main bundle.
///
/// Mirrors `SummaryCopy`: a `text(_:)` resolver plus one typed accessor per key, so a screen names a
/// member rather than passing a raw key around.
enum FolderCopy {

    /// Resolves a key from the feature-local `Folders` table in the main bundle.
    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Folders")
    }

    /// The owner-only visibility, shown as an option on the visibility picker and in the header line.
    static var visibilityPrivate: String { text("folder.visibility.private") }

    /// The shared visibility, shown as an option on the visibility picker and in the header line.
    static var visibilityPublic: String { text("folder.visibility.public") }

    /// The visibility picker's label — "Visibility", not a "Permission".
    static var visibilityLabel: String { text("folder.visibility.label") }

    /// The edit-appearance entry point and its sheet title.
    static var editAppearance: String { text("folder.editAppearance") }

    /// The colour row's label, shared by the create sheet and the edit-appearance sheet.
    static var colourLabel: String { text("folder.colourLabel") }

    /// The icon row's label, shared by the create sheet and the edit-appearance sheet.
    static var iconLabel: String { text("folder.iconLabel") }

    /// The hint shown in place of "Add member" on a Private folder the student owns.
    static var privateNoMembersHint: String { text("folder.private.noMembersHint") }
}
