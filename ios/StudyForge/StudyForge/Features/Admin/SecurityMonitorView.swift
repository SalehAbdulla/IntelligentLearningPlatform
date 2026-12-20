//
//  SecurityMonitorView.swift
//  StudyForge
//
//  F12 (K04) — the security-event console: what the app detected, and — stated plainly — what it
//  cannot detect.
//

import SwiftUI

struct SecurityMonitorView: View {

    @State private var viewModel: SecurityMonitorViewModel

    init(store: any SecurityEventLogStore, actorRole: AppRole) {
        _viewModel = State(initialValue: SecurityMonitorViewModel(store: store, actorRole: actorRole))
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
            } else if viewModel.events.isEmpty {
                message(title: viewModel.emptyTitle, body: viewModel.emptyBody)
            } else if viewModel.isFilteredEmpty {
                filteredEmptyState
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPlaceholder))
        .toolbar {
            ToolbarItem(placement: .primaryAction) { kindMenu }
        }
        .task { await viewModel.load() }
    }

    private var kindMenu: some View {
        Menu {
            Button(viewModel.allKindsTitle) { viewModel.kindFilter = nil }
            ForEach(SecurityEventKind.allCases) { kind in
                Button(viewModel.kindTitle(kind)) { viewModel.kindFilter = kind }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("\(viewModel.kindFilterLabel): \(viewModel.kindMenuTitle())")
    }

    private var list: some View {
        List {
            Section {
                ForEach(viewModel.visibleEvents) { event in
                    row(event)
                }
            } header: {
                Text(viewModel.kindMenuTitle())
                    .font(.sfCaption)
                    .textCase(nil)
            }

            // The limit, on the screen rather than in a comment: an operator reading this must know
            // what it does NOT cover.
            Section {
                Text(viewModel.coverageNotice)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func row(_ event: SecurityEvent) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: event.kind.symbolName)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.warningText)
                .frame(minWidth: Spacing.s6, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.kindTitle(event.kind))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(event.detail)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(
                    "\(viewModel.surfaceLabel): \(event.surface) · "
                        + "\(viewModel.roleLabel): \(event.actorRole) · \(viewModel.occurredTitle(event))"
                )
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
            }

            Spacer(minLength: Spacing.s2)
        }
        .padding(.vertical, Spacing.s2)
        .accessibilityElement(children: .combine)
    }

    private var filteredEmptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.filteredEmptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            if viewModel.hasActiveFilters {
                Button(viewModel.clearFiltersTitle) { viewModel.clearFilters() }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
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
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}
