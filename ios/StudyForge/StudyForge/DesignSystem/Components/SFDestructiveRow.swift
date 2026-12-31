//
//  SFDestructiveRow.swift
//  StudyForge
//
//  A full-width row for the one action on a screen that cannot be undone: sign out, drop a
//  course, delete an account. It is a row rather than a button so it reads as part of the
//  section above it, and it is deliberately plain — a filled red button on a settings screen
//  advertises danger instead of warning about it.
//

import SwiftUI

struct SFDestructiveRow: View {

    let title: String
    var systemImage: String = "rectangle.portrait.and.arrow.right"
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.body.weight(.medium))

                if isLoading {
                    Spacer(minLength: Spacing.s2)
                    ProgressView().controlSize(.small)
                }
            }
            .foregroundStyle(ColorTokens.error)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The row is a target, not a label: without this the tappable area is only as wide
            // as the text, and the empty right half of a full-width row swallows taps.
            .frame(minHeight: Layout.minTouchTarget)
            .padding(.horizontal, Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
            .contentShape(.rect(cornerRadius: Radius.m))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        // VoiceOver should say what happens, not just read the word.
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Previews

#Preview("SFDestructiveRow") {
    VStack(spacing: Spacing.s4) {
        SFDestructiveRow(title: "Log out") {}
        SFDestructiveRow(title: "Log out", isLoading: true) {}
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
