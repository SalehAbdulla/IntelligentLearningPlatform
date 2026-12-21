//
//  FolderAppearance.swift
//  StudyForge
//
//  F08 — a shared folder's colour and icon, as a stored VOCABULARY rather than a free-form
//  hex string or an SF Symbol name typed by hand.
//
//  WHY AN ENUM AND NOT A HEX STRING
//  -------------------------------
//  The design system keeps its colour authority in `ColorTokens`, and the app already has
//  exactly one eight-hue palette for things a student "files" — `ColorTokens.Subject.all`, the
//  same eight hues J03's course covers, calendar blocks and progress axes use. A folder is the
//  same kind of object, so it draws from the same palette. Storing an ARBITRARY hex string
//  would let a folder hold a colour no token defines, which is how a palette stops being one.
//
//  WHY THE RAW VALUE IS THE STORED VALUE
//  ------------------------------------
//  `rawValue` is written to JSON and to `folders/{id}`'s `color` field, so renaming a Swift case
//  must not silently rewrite a stored folder's colour — the same discipline
//  `MaterialSource.storageValue` already follows.
//
//  WHY AN INDEX WOULD BE WRONG HERE
//  -------------------------------
//  `Course.colourIndex` stores an index into the palette, which is right for a value nobody
//  edits by hand. A folder's colour is chosen by the student from a visible swatch row, so the
//  identity they picked has to survive a palette reorder — hence the named case, not the index.
//
//  DEFAULTS FOR EXISTING FOLDERS
//  -----------------------------
//  `default` is what a folder with no stored colour decodes to, so every folder created before
//  this feature existed keeps working and shows the same blue every new folder starts on.
//

import SwiftUI

/// A folder's accent colour: one of the app's eight subject hues.
///
/// The set is deliberately `ColorTokens.Subject.all`'s eight, so a row of folder swatches and a
/// stack of course tags cannot assemble themselves into a look the design system has no token
/// for. See the note at the top of the file for why this is a case and not a hex value.
enum FolderColor: String, Sendable, CaseIterable, Codable, Identifiable {

    case blue
    case teal
    case rose
    case amber
    case mint
    case cyan
    case lime
    case slate

    var id: String { rawValue }

    /// The colour a folder gets when none was chosen, and what a legacy folder decodes to.
    ///
    /// `blue` because it is `ColorTokens.Subject.blue` (the brand blue family), so an un-chosen
    /// folder looks like the app rather than like a random hue from the palette.
    static let `default`: FolderColor = .blue

    /// The design token this colour resolves to.
    ///
    /// It returns the token, never a literal, so a token change repaints every folder rather
    /// than leaving stale hex baked into a screen.
    var color: Color {
        switch self {
        case .blue: ColorTokens.Subject.blue
        case .teal: ColorTokens.Subject.teal
        case .rose: ColorTokens.Subject.rose
        case .amber: ColorTokens.Subject.amber
        case .mint: ColorTokens.Subject.mint
        case .cyan: ColorTokens.Subject.cyan
        case .lime: ColorTokens.Subject.lime
        case .slate: ColorTokens.Subject.slate
        }
    }

    /// The spoken name of the colour, for a swatch's accessibility label.
    ///
    /// A swatch is a colour and nothing else, so without a word VoiceOver would announce eight
    /// identical "button"s and the choice would be unusable without sight. There is no
    /// `folder.color.*` key in the shared catalogue yet (adding one is M1's lane,
    /// `Core/Localisation/`), so the name is derived here from the token's own name and is the

/// A folder's icon: a short list of SF Symbols that read as "a folder of study material".
///
/// WHY A LIST AND NOT ANY SYMBOL
/// ----------------------------
/// The app's icon convention is SF Symbols named by `String`, and a free-text symbol field would
/// let a folder hold a symbol that does not exist on the deployment target — which renders as
/// nothing at all, silently. A closed set is checkable, and `allCases` is what the picker draws.
///
/// The set is deliberately short: eight marks a student can tell apart at a glance, each one a
/// subject a study group actually revises.
enum FolderIcon: String, Sendable, CaseIterable, Codable, Identifiable {

    case folder
    case book
    case graduationCap = "graduationcap"
    case flask
    case brain
    case doc
    case pencil
    case bookmark

    var id: String { rawValue }

    /// The icon a folder gets when none was chosen, and what a legacy folder decodes to.
    ///
    /// `folder` because the plainest mark is the honest one for a folder whose contents the
    /// student has not characterised, and because it always exists on every deployment target.
    static let `default`: FolderIcon = .folder

    /// The SF Symbol this icon draws. Never a literal in a view.
    var symbolName: String { rawValue }

    /// The spoken name of the icon, for a picker button's accessibility label.
    ///
    /// Same reasoning as `FolderColor.spokenName`: an icon button with no label announces as
    /// "button" eight times over. There is no `folder.icon.*` key in the shared catalogue yet
    /// (M1's lane), so the name lives here and this is the one place it should change from.
    var spokenName: String {
        switch self {
        case .folder: "Folder"
        case .book: "Book"
        case .graduationCap: "Graduation cap"
        case .flask: "Flask"
        case .brain: "Brain"
        case .doc: "Document"
        case .pencil: "Pencil"
        case .bookmark: "Bookmark"
        }
    }
}

    /// single place it lives — M1 should add the keys and this should point at them.
    var spokenName: String {
        switch self {
        case .blue: "Blue"
        case .teal: "Teal"
        case .rose: "Rose"
        case .amber: "Amber"
        case .mint: "Mint"
        case .cyan: "Cyan"
        case .lime: "Lime"
        case .slate: "Slate"
        }
    }
}
