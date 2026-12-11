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

/// A01's motion, in one place and deliberately short.
///
/// WHY A BUDGET RATHER THAN TASTE
/// ------------------------------
/// A splash is the only screen that stands between a tap and the app, so its animation is a cost
/// paid on every launch. `introBudget` is asserted by a test: if someone lengthens the entrance
/// later, the test fails rather than the launch quietly getting slower. The loop below the budget
/// is a breath, not a gate — auth usually answers first, and the screen disappears mid-breath
/// exactly as it should.
enum SplashTimings {

    /// The mark and wordmark settle in. One spring, no staged delays: a sequence here would be
    /// three chances to feel slow.
    static let entrance: Animation = .spring(response: 0.45, dampingFraction: 0.78)

    /// Duration of that entrance, for the budget assertion.
    static let entranceDuration: Double = 0.45

    /// The halo's breath while waiting. Slow on purpose — a fast pulse reads as a loading bar and
    /// competes with the spinner that already means "working".
    static let breathDuration: Double = 1.8

    /// How long the whole introduction may take before the app is on screen.
    static let introBudget: Double = 0.9
}

struct SplashView: View {

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Drives the entrance: false on first layout, true once the view is on screen.
    @State private var hasSettled = false

    /// Drives the halo. Only ever animates when Reduce Motion is off.
    @State private var isBreathing = false

    /// Announced to VoiceOver. The visual spinner is decorative once this is read.
    private var accessibilityLabelText: String {
        "\(L10n.appName.string). \(L10n.splashTagline.string). \(L10n.splashChecking.string)"
    }

    var body: some View {
        VStack(spacing: Spacing.s6) {

            Spacer()

            VStack(spacing: Spacing.s4) {
                mark

                Text(L10n.appName.string)
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .opacity(hasSettled ? 1 : 0)
                    .offset(y: hasSettled ? 0 : 10)

                Text(L10n.splashTagline.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(hasSettled ? 1 : 0)
                    .offset(y: hasSettled ? 0 : 10)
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
            .opacity(hasSettled ? 1 : 0)
        }
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .onAppear(perform: start)
    }

    /// The mark: the app's glyph on a halo that breathes while the session is being checked.
    ///
    /// The halo is the animation the request asked for, kept to a scale and an opacity — it says
    /// "the app is alive" without a second spinner, and with Reduce Motion on it is simply static.
    private var mark: some View {
        ZStack {
            Circle()
                .fill(ColorTokens.primary.opacity(isBreathing ? 0.18 : 0.10))
                .frame(width: 128, height: 128)
                .scaleEffect(isBreathing ? 1.06 : 0.94)

            Image(systemName: "graduationcap.fill")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(ColorTokens.primary)
        }
        .scaleEffect(hasSettled ? 1 : 0.86)
        .opacity(hasSettled ? 1 : 0)
    }

    private func start() {
        // Reduce Motion shortens the entrance to a cross-fade rather than removing it: the screen
        // still has to change state, it just must not move to do it.
        withAnimation(Motion.respecting(SplashTimings.entrance, reduceMotion: reduceMotion)) {
            hasSettled = true
        }

        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: SplashTimings.breathDuration).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
    }
}

// MARK: - Previews

#Preview("A01 Splash") {
    SplashView()
}
