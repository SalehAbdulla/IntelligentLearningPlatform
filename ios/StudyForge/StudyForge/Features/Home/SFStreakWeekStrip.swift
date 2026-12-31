//
//  SFStreakWeekStrip.swift
//  StudyForge
//
//  The compact 7-day streak strip in the Home header (step 1 of the Home simplification).
//
//  WHY A DOT STRIP INSTEAD OF A STREAK CHIP
//  ----------------------------------------
//  A chip that said "Start your streak" told the student nothing they could act on and a chip
//  that said "3" was a bare number. Seven dots — one per day of the current week, filled for a
//  studied day, today ringed — show WHAT the streak is made of, and the flame + count at the end
//  keeps the number. At streak 0 the dots are empty and there is no text: the strip itself is
//  the invitation.
//
//  The data is the progress snapshot's `weeklyActivity` (oldest day first, the CURRENT calendar
//  week), which the Home view model passes through read-only.
//

import SwiftUI

struct SFStreakWeekStrip: View {

    /// The current week's activity, oldest day first (the `ProgressSnapshot.weeklyActivity`
    /// array — seven days). Passed in whole so the strip can label each day with its own letter.
    let activity: [DailyActivity]

    /// Consecutive active days — the flame count. `nil`/0 hides the count text.
    let streakDays: Int?

    /// What the number counts, for VoiceOver.
    let label: String

    /// Pinned "today" so a preview can stand at a fixed day.
    var today: Date = .now

    /// At accessibility sizes the seven dots and the streak label do not fit on one line — the
    /// label truncated to "3-day…" at AX3 on the simulator — so the strip stacks: dots, then
    /// the flame + count under them, with no scale-factor shrinking.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var calendar: Calendar { .current }

    /// The streak as a number: `nil`/0 reads as zero.
    private var count: Int { streakDays ?? 0 }

    /// Whether there is a streak to celebrate: above 0 the right-hand label turns warm accent,
    /// at 0 it stays secondary.
    private var hasStreak: Bool { count > 0 }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    dots
                    streakLabelView
                }
            } else {
                HStack(spacing: Spacing.s2) {
                    // LEFT: the 7-day strip — the LOCALE's calendar week (`weeklyActivity` is the current
                    // week from `ProgressCalculator`), weekday letters + 10 pt dots, today ringed.
                    dots
                    Spacer(minLength: Spacing.s2)
                    streakLabelView
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(accessibilityValue)
    }

    /// The seven weekday letters + 10 pt dots, today ringed.
    private var dots: some View {
        HStack(spacing: Spacing.s1) {
            ForEach(activity) { day in
                dayDot(day)
            }
        }
    }

    /// RIGHT: the flame + "N-day streak". Secondary colour at 0 (no streak yet — not a badge),
    /// warm accent when above 0. At accessibility sizes it is stacked under the dots and must
    /// wrap rather than shrink, so the lineLimit/scale-factor is only applied when not AX.
    private var streakLabelView: some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: "flame.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(hasStreak ? ColorTokens.accent : ColorTokens.textSecondary)
                .accessibilityHidden(true)

            Text(L10n.homeStreakDays.string(count))
                .font(.sfBodyEmph)
                .foregroundStyle(hasStreak ? ColorTokens.accentText : ColorTokens.textSecondary)
                .monospacedDigit()
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.8)
        }
    }

    private var isToday: (DailyActivity) -> Bool {
        { day in calendar.isDate(day.day, inSameDayAs: today) }
    }

    private func dayDot(_ day: DailyActivity) -> some View {
        let studied = day.items > 0
        let today = isToday(day)

        return VStack(spacing: 2) {
            Text(day.day.formatted(.dateTime.weekday(.narrow)))
                .font(.sfCaption2)
                .foregroundStyle(today ? ColorTokens.primary : ColorTokens.textTertiary)
                .lineLimit(1)
                // The weekday initial is the dot's caption, not body copy: at AX3 it grew to 31 pt
                // and the seven letters collided ("SSMTWTF", 26 Dec 2026). Capped so the strip
                // keeps seven distinct dots; the full streak label beside it is the readable text.
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)

            Circle()
                .fill(studied ? ColorTokens.accent : ColorTokens.surfaceVariant)
                // Step 5: 10 pt dots (was 8).
                .frame(width: 10, height: 10)
                .overlay {
                    Circle()
                        .strokeBorder(
                            today ? ColorTokens.primary : (studied ? Color.clear : ColorTokens.hairline),
                            lineWidth: today ? 1.5 : 1
                        )
                }
        }
        .frame(minWidth: 18)
        .accessibilityHidden(true)
    }

    /// "0 days. Studied on 2 days this week." — one sentence for VoiceOver (step 5), counting
    /// the studied days from the visible strip.
    private var accessibilityValue: String {
        let studiedDays = activity.filter { $0.items > 0 }.count
        let daysText = L10n.homeStreakDayCount.string(count)
        let studiedText = L10n.homeStreakStudiedThisWeek.string(studiedDays)
        return "\(daysText). \(studiedText)."
    }
}

// MARK: - Previews

private func weekActivity(studiedOffsets: Set<Int>, today: Date = .now) -> [DailyActivity] {
    let calendar = Calendar.current
    let start = calendar.startOfDay(for: calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today)
    return (0..<7).map { offset in
        let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        let studied = studiedOffsets.contains(offset)
        return DailyActivity(day: day, minutes: studied ? 30 : 0, items: studied ? 1 : 0)
    }
}

#Preview("SFStreakWeekStrip: streak 0") {
    SFStreakWeekStrip(
        activity: weekActivity(studiedOffsets: []),
        streakDays: 0,
        label: "Day streak"
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}

#Preview("SFStreakWeekStrip: streak 3") {
    SFStreakWeekStrip(
        activity: weekActivity(studiedOffsets: [0, 1, 2]),
        streakDays: 3,
        label: "Day streak"
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
