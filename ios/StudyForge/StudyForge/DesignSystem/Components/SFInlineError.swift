//
//  SFInlineError.swift
//  StudyForge
//
//  A compact error line for forms.
//
//  WHY NOT `SFErrorBanner`
//  ----------------------
//  The banner is a full-width card with a heavy fill and a recovery link, sized for a screen whose
//  whole job is reporting one failure. A form needs something that reads as "this one field set
//  did not go through" without pushing the submit button off the screen — hence one icon, a
//  one-line title, a short message, and a fill at 12% so the surface stays quiet.
//

import SwiftUI

struct SFInlineError: View {

    let title: String
    var message: String?
    /// Shown only when the action can actually be retried. A "Try again" that fails the same way
    /// is worse than no link at all.
    var retry: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.footnote)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(ColorTokens.error)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(ColorTokens.textPrimary)

                if let message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let retry {
                    Button(L10n.commonRetry.string, action: retry)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.error.opacity(0.12), in: .rect(cornerRadius: Radius.m))
        // One statement: the icon is decoration, the words are the message.
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("SFInlineError") {
    VStack(spacing: Spacing.s4) {
        SFInlineError(
            title: "Check your details",
            message: "That email address already has an account."
        )
        SFInlineError(
            title: "We couldn't reach the server",
            message: "Check your connection and try again.",
            retry: {}
        )
    }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
