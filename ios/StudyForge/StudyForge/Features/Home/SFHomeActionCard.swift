//
//  SFHomeActionCard.swift
//  StudyForge
//
//  One reusable Home action card: a tinted glyph chip, a title and a one-line prompt, sized so a
//  neighbour peeks in from the right of its category row.
//
//  WHY A CARD AND NOT A PILL
//  -------------------------
//  The old Home shipped one horizontal row of pills for eleven destinations, so nothing was
//  grouped and the row read like a toolbar. Cards carry a second line — what the action actually
//  does — and sit inside a titled section, so the screen is a map of places rather than a list
//  of words. The chip tint comes from `ColorTokens.Tool`, the same palette the Study-tools grids
//  use, so an action's colour is the same wherever it is drawn.
//
//  ACCESSIBILITY
//  -------------
//  The card is one button: the glyph is decorative and hidden, the label is the title and the
//  value is the subtitle, and the whole card is at least 44 pt tall (it is ~112 pt at default
//  type sizes and grows with Dynamic Type rather than clipping).
//

import SwiftUI

struct SFHomeActionCard: View {

    /// The SF Symbol drawn on the tinted chip. Decorative — hidden from VoiceOver.
    let systemImage: String

    /// The chip's fill. Must be light enough to carry `ColorTokens.onAccent` (see `ColorTokens.Tool`).
    let tint: Color

    /// The action's name, e.g. "Upload".
    let title: String

    /// One short line saying what the action does, e.g. "Add notes, scans or links".
    let subtitle: String

    /// The card's fixed width. A category row shows this card at its natural width plus part of
    /// the next one, on every iPhone from SE to Pro Max — see `SFHomeCategoryRow`.
    var width: CGFloat = SFHomeCardMetrics.cardWidth

    /// What the card runs when tapped.
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                SFTintedIconChip(symbolName: systemImage, tint: tint)

                Spacer(minLength: 0)

                Text(title)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                    // One line at default sizes; wraps at accessibility sizes instead of clipping.
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.85)
                    .multilineTextAlignment(.leading)

                Text(subtitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            // A floor, not a fixed height: the card grows with Dynamic Type.
            .frame(minHeight: 112, alignment: .topLeading)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
            .sfHairline(radius: Radius.l)
            // The whole card is the target, not just the words.
            .contentShape(RoundedRectangle(cornerRadius: Radius.l, style: .continuous))
        }
        .buttonStyle(.sfPress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(subtitle)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Previews

#Preview("Action card") {
    SFHomeActionCard(
        systemImage: "square.and.arrow.up",
        tint: ColorTokens.Tool.summaries,
        title: "Upload",
        subtitle: "Add notes, scans or links",
        action: {}
    )
    .frame(width: SFHomeCardMetrics.cardWidth)
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("Action card: AX3") {
    SFHomeActionCard(
        systemImage: "doc.text",
        tint: ColorTokens.Tool.summaries,
        title: "Summarise",
        subtitle: "Key points, a TL;DR and a glossary",
        action: {}
    )
    .frame(width: SFHomeCardMetrics.cardWidth)
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .environment(\.dynamicTypeSize, .accessibility3)
    .preferredColorScheme(.dark)
}
