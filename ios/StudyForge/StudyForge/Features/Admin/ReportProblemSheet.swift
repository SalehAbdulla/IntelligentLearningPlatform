//
//  ReportProblemSheet.swift
//  StudyForge
//
//  F12: the sheet a student opens from Profile to tell the admins about a problem. The report lands in
//  the admin's moderation queue.
//

import SwiftUI

struct ReportProblemSheet: View {

    @State private var viewModel: ReportProblemViewModel
    @Environment(\.dismiss) private var dismiss

    /// The default submitter writes to Firestore. It is created fresh here and holds no state, and it
    /// only reaches Firestore when a report is actually sent, so a preview or test can pass an in-memory
    /// one instead.
    init(
        reporterUid: String,
        reporterName: String,
        submitter: any ProblemReportSubmitting = FirestoreProblemReportSubmitter()
    ) {
        _viewModel = State(initialValue: ReportProblemViewModel(
            reporterUid: reporterUid,
            reporterName: reporterName,
            submitter: submitter
        ))
    }

    var body: some View {
        NavigationStack {
            content
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).background { ColorTokens.surface.ignoresSafeArea() }
                .navigationTitle(ReportProblemCopy.sheetTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(ReportProblemCopy.close) { dismiss() }
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .sent:
            sentState
        case .sending:
            VStack(spacing: Spacing.s3) {
                ProgressView()
                Text(ReportProblemCopy.sending)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)
        case .editing, .failed:
            editor
        }
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(ReportProblemCopy.prompt)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            TextEditor(text: $viewModel.text)
                .scrollContentBackground(.hidden)
                .foregroundStyle(ColorTokens.textPrimary)
                .padding(Spacing.s3)
                .frame(minHeight: 160, maxHeight: 260)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                .accessibilityLabel(ReportProblemCopy.fieldLabel)
                .onChange(of: viewModel.text) { _, _ in viewModel.clampText() }

            Text(ReportProblemCopy.counter(used: viewModel.characterCount, limit: ReportProblemViewModel.maxLength))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            if viewModel.phase == .failed {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(ReportProblemCopy.failedTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.error)
                    Text(ReportProblemCopy.failedBody)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }

            Button {
                Task { await viewModel.submit() }
            } label: {
                Text(ReportProblemCopy.submit)
                    .font(.sfBodyEmph)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(ColorTokens.primary)
            .disabled(!viewModel.canSubmit)
        }
    }

    private var sentState: some View {
        VStack(spacing: Spacing.s4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.sfTitleM)
                .imageScale(.large)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)
            Text(ReportProblemCopy.sentTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(ReportProblemCopy.sentBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(ReportProblemCopy.done) { dismiss() }
                .buttonStyle(.borderedProminent)
                .tint(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Report a problem") {
    ReportProblemSheet(
        reporterUid: "preview-uid",
        reporterName: "Sara Ali",
        submitter: InMemoryProblemReportSubmitter()
    )
}
