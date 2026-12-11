//
//  SFPrivacyNote.swift
//  StudyForge
//
//  The app's privacy promise, as a piece of chrome rather than a sentence.
//
//  WHY IT IS A COMPONENT
//  --------------------
//  "Your materials stay on your device. Only summaries sync." is the single most important
//  claim this app makes, and it was sitting inside a subtitle where it read as marketing
//  filler. As a row with a lock, on its own surface, it reads as a fact about the system.
//  It also appears on more than one signed-out screen, so it lives in one place.
//

import SwiftUI

struct SFPrivacyNote: View {

    let text: String
    var systemImage: String = "lock.shield.fill"

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .semibold))
                .imageScale(.medium)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(ColorTokens.primary)
                // A fixed 20 pt optical box with the row centred on it: `alignment: .top` put the
                // glyph level with the first line's cap height and left it looking detached on a
                // two-line message.
                .frame(width: 20, alignment: .center)
                .accessibilityHidden(true)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.fieldFill, in: .rect(cornerRadius: Radius.m))
        // One statement, not "lock" then a sentence.
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("SFPrivacyNote") {
    VStack(spacing: Spacing.s4) {
        SFPrivacyNote(text: "Your materials stay on your device. Only summaries sync.")
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
