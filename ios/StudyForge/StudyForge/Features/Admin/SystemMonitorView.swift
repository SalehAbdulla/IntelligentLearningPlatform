//
//  SystemMonitorView.swift
//  StudyForge
//
//  F12 (K03) — system monitoring: the nightly job's real run record, and the failures the admin area
//  has logged, with the coverage limit stated on the screen.
//

import SwiftUI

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
        List {
            healthSection
            errorsSection

            Section {
                Text(viewModel.limitationNotice)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: Server jobs

    @ViewBuilder
    private var healthSection: some View {
        Section {
            if let run = viewModel.run {
                Label(
                    run.didSucceed ? viewModel.successNotice : viewModel.failureNotice,
                    systemImage: run.didSucceed ? "checkmark.circle.fill" : "xmark.octagon.fill"
                )
                .font(.sfCallout)
                .foregroundStyle(run.didSucceed ? ColorTokens.successText : ColorTokens.error)
                .accessibilityElement(children: .combine)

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
                // No document means the job has never reported — the honest state for a backend that is
                // written but not deployed, and one an operator needs to be able to see.
                Text(viewModel.neverRunNotice)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } header: {
            Text(viewModel.healthHeading)
                .font(.sfSubhead)
                .textCase(nil)
        }
    }

    // MARK: Recorded errors

    @ViewBuilder
    private var errorsSection: some View {
        Section {
            if viewModel.entries.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(viewModel.errorsEmptyTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(viewModel.errorsEmptyBody)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            } else if viewModel.isFilteredEmpty {
                Text(viewModel.errorsEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                ForEach(viewModel.visibleEntries) { entry in
                    errorRow(entry)
                }
            }
        } header: {
            Text(viewModel.errorsHeading)
                .font(.sfSubhead)
                .textCase(nil)
        }
    }

    private func errorRow(_ entry: SystemErrorEntry) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(entry.code)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(viewModel.sourceLabel): \(entry.source) · \(viewModel.occurredTitle(entry))")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)

            if let reference = entry.reference {
                Text("\(viewModel.referenceLabel): \(reference)")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.s1)
        .accessibilityElement(children: .combine)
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
