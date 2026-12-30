//
//  ProgressStarsCardTests.swift
//  StudyForgeTests
//
//  F13 — the stars card on the progress dashboard: the three figures it reports, where each comes
//  from, and the "Sample" label that says when they are invented.
//
//  The card is a View, so what is asserted here is its MODEL: the numbers, computed once from the
//  same rule the stars screen reads, which is why `StarRewardsTests` owns the rule and this suite owns
//  the reporting.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress stars card (F13)")
struct ProgressStarsCardTests {

    /// Mid-month, so "this month" is unambiguous and a window cannot straddle a boundary.
    private var now: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar.date(from: DateComponents(year: 2027, month: 1, day: 20))!
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    /// An item worth 25 stars from five paid raters, closed by `ended`.
    private func item(_ key: String, ended: Date?, publishedAt: Date? = nil) -> RewardItem {
        RewardItem(
            key: key,
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: (0..<5).map { .init(raterUID: "\(key)-r\($0)", stars: 5, raterPlan: .plus) },
            competitionEndedAt: ended,
            publishedAt: publishedAt
        )
    }

    @Test("An empty account shows zeroes, and nothing is labelled a sample")
    func emptyAccount() {
        let model = ProgressStarsCardModel(items: [], coupons: [], at: now, calendar: calendar)

        #expect(model.balance == 0)
        #expect(model.earnedThisMonth == 0)
        #expect(model.pending == 0)
        #expect(model.isSample == false)
        #expect(model.balanceValue == "0")
    }

    @Test("The balance is what was earned minus what used coupons spent")
    func balanceIsEarnedMinusSpent() {
        // Two closed contributions, 25 each.
        let items = [
            item("a", ended: now.addingTimeInterval(-8 * 86_400)),
            item("b", ended: now.addingTimeInterval(-9 * 86_400)),
        ]
        var spentCoupon = RewardCoupon(tier: .plus, issuedAt: now.addingTimeInterval(-30 * 86_400))
        spentCoupon.usedAt = now

        let model = ProgressStarsCardModel(
            items: items, coupons: [spentCoupon], at: now, calendar: calendar
        )

        #expect(model.earned == 50)
        #expect(model.spent == 50, "the used Plus coupon consumed its 50")
        #expect(model.balance == 0)
    }

    @Test("Earned this month counts what CLOSED this month, and leaves the rest out")
    func earnedThisMonth() {
        let items = [
            // Window closed nine days ago: this month.
            item("this-month", ended: now.addingTimeInterval(-16 * 86_400)),
            // Window closes in five days: still pending, so nothing is earned yet.
            item("pending", ended: now.addingTimeInterval(-2 * 86_400)),
            // Window closed two months ago: earned, but not THIS month.
            item("older", ended: now.addingTimeInterval(-70 * 86_400)),
        ]

        let model = ProgressStarsCardModel(items: items, coupons: [], at: now, calendar: calendar)

        #expect(model.earned == 50, "the pending one is not counted at all")
        #expect(model.earnedThisMonth == 25)
        #expect(model.pending == 1)
    }

    @Test("A published quiz with no competition is placed in the month it was published")
    func publishedItemsUseTheirPublicationDate() {
        let items = [
            item("published-now", ended: nil, publishedAt: now.addingTimeInterval(-86_400)),
            item("published-ago", ended: nil, publishedAt: now.addingTimeInterval(-70 * 86_400)),
        ]

        let model = ProgressStarsCardModel(items: items, coupons: [], at: now, calendar: calendar)

        #expect(model.earned == 50)
        #expect(model.earnedThisMonth == 25)
        #expect(model.pending == 0)
    }

    @Test("One sample row is enough to label the whole card Sample")
    func sampleLabel() {
        let samples = (0..<2).map { index in
            RewardItem(
                key: "sample:\(index)",
                ownerUID: "u1",
                otherPaidMembers: 6,
                ratings: (0..<5).map {
                    .init(raterUID: "s\(index)-\($0)", stars: 5, raterPlan: .plus)
                },
                competitionEndedAt: now.addingTimeInterval(-8 * 86_400),
                isSample: true
            )
        }

        let model = ProgressStarsCardModel(items: samples, coupons: [], at: now, calendar: calendar)
        #expect(model.isSample)
        #expect(model.sampleLabel == L10n.rewardSample.string)
        #expect(model.earned == 50)
    }

    @Test("The card's copy is the screen's own — the link reuses the stars screen's title")
    func copy() {
        let model = ProgressStarsCardModel(items: [], coupons: [], at: now, calendar: calendar)

        #expect(model.title == L10n.progressStarsTitle.string)
        #expect(model.balanceLabel == L10n.progressStarsBalance.string)
        #expect(model.earnedThisMonthLabel == L10n.progressStarsEarnedThisMonth.string)
        #expect(model.pendingLabel == L10n.progressStarsPending.string)
        #expect(model.linkTitle == L10n.rewardTitle.string,
                "the row and the screen it opens cannot drift apart")
    }
}
