//
//  SFQuickActionChips.swift
//  StudyForge
//
//  The quick-actions horizontal chip row (step 2 of the Home simplification).
//
//  WHY A CHIP ROW INSTEAD OF THE 2x2 GRID
//  --------------------------------------
//  The 2x2 grid took a big chunk of the fold, and its four tiles repeated the hero ("Study
//  plan") and the due row ("Quizzes"). As one horizontal row of ~48 pt pills the same four
//  destinations take about a third of the height, and a fifth action can be added later without
//  crowding the screen.
//

import SwiftUI

struct SFQuickActionChips: View {

    /// One chip: label + glyph, and the action it runs.
    struct Chip: Identifiable {
        let id: String
        let title: String
        let systemImage: String
        let action: () -> Void
    }

    let chips: [Chip]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s2) {
                ForEach(chips) { chip in
                    Button(action: chip.action) {
                        HStack(spacing: Spacing.s2) {
                            Image(systemName: chip.systemImage)
                                .font(.sfFootnote.weight(.semibold))
                                .foregroundStyle(ColorTokens.primary)
                                .accessibilityHidden(true)

                            Text(chip.title)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, Spacing.s4)
                        .frame(minHeight: 48)
                        .background(ColorTokens.surfaceVariant, in: .capsule)
                        .sfHairline(radius: Radius.full)
                    }
                    .buttonStyle(.sfPress)
                    .accessibilityLabel(chip.title)
                }
            }
            .padding(.vertical, Spacing.s1)
        }
        // The first chip lines up with the cards above (16 pt screen margin) and the last one
        // scrolls all the way to the edge — content margins on the scroll content, not padding
        // on the HStack, so the clipped edge is the screen's.
        .contentMargins(.horizontal, Layout.screenMargin, for: .scrollContent)
        .scrollClipDisabled()
    }
}

// MARK: - Previews

#Preview("SFQuickActionChips") {
    SFQuickActionChips(chips: [
        .init(id: "upload", title: "Upload", systemImage: "square.and.arrow.up", action: {}),
        .init(id: "summarise", title: "Summarise", systemImage: "doc.text", action: {}),
        .init(id: "quizzes", title: "Quizzes", systemImage: "checklist", action: {}),
        .init(id: "plan", title: "Study plan", systemImage: "calendar", action: {}),
    ])
    .padding(.vertical, Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
