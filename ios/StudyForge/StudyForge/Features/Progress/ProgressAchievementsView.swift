//
//  ProgressAchievementsView.swift
//  StudyForge
//
//  F07 G12 — the badge grid (Figma 1152:2).
//
//  NOT MOUNTED YET, AND THAT IS DELIBERATE. The screen is built and parses, but it needs two
//  catalogue keys it does not have (`progress.achievements.title`, `progress.achievements.empty`)
//  and no badge THRESHOLD is approved, so mounting it today would either show a raw key or an
//  invented rule. It is mounted the day the owner ships the keys and the team fixes the numbers;
//  until then it renders values only (a symbol, a ring, `current/threshold`) and is reachable from
//  nowhere.
//

import SwiftUI

struct ProgressAchievementsView: View {

    let states: [AchievementState]

    /// Shown under the glyph when no rule is supplied. **Empty by default, and then not drawn** — there is no
    /// catalogue key for it yet, and a screen that invents copy is worse than one that shows a glyph only.
    /// The owner's 20-key patch supplies `progress.achievements.empty`, which is the only consumer of it.
    var emptyTitle: String = ""

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: Spacing.s4)]

    var body: some View {
        ScrollView {
            if states.isEmpty {
                // The honest empty state: no rules supplied, so no badge is claimed.
                VStack(spacing: Spacing.s3) {
                    Image(systemName: "rosette")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityHidden(true)

                    if !emptyTitle.isEmpty {
                        Text(emptyTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 180)
            } else {
                LazyVGrid(columns: columns, spacing: Spacing.s4) {
                    ForEach(states) { state in
                        badge(state)
                    }
                }
                .padding(Spacing.s5)
            }
        }
        .background(ColorTokens.surface.ignoresSafeArea())
    }

    private func badge(_ state: AchievementState) -> some View {
        // THE COPY IS RESOLVED, NOT PASSED THROUGH. `titleKey`/`detailKey` are catalogue key NAMES;
        // printing one verbatim is how the grid ended up announcing
        // "progress.achievements.streak7.title" to VoiceOver instead of the badge's name.
        let title = copy(state.achievement.titleKey)
        let detail = copy(state.achievement.detailKey)
        let value = valueText(state)

        return VStack(spacing: Spacing.s2) {
            ZStack {
                Circle()
                    .stroke(ColorTokens.surfaceVariant, lineWidth: 6)
                Circle()
                    .trim(from: 0, to: state.progress)
                    .stroke(
                        state.isEarned ? ColorTokens.primary : ColorTokens.textTertiary,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                Image(systemName: state.isEarned ? "rosette" : "lock")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(state.isEarned ? ColorTokens.primary : ColorTokens.textTertiary)
            }
            .frame(width: 64, height: 64)

            // THE BADGE'S NAME. Without it the grid was six identical glyphs distinguished only by a
            // ratio, which told the student nothing about what to do to earn one.
            Text(title)
                .font(.sfCaption)
                .foregroundStyle(state.isEarned ? ColorTokens.textPrimary : ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Text(value)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value))
        // The rule behind the badge, for the listener who asks "how do I earn this?".
        .accessibilityHint(Text(detail))
        .accessibilityAddTraits(state.isEarned ? [.isSelected] : [])
    }

    /// `3/7`, or the catalogue's unavailable wording when the metric was never measured.
    ///
    /// `nil` here means "not assessed", so it must not print `0/75` — that would be the claim the
    /// optionals exist to prevent.
    ///
    /// `let current: Int? = state.current` COMPILES WHETHER THE FIELD IS `Int` OR `Int?`. That is
    /// deliberate: it lets this copy fix land BEFORE the optional-value change without an intermediate
    /// commit whose badge ratio reads "Optional(3)/7".
    private func valueText(_ state: AchievementState) -> String {
        let current: Int? = state.current
        guard let current else { return L10n.homeUnavailable.string }
        return "\(current)/\(state.achievement.threshold)"
    }

    /// One catalogue entry, resolved at the point of drawing.
    ///
    /// The fallback is the key itself, which is the documented behaviour of `Achievement`'s key fields:
    /// a missing entry shows visibly and harmlessly rather than rendering as empty text.
    private func copy(_ key: String) -> String {
        let resolved = NSLocalizedString(key, comment: "")
        return resolved.isEmpty ? key : resolved
    }
}
