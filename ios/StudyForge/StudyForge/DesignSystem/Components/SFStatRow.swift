//
//  SFStatRow.swift
//  StudyForge
//
//  The three-tile stat row that B06 and G10 both draw: mastery · streak · hours this week.
//
//  WHY ONE COMPONENT FOR TWO SCREENS
//  --------------------------------
//  `16_Profile_View` and `69_Progress_Dashboard` print the same three numbers in the same shape.
//  Two hand-built rows drifted apart in exactly the way this project keeps re-learning: the same
//  value, at two sizes, with two different labels. The tiles are tokens-only, so the only thing a
//  caller chooses is WHICH numbers.
//
//  ACCESSIBILITY
//  -------------
//  Each tile is one element — "Mastery, 64%" — rather than three fragments, and the glyph is
//  decorative, because a screen reader should hear the statistic, not the symbol's name.
//

import SwiftUI

struct SFStatRow: View {

    /// One statistic: a value, the noun underneath it, and a glyph.
    struct Stat: Identifiable, Equatable, Sendable {
        let id: String
        let value: String
        let label: String
        /// A quiet third line for the supporting fact — G10 prints "0 of 0" under Mastery.
        /// `nil` omits the line rather than leaving a gap, so the three tiles stay aligned.
        let caption: String?
        let systemImage: String

        /// The glyph and value colour. `nil` keeps the row's default blue; the streak tile passes
        /// the warm accent so its flame is the SAME colour as the flame in the Home strip.
        let tint: Color?

        init(id: String, value: String, label: String, caption: String? = nil,
             systemImage: String, tint: Color? = nil) {
            self.id = id
            self.value = value
            self.label = label
            self.caption = caption
            self.systemImage = systemImage
            self.tint = tint
        }
    }

    let stats: [Stat]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// H-5 — at accessibility sizes three tiles side by side are too narrow: the labels wrapped
    /// mid-word ("Mas-tery", "strea-k") and the caption clipped (seen at AX3 on Progress). The
    /// row stacks one tile per line there so the text reads in full.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Step 4: every tile takes the TALLEST tile's height, so a caption on one ("0 of 0")
        // does not make its neighbours shorter. `maxHeight: .infinity` inside a top-aligned
        // HStack equalises them; `fixedSize(vertical:)` stops the HStack from collapsing.
        // At accessibility sizes the tiles stack vertically instead of being squeezed into thirds.
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                ForEach(stats) { stat in
                    tile(stat)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        } else {
            HStack(alignment: .top, spacing: Spacing.s3) {
                ForEach(stats) { stat in
                    tile(stat)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func tile(_ stat: Stat) -> some View {
        VStack(spacing: Spacing.s1) {
            Image(systemName: stat.systemImage)
                .font(.sfFootnote)
                .foregroundStyle(stat.tint ?? ColorTokens.primary)
                .accessibilityHidden(true)

            Text(stat.value)
                .font(.sfTitleM)
                .foregroundStyle(stat.tint ?? ColorTokens.primary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                // Step 4: a number that changes rolls to its new value rather than swapping.
                .contentTransition(.numericText())
                .animation(Motion.respecting(Motion.snappy, reduceMotion: reduceMotion), value: stat.value)

            Text(stat.label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let caption = stat.caption {
                Text(caption)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s4)
        .padding(.horizontal, Spacing.s2)
        .sfElevation(.card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stat.label)
        .accessibilityValue(stat.value)
    }
}

// MARK: - Previews

#Preview("SFStatRow") {
    // The streak tile carries the warm ember tint (the same flame as the Home streak strip);
    // the other two keep the default blue. One flame, one colour, across both screens.
    SFStatRow(stats: [
        .init(id: "mastery", value: "64%", label: "Mastery", systemImage: "chart.line.uptrend.xyaxis"),
        .init(id: "streak", value: "12", label: "Streak", systemImage: "flame.fill",
              tint: ColorTokens.accentText),
        .init(id: "week", value: "6.5h", label: "This week", systemImage: "clock.fill"),
    ])
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
