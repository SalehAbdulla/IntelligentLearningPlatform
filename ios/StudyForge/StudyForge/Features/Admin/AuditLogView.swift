//
//  AuditLogView.swift
//  StudyForge
//
//  K08: `116_Admin_AuditLog_{M4}` (docs/03 section K, P1). The audit trail the app already writes, as a
//  filterable and exportable screen rather than a footnote inside the AI settings page.
//
//  WHY THIS IS ITS OWN SCREEN AND NOT A SECTION
//  --------------------------------------------
//  The trail was written by K03 and K07 and shown inline on K07. That made it a by-product of one
//  screen: reachable only after opening AI settings, and impossible to filter by actor. K08 is what
//  turns "we log admin actions" into something an auditor can actually use, which is the claim the
//  security model makes (docs/05 section 9).
//

import SwiftUI

// Accessibility: the export button and the actor/action filters are labelled, the type glyph is hidden, and
// each log row reads as one element.

/// The audit log's segmented filter: All / Roles / Content.
///
/// A coarse, presentation-only reading of the trail's actions, layered over the exact filters the toolbar
/// already offers. "Roles" covers the account and role actions; "Content" the moderation and taxonomy
/// ones; the remainder (AI settings, broadcasts) appear under All only.
private enum AuditCategoryFilter: Hashable, CaseIterable {
    case all
    case roles
    case content

    var title: String {
        switch self {
        case .all:     AdminCopy.auditFilterAll
        case .roles:   AdminCopy.auditFilterRoles
        case .content: AdminCopy.auditFilterContent
        }
    }

    func matches(_ action: AuditAction) -> Bool {
        switch self {
        case .all:
            return true
        case .roles:
            return action == .roleChanged
                || action == .accountSuspended
                || action == .accountRecoveryActioned
                || action == .accountRecoveryRefused
        case .content:
            return action == .moderationApproved
                || action == .moderationRemoved
                || action == .moderationEscalated
                || action == .taxonomyChanged
        }
    }
}

struct AuditLogView: View {

    @State private var viewModel: AuditLogViewModel

    /// Which tab is showing. Held here, not in the view model, because it is presentation state.
    @State private var categoryFilter: AuditCategoryFilter = .all

    init(audit: any AIConfigurationStore) {
        _viewModel = State(initialValue: AuditLogViewModel(audit: audit))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.entries.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPlaceholder))
        .toolbar {
            ToolbarItem(placement: .primaryAction) { actorFilterMenu }
            ToolbarItem(placement: .primaryAction) { actionFilterMenu }
            // Offered only when the trail actually carries lifecycle records, so a trail of legacy
            // entries is not given a control that could only ever return nothing.
            if !viewModel.outcomes.isEmpty {
                ToolbarItem(placement: .primaryAction) { outcomeFilterMenu }
            }
            ToolbarItem(placement: .primaryAction) { exportButton }
        }
        .task { await viewModel.load() }
    }

    private var exportButton: some View {
        ShareLink(item: viewModel.exportText, preview: SharePreview(viewModel.exportFileName)) {
            Label(viewModel.exportTitle, systemImage: "square.and.arrow.up")
        }
        .disabled(viewModel.visibleEntries.isEmpty)
        .accessibilityLabel(viewModel.exportTitle)
    }

    private var actorFilterMenu: some View {
        Menu {
            Button(viewModel.allActorsTitle) { viewModel.actorFilter = nil }
            ForEach(viewModel.actors, id: \.self) { actor in
                Button(actor) { viewModel.actorFilter = actor }
            }
        } label: {
            Image(systemName: "person.crop.circle")
        }
        .accessibilityLabel("\(viewModel.actorLabel): \(viewModel.actorMenuTitle())")
    }

    private var actionFilterMenu: some View {
        Menu {
            Button(viewModel.allActionsTitle) { viewModel.actionFilter = nil }
            ForEach(viewModel.actions) { action in
                Button(action.title) { viewModel.actionFilter = action }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("\(viewModel.actionLabel): \(viewModel.actionMenuTitle())")
    }

    /// K05's lifecycle filter: narrow the trail to the attempts, the applied decisions, or the
    /// failures. It exists so an unresolved attempt can be found directly rather than by eye.
    private var outcomeFilterMenu: some View {
        Menu {
            Button(viewModel.allOutcomesTitle) { viewModel.outcomeFilter = nil }
            ForEach(viewModel.outcomes) { outcome in
                Button(viewModel.outcomeLabel(outcome)) { viewModel.outcomeFilter = outcome }
            }
        } label: {
            Image(systemName: "checklist")
        }
        .accessibilityLabel("\(viewModel.outcomeFilterLabel): \(viewModel.outcomeMenuTitle())")
    }

    private var list: some View {
        // The `List` is the root again, with the category filter riding above it as a top inset
        // rather than as a sibling in a `VStack` — the shape that left the F09 group board with
        // nothing to draw.
        List {
            if filteredEntries.isEmpty {
                filteredEmptyState
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            } else {
                ForEach(filteredEntries) { entry in
                    row(entry)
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

            // Lets the last entry scroll fully clear of the floating tab bar.
            AdminBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) {
            AdminFilterSegmented(
                selection: $categoryFilter,
                options: AuditCategoryFilter.allCases,
                title: { $0.title }
            )
            .padding(Layout.screenMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        }
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    /// The entries the toolbar's exact filters leave visible, narrowed further by the segmented tab.
    private var filteredEntries: [AuditEntry] {
        viewModel.visibleEntries.filter { categoryFilter.matches($0.action) }
    }

    private func row(_ entry: AuditEntry) -> some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s2) {
                    Text(entry.action.title)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: Spacing.s2)

                    // K05's lifecycle badge as the card's result chip. It appears ONLY for an entry
                    // that carries an outcome, so a legacy entry or a non-moderation action keeps the
                    // card it always had — and an attempt or a failure can never read as a completed
                    // decision.
                    if let outcome = viewModel.outcomeTitle(entry) {
                        AdminChip(
                            text: outcome,
                            tint: outcomeTint(entry),
                            systemImage: viewModel.outcomeSymbol(entry)
                        )
                    }
                }

                Text(entry.detail)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(entry.actorName) · \(viewModel.timestampTitle(entry))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                // The structured target, on its own line so the stable identifier is readable apart
                // from the prose. Absent — not blank — for an entry whose writer had none.
                if let target = viewModel.targetTitle(entry) {
                    Text("\(viewModel.targetLabel): \(target)")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .lineLimit(1)
                }

                // K08's redacted-fields indicator, shown ONLY when the entry explicitly records
                // redacted fields.
                if viewModel.hasRedactedFields(entry) {
                    Label(viewModel.redactedIndicatorTitle, systemImage: "eye.slash")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityLabel(viewModel.redactedIndicatorAccessibility)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The lifecycle badge's colour: an unresolved attempt warns, an applied outcome confirms, a
    /// failure is an error. A legacy entry carries no badge and so keeps the row it always had.
    private func outcomeTint(_ entry: AuditEntry) -> Color {
        switch entry.outcome {
        case .attempted: ColorTokens.warningText
        case .applied:   ColorTokens.successText
        case .failed:    ColorTokens.error
        case .none:      ColorTokens.textTertiary
        }
    }

    private var emptyState: some View {
        message(title: viewModel.emptyTitle, body: viewModel.emptyBody)
    }

    private var filteredEmptyState: some View {
        message(title: viewModel.filteredEmptyTitle, body: viewModel.filteredEmptyBody)
    }

    private func message(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(body)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(viewModel.appendOnlyNote)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Previews

#Preview("K08 Audit log") {
    NavigationStack {
        AuditLogView(audit: InMemoryAIConfigurationStore(auditLog: AuditEntry.samples))
    }
}
