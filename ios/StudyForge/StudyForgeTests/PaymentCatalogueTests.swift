//
//  PaymentCatalogueTests.swift
//  StudyForgeTests
//
//  The plan catalogue and the money maths behind L01–L03.
//
//  These are pinned deliberately: the numbers here are the SAME numbers the Cloud Function
//  resolves server-side, and a receipt that disagrees with the catalogue is a wrong charge.
//  A test that fails when someone edits a price is doing its job.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Payment catalogue (F13)")
struct PaymentCatalogueTests {

    @Test("Paid plans are priced for both terms; free has no price at all")
    func prices() {
        #expect(PaymentCatalogue.priceInFils(.plus, .monthly) == 2_900)
        #expect(PaymentCatalogue.priceInFils(.plus, .annual) == 19_000)
        #expect(PaymentCatalogue.priceInFils(.pro, .monthly) == 7_500)
        #expect(PaymentCatalogue.priceInFils(.pro, .annual) == 49_000)
        #expect(PaymentCatalogue.priceInFils(.free, .monthly) == nil)
        #expect(PaymentCatalogue.priceInFils(.free, .annual) == nil)
    }

    @Test("The annual saving is computed from the prices, not hard-coded")
    func annualSaving() {
        // Plus: 19 000 against 12 × 2 900 = 34 800 → 15 800 / 34 800 = 45.4 % → 45 %.
        // Pro: 49 000 against 12 × 7 500 = 90 000 → 41 000 / 90 000 = 45.5 % → 46 %.
        #expect(PaymentCatalogue.annualSavingPercent(.plus) == 45)
        #expect(PaymentCatalogue.annualSavingPercent(.pro) == 46)
        #expect(PaymentCatalogue.annualSavingPercent(.free) == nil)
    }

    @Test("The limit table locks publishing and competitions on Free and caps Plus's competitions")
    func entitlementTable() {
        // One row per feature, in display order, for every tier.
        for plan in SubscriptionPlan.allCases {
            #expect(PaymentCatalogue.entitlements(for: plan).count
                == PlanEntitlement.Feature.allCases.count)
        }

        // Free: publishing a quiz and competitions are LOCKED, not zero.
        #expect(PaymentCatalogue.entitlement(.publishQuiz, for: .free)?.isUnlocked == false)
        #expect(PaymentCatalogue.entitlement(.competitions, for: .free)?.isUnlocked == false)
        #expect(PaymentCatalogue.entitlement(.publishQuiz, for: .free)?.displayValue
            == L10n.subscriptionLocked.string)

        // Plus: both unlocked, competitions capped at ten a month.
        #expect(PaymentCatalogue.entitlement(.publishQuiz, for: .plus)?.isUnlocked == true)
        #expect(PaymentCatalogue.entitlement(.competitions, for: .plus)?.cap == 10)

        // Pro: publishing stays unlocked and competitions are uncapped.
        #expect(PaymentCatalogue.entitlement(.competitions, for: .pro)?.cap == nil)
        #expect(PaymentCatalogue.entitlement(.aiGenerations, for: .pro)?.cap == nil, "unlimited AI")

        // The private-group pair: groups × members.
        #expect(PaymentCatalogue.entitlement(.privateGroups, for: .plus)?.cap == 3)
        #expect(PaymentCatalogue.entitlement(.privateGroups, for: .plus)?.perUnit == 7)
        #expect(PaymentCatalogue.entitlement(.privateGroups, for: .pro)?.displayValue
            == L10n.subscriptionGroupsMembersValue.string(5, 10))
    }

    @Test("Plan entitlements are the catalogue's, so screens cannot drift from it")
    func entitlementsAreTheCatalogueTable() {
        #expect(SubscriptionPlan.free.includedMaterials == PaymentCatalogue.savedMaterials(for: .free))
        #expect(SubscriptionPlan.plus.includedGroupSpaces == PaymentCatalogue.privateGroups(for: .plus))
        #expect(SubscriptionPlan.pro.membersPerGroup == PaymentCatalogue.membersPerGroup(for: .pro))
        #expect(PaymentCatalogue.entitlement(.aiGenerations, for: .plus)?.cap
            == SubscriptionPlan.plus.monthlyAIGenerationLimit,
            "the row quotes the ceiling the governor enforces")
    }

    @Test("Every paid tier is sold and Free is not")
    func paidTiers() {
        #expect(SubscriptionPlan.free.isPaid == false)
        #expect(SubscriptionPlan.plus.isPaid)
        #expect(SubscriptionPlan.pro.isPaid)
    }

    @Test("Money renders with the dinar's three decimal places")
    func formatting() {
        let locale = Locale(identifier: "en_US")
        #expect(MoneyText.price(1_900, locale: locale).contains("1.900"))
        #expect(PaymentCatalogue.amountString(0, locale: locale) == "0.000")
        #expect(PaymentCatalogue.amountString(19_000, locale: locale) == "19.000")
    }

    @Test("VAT is a single catalogue constant")
    func vatRate() {
        #expect(PaymentCatalogue.vatPercent == 10)
    }
}

@Suite("Order maths (F13)")
struct OrderTests {

    @Test("Subtotal, VAT and total add up exactly")
    func totalsAddUp() throws {
        let order = try Order.build(uid: "u1", plan: .plus, term: .annual)
        #expect(order.totalFils == 19_000)
        #expect(order.subtotalFils + order.vatFils == order.totalFils)
    }

    @Test("VAT is extracted FROM the inclusive total, not added on top")
    func vatIsInclusive() throws {
        // 7 500 * 10/110 = 681.8 → 682, so the total is still exactly 7 500.
        let order = try Order.build(uid: "u1", plan: .pro, term: .monthly)
        #expect(order.totalFils == 7_500)
        #expect(order.vatFils == 682)
        #expect(order.subtotalFils == 6_818)
    }

    @Test("A free plan has no order")
    func freeHasNoOrder() {
        #expect(throws: PaymentError.planNotPurchasable) {
            try Order.build(uid: "u1", plan: .free, term: .monthly)
        }
    }

    @Test("The idempotency key follows uid:plan:term:day")
    func idempotencyKey() throws {
        let order = try Order.build(uid: "u1", plan: .plus, term: .monthly)
        #expect(order.idempotencyKey.hasPrefix("u1:plus:monthly:"))
        #expect(order.idempotencyKey.hasSuffix(Order.dayStamp()))
    }

    @Test("A retry on the same day produces the same key")
    func sameDayIsIdempotent() throws {
        let first = try Order.build(uid: "u1", plan: .plus, term: .monthly)
        let second = try Order.build(uid: "u1", plan: .plus, term: .monthly)
        #expect(first.idempotencyKey == second.idempotencyKey)
    }
}
