//
//  SFQuickActionChips.swift
//  StudyForge
//
//  The quick actions, as full-width buttons stacked one above the other.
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
        VStack(spacing: Spacing.s2) {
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

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Spacing.s4)
                    .frame(maxWidth: .infinity, minHeight: Spacing.s12, alignment: .leading)
                    .background(ColorTokens.surfaceVariant, in: .capsule)
                    .sfHairline(radius: Radius.full)
                }
                .buttonStyle(.sfPress)
                .accessibilityLabel(chip.title)
            }
        }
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
