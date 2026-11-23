//
//  SplashView.swift
//  StudyForge
//
//  A01 — `01_Splash_Logo_{M1}` (docs/03 §A, P0).
//
//  THE POINT OF THIS SCREEN IS THE UNCERTAINTY IT COVERS
//  ----------------------------------------------------
//  Firebase resolves a persisted session asynchronously, so for the first fraction of a
//  second the app genuinely does not know whether the user is signed in. Without a
//  splash, that uncertainty gets rendered as "signed out" and a returning student sees
//  the log-in screen flash before being thrown to their home screen — the most common
//  and most credibility-damaging launch bug in Firebase apps.
//
//  So this view is not decoration. It is what `AuthState.unknown` looks like, and it is
//  why `AppContainer.hasResolvedAuth` exists rather than checking `session == nil`.
//

import SwiftUI

struct SplashView: View {

    /// The Figma brand mark (`01_Splash_Logo`: 112 pt tile, 28 pt radius) drawn with shapes.
    ///
    /// WHY DRAWN RATHER THAN EXPORTED
    /// ------------------------------
    /// The project ships no raster logo set (P0-09 records that export gap), and a bundled
    /// image would neither follow Dynamic Type nor pick up the Light/Dark tokens. Shapes plus
    /// `ColorTokens` do both, add nothing to the download, and cannot go stale when the
    /// palette changes.
    ///
    /// The tile scales with the user's text size but is clamped: the splash still has to fit
    /// a 4.7-inch screen at AX5 without pushing the spinner out of view.
    @ScaledMetric(relativeTo: .largeTitle) private var scaledTile: CGFloat = 112

    private var tileSize: CGFloat { min(scaledTile, 168) }
    private var tileRadius: CGFloat { tileSize * 28 / 112 }

    /// Announced to VoiceOver. The visual spinner is decorative once this is read.
    private var accessibilityLabelText: String {
        "\(L10n.appName.string). \(L10n.splashTagline.string). \(L10n.splashChecking.string)"
    }

    var body: some View {
        VStack(spacing: Spacing.s6) {

            Spacer()

            VStack(spacing: Spacing.s4) {
                brandTile

                Text(L10n.appName.string)
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(L10n.splashTagline.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            VStack(spacing: Spacing.s3) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(ColorTokens.primary)

                Text(L10n.splashChecking.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .padding(.bottom, Spacing.s12)
        }
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
    }

    // MARK: - Brand mark

    /// Rounded tile with centred brand initials — the Figma `Logo tile` + `SF` pair, drawn.
    ///
    /// Decorative as far as VoiceOver is concerned: the parent element already announces the
    /// app name, the tagline and what is happening.
    private var brandTile: some View {
        RoundedRectangle(cornerRadius: tileRadius, style: .continuous)
            .fill(ColorTokens.surfaceVariant)
            .frame(width: tileSize, height: tileSize)
            .overlay {
                RoundedRectangle(cornerRadius: tileRadius, style: .continuous)
                    .strokeBorder(ColorTokens.outline, lineWidth: 1)
            }
            .overlay {
                // A wordmark, not copy: "SF" is the brand initials in every language, so it is
                // deliberately not localised and needs no new string key.
                Text(verbatim: "SF")
                    .font(.system(size: tileSize * 44 / 112, weight: .bold))
                    .foregroundStyle(ColorTokens.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Previews

#Preview("A01 Splash") {
    SplashView()
}
