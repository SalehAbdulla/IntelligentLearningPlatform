//
//  ProgressAchievementsView.swift
//  StudyForge
//
//  F07 G12 — the achievements screen (Figma 1152:2), rebuilt to the 23 December 2026 design.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND NOW REACHABLE, then
//  re-laid-out: a streak card on top, a "Badges" heading with "N of 6 earned", and the badges as
//  two-column cards.
//
//  STATUS IS NEVER SHOWN BY COLOUR ALONE. An earned badge carries a check glyph AND the word
//  "Earned"; a locked one carries a lock glyph AND the word "Locked"; an unmeasurable one carries a
//  question-mark glyph, says "Take a quiz first" and draws no bar. Colour is the third signal, never
//  the only one — the same rule the plan card follows with its four labelled counts.
//
//  ONE COLUMN AT ACCESSIBILITY SIZES. Two fixed columns at Large accessibility text would either
//  clip the badge name or push the "Locked" line out of the card, so the grid drops to a single
//  column where `DynamicTypeSize.isAccessibilitySize` is true.
//
//  The two mastery badges are TOPIC badges (owner decision, 23 Dec 2026). They read
//  `TopicMastery`, i.e. answered quiz questions. With no topic over
//  `AchievementEvaluator.minimumAnsweredQuestions` there is no measurement at all, and the card says
//  "Take a quiz first" rather than "0 of 75" — the act that would measure it, not a fault.
//

import SwiftUI

struct ProgressAchievementsView: View {

    let states: [AchievementState]

    /// True at the accessibility sizes, where two columns stop fitting.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two cards per row normally, one when the text is large.
    private var columns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(
            repeating: GridItem(.flexible(), spacing: Spacing.s3, alignment: .top),
            count: count
        )
    }

    // MARK: Streak

    /// The streak the snapshot measured. Always assessed: 0 is a real answer about the student.
    private var currentStreak: Int {
        states.first { $0.achievement.metric == .streakDays }?.current ?? 0
    }

    /// The first streak badge still to be earned — 7, then 30, then `nil` once both are earned.
    ///
    /// Read from the supplied rules rather than from a second list of numbers, so the card cannot
    /// promise a target the catalogue does not contain.
    private var nextStreakTarget: Int? {
        states
            .filter { $0.achievement.metric == .streakDays }
            .map(\.achievement.threshold)
            .sorted()
            .first { $0 > currentStreak }
    }

    private var streakProgress: Double {
        guard let target = nextStreakTarget, target > 0 else { return 1 }
        return min(1, Double(currentStreak) / Double(target))
    }

    private var earnedCount: Int { states.filter(\.isEarned).count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                if states.isEmpty {
                    emptyState
                } else {
                    streakCard
                    badgesHeading

                    LazyVGrid(columns: columns, spacing: Spacing.s3) {
                        ForEach(states) { state in
                            badgeCard(state)
                        }
                    }

                    // STATED, NOT HIDDEN: a streak badge measures the streak the student has right
                    // now, so it can lock again. Without the store this port deliberately does not
                    // include, an earned streak badge is not a permanent trophy.
                    Text(L10n.achievementsStreakNote.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Spacing.s5)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface.ignoresSafeArea())
        .navigationTitle(L10n.achievementsTitle.string)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Streak card

    private var streakCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Image(systemName: "flame.fill")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.accentText)
                    .accessibilityHidden(true)

                Text(L10n.progressStreak.string)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                Text(L10n.progressStreakValue.string(currentStreak))
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
            }

            Text(streakCaption)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            SFProgressBar(value: streakProgress, label: L10n.progressStreak.string)
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    /// "3 of 7 days" while a streak badge is still ahead, and a plain statement once both are earned.
    private var streakCaption: String {
        guard let target = nextStreakTarget else {
            return L10n.achievementsStreakAllEarned.string
        }
        return L10n.achievementsStreakProgress.string(currentStreak, target)
    }

    // MARK: Badges

    private var badgesHeading: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(L10n.achievementsBadgesHeading.string)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            Text(L10n.achievementsEarnedCount.string(earnedCount, states.count))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// One badge card. Earned: check glyph + "Earned" + success tint. Locked: lock glyph + "Locked" +
    /// "24 of 50" + a bar. Not assessed: question mark + "Not available" and NO bar — nothing was
    /// measured, so drawing a bar would show a zero nobody measured.
    private func badgeCard(_ state: AchievementState) -> some View {
        let title = state.achievement.titleKey.string

        return VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: glyph(state))
                    .font(.sfBody)
                    .foregroundStyle(state.isEarned ? ColorTokens.success : ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(state.isEarned ? ColorTokens.textPrimary : ColorTokens.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }

            Text(statusText(state))
                .font(.sfCaption)
                .foregroundStyle(state.isEarned ? ColorTokens.successText : ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if state.isAssessed, !state.isEarned, let current = state.current {
                Text(L10n.achievementsProgressValue.string(current, state.achievement.threshold))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)

                SFProgressBar(value: state.progress, label: title)
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .topLeading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(accessibilityValue(state)))
        .accessibilityHint(Text(state.achievement.detailKey.string))
    }

    /// Three states, three glyphs — the shape carries the meaning before the colour does.
    private func glyph(_ state: AchievementState) -> String {
        if state.isEarned { return "checkmark.circle.fill" }
        return state.isAssessed ? "lock.circle" : "questionmark.circle"
    }

    /// The card's status, in WORDS: "Earned", "Locked" or "Take a quiz first".
    ///
    /// Colour alone never states it — `achievementsEarned` is the success tint's text, and
    /// `achievementsLocked` is the grey's.
    ///
    /// The third state used to read "Not available", which described the APP rather than the student
    /// and told them nothing to do. The only badges it covers are the two topic-mastery ones, which
    /// read answered quiz questions, so the card names the one act that would measure them.
    private func statusText(_ state: AchievementState) -> String {
        guard state.isAssessed else { return L10n.achievementsTakeQuizFirst.string }
        return state.isEarned ? L10n.achievementsEarned.string : L10n.achievementsLocked.string
    }

    /// What VoiceOver reads: the status, and the figure behind a locked badge.
    private func accessibilityValue(_ state: AchievementState) -> String {
        guard let current = state.current else { return L10n.achievementsTakeQuizFirst.string }
        if state.isEarned { return L10n.achievementsEarned.string }
        return [
            L10n.achievementsLocked.string,
            L10n.achievementsProgressValue.string(current, state.achievement.threshold)
        ].joined(separator: ", ")
    }

    /// The honest empty state: no rules supplied, so no badge is claimed.
    private var emptyState: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "rosette")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            Text(L10n.achievementsEmpty.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
    }
}

