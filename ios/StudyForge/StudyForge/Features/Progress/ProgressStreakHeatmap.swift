//
//  ProgressStreakHeatmap.swift
//  StudyForge
//
//  F07 G12 — the twelve-week activity heatmap.
//
//  VALUES ONLY, ON PURPOSE. The grid is data: a day is a square, its shade is how long the student
//  studied. There is no sentence in it, so it needs no catalogue entry and cannot show a wrong word.
//  Intensity is relative to the busiest day in the window rather than to invented minute bands —
//  a band would be a business rule, and none is approved.
//

import SwiftUI

struct ProgressStreakHeatmap: View {

    let history: [DailyActivity]

    private var peak: Int { max(1, history.map(\.minutes).max() ?? 0) }

    /// Weeks are columns, weekdays are rows — the same reading order as the calendar.
    private var weeks: [[DailyActivity]] {
        stride(from: 0, to: history.count, by: 7).map { start in
            Array(history[start..<min(start + 7, history.count)])
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s1) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                VStack(spacing: Spacing.s1) {
                    ForEach(week) { day in
                        cell(day)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private func cell(_ day: DailyActivity) -> some View {
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(day.minutes == 0 ? ColorTokens.surfaceVariant : ColorTokens.primary.opacity(opacity(day.minutes)))
            .frame(width: 12, height: 12)
            .accessibilityLabel(Text(verbatim: "\(ProgressExportBuilder.day(day.day)) · \(day.minutes)"))
    }

    /// Five steps from "nothing" to "the busiest day", so the darkest square always means something.
    private func opacity(_ minutes: Int) -> Double {
        guard minutes > 0 else { return 0 }
        let fraction = Double(minutes) / Double(peak)
        return 0.25 + 0.75 * min(1, fraction)
    }
}
