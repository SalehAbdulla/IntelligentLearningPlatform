//
//  SystemMonitorView.swift
//  StudyForge
//
//  F12 (K03) — system monitoring: the nightly job's real run record, and the failures the admin area
//  has logged, with the coverage limit stated on the screen.
//

import Charts
import SwiftUI

/// One bar in the errors chart: a source and how many recorded errors it holds.
private struct SystemChartItem: Identifiable {
    let source: String
    let count: Int
    var id: String { source }
}

struct SystemMonitorView: View {

    @State private var viewModel: SystemMonitorViewModel

    init(health: any SystemHealthStore, log: any SystemErrorLogStore, actorRole: AppRole) {
        _viewModel = State(initialValue: SystemMonitorViewModel(
            health: health,
            log: log,
            actorRole: actorRole
        ))
    }

    var body: some View {
        Group {
            if !viewModel.canMonitor {
                message(title: viewModel.notAuthorizedTitle, body: "")
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.sources.count > 1 {
                ToolbarItem(placement: .primaryAction) { sourceMenu }
            }
        }
        .task { await viewModel.load() }
    }

    private var sourceMenu: some View {
        Menu {
            Button(viewModel.allSourcesTitle) { viewModel.sourceFilter = nil }
            ForEach(viewModel.sources, id: \.self) { source in
                Button(source) { viewModel.sourceFilter = source }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("\(viewModel.filterLabel): \(viewModel.sourceMenuTitle())")
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                AdminSectionLabel(text: viewModel.healthHeading)

                healthCard

                AdminSectionLabel(text: viewModel.errorsHeading)

                errorsContent

                errorChartCard

                // The limit, on the screen rather than in a comment: an operator reading this must know
                // what it does NOT cover.
                Text(viewModel.limitationNotice)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                // Lets the last row scroll fully clear of the floating tab bar.
                AdminBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Server jobs

    /// The nightly roll-up's card: a status dot, the job's name and a Healthy / Check chip.
    ///
    /// The design shows three job cards, but this project's monitoring watches exactly ONE job — the
    /// nightly roll-up (`aiConfig/rollupStatus`) — so there is one card. Inventing a second and third
    /// would be worse than showing the single real one.
    private var healthCard: some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(spacing: Spacing.s2) {
                    Circle()
                        .fill(healthDotTint)
                        .frame(width: Spacing.s3, height: Spacing.s3)
                        .accessibilityHidden(true)

                    Text(viewModel.runLabel)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Spacer(minLength: Spacing.s2)

                    AdminChip(text: healthChipTitle, tint: healthChipTint)
                }

                if let run = viewModel.run {
                    SFDetailRow(row: DetailRow(id: "started", label: viewModel.startedLabel, value: viewModel.startedTitle(run)))
                    SFDetailRow(row: DetailRow(id: "duration", label: viewModel.durationLabel, value: viewModel.durationTitle(run)))
                    SFDetailRow(row: DetailRow(id: "users", label: viewModel.usersLabel, value: viewModel.usersTitle(run)))

                    if viewModel.isStale() {
                        Text(viewModel.staleNotice)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.warningText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    // No document means the job has never reported — the honest state for a backend that
                    // is written but not deployed, and one an operator needs to be able to see.
                    Text(viewModel.neverRunNotice)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// Whether the roll-up counts as healthy: it reported, its last run succeeded, and it is not stale.
    private var isHealthy: Bool {
        guard let run = viewModel.run else { return false }
        return run.didSucceed && !viewModel.isStale()
    }

    private var healthChipTitle: String {
        isHealthy ? AdminCopy.systemHealthHealthy : AdminCopy.systemHealthCheck
    }

    private var healthChipTint: Color {
        isHealthy ? ColorTokens.successText : ColorTokens.warningText
    }

    private var healthDotTint: Color {
        // The raw fill token, not the *Text token: the dot is a graphic, not a label.
        isHealthy ? ColorTokens.success : ColorTokens.warning
    }

    // MARK: Recorded errors

    /// The most recent recorded errors. Empty states stay friendly: the "nothing recorded" card is
    /// calm and explanatory, and a filtered-empty keeps the same words without alarm.
    @ViewBuilder
    private var errorsContent: some View {
        if viewModel.entries.isEmpty {
            AdminCard {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.errorsEmptyTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(viewModel.errorsEmptyBody)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        } else if viewModel.visibleEntries.isEmpty {
            AdminCard {
                Text(viewModel.errorsEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        } else {
            ForEach(viewModel.visibleEntries) { entry in
                errorCard(entry)
            }
        }
    }

    private func errorCard(_ entry: SystemErrorEntry) -> some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s2) {
                    Text(entry.code)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: Spacing.s2)

                    AdminChip(text: entry.source, tint: ColorTokens.onPrimaryContainer)
                }

                Text(viewModel.occurredTitle(entry))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)

                if let reference = entry.reference {
                    Text("\(viewModel.referenceLabel): \(reference)")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Chart

    /// The recorded errors grouped by source. Derived from the entries the screen already loaded, so
    /// the chart needs no query of its own.
    private var errorChartItems: [SystemChartItem] {
        Dictionary(grouping: viewModel.entries, by: \.source)
            .map { SystemChartItem(source: $0.key, count: $0.value.count) }
            .sorted { $0.source < $1.source }
    }

    private var errorChartCard: some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(AdminCopy.systemChartTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if errorChartItems.isEmpty {
                    Text(AdminCopy.systemChartEmpty)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Chart(errorChartItems) { item in
                        BarMark(
                            x: .value("Source", item.source),
                            y: .value("Errors", item.count)
                        )
                        .foregroundStyle(ColorTokens.error)
                    }
                    .frame(height: AdminMetrics.chartHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(AdminCopy.systemChartAccessibility(
                        errorChartItems.map { "\($0.source) \($0.count)" }.joined(separator: ", ")
                    ))
                }
            }
        }
    }

    private func message(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            if !body.isEmpty {
                Text(body)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}
