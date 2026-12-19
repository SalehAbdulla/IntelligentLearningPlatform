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

import SwiftUI

// Accessibility: the reason filter is labelled, each report row reads as one element, and each decision
// announces its outcome as a hint.

struct ModerationQueueView: View {

    @State private var viewModel: ModerationQueueViewModel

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
            } else if viewModel.isFilteredEmpty {
                filteredEmptyState
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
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

    @ViewBuilder
    private var list: some View {
        List {
            // Outstanding audit records, so the work stays discoverable after the sheet is closed. The
            // report itself remains in the list below, because `visibleReports` keeps a report with a
            // pending recovery visible even though it is decided.
            if viewModel.pendingAuditRecoveryCount > 0 {
                Section {
                    Label(
                        viewModel.auditRecoveryQueueNoticeTitle(),
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.warningText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }

            Section {
                ForEach(viewModel.visibleReports) { report in
                    Button { selectedReportId = report.id } label: { row(report) }
                        .buttonStyle(.plain)
                }
            } header: {
                Text(viewModel.openCountTitle())
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .textCase(nil)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private func row(_ report: ContentReport) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(report.contentTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                Text(report.contentPreview)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(2)

                Text("\(viewModel.reporterTitle(report)) · \(viewModel.ageTitle(report))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            Spacer(minLength: Spacing.s2)

            VStack(alignment: .trailing, spacing: Spacing.s1) {
                pill(viewModel.reasonTitle(report), systemImage: "flag.fill", tinted: true)
                if !report.isPending {
                    pill(viewModel.statusTitle(report), systemImage: statusSymbol(report.status), tinted: false)
                }
            }
        }
        .padding(.vertical, Spacing.s2)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func statusSymbol(_ status: ReportStatus) -> String {
        switch status {
        case .pending:   "clock.fill"
        case .approved:  "checkmark.circle.fill"
        case .removed:   "trash.fill"
        case .escalated: "arrow.up.circle.fill"
        }
    }

    private func pill(_ text: String, systemImage: String, tinted: Bool) -> some View {
        Label(text, systemImage: systemImage)
            .font(.sfCaption)
            .foregroundStyle(tinted ? ColorTokens.accentText : ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s2)
            .padding(.vertical, Spacing.s1)
            .background(
                tinted ? ColorTokens.accent.opacity(0.15) : ColorTokens.primaryContainer,
                in: .capsule
            )
            .accessibilityLabel(text)
    }

    private var emptyState: some View {
        message(title: viewModel.emptyTitle, body: viewModel.emptyBody)
    }

    private var filteredEmptyState: some View {
        message(title: viewModel.filteredEmptyTitle, body: viewModel.filteredEmptyBody)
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
            .background(ColorTokens.surface)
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

