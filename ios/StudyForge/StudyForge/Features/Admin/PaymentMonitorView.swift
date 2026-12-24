//
//  PaymentMonitorView.swift
//  StudyForge
//
//  F12 (K01) — the admin payment monitor: every recorded charge, its status, and the detail
//  behind one transaction.
//
//  WHERE THE DATA COMES FROM
//  -------------------------
//  The real `payments` collection, read through `AdminPaymentMonitorStore`. There is no seeded
//  sample on purpose: a payment screen showing invented charges would be worse than an empty
//  one, so a fresh platform shows the empty state and says so.
//
//  WHAT IS DELIBERATELY ABSENT
//  ---------------------------
//  No card number, no CVV, no gateway secret — the backend never writes them and the monitor
//  never asks for them. The most sensitive thing on screen is an opaque account id.
//

import SwiftUI

struct PaymentMonitorView: View {

    @State private var viewModel: PaymentMonitorViewModel

    /// The charge whose detail sheet is open, by id so the sheet reads the live row.
    @State private var selectedPaymentId: String?

    init(store: any AdminPaymentMonitorStore, actorRole: AppRole) {
        _viewModel = State(initialValue: PaymentMonitorViewModel(store: store, actorRole: actorRole))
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
            } else if viewModel.payments.isEmpty {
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
            ToolbarItem(placement: .primaryAction) { statusMenu }
        }
        .task { await viewModel.load() }
        .sheet(isPresented: isShowingDetail) {
            if let paymentId = selectedPaymentId {
                PaymentDetailSheet(viewModel: viewModel, paymentId: paymentId) {
                    selectedPaymentId = nil
                }
            }
        }
    }

    private var isShowingDetail: Binding<Bool> {
        Binding(
            get: { selectedPaymentId != nil },
            set: { if !$0 { selectedPaymentId = nil } }
        )
    }

    /// One control for the status filter, labelled with what it currently means.
    private var statusMenu: some View {
        Menu {
            Button(viewModel.allStatusesTitle) { viewModel.statusFilter = nil }
            ForEach(PaymentMonitorStatus.allCases) { status in
                Button(viewModel.statusTitle(status)) { viewModel.statusFilter = status }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
        }
        .accessibilityLabel("\(viewModel.statusFilterLabel): \(viewModel.statusMenuTitle())")
    }

    // MARK: List

    private var list: some View {
        List {
            summarySection

            Section {
                ForEach(viewModel.visiblePayments) { payment in
                    Button { selectedPaymentId = payment.id } label: { row(payment) }
                        .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// How many charges sit in each status, over the WHOLE set rather than the filtered view, so
    /// the summary keeps describing the platform while the admin narrows the list.
    @ViewBuilder
    private var summarySection: some View {
        let present = PaymentMonitorStatus.allCases.filter { viewModel.count(of: $0) > 0 }
        if !present.isEmpty {
            Section {
                ForEach(present) { status in
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: status.symbolName)
                            .font(.sfCaption)
                            .foregroundStyle(tint(status))
                            .accessibilityHidden(true)
                        Text(viewModel.statusTitle(status))
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                        Spacer(minLength: Spacing.s2)
                        Text("\(viewModel.count(of: status))")
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text(viewModel.pendingCountTitle())
                    .font(.sfCaption)
                    .foregroundStyle(viewModel.pendingCount > 0 ? ColorTokens.warningText : ColorTokens.textSecondary)
                    .textCase(nil)
            }
        }
    }

    private func row(_ payment: MonitoredPayment) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.amountTitle(payment))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text("\(viewModel.planTitle(payment)) · \(viewModel.termTitle(payment))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)

                Text("\(payment.uid) · \(viewModel.createdTitle(payment))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: Spacing.s2)

            Label(viewModel.statusTitle(payment.status), systemImage: payment.status.symbolName)
                .font(.sfCaption)
                .foregroundStyle(tint(payment.status))
                .padding(.horizontal, Spacing.s2)
                .padding(.vertical, Spacing.s1)
                .background(
                    (payment.status.isOpen ? ColorTokens.warning : ColorTokens.primaryContainer).opacity(0.15),
                    in: .capsule
                )
                .accessibilityLabel(viewModel.statusTitle(payment.status))
        }
        .padding(.vertical, Spacing.s2)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func tint(_ status: PaymentMonitorStatus) -> Color {
        switch status {
        case .pending: ColorTokens.warningText
        case .succeeded: ColorTokens.successText
        case .failed: ColorTokens.error
        case .refunded: ColorTokens.textTertiary
        }
    }

    // MARK: Empty states

    private var filteredEmptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.filteredEmptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.filteredEmptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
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

// MARK: - K01 detail

/// One charge in full.
///
/// Read-only, and deliberately so: the only money-moving action in the project is
/// `refundCharge`, a Cloud Function behind the admin custom claim. A control here would be a
/// second and weaker path to the same effect, and the money would move without the server
/// deciding it could.
struct PaymentDetailSheet: View {

    let viewModel: PaymentMonitorViewModel
    let paymentId: String
    let onClose: () -> Void

    /// Re-read from the loaded list, so a reload is reflected without reopening the sheet.
    private var payment: MonitoredPayment? {
        viewModel.payments.first { $0.id == paymentId }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let payment {
                    VStack(alignment: .leading, spacing: Spacing.s6) {
                        header(payment)
                        details(payment)
                    }
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                } else {
                    // The list reloaded while the sheet was open. A blank sheet reads as a bug,
                    // so it says what happened — the same shape as K03's "account gone".
                    Text(viewModel.goneTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Layout.screenMargin)
                }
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

    private func header(_ payment: MonitoredPayment) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.amountTitle(payment))
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Label(viewModel.statusTitle(payment.status), systemImage: payment.status.symbolName)
                .font(.sfCallout)
                .foregroundStyle(payment.status.isOpen ? ColorTokens.warningText : ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func details(_ payment: MonitoredPayment) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFDetailRow(row: DetailRow(id: "account", label: viewModel.accountLabel, value: payment.uid))
            SFDetailRow(row: DetailRow(id: "plan", label: viewModel.planLabel, value: viewModel.planTitle(payment)))
            SFDetailRow(row: DetailRow(id: "term", label: viewModel.termLabel, value: viewModel.termTitle(payment)))
            SFDetailRow(row: DetailRow(id: "amount", label: viewModel.amountLabel, value: viewModel.amountTitle(payment)))
            SFDetailRow(row: DetailRow(id: "charge", label: viewModel.chargeLabel, value: payment.tapChargeId))
            SFDetailRow(row: DetailRow(id: "created", label: viewModel.createdLabel, value: viewModel.createdTitle(payment)))
        }
    }
}

// MARK: - Previews

#Preview("K01 Payment monitoring") {
    NavigationStack {
        PaymentMonitorView(store: InMemoryAdminPaymentMonitorStore(), actorRole: .admin)
    }
}
