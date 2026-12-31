//
//  StrengthRing.swift
//  StudyForge
//
//  The look shared by decks and cards: one neutral surface, a ring at the side that fills with how
//  well the content is known, and a dashed outline when it has not been studied yet.
//

import SwiftUI

extension StrengthLevel {

    var tint: Color {
        switch self {
        case .weak: ColorTokens.error
        case .learning: ColorTokens.warning
        case .strong: ColorTokens.success
        }
    }

    var title: String {
        switch self {
        case .weak: FlashcardCopy.strengthWeak
        case .learning: FlashcardCopy.strengthLearning
        case .strong: FlashcardCopy.strengthStrong
        }
    }
}

struct NotStudiedBadge: View {

    let title: String

    var body: some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: "circle.dashed")
                .accessibilityHidden(true)
            Text(title)
        }
        .font(.sfCaption.weight(.semibold))
        .foregroundStyle(ColorTokens.onPrimaryContainer)
        .padding(.horizontal, Spacing.s2)
        .padding(.vertical, 2)
        .background(ColorTokens.primaryContainer, in: .capsule)
    }
}

private struct StrengthRing: View {

    let strength: Double?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 40

    var body: some View {
        ZStack {
            if let strength {
                let level = StrengthLevel(strength)
                Circle()
                    .stroke(ColorTokens.outline, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: strength)
                    .stroke(level.tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion), value: strength)
                    .accessibilityElement()
                    .accessibilityLabel(FlashcardCopy.strength(level.title, strength))
            } else {
                Circle()
                    .stroke(ColorTokens.primary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .accessibilityHidden(true)
            }
        }
        .padding(2.5)
        .frame(width: size, height: size)
    }
}

extension View {

    /// Puts content on the shared card surface. A `nil` strength marks it as not studied.
    func strengthCard(_ strength: Double?) -> some View {
        HStack(spacing: Spacing.s3) {
            StrengthRing(strength: strength)
            self
        }
        .padding(Spacing.s3)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                .strokeBorder(
                    strength == nil ? ColorTokens.primary : ColorTokens.outline,
                    style: StrokeStyle(lineWidth: strength == nil ? 1.5 : 1, dash: strength == nil ? [6, 4] : [])
                )
        }
    }
}
