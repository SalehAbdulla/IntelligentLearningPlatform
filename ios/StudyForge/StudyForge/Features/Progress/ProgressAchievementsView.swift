//
//  ProgressAchievementsView.swift
//  StudyForge
//
//  F07 G12 — the badge grid (Figma 1152:2).
//
//  MOUNTED SINCE 4 DECEMBER 2026. `ProgressDashboardView` draws it under the subject rows and
//  `AchievementCatalogue.approved` supplies the six approved rules, so the grid is reachable and has
//  thresholds. What it still does not own is COPY: `progress.achievements.*` are catalogue keys, and
//  `L10n` is the owner's lane, so the view resolves them through `NSLocalizedString` at the point of
//  drawing (the twelve entries exist in `en.lproj`, added with the badge decision).
//
//  REWRITTEN 10 DECEMBER 2026 — the grid used to draw a ring, a glyph and "3/7" with NO TITLE, and its
//  accessibility label was the raw key string, so a VoiceOver user heard
//  "progress.achievements.streak7.title" and a sighted user saw a locked rosette with no way to learn
//  what it was for. The copy was available and simply was not drawn. Both are fixed here: the title is
//  rendered, the rule is the hint, and an UNMEASURED metric reads "not assessed" instead of "0/75".

import SwiftUI
// `NSLocalizedString` is Foundation's.
import Foundation

struct ProgressAchievementsView: View {

    let states: [AchievementState]

    /// Shown under the glyph when no rule is supplied. **Empty by default, and then not drawn** — there is no
    /// catalogue key for it yet, and a screen that invents copy is worse than one that shows a glyph only.
    /// The owner's 20-key patch supplies `progress.achievements.empty`, which is the only consumer of it.
    var emptyTitle: String = ""

    /// What a badge shows when its metric has not been measured — see `AchievementState.current`.
    ///
    /// Supplied by the caller for the same reason as every other unresolved string in this feature: the
    /// catalogue key (`progress.notAssessed`) belongs to the owner's lane.
    var notAssessedValue: String = "—"

    /// When each badge was actually AWARDED, keyed by badge id — empty until the composition supplies a
    /// durable store and a verified identity (10 December 2026).
    ///
    /// A DATE, not a sentence: it is data, so it needs no catalogue entry and no owner-lane edit, and the
    /// formatter is locale-aware for free. Nothing is drawn when the map is empty, which is precisely what
    /// the grid did before the award path existed — so this cannot regress a build with no store.
    var earnedAt: [String: Date] = [:]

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
        .background(ColorTokens.background.ignoresSafeArea())
    }

    private func badge(_ state: AchievementState) -> some View {
        let title = copy(state.achievement.titleKey)
        let detail = copy(state.achievement.detailKey)
        let value = valueText(state)

        return VStack(spacing: Spacing.s2) {
            ZStack {
                Circle()
                    .stroke(ColorTokens.surfaceSunken, lineWidth: 6)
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

            // WHEN it was earned, once the store says so. Hidden until then, so an unwired build is
            // byte-for-byte the grid it drew before.
            if let earnedOn = earnedAt[state.id] {
                Text(earnedOn, format: .dateTime.day().month(.abbreviated))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        // The date is folded into the value rather than left as its own element, because VoiceOver
        // should hear "Seven-day streak, 7/7, 3 Dec" as one statement.
        .accessibilityValue(Text(accessibilityValue(state, value: value)))
        // The rule behind the badge, for the listener who asks "how do I earn this?".
        .accessibilityHint(Text(detail))
        .accessibilityAddTraits(state.isEarned ? [.isSelected] : [])
    }

    /// `3/7`, or the caller's not-assessed wording when the metric was never measured.
    private func valueText(_ state: AchievementState) -> String {
        guard let current = state.current else { return notAssessedValue }
        return "\(current)/\(state.achievement.threshold)"
    }

    /// What VoiceOver reads as the value: the figure, and the earned date once the store has one.
    ///
    /// Kept as one string deliberately — `.accessibilityElement(children: .ignore)` collapses the cell,
    /// so a date left to itself would be silent.
    private func accessibilityValue(_ state: AchievementState, value: String) -> String {
        guard let earnedOn = earnedAt[state.id] else { return value }
        return "\(value), \(earnedOn.formatted(.dateTime.day().month(.abbreviated)))"
    }

    /// One catalogue entry, resolved at the point of drawing.
    ///
    /// Fallback is the key itself, which is the documented behaviour of `Achievement`'s key fields: a
    /// missing entry shows visibly and harmlessly rather than silently rendering as empty text.
    private func copy(_ key: String) -> String {
        let resolved = NSLocalizedString(key, comment: "")
        return resolved.isEmpty ? key : resolved
    }
}
