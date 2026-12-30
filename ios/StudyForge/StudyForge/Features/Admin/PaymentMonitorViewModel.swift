//
//  PaymentMonitorViewModel.swift
//  StudyForge
//
//  F12 (K01) — presentation logic for the admin payment monitor: every recorded charge, its
//  status, and the filters an admin triages with.
//
//  WHY THE COUNTS COME FROM THE LOADED SET
//  --------------------------------------
//  The status summary is derived from the same array the list renders, so the header and the
//  rows can never disagree — the failure mode of a second query or a cached counter.
//
//  READ-ONLY, BY DESIGN
//  --------------------
//  Nothing here moves money or changes a charge. The only such action in the project is
//  `refundCharge`, a Cloud Function behind the admin claim; duplicating it here would be a
//  second, weaker path to the same effect.
//

import Foundation

@MainActor
@Observable
final class PaymentMonitorViewModel {

    // MARK: Bound state

    var query = ""

    /// The status filter. `nil` means every status, including refunds.
    var statusFilter: PaymentMonitorStatus?

    // MARK: Derived state

    private(set) var state: LoadState<[MonitoredPayment]> = .idle
    private(set) var error: AppError?

    private let store: any AdminPaymentMonitorStore

    /// The signed-in admin's role.
    ///
    /// The AUTHORITY for reading every charge is the server: `firestore.rules` permits the
    /// `payments` read for an admin only, from a custom claim the client cannot set. This is the
    /// client's own refusal, so the screen never presents data the server would not have given it.
    let actorRole: AppRole

    init(store: any AdminPaymentMonitorStore, actorRole: AppRole) {
        self.store = store
        self.actorRole = actorRole
    }

    // MARK: Derived

    var payments: [MonitoredPayment] { state.value ?? [] }
    var isLoading: Bool { state.isLoading }
    var canMonitor: Bool { actorRole == .admin }

    /// The charges the current search and filter leave visible, newest first.
    ///
    /// Matches the account, the plan, the term, the charge reference and the status, because an
    /// admin chasing one charge may have any of them to hand — the same rule the roster applies.
    var visiblePayments: [MonitoredPayment] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return payments.filter { payment in
            let matchesStatus = statusFilter == nil || payment.status == statusFilter
            let matchesQuery = needle.isEmpty
                || payment.uid.lowercased().contains(needle)
                || payment.planRaw.lowercased().contains(needle)
                || payment.termRaw.lowercased().contains(needle)
                || payment.tapChargeId.lowercased().contains(needle)
                || payment.status.rawValue.contains(needle)
            return matchesStatus && matchesQuery
        }
    }

    /// True when there are charges but the search or filter hid them all — a different fact from
    /// an empty platform, and the one that needs a way out of it.
    var isFilteredEmpty: Bool { !payments.isEmpty && visiblePayments.isEmpty }

    var hasActiveFilters: Bool {
        statusFilter != nil
            || !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Resets the search and the filter.
    func clearFilters() {
        query = ""
        statusFilter = nil
    }

    /// How many charges sit in one status, over the WHOLE loaded set rather than the filtered
    /// view, so the summary keeps describing the platform while the admin narrows the list.
    func count(of status: PaymentMonitorStatus) -> Int {
        payments.filter { $0.status == status }.count
    }

    /// Charges still in flight — the only state that changes on its own, and therefore the one
    /// worth drawing an admin's eye to.
    var pendingCount: Int { count(of: .pending) }

    /// Counts in the existing 30-day payment window, ordered by the stored status vocabulary.
    var chartData: [(label: String, count: Int)] {
        let since = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .distantPast
        return Self.chartData(payments: payments, since: since)
    }

    static func chartData(
        payments: [MonitoredPayment],
        since: Date
    ) -> [(label: String, count: Int)] {
        let recent = payments.filter { $0.createdAt >= since }
        return PaymentMonitorStatus.allCases.compactMap { status in
            let count = recent.filter { $0.status == status }.count
            guard count > 0 else { return nil }
            return (label: AdminCopy.paymentStatus(status), count: count)
        }
    }

    var chartAccessibilitySummary: String {
        AdminCopy.paymentChartAccessibility(
            chartData.map { "\($0.label) \($0.count)" }.joined(separator: ", ")
        )
    }

    // MARK: Copy

    var title: String { AdminCopy.paymentMonitorTitle }
    var searchPlaceholder: String { AdminCopy.paymentMonitorSearchPlaceholder }
    var emptyTitle: String { AdminCopy.paymentMonitorEmptyTitle }
    var emptyBody: String { AdminCopy.paymentMonitorEmptyBody }
    var filteredEmptyTitle: String { AdminCopy.paymentMonitorFilteredEmptyTitle }
    var filteredEmptyBody: String { AdminCopy.paymentMonitorFilteredEmptyBody }
    var clearFiltersTitle: String { AdminCopy.paymentMonitorClearFilters }
    var statusFilterLabel: String { AdminCopy.paymentMonitorStatusFilter }
    var allStatusesTitle: String { AdminCopy.paymentMonitorAllStatuses }
    var detailTitle: String { AdminCopy.paymentMonitorDetailTitle }
    var accountLabel: String { AdminCopy.paymentMonitorAccountLabel }
    var planLabel: String { AdminCopy.paymentMonitorPlanLabel }
    var termLabel: String { AdminCopy.paymentMonitorTermLabel }
    var amountLabel: String { AdminCopy.paymentMonitorAmountLabel }
    var chargeLabel: String { AdminCopy.paymentMonitorChargeLabel }
    var createdLabel: String { AdminCopy.paymentMonitorCreatedLabel }
    var notAuthorizedTitle: String { AdminCopy.paymentMonitorNotAuthorized }
    var goneTitle: String { AdminCopy.paymentMonitorGone }

    func statusTitle(_ status: PaymentMonitorStatus) -> String { AdminCopy.paymentStatus(status) }

    func statusMenuTitle() -> String {
        statusFilter.map { AdminCopy.paymentStatus($0) } ?? allStatusesTitle
    }

    /// The pending-charge headline, from the count so it reads correctly for one or several.
    func pendingCountTitle() -> String { AdminCopy.paymentMonitorPendingCount(pendingCount) }

    /// The plan as a known tier's name, or the stored value verbatim when this build does not
    /// recognise it — never a guess at a tier the charge does not hold.
    func planTitle(_ payment: MonitoredPayment) -> String {
        payment.plan?.displayName
            ?? (payment.planRaw.isEmpty ? AdminCopy.paymentMonitorUnknown : payment.planRaw)
    }

    func termTitle(_ payment: MonitoredPayment) -> String {
        switch payment.term {
        case .monthly: AdminCopy.paymentTermMonthly
        case .annual: AdminCopy.paymentTermAnnual
        case .none: payment.termRaw.isEmpty ? AdminCopy.paymentMonitorUnknown : payment.termRaw
        }
    }

    /// The charge total, formatted by the ONE money formatter the receipts already use, so the
    /// monitor and a student's receipt can never render the same amount differently.
    func amountTitle(_ payment: MonitoredPayment) -> String {
        MoneyText.price(payment.amountFils)
    }

    func createdTitle(_ payment: MonitoredPayment) -> String {
        payment.createdAt.formatted(date: .abbreviated, time: .shortened)
    }

    // MARK: Loading

    func load() async {
        guard canMonitor else {
            // Refused BEFORE any read, so a non-admin never sees a queue they cannot have.
            state = .failed(.notPermitted)
            error = .notPermitted
            return
        }

        state = .loading
        error = nil
        do {
            let payments = try await store.payments()
            state = payments.isEmpty ? .empty : .loaded(payments)
        } catch {
            let appError = AppError.from(error)
            state = .failed(appError)
            // Set BOTH: the screen renders `error`, and a read that FAILED must say so rather
            // than fall through to the "no payments" empty state, which is a different fact.
            self.error = appError
        }
    }
}
