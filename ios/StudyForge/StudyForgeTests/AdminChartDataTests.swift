//
//  AdminChartDataTests.swift
//  StudyForgeTests
//
//  Checks that admin charts use only values from their already-loaded records.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Admin chart data")
struct AdminChartDataTests {

    @Test("Payment status chart data counts recent recorded charges")
    func paymentCountsByStatus() {
        let since = Date(timeIntervalSince1970: 1_000)
        let payments = [
            payment(id: "p1", status: .succeeded, createdAt: since),
            payment(id: "p2", status: .succeeded, createdAt: since.addingTimeInterval(1)),
            payment(id: "p3", status: .failed, createdAt: since.addingTimeInterval(2)),
            payment(id: "old", status: .pending, createdAt: since.addingTimeInterval(-1))
        ]

        let data = PaymentMonitorViewModel.chartData(payments: payments, since: since)

        #expect(data.map(\.label) == [
            AdminCopy.paymentStatus(.succeeded),
            AdminCopy.paymentStatus(.failed)
        ])
        #expect(data.map(\.count) == [2, 1])
    }

    @Test("Payment status chart data is empty when there are no recent charges")
    func emptyPaymentChartData() {
        let data = PaymentMonitorViewModel.chartData(payments: [], since: .now)
        #expect(data.isEmpty)
    }

    @Test("System error chart data groups recorded entries by sorted source")
    func errorsGroupedBySource() {
        let date = Date(timeIntervalSince1970: 1_000)
        let entries = [
            error(id: "1", source: "zeta", date: date),
            error(id: "2", source: "alpha", date: date),
            error(id: "3", source: "zeta", date: date)
        ]

        let data = SystemMonitorViewModel.chartData(entries: entries)

        #expect(data.map(\.label) == ["alpha", "zeta"])
        #expect(data.map(\.count) == [1, 2])
    }

    @Test("System error chart data is empty when no errors were recorded")
    func emptySystemChartData() {
        #expect(SystemMonitorViewModel.chartData(entries: []).isEmpty)
    }

    private func payment(
        id: String,
        status: PaymentMonitorStatus,
        createdAt: Date
    ) -> MonitoredPayment {
        MonitoredPayment(
            id: id,
            uid: "user",
            planRaw: "plus",
            termRaw: "monthly",
            amountFils: 1_000,
            currency: "SAR",
            status: status,
            tapChargeId: id,
            createdAt: createdAt
        )
    }

    private func error(id: String, source: String, date: Date) -> SystemErrorEntry {
        SystemErrorEntry(
            id: id,
            source: source,
            code: "error",
            reference: nil,
            occurredAt: date
        )
    }
}
