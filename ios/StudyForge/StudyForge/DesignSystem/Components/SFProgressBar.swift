//
//  SFProgressBar.swift
//  StudyForge
//
//  A determinate progress bar at the design system's 8 pt weight.
//
//  WHY NOT `ProgressView`
//  ----------------------
//  The system linear style is about 4 pt tall, which disappears on the dark surface and is
//  hard to read at a glance in a dashboard. The design system draws progress at 8 pt, so this
//  component owns the height, the capsule ends and the tint. The accessibility value is the
//  percentage, not the raw fraction, because "0.42" is not a sentence.
//

import SwiftUI

struct SFProgressBar: View {

    /// 0...1. Values outside the range are clamped rather than drawn off the track.
    let value: Double

    /// What the bar measures, announced by VoiceOver.
    let label: String

    var tint: Color = ColorTokens.primary

    private var clamped: Double { min(max(value, 0), 1) }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ColorTokens.outline)

                Capsule()
                    .fill(tint)
                    .frame(width: proxy.size.width * clamped)
            }
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue("\(Int((clamped * 100).rounded()))%")
        .accessibilityAddTraits(.updatesFrequently)
    }
}

// MARK: - Previews

#Preview("SFProgressBar") {
    VStack(alignment: .leading, spacing: Spacing.s4) {
        SFProgressBar(value: 0, label: "Weekly goal")
        SFProgressBar(value: 0.42, label: "Weekly goal")
        SFProgressBar(value: 1, label: "Weekly goal")
        SFProgressBar(value: 0.7, label: "Databases", tint: ColorTokens.Subject.teal)
    }
    .padding(Layout.screenMargin)
}
