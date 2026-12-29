//
//  GroupAppearance.swift
//  StudyForge
//
//  F09 — the look a group's owner picks: its icon, and its tint from the subject palette.
//
//  WHY NAMES AND NOT COLOURS
//  -------------------------
//  A group stores `colorName` — "teal", "rose" — and never a colour value. The palette belongs to the
//  design system; a hex copied into a group record would be a second source of truth that drifts the
//  day a token changes, against the rule that a token changes in both places or not at all. A name
//  also keeps `groups.json` readable: it says WHICH colour, not an opaque number.
//
//  WHY THE FALLBACK LIVES HERE
//  --------------------------
//  A group nobody has restyled has to look exactly as it did before an owner COULD restyle it: its
//  tile takes the hue its own name seeds. That rule used to live in the list view; it is here so the
//  list and the board cannot draw the same group in two different colours.
//

import SwiftUI

/// The icons and colours a group's owner may choose, and the rule that resolves a stored choice.
enum GroupAppearance {

    /// The mark a group wears until its owner picks another — the symbol the list has always used for
    /// a group, so nothing changes for a group nobody has edited.
    static let defaultIcon = "person.3"

    /// The icons the owner may choose: the SF Symbol, and the word its accessibility label comes from.
    ///
    /// A SYMBOL NAME, never a glyph or an image: the app draws every icon this way, and a symbol keeps
    /// its own scaling behaviour at every Dynamic Type size.
    static let icons: [(symbol: String, labelKey: String)] = [
        ("person.3", "people"),
        ("book.closed", "books"),
        ("graduationcap", "study"),
        ("function", "maths"),
        ("atom", "science"),
        ("brain.head.profile", "mind"),
        ("globe", "world"),
        ("music.note", "music"),
    ]

    /// The colours the owner may choose, each with the NAME that is stored on the group.
    ///
    /// The values are the design-system subject palette — the same eight hues the list already tints a
    /// group's tile with — so a chosen colour and a derived one can never be different colours.
    static let colors: [(name: String, value: Color)] = [
        ("blue", ColorTokens.Subject.blue),
        ("teal", ColorTokens.Subject.teal),
        ("rose", ColorTokens.Subject.rose),
        ("amber", ColorTokens.Subject.amber),
        ("mint", ColorTokens.Subject.mint),
        ("cyan", ColorTokens.Subject.cyan),
        ("lime", ColorTokens.Subject.lime),
        ("slate", ColorTokens.Subject.slate),
    ]

    /// The colour stored under `name`, or `nil` when nothing is stored or the name is unknown.
    static func color(named name: String?) -> Color? {
        guard let name else { return nil }
        return colors.first { $0.name == name }?.value
    }

    /// The colour a group draws with: its owner's choice when there is one, and otherwise the hue its
    /// own name seeds — the deterministic rule the list has always used.
    static func tint(for group: StudyGroup) -> Color {
        if let chosen = color(named: group.colorName) { return chosen }
        let palette = ColorTokens.Subject.all
        guard !palette.isEmpty else { return ColorTokens.primary }
        return palette[abs(group.coverSeed) % palette.count]
    }

    /// The symbol a group draws: its owner's choice when it is one of the offered icons, and otherwise
    /// the default mark — so a symbol a later build dropped falls back rather than drawing nothing.
    static func icon(for group: StudyGroup) -> String {
        guard let chosen = group.iconName, icons.contains(where: { $0.symbol == chosen }) else {
            return defaultIcon
        }
        return chosen
    }

    /// The key an icon's accessibility label is resolved from, for a symbol this build offers.
    static func labelKey(forSymbol symbol: String) -> String {
        icons.first { $0.symbol == symbol }?.labelKey ?? "people"
    }
}
