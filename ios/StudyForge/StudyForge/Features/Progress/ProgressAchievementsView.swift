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

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: Spacing.s4)]

    var body: some View {
        ScrollView {
            if states.isEmpty {
                // The honest empty state: no rules supplied, so no badge is claimed.
                Image(systemName: "rosette")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(ColorTokens.textTertiary)
                    .frame(maxWidth: .infinity, minHeight: 180)
                    .accessibilityHidden(true)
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
        VStack(spacing: Spacing.s2) {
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

            Text(verbatim: "\(state.current)/\(state.achievement.threshold)")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: state.achievement.titleKey))
        .accessibilityValue(Text(verbatim: "\(state.current)/\(state.achievement.threshold)"))
        .accessibilityAddTraits(state.isEarned ? [.isSelected] : [])
    }
}
