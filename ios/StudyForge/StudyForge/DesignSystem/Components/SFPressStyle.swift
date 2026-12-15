//
//  SFPressStyle.swift
//  StudyForge
//
//  THE press feedback for the whole app: scale, dim, and a haptic on touch-down.
//
//  WHY A SHARED STYLE AND NOT `.buttonStyle(.plain)` PLUS A HUNCH
//  -------------------------------------------------------------
//  Before this file the app had exactly one ButtonStyle, and it was `private` inside the tab bar.
//  Everything else used `.plain` — which means nothing moves when a finger lands, so a tappable
//  card and a static one feel identical until the screen changes. That is the single cheapest
//  thing to fix for "tactile", and it should not be re-typed at every call site.
//
//  THE THREE RULES
//  ---------------
//  1. Scale DOWN, never up, and never much: 0.97 is felt, 0.9 looks like a bug.
//  2. Reduce Motion removes the scale and keeps the dim, so a press is still acknowledged without
//     anything moving. Haptics stay — Reduce Motion is about movement, not about touch feedback.
//  3. Fire the haptic on TOUCH-DOWN. A haptic on release feels like a confirmation of something
//     that already happened; on touch-down it feels like the surface responding.
//

import SwiftUI

struct SFPressStyle: ButtonStyle {

    /// How far the control shrinks while held.
    var scale: CGFloat = 0.97

    /// How much it dims while held. Carries the press when Reduce Motion is on.
    var dimmedOpacity: Double = 0.86

    /// `nil` silences the press — right for a row inside a long scrolling list, where a haptic on
    /// every tap becomes noise. The default is the lightest impact, which is felt rather than heard.
    var haptic: SensoryFeedback? = .impact(weight: .light)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? scale : 1))
            .opacity(configuration.isPressed ? dimmedOpacity : 1)
            .animation(
                Motion.respecting(Motion.snappy, reduceMotion: reduceMotion),
                value: configuration.isPressed
            )

        if let haptic {
            pressed.sensoryFeedback(haptic, trigger: configuration.isPressed) { _, isPressed in
                // Only touch-down, never the release.
                isPressed
            }
        } else {
            pressed
        }
    }
}

extension ButtonStyle where Self == SFPressStyle {

    /// The default press: a light haptic and a 3% shrink.
    static var sfPress: SFPressStyle { SFPressStyle() }

    /// A silent press, for dense lists where one haptic per row is noise.
    static var sfPressSilent: SFPressStyle { SFPressStyle(haptic: nil) }
}

// MARK: - Previews

private struct SFPressStylePreview: View {
    @State private var taps = 0

    var body: some View {
        VStack(spacing: Spacing.s4) {
            Button {
                taps += 1
            } label: {
                Text("Tap me")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                    .padding(Spacing.s4)
                    .sfElevation(.raised)
            }
            .buttonStyle(.sfPress)

            Button {
                taps += 1
            } label: {
                Text("Silent row")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                    .padding(.horizontal, Spacing.s4)
            }
            .buttonStyle(.sfPressSilent)

            Text("\(taps) taps · Long label that wraps onto two lines to prove the press does not clip")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(Layout.screenMargin)
        .frame(maxHeight: .infinity)
        .background(ColorTokens.surface)
        .preferredColorScheme(.dark)
    }
}

#Preview("SF press style") {
    SFPressStylePreview()
}
