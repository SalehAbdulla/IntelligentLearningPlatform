//
//  AdminDashboardView.swift
//  StudyForge
//
//  K01 — `109_Home_Dashboard_Admin_{M4}` (docs/03 §K, P0). The platform's numbers, an alert strip, and
//  the way into the admin surfaces.
//

import SwiftUI

// Accessibility: each KPI card reads as one element and the decorative glyph is hidden.

struct AdminDashboardView: View {

    @State private var viewModel: AdminDashboardViewModel

    private let container: AppContainer

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: AdminDashboardViewModel(
            directory: container.adminDirectory,
            materials: container.materials,
            summaries: container.summaries,
            decks: container.decks,
            quizzes: container.quizzes,
            groups: container.groups,
            governor: container.ai.governor
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                if viewModel.needsAttention {
                    attentionBanner
                }

                kpiGrid
                contentSummary
                manageLinks

                // Lets the last manage row scroll clear of the floating tab bar.
                AdminBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
    }

    // MARK: Alert

    private var attentionBanner: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            if viewModel.isQuotaNearlySpent {
                Label(
                    viewModel.costUsedTitle(used: viewModel.usedToday, limit: viewModel.aiLimit),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.warningText)
            }
            if viewModel.atRiskCount > 0 {
                Label(
                    "\(viewModel.kpiAtRisk): \(viewModel.atRiskCount)",
                    systemImage: "person.badge.clock"
                )
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.warning.opacity(0.15), in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: KPIs

    private var kpiGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.s3) {
            AdminStatTile(
                value: "\(viewModel.accountCount)",
                label: viewModel.kpiUsers,
                systemImage: "person.3"
            )
            AdminStatTile(
                value: "\(viewModel.activeThisWeek)",
                label: viewModel.kpiActive,
                systemImage: "clock.arrow.circlepath"
            )
            AdminStatTile(
                value: "\(viewModel.atRiskCount)",
                label: viewModel.kpiAtRisk,
                systemImage: "exclamationmark.triangle"
            )
            AdminStatTile(
                value: "\(viewModel.usedToday) / \(viewModel.aiLimit)",
                label: viewModel.kpiAIToday,
                systemImage: "bolt"
            )
        }
    }

    // MARK: Content

    private var contentSummary: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFDetailRow(row: DetailRow(id: "materials", label: L10n.libraryTitle.string, value: "\(viewModel.materialCount)"))
            SFDetailRow(row: DetailRow(id: "summaries", label: L10n.summaryTitle.string, value: "\(viewModel.summaryCount)"))
            SFDetailRow(row: DetailRow(id: "decks", label: L10n.deckTitle.string, value: "\(viewModel.deckCount)"))
            SFDetailRow(row: DetailRow(id: "quizzes", label: L10n.quizTitle.string, value: "\(viewModel.quizCount)"))
            SFDetailRow(row: DetailRow(id: "groups", label: L10n.groupTitle.string, value: "\(viewModel.groupCount)"))
        }
    }

    // MARK: Manage

    private var manageLinks: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            AdminSectionLabel(text: viewModel.manageHeading)

            NavigationLink {
                AdminUsersView(
                    store: container.adminDirectory,
                    audit: container.aiConfigurations,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                AdminManageRow(
                    title: viewModel.usersTitle,
                    subtitle: AdminCopy.manageAccountsSubtitle,
                    systemImage: "person.3"
                )
            }

            NavigationLink {
                AIAdminView(
                    store: container.aiConfigurations,
                    router: container.ai,
                    governor: container.ai.governor,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                AdminManageRow(
                    title: viewModel.aiTitle,
                    subtitle: AdminCopy.manageAISubtitle,
                    systemImage: "slider.horizontal.3"
                )
            }

            NavigationLink {
                ModerationQueueView(
                    store: container.moderation,
                    audit: container.aiConfigurations,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                AdminManageRow(
                    title: viewModel.moderationTitle,
                    subtitle: AdminCopy.manageModerationSubtitle,
                    systemImage: "exclamationmark.bubble"
                )
            }

            NavigationLink {
                TaxonomyManageView(
                    store: container.taxonomy,
                    audit: container.aiConfigurations,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                AdminManageRow(
                    title: viewModel.taxonomyTitle,
                    subtitle: AdminCopy.manageTaxonomySubtitle,
                    systemImage: "tag"
                )
            }

            NavigationLink {
                AuditLogView(audit: container.aiConfigurations)
            } label: {
                AdminManageRow(
                    title: viewModel.auditLogTitle,
                    subtitle: AdminCopy.manageAuditSubtitle,
                    systemImage: "list.bullet.rectangle"
                )
            }

            NavigationLink {
                BroadcastComposerView(
                    store: container.broadcasts,
                    audit: container.aiConfigurations,
                    directory: container.adminDirectory,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                AdminManageRow(
                    title: viewModel.broadcastTitle,
                    subtitle: AdminCopy.manageBroadcastSubtitle,
                    systemImage: "megaphone"
                )
            }
        }
    }
}

// MARK: - Previews

#Preview("K01 Admin dashboard") {
    NavigationStack {
        AdminDashboardView(container: .previewing())
    }
}