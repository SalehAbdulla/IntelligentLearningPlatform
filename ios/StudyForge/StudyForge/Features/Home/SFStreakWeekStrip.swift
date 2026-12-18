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

    /// Already-formatted count, from the view model that owns that copy.
    let value: (Int) -> String

    /// What the number counts, for VoiceOver.
    let label: String

    /// Pinned "today" so a preview can stand at a fixed day.
    var today: Date = .now

    private var calendar: Calendar { .current }

    var body: some View {
        HStack(spacing: Spacing.s2) {
            HStack(spacing: Spacing.s1) {
                ForEach(activity) { day in
                    dayDot(day)
                }
            }

            // The flame + count at the end — only when there is a streak to count. At 0 there is
            // no "Start your streak" text any more: the empty dots are the invitation.
            if let streakDays, streakDays > 0 {
                HStack(spacing: Spacing.s1) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ColorTokens.accent)
                        .accessibilityHidden(true)

                    Text(value(streakDays))
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.accentText)
                        .monospacedDigit()
                }
                .padding(.leading, Spacing.s1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(accessibilityValue)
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

            Circle()
                .fill(studied ? ColorTokens.accent : ColorTokens.surfaceVariant)
                .frame(width: 8, height: 8)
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

    /// "3 days · Today studied" — a sentence, not a run of dots to decipher.
    private var accessibilityValue: String {
        let count = streakDays ?? 0
        let studiedToday = activity.contains { isToday($0) && $0.items > 0 }
        let countText = count > 0 ? label + " " + value(count) : ""
        let todayText = studiedToday ? L10n.homeStreakToday.string : ""
        return [countText, todayText].filter { !$0.isEmpty }.joined(separator: ", ")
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
        value: { "\($0)" },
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
        value: { "\($0)" },
        label: "Day streak"
    )
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
    .preferredColorScheme(.dark)
}
