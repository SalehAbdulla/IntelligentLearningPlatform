//
//  SubscriptionValueTests.swift
//  StudyForgeTests
//
//  F13 — the numbers behind a plan change: what is left of a paid period, what it is worth as
//  credit, and what the next order charges once that credit is applied.
//
//  WHERE THESE FOUR NUMBERS COME FROM
//  ----------------------------------
//  They are the product's worked examples, and they are asserted here as ARITHMETIC rather than as
//  screen copy: a credit is money, so it gets a test that fails when the formula moves, not a
//  screenshot that has to be re-taken.
//
//  Every test pins its own calendar and dates, so nothing depends on the day the suite runs.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Subscription value, wallet and discounts (F13)")
struct SubscriptionValueTests {

    /// A Gregorian calendar in UTC, so "a day" and "a month" mean the same thing on every machine
    /// that runs this suite.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
    }

    // MARK: - The worked examples

    @Test("Plus 2.900 with 15 of 30 days left credits 1.450, and Pro costs 6.050 (4.550 with 20% off)")
    func plusMidMonthUpgrade() throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)                 // 30 days
        let now = try date(2027, 1, 15)                 // tomorrow is the 16th, so 15 days are left

        let credit = SubscriptionValue.unusedValueFils(
            paidFils: 2_900, periodStart: start, periodEnd: end, now: now, calendar: calendar
        )
        #expect(credit == 1_450, "2.900 × 15 / 30")

        // The next order applies the credit AFTER the price, which is the product's order of steps.
        let plain = try Order.build(
            uid: "u1", plan: .pro, term: .monthly, walletCreditFils: credit, now: now
        )
        #expect(plain.totalFils == 6_050, "7.500 − 1.450")

        let discounted = try Order.build(
            uid: "u1", plan: .pro, term: .monthly,
            promo: PromoCode(code: "STUDY20", percentOff: 20),
            walletCreditFils: credit,
            now: now
        )
        #expect(discounted.discountFils == 1_500, "20 % of 7.500")
        #expect(discounted.totalFils == 4_550, "7.500 − 1.500 − 1.450")
    }

    @Test("A 31-day period paid at 2.320, upgraded the same day, credits 2.245 and Pro pays 5.255")
    func sameDayUpgradeOfADiscountedMonth() throws {
        let start = try date(2027, 3, 1)
        let end = try date(2027, 4, 1)                  // 31 days
        let now = start                                  // the same day it was bought

        let credit = SubscriptionValue.unusedValueFils(
            paidFils: 2_320, periodStart: start, periodEnd: end, now: now, calendar: calendar
        )
        #expect(credit == 2_245, "2.320 × 30 / 31, floored — today is already served")

        let order = try Order.build(
            uid: "u1", plan: .pro, term: .monthly, walletCreditFils: credit, now: now
        )
        #expect(order.totalFils == 5_255, "7.500 − 2.245")
    }

    @Test("Cancel now on a monthly Plus with all 100 AI generations used credits nothing")
    func cancelNowIsFlooredByTheAllowance() throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)
        let now = try date(2027, 1, 2)                  // almost the whole month left by TIME

        let byTime = SubscriptionValue.unusedValueFils(
            paidFils: 2_900, periodStart: start, periodEnd: end, now: now, calendar: calendar
        )
        #expect(byTime == 2_706, "the time share alone would pay out 28 / 30 of the month")

        let credit = SubscriptionValue.cancelNowCreditFils(
            paidFils: 2_900, periodStart: start, periodEnd: end, term: .monthly,
            aiUsed: 100, aiLimit: 100, now: now, calendar: calendar
        )
        #expect(credit == 0, "the allowance is spent, so there is no unused value to return")
    }


    @Test("The second discount in a month is refused and the order keeps its full price")
    func secondDiscountIsRefused() async throws {
        let now = try date(2027, 1, 20)
        let usedEarlier = PaymentRecord(
            id: "r1", uid: "u1", plan: .plus, term: .monthly,
            amountFils: 2_320, vatFils: 211, currency: MoneyCurrency.bhd, method: .card,
            last4: "4242", tapChargeId: "chg_1", idempotencyKey: "k1",
            status: .succeeded, paidAt: try date(2027, 1, 4),
            discountFils: 580
        )
        let store = InMemorySubscriptionStore(receipts: [usedEarlier])
        let viewModel = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, store: store, now: { now }
        )
        await viewModel.load()
        #expect(viewModel.discountUsedThisMonth)

        // A code is only taken on the code choice, so the refusal is asserted where the field exists.
        viewModel.select(.coupon)
        viewModel.promoInput = "STUDY20"
        viewModel.applyPromo()

        #expect(viewModel.promoIsError)
        #expect(viewModel.promoMessage == L10n.subscriptionDiscountUsedThisMonth.string)
        let order = try #require(viewModel.order)
        #expect(order.discountFils == 0, "the code buys nothing this month")
        #expect(order.totalFils == 2_900, "the full price stands")
    }

    @Test("A card ending in 0002 is declined and changes neither the plan nor the wallet")
    func sandboxDeclineChangesNothing() async throws {
        let store = InMemorySubscriptionStore()
        let wallet = InMemoryWalletStore()
        let gateway = SimulatedTapGateway(store: store, wallet: wallet, latency: .zero)

        var order = try Order.build(uid: "u1", plan: .plus, term: .monthly)
        order.cardLast4 = SimulatedTapGateway.declinedCardLast4      // "0002"

        let outcome = try await gateway.startCheckout(order: order, method: .card)

        #expect(outcome == .failed(.cardDeclined))
        #expect(try await store.subscription(for: "u1") == nil, "no entitlement")
        #expect(try await wallet.balance(for: "u1") == 0, "no credit, no debit")
        #expect(try await wallet.entries(for: "u1").isEmpty)
    }

    @Test("A wallet that covers the price needs no payment method and charges nothing")
    func walletCoveringTheOrderNeedsNoMethod() async throws {
        let order = try Order.build(uid: "u1", plan: .plus, term: .monthly, walletCreditFils: 5_000)
        #expect(order.totalFils == 0, "credit above the price is capped at it")
        #expect(order.walletFils == 2_900, "and no more credit is consumed than the price")

        let store = InMemorySubscriptionStore()
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaymentViewModel(
            order: order,
            gateway: gateway,
            savedCards: InMemorySavedCardStore(seededWith: ["u1": []])
        )
        await viewModel.loadSavedCards()

        #expect(viewModel.requiresPaymentMethod == false)
        #expect(viewModel.canPay, "no card is needed")
        #expect(viewModel.cardRequiredHint == nil)
        #expect(viewModel.chooseMethodHint == nil, "a covered order needs no choice at all")
        #expect(viewModel.payTitle == L10n.subscriptionCompleteOrder.string)

        // And the order is honoured at BHD 0.000 rather than refused.
        await viewModel.pay()
        #expect(viewModel.receipt?.amountFils == 0)
        #expect(try await store.subscription(for: "u1")?.plan == .plus)
    }

    // MARK: - The ledger

    @Test("A wallet balance is the sum of its rows, and the history is newest first")
    func walletBalanceIsTheLedger() async throws {
        let wallet = InMemoryWalletStore()
        let credit = WalletEntry(
            uid: "u1", kind: .credit, amountFils: 1_450, reason: .unusedPeriod,
            createdAt: Date(timeIntervalSince1970: 1_000)
        )
        let debit = WalletEntry(
            uid: "u1", kind: .debit, amountFils: 500, reason: .payment,
            createdAt: Date(timeIntervalSince1970: 2_000)
        )
        try await wallet.append(credit)
        try await wallet.append(debit)

        #expect(try await wallet.balance(for: "u1") == 950)
        let rows = try await wallet.entries(for: "u1")
        #expect(rows.map(\.id) == [debit.id, credit.id], "newest first")
        #expect(WalletRules.balance(for: "u2", in: rows) == 0, "another account shares nothing")
    }

    @Test("Cancel now returns the unused value once, to the wallet, and leaves Free behind")
    func cancelNowCreditsTheWalletOnce() async throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)
        let now = try date(2027, 1, 15)

        let subscription = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: start, periodEnd: end, tapChargeId: "chg_1",
            autoRenews: true, term: .monthly, paidFils: 2_900
        )
        let store = InMemorySubscriptionStore(seededWith: [subscription])
        let wallet = InMemoryWalletStore()
        let viewModel = ManageSubscriptionViewModel(
            uid: "u1", store: store, wallet: wallet,
            aiUsage: { (0, 100) },
            now: { now }
        )
        await viewModel.load()

        #expect(viewModel.cancelNowCreditFils == 1_450, "15 of 30 days left")

        await viewModel.cancelNow()

        #expect(try await wallet.balance(for: "u1") == 1_450)
        let stored = try #require(try await store.subscription(for: "u1"))
        #expect(stored.plan == .free, "Free at once")
        #expect(stored.isEntitled == false)
        #expect(stored.periodEnd == nil)

        // A second cancel has no paid period left to value, so nothing more is credited.
        await viewModel.cancelNow()
        #expect(try await wallet.balance(for: "u1") == 1_450, "never twice for one period")
    }

    @Test("Cancel at period end keeps access, and Resume turns the renewal back on with no charge")
    func cancelAtPeriodEndThenResume() async throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)
        let now = try date(2027, 1, 10)

        let subscription = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: start, periodEnd: end, tapChargeId: "chg_1",
            autoRenews: true, term: .monthly, paidFils: 2_900
        )
        let store = InMemorySubscriptionStore(seededWith: [subscription])
        let wallet = InMemoryWalletStore()
        let viewModel = ManageSubscriptionViewModel(
            uid: "u1", store: store, wallet: wallet, now: { now }
        )
        await viewModel.load()

        await viewModel.cancel()

        let cancelled = try #require(try await store.subscription(for: "u1"))
        #expect(cancelled.status == .cancelled)
        #expect(cancelled.isEntitled, "access continues to the end date")
        #expect(viewModel.canResume)

        await viewModel.resume()

        let resumed = try #require(try await store.subscription(for: "u1"))
        #expect(resumed.status == .active)
        #expect(resumed.autoRenews)
        #expect(try await wallet.balance(for: "u1") == 0, "resuming charges and credits nothing")
    }

    @Test("Pro blocks Plus, and the plan the account holds cannot be bought again")
    func proBlocksPlusAndCurrentPlanIsNotSellable() async throws {
        let pro = Subscription(
            id: "u1", plan: .pro, status: .cancelled,
            periodStart: try date(2027, 1, 1), periodEnd: try date(2027, 2, 1),
            tapChargeId: "chg_1", autoRenews: false, term: .monthly, paidFils: 7_500
        )
        let store = InMemorySubscriptionStore(seededWith: [pro])
        let viewModel = PaywallViewModel(
            uid: "u1", store: store, gateway: SimulatedTapGateway(store: store, latency: .zero)
        )
        await viewModel.load()

        // Cancelled Pro still entitles, so it still blocks what would be a downgrade.
        #expect(viewModel.proBlocksPlus)
        #expect(viewModel.canBuy(.plus) == false)

        // Same plan, same term: nothing to sell.
        viewModel.term = .monthly
        #expect(viewModel.canBuy(.pro) == false, "the current plan is not sold again")

        viewModel.selectedPlan = .plus
        #expect(viewModel.primaryActionTitle == L10n.subscriptionAvailableAfterPro.string)
        #expect(viewModel.showsPrimaryAsLabel)

        viewModel.selectedPlan = .pro
        #expect(viewModel.primaryActionTitle == L10n.subscriptionCurrentPlanButton.string)
    }

    @Test("A monthly subscriber can move the SAME plan to annual, starting a new annual period")
    func monthlyCanSwitchToAnnualOnTheSamePlan() async throws {
        let plus = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: try date(2027, 1, 1), periodEnd: try date(2027, 1, 31),
            tapChargeId: "chg_1", autoRenews: true, term: .monthly, paidFils: 2_900
        )
        let store = InMemorySubscriptionStore(seededWith: [plus])
        let paywall = PaywallViewModel(
            uid: "u1", store: store, gateway: SimulatedTapGateway(store: store, latency: .zero)
        )
        await paywall.load()

        #expect(paywall.currentPlan == .plus)
        #expect(paywall.currentTerm == .monthly)

        // The annual term is a purchase, not a re-buy of the current plan.
        paywall.term = .annual
        #expect(paywall.canBuy(.plus))
        #expect(paywall.showsPrimaryAsLabel == false)
        paywall.selectedPlan = .plus
        #expect(paywall.primaryActionTitle == paywall.continueTitle)

        // The monthly term is what they already hold.
        paywall.term = .monthly
        #expect(paywall.canBuy(.plus) == false)
        #expect(paywall.showsPrimaryAsLabel)
    }

    @Test("An annual subscriber cannot move to monthly until the period ends")
    func annualCannotSwitchToMonthly() async throws {
        let plus = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: try date(2027, 1, 1), periodEnd: try date(2028, 1, 1),
            tapChargeId: "chg_1", autoRenews: true, term: .annual, paidFils: 19_000
        )
        let store = InMemorySubscriptionStore(seededWith: [plus])
        let paywall = PaywallViewModel(
            uid: "u1", store: store, gateway: SimulatedTapGateway(store: store, latency: .zero)
        )
        await paywall.load()

        #expect(paywall.currentTerm == .annual)

        paywall.term = .monthly
        paywall.selectedPlan = .plus
        #expect(paywall.canBuy(.plus) == false)
        #expect(paywall.primaryActionTitle == L10n.subscriptionAvailableAfterAnnual.string)
        #expect(paywall.showsPrimaryAsLabel)

        // The year they already paid for is still there to keep renewing.
        paywall.term = .annual
        #expect(paywall.canBuy(.plus) == false, "the term they hold is not sold again")
        #expect(paywall.primaryActionTitle == L10n.subscriptionCurrentPlanButton.string)
    }

    @Test("A successful upgrade writes the credit and the debit, and records what the period cost")
    func upgradeWritesLedgerRows() async throws {
        let store = InMemorySubscriptionStore()
        let wallet = InMemoryWalletStore()
        let gateway = SimulatedTapGateway(store: store, wallet: wallet, latency: .zero)

        var order = try Order.build(uid: "u1", plan: .pro, term: .monthly, walletCreditFils: 1_450)
        order.pendingCreditFils = 1_450

        let outcome = try await gateway.startCheckout(order: order, method: .benefitPay)
        guard case .succeeded(let subscription, let receipt) = outcome else {
            Issue.record("the charge must succeed, got \(outcome)")
            return
        }

        #expect(subscription.paidFils == 7_500, "the value of the period, after the credit")
        #expect(receipt.walletFils == 1_450)
        #expect(receipt.amountFils == 6_050, "what the card was asked for")
        // The receipt's total is the PERIOD, not the charge — the same figure the subscription
        // records, so the two cannot report different prices for one purchase.
        #expect(receipt.fullTotalFils == 7_500)
        #expect(receipt.fullTotalFils == subscription.paidFils)

        let rows = try await wallet.entries(for: "u1")
        #expect(rows.count == 2, "one credit, one debit")
        #expect(rows.contains { $0.kind == .credit && $0.amountFils == 1_450 })
        #expect(rows.contains { $0.kind == .debit && $0.amountFils == 1_450 })
        #expect(try await wallet.balance(for: "u1") == 0, "credited then spent")
    }

    // MARK: - Which changes a paid period allows

    @Test("Only an upgrade and the monthly → annual change are allowed")
    func planChangeRules() {
        // Up the ladder, both terms.
        #expect(PlanChange.isUpgrade(from: .free, to: .plus))
        #expect(PlanChange.isUpgrade(from: .plus, to: .pro))
        #expect(PlanChange.isUpgrade(from: .pro, to: .plus) == false)

        #expect(PlanChange.isAllowed(from: .free, currentTerm: .monthly, to: .plus, term: .annual))
        #expect(PlanChange.isAllowed(from: .plus, currentTerm: .monthly, to: .pro, term: .monthly))

        // The same plan monthly → annual: allowed, and it returns unused value.
        #expect(PlanChange.isAllowed(from: .plus, currentTerm: .monthly, to: .plus, term: .annual))
        #expect(PlanChange.returnsUnusedValue(
            from: .plus, currentTerm: .monthly, to: .plus, term: .annual
        ))

        // The same plan annual → monthly: refused until the period ends, and no credit.
        #expect(PlanChange.isAllowed(from: .plus, currentTerm: .annual, to: .plus, term: .monthly) == false)
        #expect(PlanChange.returnsUnusedValue(
            from: .plus, currentTerm: .annual, to: .plus, term: .monthly
        ) == false)

        // The same plan and the same term is a re-buy.
        #expect(PlanChange.isAllowed(from: .plus, currentTerm: .monthly, to: .plus, term: .monthly) == false)

        // Pro blocks Plus, and Free is never bought.
        #expect(PlanChange.isAllowed(from: .pro, currentTerm: .monthly, to: .plus, term: .annual) == false)
        #expect(PlanChange.isAllowed(from: .free, currentTerm: .monthly, to: .free, term: .monthly) == false)
    }

    @Test("A monthly → annual switch credits the unused monthly value, exactly like an upgrade")
    func termSwitchCreditsTheUnusedMonth() async throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)          // 30 days
        let now = try date(2027, 1, 15)          // today is served, so 15 days are left

        let subscription = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: start, periodEnd: end, tapChargeId: "chg_1",
            autoRenews: true, term: .monthly, paidFils: 2_900
        )
        let store = InMemorySubscriptionStore(seededWith: [subscription])

        let annual = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .annual, store: store, now: { now }
        )
        await annual.load()

        #expect(annual.changeAllowed)
        #expect(annual.upgradeCreditFils == 1_450, "2.900 × 15 / 30, the upgrade's arithmetic")

        // FULL PRICE IS THE DEFAULT, and it still CREATES the credit: the unused value of the month
        // being left goes to the wallet in full, whether or not this order spends it.
        let fullPrice = try #require(annual.order)
        #expect(annual.choice == .fullPrice)
        #expect(fullPrice.walletFils == 0, "nothing is spent without the wallet choice")
        #expect(annual.walletRow == nil)
        #expect(fullPrice.totalFils == 19_000)
        #expect(fullPrice.pendingCreditFils == 1_450, "the whole unused month, in full")
        #expect(annual.upgradeCreditNote?.contains("1.450") == true,
                "the summary says the credit arrives rather than leaving it to be discovered")

        // The wallet choice spends it, and the annotation on the summary goes away because the money
        // is now on screen as a deduction instead.
        annual.select(.wallet)
        let order = try #require(annual.order)
        #expect(order.plan == .plus)
        #expect(order.term == .annual)
        #expect(order.walletFils == 1_450)
        #expect(order.totalFils == 17_550, "19.000 − 1.450")
        #expect(annual.walletRow?.value.contains("1.450") == true)
        #expect(order.pendingCreditFils == 1_450)
        #expect(annual.upgradeCreditNote == nil)
    }

    @Test("An upgrade credits the full unused value even when the order spends only part of it")
    func upgradeCreditsTheFullUnusedValue() async throws {
        // A year of Plus with almost all of it left is worth far more than a month of Pro, so the
        // order can only spend part of the credit. That is the case the old rule got wrong: it
        // capped the ledger credit at whatever the order consumed, silently dropping the rest.
        let plus = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: try date(2027, 1, 1), periodEnd: try date(2028, 1, 1),
            tapChargeId: "chg_1", autoRenews: true, term: .annual, paidFils: 19_000
        )
        let store = InMemorySubscriptionStore(seededWith: [plus])
        let now = try date(2027, 1, 2)

        let checkout = CheckoutViewModel(
            uid: "u1", plan: .pro, term: .monthly, store: store, now: { now }
        )
        await checkout.load()
        checkout.select(.wallet)
        // The LARGEST offered share, so the order consumes as much of the price as any choice allows —
        // and still less than the whole of a credit this size, which is the case the old rule got wrong.
        checkout.walletPercent = 70

        let order = try #require(checkout.order)
        let credit = checkout.upgradeCreditFils

        #expect(credit > 7_500, "a year with 363 days left is worth more than a month of Pro")
        #expect(order.walletFils == 5_250, "70 % of the month, the most any share can spend")
        #expect(order.totalFils == 2_250, "7 500 − 5 250, left on the card")
        #expect(credit > order.walletFils, "so the order can only spend PART of the credit")

        #expect(order.pendingCreditFils == credit,
                "the whole unused value is credited, not just the part this order consumed")
    }

    @Test("A declined upgrade writes no credit and no debit")
    func declinedUpgradeWritesNothing() async throws {
        let start = try date(2027, 1, 1)
        let end = try date(2027, 1, 31)
        let now = try date(2027, 1, 15)

        let plus = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: start, periodEnd: end, tapChargeId: "chg_1",
            autoRenews: true, term: .monthly, paidFils: 2_900
        )
        let store = InMemorySubscriptionStore(seededWith: [plus])
        let wallet = InMemoryWalletStore()
        let gateway = SimulatedTapGateway(store: store, wallet: wallet, latency: .zero)
        await gateway.forceFailure(.cardDeclined)

        let checkout = CheckoutViewModel(
            uid: "u1", plan: .pro, term: .monthly, store: store, wallet: wallet, now: { now }
        )
        await checkout.load()
        checkout.select(.wallet)

        let order = try #require(checkout.order)
        #expect(order.pendingCreditFils == 1_450, "the order still CARRIES the credit…")

        let outcome = try await gateway.startCheckout(order: order, method: .benefitPay)
        guard case .failed = outcome else {
            Issue.record("the charge must be declined, got \(outcome)")
            return
        }

        // …and a decline writes neither row: the credit is a consequence of the purchase, not of
        // asking for one.
        #expect(try await wallet.entries(for: "u1").isEmpty)
        #expect(try await wallet.balance(for: "u1") == 0)
    }

    @Test("An annual → monthly attempt is refused at the checkout and produces no credit")
    func annualToMonthlyIsRefusedAtCheckout() async throws {
        let start = try date(2027, 1, 1)
        let end = try date(2028, 1, 1)
        let now = try date(2027, 6, 1)

        let subscription = Subscription(
            id: "u1", plan: .plus, status: .active,
            periodStart: start, periodEnd: end, tapChargeId: "chg_1",
            autoRenews: true, term: .annual, paidFils: 19_000
        )
        let store = InMemorySubscriptionStore(seededWith: [subscription])

        let monthly = CheckoutViewModel(
            uid: "u1", plan: .plus, term: .monthly, store: store, now: { now }
        )
        await monthly.load()

        #expect(monthly.changeAllowed == false)
        #expect(monthly.upgradeCreditFils == 0, "a refused change returns nothing")
        #expect(monthly.walletRow == nil)

        // Ticking the box does not unlock it either: the change itself is refused.
        monthly.termsAccepted = true
        #expect(monthly.canProceed == false)
    }
}

