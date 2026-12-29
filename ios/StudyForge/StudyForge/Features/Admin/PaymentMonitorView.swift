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

import Charts
import Foundation
import SwiftUI

/// One bar in the payment chart: a status and how many of the last 30 days' charges it holds.
private struct PaymentChartItem: Identifiable {
    let status: PaymentMonitorStatus
    let count: Int
    var id: String { status.rawValue }
}

/// The payment screen's segmented filter: All / Failed / Needs check.
///
/// "Needs check" is the in-flight state (`pending`) — the only one that changes on its own. This is a
/// view-level mapping onto `PaymentMonitorViewModel.statusFilter`, so the model is untouched.
private enum PaymentCheckFilter: Hashable, CaseIterable {
    case all
    case failed
    case needsCheck

    var title: String {
        switch self {
        case .all:        AdminCopy.paymentFilterAll
        case .failed:     AdminCopy.paymentFilterFailed
        case .needsCheck: AdminCopy.paymentFilterNeedsCheck
        }
    }

    var status: PaymentMonitorStatus? {
        switch self {
        case .all:        nil
        case .failed:     .failed
        case .needsCheck: .pending
        }
    }
}

struct PaymentMonitorView: View {

    @State private var viewModel: PaymentMonitorViewModel

    /// Which tab is showing. Held here, not in the view model, because it is presentation state.
    @State private var checkFilter: PaymentCheckFilter = .all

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
            } else {
                list
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query, prompt: Text(viewModel.searchPlaceholder))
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

    // MARK: List

    private var list: some View {
        // The `List` is the root again. The tall summary header (stat tiles + segmented filter) is
        // its FIRST ROW rather than a sibling above it in a `VStack` — the shape that left the F09
        // group board with nothing to draw. Pinned with `safeAreaInset` it would eat the screen, so
        // it scrolls with the content instead.
        List {
            header
                .padding(Layout.screenMargin)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

            chartCard
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(
                    top: Spacing.s2,
                    leading: Layout.screenMargin,
                    bottom: Spacing.s2,
                    trailing: Layout.screenMargin
                ))

            if viewModel.visiblePayments.isEmpty {
                filteredEmptyState
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            } else {
                ForEach(viewModel.visiblePayments) { payment in
                    Button { selectedPaymentId = payment.id } label: { row(payment) }
                        .buttonStyle(.plain)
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

            // Lets the last charge scroll fully clear of the floating tab bar.
            AdminBottomClearance()
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    /// The three summary tiles and the segmented filter, above the list.
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(spacing: Spacing.s3) {
                AdminStatTile(
                    value: "\(viewModel.count(of: .succeeded))",
                    label: viewModel.statusTitle(.succeeded),
                    systemImage: "checkmark.circle.fill"
                )
                AdminStatTile(
                    value: "\(viewModel.count(of: .failed))",
                    label: viewModel.statusTitle(.failed),
                    systemImage: "xmark.octagon.fill"
                )
                AdminStatTile(
                    value: "\(viewModel.count(of: .refunded))",
                    label: viewModel.statusTitle(.refunded),
                    systemImage: "arrow.uturn.backward.circle.fill"
                )
            }

            AdminFilterSegmented(
                selection: Binding(
                    get: { checkFilter },
                    set: { checkFilter = $0; viewModel.statusFilter = $0.status }
                ),
                options: PaymentCheckFilter.allCases,
                title: { $0.title }
            )
        }
    }

    private func row(_ payment: MonitoredPayment) -> some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(alignment: .top, spacing: Spacing.s2) {
                    Text(viewModel.amountTitle(payment))
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Spacer(minLength: Spacing.s2)

                    AdminChip(
                        text: viewModel.statusTitle(payment.status),
                        tint: tint(payment.status),
                        systemImage: payment.status.symbolName
                    )
                }

                Text("\(viewModel.planTitle(payment)) · \(viewModel.termTitle(payment))")
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(payment.uid) · \(viewModel.createdTitle(payment))")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .lineLimit(1)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// The status chip's colour: green for a succeeded charge, red for a failure, amber for the
    /// in-flight "needs check", blue for a refund (the one informational state).
    private func tint(_ status: PaymentMonitorStatus) -> Color {
        switch status {
        case .pending:   ColorTokens.warningText
        case .succeeded: ColorTokens.successText
        case .failed:    ColorTokens.error
        case .refunded:  ColorTokens.onPrimaryContainer
        }
    }

    // MARK: Chart

    /// The charges recorded in the last 30 days, grouped by status. Derived from the set the monitor
    /// already loaded, so the chart needs no query of its own.
    private var chartItems: [PaymentChartItem] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .distantPast
        let recent = viewModel.payments.filter { $0.createdAt >= cutoff }
        return PaymentMonitorStatus.allCases.compactMap { status in
            let count = recent.filter { $0.status == status }.count
            return count > 0 ? PaymentChartItem(status: status, count: count) : nil
        }
    }

    private var chartCard: some View {
        AdminCard {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(AdminCopy.paymentChartTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if chartItems.isEmpty {
                    Text(AdminCopy.paymentChartEmpty)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Chart(chartItems) { item in
                        BarMark(
                            x: .value("Status", viewModel.statusTitle(item.status)),
                            y: .value("Charges", item.count)
                        )
                        .foregroundStyle(tint(item.status))
                    }
                    .frame(height: AdminMetrics.chartHeight)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(AdminCopy.paymentChartAccessibility(
                        chartItems
                            .map { "\(viewModel.statusTitle($0.status)) \($0.count)" }
                            .joined(separator: ", ")
                    ))
                }
            }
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
