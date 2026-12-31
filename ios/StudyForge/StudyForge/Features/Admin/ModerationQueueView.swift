//
//  ModerationQueueView.swift
//  StudyForge
//
//  K04: `112_Admin_Moderation_Queue_{M4}` (docs/03 section K, P0) and the decision panel that makes K05
//  (`113_Admin_FlaggedReports_{M4}`) a real screen rather than a table.
//
//  WHY THE DECISION IS A SHEET THAT RE-READS
//  ----------------------------------------
//  A decision rewrites the report and writes an audit line; a detail view holding the copy it opened
//  with would keep showing "Pending" after the decision landed. It re-reads by id, exactly as the
//  account detail does, so the sheet shows what was stored.
//

import Foundation
import SwiftUI

// Accessibility: the reason filter is labelled, each report row reads as one element, and each decision
// announces its outcome as a hint.

/// The queue's segmented filter: Pending / Resolved / Escalated.
///
/// A VIEW-LEVEL narrowing of the already-loaded reports. It deliberately does not touch the view
/// model: `ModerationQueueViewModel` still owns the reason filter and the decision lifecycle, and
/// this only decides which cards the queue draws.
private enum ModerationStatusFilter: Hashable, CaseIterable {
    case pending
    case resolved
    case escalated

    var title: String {
        switch self {
        case .pending:   AdminCopy.moderationFilterPending
        case .resolved:  AdminCopy.moderationFilterResolved
        case .escalated: AdminCopy.moderationFilterEscalated
        }
    }

    /// Whether a report belongs under this tab. "Resolved" is any decision that is not an escalation.
    func matches(_ report: ContentReport) -> Bool {
        switch self {
        case .pending:   report.isPending
        case .resolved:  report.status == .approved || report.status == .removed
        case .escalated: report.status == .escalated
        }
    }
}

struct ModerationQueueView: View {

    @State private var viewModel: ModerationQueueViewModel

    /// Which tab is showing. Held here, not in the view model, because it is presentation state.
    @State private var statusFilter: ModerationStatusFilter = .pending

    /// The report whose detail sheet is open, by id so the sheet always reads the live row.
    @State private var selectedReportId: String?

    init(store: any ModerationStore, audit: any AIConfigurationStore, actorName: String, actorRole: AppRole) {
        _viewModel = State(initialValue: ModerationQueueViewModel(
            store: store,
            audit: audit,
            actorName: actorName,
            actorRole: actorRole
        ))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if viewModel.reports.isEmpty {
                emptyState
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { filterMenu }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: isShowingDetail) {
            if let reportId = selectedReportId {
                ModerationReportDetailSheet(viewModel: viewModel, reportId: reportId) {
                    selectedReportId = nil
                }
            }
        }
    }

    private var isShowingDetail: Binding<Bool> {
        Binding(
            get: { selectedReportId != nil },
            set: { if !$0 { selectedReportId = nil } }
        )
    }

    private var filterMenu: some View {
        Menu {
            Button(viewModel.allReasonsTitle) { viewModel.reasonFilter = nil }
            ForEach(ReportReason.allCases, id: \.self) { reason in
                Button(reason.title) { viewModel.reasonFilter = reason }
            }
            Divider()
            Toggle(viewModel.showDecidedTitle, isOn: $viewModel.showsDecided)
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel(viewModel.allReasonsTitle)
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                countTile

                AdminFilterSegmented(
                    selection: $statusFilter,
                    options: ModerationStatusFilter.allCases,
                    title: { $0.title }
                )

                // Outstanding audit records, so the work stays discoverable after the sheet is
                // closed. A decided report with a pending recovery stays visible below, because the
                // filter always keeps it — the same exception `visibleReports` makes.
                if viewModel.pendingAuditRecoveryCount > 0 {
                    auditRecoveryNotice
                }

                if filteredReports.isEmpty {
                    message(title: viewModel.filteredEmptyTitle, body: viewModel.filteredEmptyBody)
                } else {
                    ForEach(filteredReports) { report in
                        Button { selectedReportId = report.id } label: { reportCard(report) }
                            .buttonStyle(.plain)
                    }
                }

                // Lets the last card scroll fully clear of the floating tab bar.
                AdminBottomClearance()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The reports the current tab and reason filter leave visible.
    ///
    /// Reads the model's full load rather than `visibleReports`, because `visibleReports` hides
    /// decided reports unless `showsDecided` is on, and the tabs need to reach them. A report with a
    /// pending audit recovery is always kept, so the one-tap retry in its sheet stays reachable.
    private var filteredReports: [ContentReport] {
        viewModel.reports.filter { report in
            if viewModel.hasPendingAuditRecovery(report.id) { return true }
            guard statusFilter.matches(report) else { return false }
            return viewModel.reasonFilter == nil || report.reason == viewModel.reasonFilter
        }
    }

    /// The queue's count tile: how many reports still need a decision, and how long the oldest has waited.
    private var countTile: some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(AdminCopy.moderationAwaitingReview(viewModel.openCount))
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let oldest = oldestPendingAgeTitle {
                    Text(AdminCopy.moderationOldestIs(oldest))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The age of the oldest still-pending report, or `nil` when none are pending.
    private var oldestPendingAgeTitle: String? {
        let oldest = viewModel.reports
            .filter(\.isPending)
            .max { $0.ageDays(now: .now) < $1.ageDays(now: .now) }
        return oldest.map { viewModel.ageTitle($0) }
    }

    private var auditRecoveryNotice: some View {
        Label(viewModel.auditRecoveryQueueNoticeTitle(), systemImage: "exclamationmark.triangle.fill")
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.warningText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.warning.opacity(0.15), in: .rect(cornerRadius: Radius.l))
            .accessibilityElement(children: .combine)
    }

    private func reportCard(_ report: ContentReport) -> some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s2) {
                    Text(report.contentTitle)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: Spacing.s2)

                    AdminChip(
                        text: viewModel.reasonTitle(report),
                        tint: ColorTokens.warningText,
                        systemImage: "flag.fill"
                    )
                }

                Text(report.contentPreview)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                    Text("\(viewModel.reporterTitle(report)) · \(viewModel.ageTitle(report))")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: Spacing.s2)

                    if !report.isPending {
                        AdminChip(text: viewModel.statusTitle(report), tint: statusTint(report))
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The status chip's colour: green for a decision that kept the content, red for a removal,
    /// amber for an escalation, blue for anything still pending.
    private func statusTint(_ report: ContentReport) -> Color {
        switch report.status {
        case .pending:   ColorTokens.secondaryText
        case .approved:  ColorTokens.successText
        case .removed:   ColorTokens.error
        case .escalated: ColorTokens.warningText
        }
    }

    private var emptyState: some View {
        message(title: viewModel.emptyTitle, body: viewModel.emptyBody)
    }

    private func message(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(body)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - K04/K05 detail and decision

/// One report's detail, with the decision panel K05 requires.
///
/// Takes the LIST's view model rather than its own, so the decision is applied to the same loaded queue
/// the list is showing, exactly as the account detail does.
struct ModerationReportDetailSheet: View {

    let viewModel: ModerationQueueViewModel
    let reportId: String
    let onClose: () -> Void

    /// The admin's reason. Held here, not in the model, so switching reports starts clean.
    @State private var reason = ""

    /// Re-read by id, so a recorded decision is reflected without reopening the sheet.
    private var report: ContentReport? { viewModel.report(id: reportId) }


    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    // Shown whether or not the report itself could be read: the outstanding append is
                    // about the AUDIT record, and hiding it behind a queue read failure would lose the
                    // one route back to the retry.
                    if viewModel.hasPendingAuditRecovery(reportId) {
                        auditRecoveryPanel
                    }

                    if let report {
                        contentSection(report)
                        metaSection(report)
                        feedback
                        decisionSection(report)
                    } else {
                        // The report was decided and the queue reloaded while the sheet was open. A blank
                        // sheet with no explanation reads as a bug, so it says what happened — the same
                        // shape as K03's "account gone" sentence.
                        Text(viewModel.reportGoneTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(viewModel.detailTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { onClose() }
                }
            }
        }
    }

    private func contentSection(_ report: ContentReport) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.kindTitle(report))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
            Text(report.contentTitle)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(report.contentPreview)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !report.note.isEmpty {
                Text(report.note)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metaSection(_ report: ContentReport) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFDetailRow(row: DetailRow(
                id: "reporter", label: viewModel.reporterLabel, value: report.reporterName))
            SFDetailRow(row: DetailRow(
                id: "reason", label: viewModel.reasonLabel, value: viewModel.reasonTitle(report)))
            SFDetailRow(row: DetailRow(
                id: "status", label: viewModel.statusLabel, value: viewModel.statusTitle(report)))
            SFDetailRow(row: DetailRow(
                id: "age", label: viewModel.ageLabel, value: viewModel.ageTitle(report)))
            if let decision = report.decisionReason, !decision.isEmpty {
                SFDetailRow(row: DetailRow(
                    id: "decision", label: viewModel.decisionLabel, value: decision))
            }
        }
    }


    /// The result of the last attempt, shown IN the sheet rather than behind it.
    ///
    /// A failed write sets `viewModel.error`, which the LIST also renders — but the list sits behind
    /// this sheet, so without this the one failure the admin must see would be hidden by the very screen
    /// they are working in. `validationMessage` is the refusal the model can raise instead of a write
    /// (today, "not an administrator"), and it has the same problem.
    @ViewBuilder
    private var feedback: some View {
        if let error = viewModel.error {
            SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
        }
        if let validationMessage = viewModel.validationMessage {
            Label(validationMessage, systemImage: "lock.fill")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.warningText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
        }
    }

    /// The applied-but-unrecorded panel.
    ///
    /// It appears ONLY while this report has a pending audit recovery, and it REPLACES the generic error
    /// affordance for that state: the decision DID land, so a "Try again" that re-ran anything would
    /// misdescribe what happened. The single action here appends the missing record and nothing else, and
    /// it stays available when that append fails.
    private var auditRecoveryPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Label(viewModel.auditRecoveryMessage, systemImage: "exclamationmark.triangle.fill")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.warningText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)

            if viewModel.auditRecoveryError != nil {
                Text(viewModel.auditRecoveryFailedTitle)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                Task { await viewModel.retryAuditRecording(for: reportId) }
            } label: {
                HStack(spacing: Spacing.s2) {
                    if viewModel.isRecovering(reportId) {
                        ProgressView()
                        Text(viewModel.processingTitle)
                    } else {
                        Text(viewModel.auditRecoveryRetryTitle)
                    }
                }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isRecovering(reportId))
            .accessibilityHint(viewModel.auditRecoveryMessage)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.warning.opacity(0.15), in: .rect(cornerRadius: Radius.l))
    }

    @ViewBuilder
    private func decisionSection(_ report: ContentReport) -> some View {
        if report.isPending {
            // The controls are offered only to an administrator. This is the affordance, not the guard:
            // `ModerationQueueViewModel.decide` refuses the write for anyone else, and the authority is
            // the server rule on `reports/{id}`. Hiding them keeps the screen honest about who may act.
            if viewModel.canModerate {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(viewModel.decideHeading)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)

                    // A decision for this report is in flight. The controls are held so a double-tap
                    // cannot start a second one, and the spinner says why they are inert rather than
                    // leaving them looking merely broken.
                    if viewModel.isProcessing(report.id) {
                        HStack(spacing: Spacing.s2) {
                            ProgressView()
                            Text(viewModel.processingTitle)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                        .accessibilityElement(children: .combine)
                    }

                    SFTextField(
                        label: viewModel.reasonLabel,
                        text: $reason,
                        placeholder: viewModel.reasonPlaceholder,
                        error: viewModel.reasonError,
                        autocapitalization: .sentences,
                        autocorrectionDisabled: false
                    )

                    ForEach(ModerationDecision.allCases) { decision in
                        decisionButton(decision, report: report)
                    }
                }
                // The whole panel, not just the buttons: the field is part of the action, so it must
                // not be editable while the decision it belongs to is being recorded.
                .disabled(viewModel.isProcessing(report.id))
            } else {
                Label(viewModel.notAuthorizedTitle, systemImage: "lock.fill")
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
            }
        } else {
            Label(viewModel.statusTitle(report), systemImage: "checkmark.seal")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.successText)
                .accessibilityElement(children: .combine)
        }
    }

    private func decisionButton(_ decision: ModerationDecision, report: ContentReport) -> some View {
        Button(role: decision.isDestructive ? .destructive : nil) {
            viewModel.clearActionFeedback()
            Task {
                let didRecord = await viewModel.decide(decision, for: report, reason: reason)
                if didRecord { onClose() }
            }
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(decision.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(decision.isDestructive ? ColorTokens.error : ColorTokens.primary)
                Text(decision.body)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        }
        .buttonStyle(.plain)
        .accessibilityHint(decision.body)
    }
}

// MARK: - Previews

#Preview("K04 Moderation queue") {
    NavigationStack {
        ModerationQueueView(
            store: InMemoryModerationStore(seededWith: ContentReport.samples),
            audit: InMemoryAIConfigurationStore(auditLog: AuditEntry.samples),
            actorName: "Shahad Ashoor",
            actorRole: .admin
        )
    }
}

