//
//  SFRing.swift
//  StudyForge
//
//  A circular progress ring with its percentage in the middle.
//
//  WHY A RING AND NOT A BAR
//  ------------------------
//  B05's hero card needs to say two things at once — "here is what is next" and "here is how much
//  of today is left" — without turning into a dashboard of its own. A ring carries a fraction in
//  a fixed square, next to a title, at any Dynamic Type size; a bar needs its own row.
//
//  WHY THE GRADIENT IS AN ANGULAR ONE
//  ----------------------------------
//  A linear gradient inside a stroke changes colour at the seam when the progress passes 12
//  o'clock, which looks like a rendering bug. Angular follows the stroke, so the ring reads as one
//  continuous sweep from empty to full.
//
//  ACCESSIBILITY
//  -------------
//  The ring is one element: label ("Today's progress") plus value ("40%"), because the number in
//  the middle is otherwise read as a stray "40 percent" after the title. Reduce Motion swaps the
//  fill animation for an instant change rather than removing the feedback.
//

import SwiftUI

struct SFRing: View {

    /// Progress, 0...1. Values outside that range are clamped rather than trapping, because this
    /// is presentation and a bad number should draw an empty or full ring, not crash a screen.
    let progress: Double

    var size: CGFloat = 56
    var lineWidth: CGFloat = 6

    /// What the ring is progress of. Required: a bare percentage is not a sentence.
    let label: String

    /// What to draw in the middle. `nil` shows the percentage — the default.
    ///
    /// Added for the Home hero (step 3): there the count reads `0/3` ("none of today's three
    /// sessions yet") rather than a bare `0%`, which at the start of the day looks like a score
    /// of nothing. The accessibility value follows the same text.
    var centerText: String? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clamped: Double { min(max(progress, 0), 1) }

    private var percentText: String {
        centerText ?? "\(Int((clamped * 100).rounded()))%"
    }

    var body: some View {
        ZStack {
            // The track. `hairline` rather than `outline`, so an empty ring is present but quiet.
            Circle()
                .stroke(ColorTokens.hairline, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    AngularGradient(
                        colors: [ColorTokens.primary, ColorTokens.secondaryText],
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            Text(percentText)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
                // Step 3: the number rolls to its new value instead of swapping (same treatment
                // as the stat tiles). Reduce Motion is handled by the ring's own animation below.
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                // Cap the inner number's growth at XXL.
                //
                // The ring is a FIXED square inside a hero card, so at accessibility sizes the
                // digits outgrew it and SwiftUI gave up on the line — the ring rendered "…"
                // instead of a percentage (seen on iPhone SE at AX5, 15 Dec 2026). Capping the
                // number loses nothing: the full value is in the accessibility value below, and a
                // ring is an at-a-glance indicator rather than a readout to read at 40 pt.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .padding(lineWidth)
        }
        .frame(width: size, height: size)
        .animation(Motion.respecting(Motion.bouncy, reduceMotion: reduceMotion), value: clamped)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(percentText)
    }
}

// MARK: - Previews

#Preview("SFRing: states") {
    VStack(spacing: Spacing.s6) {
        HStack(spacing: Spacing.s6) {
            SFRing(progress: 0, label: "Today's progress")
            SFRing(progress: 0.4, label: "Today's progress")
            SFRing(progress: 1, label: "Today's progress")
        }

        // At an accessibility size the ring keeps its frame and the number scales down inside it.
        HStack(spacing: Spacing.s6) {
            SFRing(progress: 0.65, size: 72, lineWidth: 8, label: "Today's progress")
            SFRing(progress: 0.65, size: 40, lineWidth: 4, label: "Today's progress")
        }
        .environment(\.dynamicTypeSize, .accessibility3)
    }
    .padding(Layout.screenMargin)
    .frame(maxHeight: .infinity)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
