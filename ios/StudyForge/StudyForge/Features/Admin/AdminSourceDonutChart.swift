//
//  AdminSourceDonutChart.swift
//  StudyForge
//
//  A donut chart for admin data already prepared by a view model.
//

import Charts
import SwiftUI

struct AdminSourceDonutChart: View {
    let data: [(label: String, count: Int)]
    let accessibilitySummary: String

    private let segmentColors = [
        ColorTokens.primary,
        ColorTokens.secondary,
        ColorTokens.accent,
        ColorTokens.success,
        ColorTokens.warning,
        ColorTokens.error
    ]

    var body: some View {
        Chart(data.indices, id: \.self) { index in
            SectorMark(
                angle: .value(AdminCopy.chartCountAxis, data[index].count),
                innerRadius: .ratio(0.58),
                angularInset: Spacing.s1
            )
            .foregroundStyle(by: .value(AdminCopy.chartCategoryAxis, data[index].label))
        }
        .chartForegroundStyleScale(
            domain: data.map(\.label),
            range: data.indices.map { segmentColors[$0 % segmentColors.count] }
        )
        .chartLegend(position: .bottom, spacing: Spacing.s2)
        .frame(height: AdminMetrics.chartHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}
