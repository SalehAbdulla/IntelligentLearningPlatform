//
//  AdminStatusBarChart.swift
//  StudyForge
//
//  A small bar chart for admin data already prepared by a view model.
//

import Charts
import SwiftUI

struct AdminStatusBarChart: View {
    let data: [(label: String, count: Int)]
    let accessibilitySummary: String

    var body: some View {
        Chart(data.indices, id: \.self) { index in
            BarMark(
                x: .value(AdminCopy.chartCategoryAxis, data[index].label),
                y: .value(AdminCopy.chartCountAxis, data[index].count)
            )
            .foregroundStyle(ColorTokens.primary)
        }
        .frame(height: AdminMetrics.chartHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}
