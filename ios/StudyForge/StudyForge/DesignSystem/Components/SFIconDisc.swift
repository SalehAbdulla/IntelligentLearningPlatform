//
//  SFIconDisc.swift
//  StudyForge
//
//  A glyph on a tinted disc — the app's stand-in for a drawn illustration.
//
//  WHY IT EXISTS
//  ------------
//  Three screens lead with a single SF Symbol ten times larger than body text (A02-A04 onboarding,
//  A06 verification, and the empty states that follow the same shape). At that size a bare glyph
//  reads as a placeholder next to a 34 pt headline, because it has no edge and nothing anchoring it.
//  The disc gives it the weight of an illustration without adding an asset, and it is one component
//  so three screens cannot drift into three different sizes and tints.
//
//  Still a SYMBOL, deliberately: it scales with Dynamic Type, adopts the theme's colours, and costs
//  nothing in the download. When the design's real illustrations arrive, this is the one view that
//  changes.
//

import SwiftUI

struct SFIconDisc: View {

    /// The SF Symbol to draw. Decorative — the caller supplies the words that carry the meaning.
    let symbolName: String

    /// Diameter. 88 is the onboarding size; 72 suits a denser screen.
    var size: CGFloat = 88

    /// Glyph size. Sized to leave the same optical margin at either diameter.
    var glyphSize: CGFloat = 44

    var body: some View {
        Image(systemName: symbolName)
            .font(.system(size: glyphSize, weight: .semibold))
            .foregroundStyle(ColorTokens.primary)
            .frame(width: size, height: size)
            .background(ColorTokens.primary.opacity(0.12), in: .circle)
            // Always decorative: the disc says nothing the surrounding text does not, and reading
            // "upload, image" before the headline adds noise rather than information.
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("Icon disc") {
    VStack(spacing: Spacing.s6) {
        SFIconDisc(symbolName: "tray.and.arrow.down.fill")
        SFIconDisc(symbolName: "envelope.badge.fill", size: 72, glyphSize: 36)
    }
    .padding()
    .background(ColorTokens.surface)
}
