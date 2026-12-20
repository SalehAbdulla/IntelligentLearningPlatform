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
            moderation: container.moderation,
            governor: container.ai.governor
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }

                if viewModel.hasOpenReports {
                    reportsBanner
                }

                if viewModel.needsAttention {
                    attentionBanner
                }

                kpiGrid
                storageCard
                contentSummary
                manageLinks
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

    // MARK: Reports

    /// K01's reports-open banner. It links to the moderation queue — a destination that already
    /// exists — rather than raising an alert with nowhere to go.
    private var reportsBanner: some View {
        NavigationLink {
            ModerationQueueView(
                store: container.moderation,
                audit: container.aiConfigurations,
                actorName: container.session?.displayName ?? "",
                actorRole: container.session?.role ?? .student
            )
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: "exclamationmark.bubble.fill")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.warningText)
                    .accessibilityHidden(true)
                Text(viewModel.openReportsTitle())
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: Spacing.s2)
                Image(systemName: "chevron.right")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.warning.opacity(0.15), in: .rect(cornerRadius: Radius.l))
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }

    // MARK: KPIs

    private var kpiGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.s3) {
            kpi(viewModel.kpiUsers, "\(viewModel.accountCount)", "person.3")
            kpi(viewModel.kpiDAU, "\(viewModel.dailyActiveCount())", "calendar")
            kpi(viewModel.kpiActive, "\(viewModel.activeThisWeek)", "clock.arrow.circlepath")
            kpi(viewModel.kpiAtRisk, "\(viewModel.atRiskCount)", "exclamationmark.triangle")
            kpi(viewModel.kpiAIToday, "\(viewModel.usedToday) / \(viewModel.aiLimit)", "bolt")
        }
    }

    private func kpi(_ label: String, _ value: String, _ symbol: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Image(systemName: symbol)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)
            Text(value)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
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

    // MARK: Storage

    /// K01's storage card.
    ///
    /// It shows a REAL figure when a provider can produce one, and otherwise says plainly that nothing
    /// has been measured and why. There is deliberately no estimated value, no percentage and no
    /// progress bar in the unavailable state: an empty bar next to "0%" would read as a measurement of
    /// zero, which is a different claim from "we cannot see this".
    private var storageCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: viewModel.isStorageMeasured ? "internaldrive" : "internaldrive.badge.questionmark")
                    .font(.sfSubhead)
                    .foregroundStyle(viewModel.isStorageMeasured ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
                Text(viewModel.storageLabel)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
                Spacer(minLength: Spacing.s2)
                Text(viewModel.storageValueTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(viewModel.isStorageMeasured ? ColorTokens.textPrimary : ColorTokens.textTertiary)
            }
            .accessibilityElement(children: .combine)

            if let fraction = viewModel.storageFraction {
                // A bar only when there is a real fraction behind it.
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(ColorTokens.outline)
                        Capsule()
                            .fill(fraction >= 1 ? ColorTokens.error : ColorTokens.primary)
                            .frame(width: geometry.size.width * min(1, max(0, fraction)))
                    }
                }
                .frame(height: Spacing.s2)
                .accessibilityHidden(true)
            } else if !viewModel.storageDetailTitle.isEmpty {
                Text(viewModel.storageDetailTitle)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Manage

    private var manageLinks: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.manageHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            NavigationLink {
                AdminUsersView(
                    store: container.adminDirectory,
                    audit: container.aiConfigurations,
                    actorId: container.session?.id ?? "",
                    actorName: container.session?.displayName ?? "",
                    recovery: container.adminRecovery,
                    auth: container.auth,
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.usersTitle, "person.3")
            }

            NavigationLink {
                AIAdminView(
                    store: container.aiConfigurations,
                    router: container.ai,
                    governor: container.ai.governor,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                manageRow(viewModel.aiTitle, "slider.horizontal.3")
            }

            NavigationLink {
                ModerationQueueView(
                    store: container.moderation,
                    audit: container.aiConfigurations,
                    actorName: container.session?.displayName ?? "",
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.moderationTitle, "exclamationmark.bubble")
            }

            NavigationLink {
                PaymentMonitorView(
                    store: container.adminPayments,
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.paymentTitle, "creditcard")
            }

            NavigationLink {
                AccountRecoveryView(
                    store: container.adminRecovery,
                    audit: container.aiConfigurations,
                    auth: container.auth,
                    actorName: container.session?.displayName ?? "",
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.recoveryTitle, "key.horizontal")
            }

            NavigationLink {
                SystemMonitorView(
                    health: container.systemHealth,
                    log: container.systemErrors,
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.systemTitle, "waveform.path.ecg")
            }

            NavigationLink {
                SecurityMonitorView(
                    store: container.securityEvents,
                    actorRole: container.session?.role ?? .student
                )
            } label: {
                manageRow(viewModel.securityTitle, "lock.shield")
            }

            NavigationLink {
                TaxonomyManageView(
                    store: container.taxonomy,
                    audit: container.aiConfigurations,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                manageRow(viewModel.taxonomyTitle, "tag")
            }

            NavigationLink {
                AuditLogView(audit: container.aiConfigurations)
            } label: {
                manageRow(viewModel.auditLogTitle, "list.bullet.rectangle")
            }

            NavigationLink {
                BroadcastComposerView(
                    store: container.broadcasts,
                    audit: container.aiConfigurations,
                    directory: container.adminDirectory,
                    actorName: container.session?.displayName ?? ""
                )
            } label: {
                manageRow(viewModel.broadcastTitle, "megaphone")
            }
        }
    }

    private func manageRow(_ title: String, _ symbol: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Spacing.s6, alignment: .leading)
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer(minLength: Spacing.s2)
            Image(systemName: "chevron.right")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
        }
        .frame(minHeight: Layout.minTouchTarget)
        .contentShape(.rect)
    }
}

// MARK: - Previews

#Preview("K01 Admin dashboard") {
    NavigationStack {
        AdminDashboardView(container: .previewing())
    }
}