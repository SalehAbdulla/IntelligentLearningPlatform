//
//  ProgressActivityChart.swift
//  StudyForge
//
//  F07 — "This week's activity" on the Study tools screen: one line of minutes per day, with the area
//  beneath it filled and a point on each day.
//
//  WHY A LINE AND NOT THE BARS THE ACTIVITY SCREEN KEEPS
//  ----------------------------------------------------
//  The same seven `DailyActivity` values are drawn twice on purpose. The Activity screen's bars answer
//  "which day was the big one?" at a glance from across a room; this chart sits at the top of a screen
//  about TOOLS, where the interesting shape is the trend rather than the individual columns. Both read
//  the one snapshot, so the two cannot disagree about what was studied.
//
//  NOTHING IS COMPUTED HERE. The days arrive already bucketed and already summed by
//  `ProgressCalculator`; this file only draws them. The y-axis starts at zero (Charts does that for a
//  non-negative `Int` plottable), so a short week cannot be inflated into a dramatic line.
//
//  VOICEOVER. Charts draws several hundred elements if it is left alone, and a screen-reader user
//  would be walked through each mark's axis values. The plot is therefore ONE element with one
//  sentence, composed by the view model from the same numbers (`weeklyActivityAccessibilityLabel`).
//
//  Built the way the Admin charts are built (`AdminStatusBarChart`): a plain `Chart` over data the view
//  model already prepared, sized by a constant, with the label supplied by the caller.
//

import Charts
import SwiftUI

struct ProgressActivityChart: View {

    /// The seven days, oldest first — the snapshot's own `weeklyActivity`.
    let days: [DailyActivity]

    /// The whole plot as one spoken sentence.
    let accessibilitySummary: String

    /// The axis names. Charts announces them with each mark, so they are real words rather than
    /// plottable-value placeholders.
    private let dayAxis = L10n.progressChartDayAxis.string
    private let minutesAxis = L10n.progressChartMinutesAxis.string

    private let height: CGFloat = Spacing.s12 * 3

    var body: some View {
        Chart(days) { day in
            // The fill first, so the line and the points sit on top of it rather than under it.
            AreaMark(
                x: .value(dayAxis, day.day, unit: .day),
                y: .value(minutesAxis, day.minutes)
            )
            .interpolationMethod(.monotone)
            .foregroundStyle(
                LinearGradient(
                    colors: [ColorTokens.primary.opacity(0.30), ColorTokens.primary.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            LineMark(
                x: .value(dayAxis, day.day, unit: .day),
                y: .value(minutesAxis, day.minutes)
            )
            .interpolationMethod(.monotone)
            .foregroundStyle(ColorTokens.primary)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

            // A point on every day, so a single busy day in an otherwise empty week is still visible
            // as a mark rather than as a line that begins and ends nowhere.
            PointMark(
                x: .value(dayAxis, day.day, unit: .day),
                y: .value(minutesAxis, day.minutes)
            )
            .foregroundStyle(ColorTokens.primary)
            .symbolSize(28)
        }
        .chartXAxis {
            // One label per day, in the same narrow weekday form the Activity screen's bars use, so
            // the two views of the week are read the same way.
            AxisMarks(values: .stride(by: .day)) { value in
                AxisGridLine()
                    .foregroundStyle(ColorTokens.hairline)

                AxisValueLabel(centered: true) {
                    if let date = value.as(Date.self) {
                        Text(date.formatted(.dateTime.weekday(.narrow)))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
            }
        }
        .chartYAxis {
            // Leading edge, because the plot is drawn beside a 44 pt card margin and a trailing axis
            // would sit under the thumb on an iPhone.
            AxisMarks(position: .leading) { _ in
                AxisGridLine()
                    .foregroundStyle(ColorTokens.hairline)

                AxisValueLabel()
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(height: height)
        // ONE element, one sentence: the per-mark axis values are noise to a screen reader, and the
        // summary says exactly what the shape says.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}

// MARK: - Previews

private extension ProgressActivityChart {

    /// Seven days of plausible minutes, ending today, so the preview needs no stores.
    static var previewDays: [DailyActivity] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let minutes = [0, 25, 40, 0, 60, 15, 45]
        let items = [0, 1, 2, 0, 3, 1, 2]

        return (0..<7).map { offset in
            DailyActivity(
                day: calendar.date(byAdding: .day, value: offset - 6, to: today) ?? today,
                minutes: minutes[offset],
                items: items[offset]
            )
        }
    }
}

#Preview("This week's activity") {
    ProgressActivityChart(
        days: ProgressActivityChart.previewDays,
        accessibilitySummary: "This week's activity: 3h 5m."
    )
    .padding()
    .background(ColorTokens.surface)
}
