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

    var body: some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: "flame.fill")
                .font(.sfFootnote)
                .accessibilityHidden(true)

            Text(value(days))
                .font(.sfBodyEmph)
        }
        .padding(.horizontal, Spacing.s3)
        .frame(minHeight: Spacing.s8)
        .background(ColorTokens.primaryContainer, in: .capsule)
        .foregroundStyle(ColorTokens.textPrimary)
        .sfHairline(radius: Radius.full, color: ColorTokens.primary.opacity(0.20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value(days))
    }
}

// MARK: - Previews

#Preview("SFStreakChip") {
    VStack(alignment: .leading, spacing: Spacing.s4) {
        SFStreakChip(days: 3, value: { "\($0)" }, label: "Streak")
        SFStreakChip(days: 128, value: { "\($0)" }, label: "Streak")
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
