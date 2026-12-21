//
//  SFBadge.swift
//  StudyForge
//
//  A small status pill, always icon plus label.
//
//  WHY ONE COMPONENT
//  -----------------
//  Every status badge in the app had grown its own `Text` plus padding plus `Capsule()`:
//  Offline, Default, Pending, At risk, Low confidence, Current, Recommended, Ungrounded.
//  Eight copies drift, and only some of them carried an icon. The icon is the part that
//  makes a badge scannable at a glance, so it is required here rather than optional, and
//  the shapes, type and padding live in one place.
//
//  COLOUR
//  ------
//  `tint` colours both the label and a 14% wash, so pass a *Text token for the hue
//  (`secondaryText`, `warningText`, `successText`) rather than the fill token. The fill
//  tokens are documented as graphic-only and fail AA as small text. The one exception is
//  the `.container` emphasis, which flips to `primaryContainer` for the "Offline" badge
//  where the pill is part of a card's surface rather than a warning.
//
//  ACCESSIBILITY
//  -------------
//  The symbol is decorative: VoiceOver hears the badge's words, not the SF Symbol name.
//  The caption text style keeps the pill at the 12 pt floor and scales with Dynamic Type.
//

import SwiftUI

struct SFBadge: View {

    /// How the pill sits on its surface.
    enum Emphasis {
        /// A wash of the tint on the screen background. The default.
        case soft
        /// `primaryContainer`, for badges that belong to a card's own surface.
        case container
        /// A solid fill in `tint`, for "Live now" where the badge must shout.
        case solid
    }

    let title: String
    let systemImage: String
    var tint: Color = ColorTokens.primary
    var emphasis: Emphasis = .soft
    /// Overrides the label colour when the fill is solid (e.g. `onError` on an error fill).
    var ink: Color?
    /// Overrides what VoiceOver reads when the visible title is only a number.
    var accessibilityText: String?

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.sfCaption)
            .foregroundStyle(ink ?? tint)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .frame(minHeight: 28)
            .background(background, in: Capsule())
            // The label is the whole statement; the symbol is not a second word.
            .accessibilityLabel(accessibilityText ?? title)
    }

    private var background: Color {
        switch emphasis {
        case .soft:      tint.opacity(0.14)
        case .container: ColorTokens.primaryContainer
        case .solid:     tint
        }
    }
}

// MARK: - Previews

#Preview("SFBadge") {
    VStack(alignment: .leading, spacing: Spacing.s3) {
        SFBadge(title: "Offline", systemImage: "arrow.down.circle.fill",
                tint: ColorTokens.onPrimaryContainer, emphasis: .container)
        SFBadge(title: "Low confidence", systemImage: "exclamationmark.triangle.fill",
                tint: ColorTokens.warningText)
        SFBadge(title: "Pending", systemImage: "clock.fill",
                tint: ColorTokens.secondaryText)
        SFBadge(title: "Recommended", systemImage: "star.fill")
    }
    .padding(Layout.screenMargin)
}
