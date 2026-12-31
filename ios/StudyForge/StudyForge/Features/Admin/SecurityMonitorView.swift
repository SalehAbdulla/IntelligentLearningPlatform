//
//  SecurityMonitorView.swift
//  StudyForge
//
//  F12 (K04) — the security-event console: what the app detected, and — stated plainly — what it
//  cannot detect.
//

import SwiftUI

/// The security screen's segmented filter: All / Sign-in / Roles.
///
/// The console records two kinds, so the tabs are a coarse reading of them: an unauthorised access
/// attempt is a sign-in-shaped event, and a refused sensitive operation is a role-gated one. A
/// view-level mapping onto `SecurityMonitorViewModel.kindFilter`; the model is untouched.
private enum SecurityCategoryFilter: Hashable, CaseIterable {
    case all
    case signIn
    case roles

    var title: String {
        switch self {
        case .all:    AdminCopy.securityFilterAll
        case .signIn: AdminCopy.securityFilterSignIn
        case .roles:  AdminCopy.securityFilterRoles
        }
    }

    var kind: SecurityEventKind? {
        switch self {
        case .all:    nil
        case .signIn: .unauthorizedAccessAttempt
        case .roles:  .sensitiveOperationRefused
        }
    }
}

struct SecurityMonitorView: View {

    @State private var viewModel: SecurityMonitorViewModel

    /// Which tab is showing. Held here, not in the view model, because it is presentation state.
    @State private var categoryFilter: SecurityCategoryFilter = .all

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
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPlaceholder))
        .task { await viewModel.load() }
    }

    private var list: some View {
        // The `List` is the root again, with the category filter riding above it as a top inset
        // rather than as a sibling in a `VStack` — the shape that left the F09 group board with
        // nothing to draw.
        List {
            if viewModel.visibleEvents.isEmpty {
                filteredEmptyState
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            } else {
                ForEach(viewModel.visibleEvents) { event in
                    row(event)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(
                            top: Spacing.s1,
                            leading: Layout.screenMargin,
                            bottom: Spacing.s1,
                            trailing: Layout.screenMargin
                        ))
                }
            }

            // The limit, on the screen rather than in a comment: an operator reading this must know
            // what it does NOT cover.
            Text(viewModel.coverageNotice)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(
                    top: Spacing.s2,
                    leading: Layout.screenMargin,
                    bottom: Spacing.s2,
                    trailing: Layout.screenMargin
                ))

            // Lets the last event scroll fully clear of the floating tab bar.
            AdminBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) {
            AdminFilterSegmented(
                selection: Binding(
                    get: { categoryFilter },
                    set: { categoryFilter = $0; viewModel.kindFilter = $0.kind }
                ),
                options: SecurityCategoryFilter.allCases,
                title: { $0.title }
            )
            .padding(Layout.screenMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        }
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    private func row(_ event: SecurityEvent) -> some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s2) {
                    Text(viewModel.kindTitle(event.kind))
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: Spacing.s2)

                    AdminChip(text: severityTitle(event), tint: severityTint(event))
                }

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
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The severity chip: an unauthorised access attempt is the high one, a refused sensitive
    /// operation a warning.
    private func severityTitle(_ event: SecurityEvent) -> String {
        event.kind == .unauthorizedAccessAttempt
            ? AdminCopy.securitySeverityHigh
            : AdminCopy.securitySeverityWarning
    }

    private func severityTint(_ event: SecurityEvent) -> Color {
        event.kind == .unauthorizedAccessAttempt ? ColorTokens.error : ColorTokens.warningText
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
