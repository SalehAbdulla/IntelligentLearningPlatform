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
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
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
