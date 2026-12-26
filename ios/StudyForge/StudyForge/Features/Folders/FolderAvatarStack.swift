//
//  FolderAvatarStack.swift
//  StudyForge
//
//  F08 — the small row of member faces on a folder card.
//
//  WHY IT REUSES `SFMonogram`'s RULE RATHER THAN ITS VIEW
//  -----------------------------------------------------
//  `SFMonogram` is the profile screen's avatar: one person, drawn large, beside their name. A card
//  needs several, drawn small and overlapping. Both need the SAME initials rule, so this view calls
//  `SFMonogram.initials(from:)` — the one tested place that rule lives — and draws its own compact
//  circle around it rather than shrinking the profile avatar's padding, which is sized for a screen
//  that shows one person at a time.
//
//  WHY THERE IS NO PHOTO
//  --------------------
//  `avatarUrl` exists in the write allowlist, but there is nowhere to PUT a photo: Cloud Storage needs
//  the Blaze plan and is deliberately bypassed (D24, docs/09 R21), which is exactly why `SFMonogram`
//  is initials in the first place. So the stack draws initials for everybody, and the app does not
//  pretend a profile image exists.
//
//  ACCESSIBILITY
//  -------------
//  The stack is DECORATIVE here: the row it sits in already states the member count in words, so
//  announcing each face would read the same information twice. It is hidden from VoiceOver as one
//  element rather than per circle.
//

import SwiftUI

struct FolderAvatarStack: View {

    /// The names to draw, in the order to draw them (the owner first — the view model decides).
    let names: [String]

    /// How many faces fit before the rest are counted. Three, so a card's row stays one line at the
    /// largest Dynamic Type sizes.
    var maximum: Int = 3

    private var shown: [String] { Array(names.prefix(maximum)) }

    private var overflow: Int { max(0, names.count - maximum) }

    var body: some View {
        HStack(spacing: -Spacing.s2) {
            ForEach(shown.indices, id: \.self) { index in
                circle(for: shown[index])
            }

            if overflow > 0 {
                Text("+\(overflow)")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .padding(Spacing.s2)
                    .frame(minWidth: 28, minHeight: 28)
                    .background(ColorTokens.surfaceVariant, in: .circle)
                    .overlay {
                        Circle().strokeBorder(ColorTokens.surface, lineWidth: 2)
                    }
            }
        }
        // One decorative element, not a row of unrelated circles.
        .accessibilityElement(children: .ignore)
        .accessibilityHidden(true)
    }

    /// One compact monogram. Sized by its own padding rather than a fixed frame, so it grows with
    /// Dynamic Type instead of clipping the letters — the same reason `SFMonogram` does.
    private func circle(for name: String) -> some View {
        Text(SFMonogram.initials(from: name))
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(Spacing.s2)
            .frame(minWidth: 28, minHeight: 28)
            .background(ColorTokens.primaryContainer, in: .circle)
            // A surface-coloured ring, so two overlapping faces read as two rather than as one
            // blob — the reason an overlapping stack needs a separator at all.
            .overlay {
                Circle().strokeBorder(ColorTokens.surface, lineWidth: 2)
            }
    }
}

// MARK: - Previews

#Preview("Avatar stack") {
    VStack(alignment: .leading, spacing: Spacing.s4) {
        FolderAvatarStack(names: ["Sara Ali"])
        FolderAvatarStack(names: ["Sara Ali", "Omar", "Layla"])
        FolderAvatarStack(names: ["Sara Ali", "Omar", "Layla", "Noor", "Hassan", "Mariam"])
    }
    .padding(Layout.screenMargin)
}
