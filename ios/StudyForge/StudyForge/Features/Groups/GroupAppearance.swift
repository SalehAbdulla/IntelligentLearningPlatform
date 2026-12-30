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

    /// One icon the owner may pick.
    ///
    /// A small type rather than a tuple, deliberately: Swift has no key path to a tuple element, so
    /// `ForEach` over tuples cannot name a stable id — and a grid of options needs one.
    struct IconOption: Identifiable {
        /// The SF Symbol name, which is also the identity: the grid must not draw one twice.
        let id: String
        /// The key the accessibility label is resolved from.
        let labelKey: String
    }

    /// One colour the owner may pick, named so the choice can be stored on the group.
    struct ColorOption: Identifiable {
        /// The name stored on the group, which is also the identity.
        let id: String
        let value: Color
    }

    /// The icons the owner may choose.
    ///
    /// A SYMBOL NAME, never a glyph or an image: the app draws every icon this way, and a symbol keeps
    /// its own scaling behaviour at every Dynamic Type size.
    static let icons: [IconOption] = [
        IconOption(id: "person.3", labelKey: "people"),
        IconOption(id: "book.closed", labelKey: "books"),
        IconOption(id: "graduationcap", labelKey: "study"),
        IconOption(id: "function", labelKey: "maths"),
        IconOption(id: "atom", labelKey: "science"),
        IconOption(id: "brain.head.profile", labelKey: "mind"),
        IconOption(id: "globe", labelKey: "world"),
        IconOption(id: "music.note", labelKey: "music"),
    ]

    /// The colours the owner may choose.
    ///
    /// The values are the design-system subject palette — the same eight hues the list already tints a
    /// group's tile with — so a chosen colour and a derived one can never be different colours.
    static let colors: [ColorOption] = [
        ColorOption(id: "blue", value: ColorTokens.Subject.blue),
        ColorOption(id: "teal", value: ColorTokens.Subject.teal),
        ColorOption(id: "rose", value: ColorTokens.Subject.rose),
        ColorOption(id: "amber", value: ColorTokens.Subject.amber),
        ColorOption(id: "mint", value: ColorTokens.Subject.mint),
        ColorOption(id: "cyan", value: ColorTokens.Subject.cyan),
        ColorOption(id: "lime", value: ColorTokens.Subject.lime),
        ColorOption(id: "slate", value: ColorTokens.Subject.slate),
    ]

    /// The colour stored under `name`, or `nil` when nothing is stored or the name is unknown.
    static func color(named name: String?) -> Color? {
        guard let name else { return nil }
        return colors.first { $0.id == name }?.value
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
        icon(named: group.iconName)
    }

    /// The symbol a NAME resolves to.
    ///
    /// Split out so the create sheet — which has no group yet — resolves a choice exactly the way the
    /// board and the list do, rather than growing a second rule.
    static func icon(named name: String?) -> String {
        guard let name, icons.contains(where: { $0.id == name }) else { return defaultIcon }
        return name
    }

    /// The hue a group NAME seeds, for a screen that has no group yet.
    ///
    /// The same palette and the same `StudyGroup.seed(for:)` the group itself uses, so the create sheet's
    /// preview shows the colour the list WILL draw for the name being typed — which is exactly what a
    /// group created without touching the pickers gets.
    static func seededTint(forName name: String) -> Color {
        let palette = ColorTokens.Subject.all
        guard !palette.isEmpty else { return ColorTokens.primary }
        return palette[abs(StudyGroup.seed(for: name)) % palette.count]
    }
}
