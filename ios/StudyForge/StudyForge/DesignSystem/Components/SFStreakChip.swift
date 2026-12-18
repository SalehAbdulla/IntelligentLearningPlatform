//
//  SFStreakChip.swift
//  StudyForge
//
//  The streak pill, on its own.
//
//  WHY IT IS A COMPONENT NOW
//  -------------------------
//  It used to live inside `SFGreetingHeader`, which forced the greeting row into a fixed shape:
//  name on the left, streak on the right. Home needs the right-hand slot for the bell — the
//  navigation bar was removed, so the bell has to live in the content — and the streak reads
//  better beside the plan chip than pressed against a button. Extracting it lets the screen put
//  the two where they belong without either component growing a "where am I" parameter.
//

import SwiftUI

struct SFStreakChip: View {

    /// Consecutive active days. Always a real number — the caller hides the chip when the stores
    /// have not answered, because "0-day streak" is a claim.
    let days: Int

    /// Already-formatted value, so the screen that owns the copy keeps owning it.
    let value: (Int) -> String

    /// What the number counts, for VoiceOver.
    let label: String

    /// Whether the student has a streak going. Zero is not a badge — a "0" flame reads as a
    /// failure — so the chip says what to do instead.
    private var hasStreak: Bool { days > 0 }

    var body: some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: "flame.fill")
                // Step 4: a 16 pt flame.
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(hasStreak ? ColorTokens.accent : ColorTokens.textTertiary)
                .accessibilityHidden(true)

            // Step 6: a streak of zero is an invitation to start, not a count of nothing.
            Text(hasStreak ? value(days) : L10n.homeStartStreak.string)
                .font(.sfBodyEmph)
                .foregroundStyle(hasStreak ? ColorTokens.accentText : ColorTokens.textSecondary)
        }
        // Step 4: 16 pt of trailing padding (the content margin) so the count sits clear of the
        // capsule's trailing edge; the leading side keeps the 12 pt the glyph needs.
        .padding(.leading, Spacing.s3)
        .padding(.trailing, Spacing.s4)
        // Step 4: the chip is the same height as the bell button beside it (44 pt), so the two
        // controls in the header line up.
        .frame(minHeight: Layout.minTouchTarget)
        .background(hasStreak ? ColorTokens.accent.opacity(0.16) : ColorTokens.surfaceVariant, in: .capsule)
        .sfHairline(
            radius: Radius.full,
            color: hasStreak ? ColorTokens.accent.opacity(0.30) : ColorTokens.hairline
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(hasStreak ? value(days) : L10n.homeStartStreak.string)
    }
}

// MARK: - Previews

#Preview("SFStreakChip") {
    VStack(alignment: .leading, spacing: Spacing.s4) {
        // Zero: the neutral "Start your streak" invitation.
        SFStreakChip(days: 0, value: { "\($0)" }, label: "Streak")
        SFStreakChip(days: 3, value: { "\($0)" }, label: "Streak")
        SFStreakChip(days: 128, value: { "\($0)" }, label: "Streak")
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
