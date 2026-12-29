//
//  StrengthBar.swift
//  StudyForge
//
//  The look shared by decks and cards: one neutral surface, a bar up the side that fills with how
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

    var textColor: Color {
        switch self {
        case .weak: ColorTokens.error
        case .learning: ColorTokens.warningText
        case .strong: ColorTokens.successText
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

/// How well something is known, in words, so the bar's colour is never the only signal.
struct StrengthLabel: View {

    let strength: Double

    var body: some View {
        let level = StrengthLevel(strength)
        Text(FlashcardCopy.strength(level.title, strength))
            .font(.sfCaption.weight(.semibold))
            .foregroundStyle(level.textColor)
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

private struct StrengthBar: View {

    let strength: Double?

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                if let strength {
                    Capsule().fill(ColorTokens.outline)
                    Capsule()
                        .fill(StrengthLevel(strength).tint)
                        .frame(height: max(proxy.size.width, proxy.size.height * strength))
                } else {
                    Capsule().strokeBorder(ColorTokens.primary, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
        }
        .frame(width: 6)
        .accessibilityHidden(true)
    }
}

extension View {

    /// Puts content on the shared card surface. A `nil` strength marks it as not studied.
    func strengthCard(_ strength: Double?) -> some View {
        self
            .padding(.vertical, Spacing.s3)
            .padding(.trailing, Spacing.s3)
            .padding(.leading, Spacing.s3 + 6 + Spacing.s3)
            .overlay(alignment: .leading) {
                StrengthBar(strength: strength)
                    .padding(.vertical, Spacing.s3)
                    .padding(.leading, Spacing.s3)
            }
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
