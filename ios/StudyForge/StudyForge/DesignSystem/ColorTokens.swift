//
//  ColorTokens.swift
//  StudyForge
//
//  THE colour source of truth. Figma variables mirror these names exactly;
//  a token changes in both places or it does not change.
//  Rationale, contrast ratios and AA/AAA verdicts: docs/06-DESIGN-SYSTEM.md §1.1
//

import SwiftUI

// MARK: - Hex helper

extension Color {
    /// Builds a colour from a 0xRRGGBB literal.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// A colour that resolves differently in light and dark appearance.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(Color(hex: dark))
                : UIColor(Color(hex: light))
        })
    }
}

// MARK: - Tokens

/// Brand and semantic colour tokens.
///
/// **The rule most teams get wrong:** `accent` (Ember) and the semantic fills are
/// *fill* colours, not *text* colours. White on Ember fails WCAG AA (2.8:1), so any
/// label sitting on an Ember or success fill must use `onAccent`, which is near-black.
enum ColorTokens {

    // MARK: Brand

    /// Apple's blue family, darkened to #0062CC so `primary` also clears AA as *text*:
    /// 5.80:1 on the light surface, 5.55:1 on `surfaceVariant`, 5.00:1 on
    /// `primaryContainer` and 4.97:1 on the most tinted point of the canvas. `primary`
    /// is used as text in 26 places, and Apple's #007AFF (4.0:1 on white) and #0071E3
    /// (4.02:1 on the tint) are both too light for that. Dark mode keeps Apple's #0A84FF.
    static let primary            = Color(light: 0x0062CC, dark: 0x0A84FF)
    static let primaryContainer   = Color(light: 0xE1F0FF, dark: 0x0B2B4A)
    /// 8.79:1 on `primaryContainer` in light mode, 10.11:1 in dark. AAA both ways.
    static let onPrimaryContainer = Color(light: 0x00427A, dark: 0xB9DCFF)

    /// Ember — the AI/generation accent. **Fill only, never text on light.**
    static let accent             = Color(light: 0xF97316, dark: 0xFB923C)

    /// Text placed on `accent` or other saturated fills. 6.4:1 on Ember.
    static let onAccent           = Color(hex: 0x0F172A)

    /// Gold — achievement badges and highlights. Decorative only.
    static let accentGold         = Color(light: 0xFACC15, dark: 0xFDE047)

    /// Ember as *text*, the darker burnt orange that passes AA (5.2:1 on `surface`,
    /// 4.9:1 on the glass stat card). Use this, never `accent`, for ember-coloured text.
    static let accentText         = Color(light: 0xC2410C, dark: 0xFDBA74)

    /// The FILL behind white text on a primary action.
    ///
    /// Not `primary`: that token is tuned to be readable AS TEXT on a dark surface (0x0A84FF,
    /// 5.5:1 there), and white on it measures only **3.6:1** — under AA for a 17 pt button label.
    /// This darker blue keeps the hue, gives white **5.9:1**, and is used ONLY where white sits on
    /// top of it (`SFPrimaryButton`). `primary` stays the colour of blue text and blue glyphs.
    static let primaryFill        = Color(light: 0x0062CC, dark: 0x0062CC)

    /// Indigo — the brand partner to `primary` for the Study button's blue→indigo gradient.
    ///
    /// **Fill only** (a gradient stop, never text): both values are decorative. Kept as its own
    /// token so the gradient lives in one place and has a light value, per the house rule that
    /// every single theme still defines both appearances.
    static let brandIndigo        = Color(light: 0x4338CA, dark: 0x6366F1)

    /// Teal — collaboration surfaces. **Fill only.**
    static let secondary          = Color(light: 0x14B8A6, dark: 0x2DD4BF)

    /// Teal as *text*. 5.5:1 on `surface`, 5.2:1 on the glass stat card over the
    /// most tinted canvas point, so it clears AA where the fill token does not.
    static let secondaryText      = Color(light: 0x0F766E, dark: 0x5EEAD4)

    // MARK: Semantic

    static let success            = Color(light: 0x10B981, dark: 0x34D399)
    /// Success as *text* — the darker green that actually passes AA (5.5:1).
    static let successText        = Color(light: 0x047857, dark: 0x6EE7B7)
    static let warning            = Color(light: 0xF59E0B, dark: 0xFBBF24)
    /// Amber as *text*, the darker shade that passes AA (5.0:1 on `surface`, 4.8:1 on
    /// the glass stat card). Use this, never `warning`, for amber-coloured text.
    static let warningText        = Color(light: 0xB45309, dark: 0xFCD34D)
    static let error              = Color(light: 0xDC2626, dark: 0xF87171)
    static let onError            = Color(hex: 0xFFFFFF)

    // MARK: Surfaces

    static let surface            = Color(light: 0xFFFFFF, dark: 0x0B1220)
    static let surfaceVariant     = Color(light: 0xF8FAFC, dark: 0x131C2E)
    static let outline            = Color(light: 0xE2E8F0, dark: 0x263149)

    /// The fill inside a form field.
    ///
    /// Its own token rather than `surfaceVariant`, because a *field* has a harder job than a card:
    /// it must read as somewhere to type, not as a panel. The old fill was 0x131C2E against a
    /// 0x0B1220 screen — about 3% lighter, which on a phone at arm's length reads as one flat
    /// navy shape with text hovering in it. This is roughly 8% lighter, which is the point at
    /// which the box becomes visible without a border having to draw it.
    static let fieldFill          = Color(light: 0xEEF2F8, dark: 0x1E2A42)

    // MARK: Depth
    //
    // Three surfaces stacked, not one repeated. Before these existed every card in the app used
    // `surfaceVariant`, so a plan hero and a settings row had identical weight — the screen had no
    // hierarchy to read, only a list of equally loud boxes. The ladder is now
    //
    //      background  (0x070D18)  the page itself, the deepest value
    //      surface     (0x0B1220)  a resting panel — what most rows sit on
    //      surfaceVariant (0x131C2E)  a grouped list or a control well
    //      surfaceElevated (0x1B2740)  something that is asking for attention: a hero, a selected row
    //
    // and elevation is expressed by moving UP a step, not by adding a bigger shadow. At these
    // lightnesses a shadow on its own is invisible on an OLED phone in a dim room; the value step
    // is what the eye reads, and the hairline is what stops the two adjacent steps from hazing
    // into each other.

    /// The page behind everything. One step below `surface`, so a full-bleed sheet can lift.
    static let background         = Color(light: 0xF1F5F9, dark: 0x070D18)

    /// A panel that is asking for attention: the Home hero, a selected row, a primary tile.
    static let surfaceElevated    = Color(light: 0xFFFFFF, dark: 0x1B2740)

    /// A 1 pt separation between two adjacent surfaces.
    ///
    /// Not `outline`: `outline` is a *border* (2.6:1 against `surface`, visible on purpose), while
    /// this is the faintest line that still reads as an edge between a card and the page. In dark
    /// mode it is lighter than the card it sits on; in light mode it is darker than its card.
    static let hairline           = Color(light: 0xE2E8F0, dark: 0x2A3854)

    // MARK: Text

    /// 17.9:1 on light surface — AAA.
    static let textPrimary        = Color(light: 0x0F172A, dark: 0xF1F5F9)
    /// 7.6:1 on light surface — AAA.
    static let textSecondary      = Color(light: 0x475569, dark: 0xCBD5E1)
    /// 2.6:1 — **disabled and decorative use only, never body text.**
    static let textTertiary       = Color(light: 0x94A3B8, dark: 0x64748B)

    // MARK: Subject coding

    /// Eight hues for course tags, calendar blocks and radar axes.
    /// Used as fills with `onAccent` labels, never as text.
    enum Subject {
        static let blue   = Color(hex: 0x0062CC)
        static let teal   = Color(hex: 0x14B8A6)
        static let rose   = Color(hex: 0xF43F5E)
        static let amber  = Color(hex: 0xF59E0B)
        static let mint   = Color(hex: 0x00C7BE)
        static let cyan   = Color(hex: 0x06B6D4)
        static let lime   = Color(hex: 0x84CC16)
        static let slate  = Color(hex: 0x64748B)

        /// Eight hues, deliberately with no violet or pink in the set, so a stack of
        /// course tags cannot assemble itself into the AI-gradient look.
        static let all: [Color] = [blue, teal, rose, amber, mint, cyan, lime, slate]

        /// Deterministic colour for a subject so the same course always looks the same.
        static func color(for key: String) -> Color {
            guard !key.isEmpty else { return slate }
            let hash = key.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7FFF_FFFF }
            return all[hash % all.count]
        }
    }

    // MARK: Tool chips
    //
    // The coloured chip in front of a Study-tools card, and in front of the section buttons on
    // Progress and Subscription. A chip is a FILL with a glyph on it, so every value here is chosen to
    // carry `onAccent` (near-black #0F172A) legibly: all seven sit comfortably above the 3:1 minimum
    // WCAG asks of a non-text graphic, and most are well past 4.5:1. None is used for text.
    //
    // WHERE THE HUE ALREADY EXISTS, THE SEMANTIC TOKEN IS REUSED rather than copied: orange is
    // `warning`, green is `success`, red is `error`. Only the four hues the system had no name for —
    // violet, sky, coral and pink — are declared here, each with its own light and dark value like
    // every other token in this file.
    //
    // WHY NOT `ColorTokens.Subject`: that palette is deliberately eight hues with no violet or pink in
    // it, so a stack of course tags cannot assemble itself into the AI-gradient look. These chips are
    // separate marks on a different screen and do not undermine that rule, so they get their own
    // namespace instead of diluting it.
    enum Tool {

        /// Purple — Flashcards. The one hue the palette was missing for a "cards" mark.
        static let flashcards       = Color(light: 0x8B5CF6, dark: 0xA78BFA)

        /// Orange — Spaced repetition. The design system's amber, as a fill with a dark glyph on it.
        static let spacedRepetition = warning

        /// Green — what was recalled; red — what was forgotten. Both are the semantic fills.
        static let activeRecall     = success
        static let forgotten        = error

        /// Coral — Quizzes. Between the amber and the rose, and distinct from both.
        static let quizzes          = Color(light: 0xFB7185, dark: 0xFDA4AF)

        /// Blue — AI summaries. A lighter blue than `primary`, which is tuned to be read AS TEXT and is
        /// far too dark to carry a glyph.
        static let summaries        = Color(light: 0x38BDF8, dark: 0x7DD3FC)

        /// Pink — Study companion. Warm, and apart from the violet beside it in the grid.
        static let companion        = Color(light: 0xEC4899, dark: 0xF472B6)

        /// Green — Study materials. `success`, the same green the plan card's "Done" uses.
        static let materials        = success
    }
}
