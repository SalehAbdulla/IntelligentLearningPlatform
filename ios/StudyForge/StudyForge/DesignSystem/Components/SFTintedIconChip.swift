//
//  SFTintedIconChip.swift
//  StudyForge
//
//  A glyph on a small tinted chip — the mark that leads a Study-tools card and a section button.
//
//  WHY A CHIP AND NOT A BARE GLYPH
//  ------------------------------
//  A bare symbol on a card has no edge, so at a glance every card looks the same shape and the eye
//  has nothing to jump to. A filled chip gives each tool a fixed, recognisable mark, and it is one
//  component so the study cards and the two section grids cannot drift into three different sizes.
//
//  WHY IT GROWS INSTEAD OF SCALING
//  ------------------------------
//  The chip is a glyph plus padding rather than a fixed square: at accessibility text sizes the symbol
//  itself grows, and a fixed 32 pt frame would either clip it or shrink the glyph under its own
//  minimum. Padding lets the chip follow the type size, which is what Dynamic Type support means here.
//
//  The glyph is DECORATIVE. Every caller has a label beside it, so the mark is hidden from VoiceOver
//  rather than read out as a duplicate.
//

import SwiftUI

struct SFTintedIconChip: View {

    /// The SF Symbol to draw. Decorative — the words beside it carry the meaning.
    let symbolName: String

    /// The chip's FILL. Must be light enough to carry `onAccent`; see `ColorTokens.Tool`.
    let tint: Color

    var body: some View {
        Image(systemName: symbolName)
            .font(.sfFootnote.weight(.semibold))
            // `onAccent`, never white: every chip in `ColorTokens.Tool` is a light fill, and white on
            // the amber or the sky would be the one pairing that fails.
            .foregroundStyle(ColorTokens.onAccent)
            .padding(Spacing.s2)
            .background(tint, in: .rect(cornerRadius: Radius.s))
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("Tinted icon chips") {
    VStack(spacing: Spacing.s4) {
        HStack(spacing: Spacing.s3) {
            SFTintedIconChip(symbolName: "rectangle.on.rectangle", tint: ColorTokens.Tool.flashcards)
            SFTintedIconChip(symbolName: "clock.arrow.circlepath", tint: ColorTokens.Tool.spacedRepetition)
            SFTintedIconChip(symbolName: "arrow.triangle.2.circlepath", tint: ColorTokens.Tool.activeRecall)
        }
        HStack(spacing: Spacing.s3) {
            SFTintedIconChip(symbolName: "checklist", tint: ColorTokens.Tool.quizzes)
            SFTintedIconChip(symbolName: "doc.text", tint: ColorTokens.Tool.summaries)
            SFTintedIconChip(symbolName: "bubble.left.and.text.bubble.right", tint: ColorTokens.Tool.companion)
        }
    }
    .padding()
    .background(ColorTokens.surface)
}
