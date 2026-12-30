//
//  SubscriptionTermsViewModelTests.swift
//  StudyForgeTests
//
//  F13 — "Before you subscribe": the title line, what the plan gives, what the student is agreeing
//  to, and the one button that differs by where the screen was opened from.
//
//  The figures are asserted as the CATALOGUE's, not as copy: every benefit line is built from
//  `PaymentCatalogue.entitlements`, so a test that pinned a literal would pass while the screen
//  promised something the app does not do.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("Before you subscribe (F13)")
struct SubscriptionTermsViewModelTests {

    // MARK: The title line

    @Test("The title line names the plan and the price for the chosen period")
    func planLine() {
        let annual = SubscriptionTermsViewModel(plan: .plus, term: .annual, origin: .checkout)
        #expect(annual.planLine == "Plus — \(MoneyText.price(19_000)) per year")

        let monthly = SubscriptionTermsViewModel(plan: .pro, term: .monthly, origin: .plan)
        #expect(monthly.planLine == "Pro — \(MoneyText.price(7_500)) per month")
    }

    @Test("Free has no price, so the line names the plan and stops")
    func freeHasNoPrice() {
        let free = SubscriptionTermsViewModel(plan: .free, term: .monthly, origin: .plan)
        #expect(free.planLine == SubscriptionPlan.free.displayName)
    }

    // MARK: What you get

    @Test("Plus lists the five things the plan gives, in the agreed words")
    func plusBenefits() {
        let model = SubscriptionTermsViewModel(plan: .plus, term: .annual, origin: .checkout)

        #expect(model.benefits == [
            "100 AI generations each month",
            "200 saved materials",
            "3 private groups of 7 members",
            "Publish quizzes and collect stars",
            "10 competitions each month",
        ])
    }

    @Test("Pro lists the same five, with the ceilings removed")
    func proBenefits() {
        let model = SubscriptionTermsViewModel(plan: .pro, term: .annual, origin: .checkout)

        #expect(model.benefits == [
            "Unlimited AI generations",
            "Unlimited saved materials",
            "5 private groups of 10 members",
            "Publish quizzes and collect stars",
            "Unlimited competitions",
        ])
    }

    @Test("A FREE plan shows what it locks rather than leaving the rows out")
    func freeBenefitsAreLocked() {
        let model = SubscriptionTermsViewModel(plan: .free, term: .monthly, origin: .plan)

        #expect(model.benefits.contains(
            L10n.subscriptionBeforeBenefitLocked.string(L10n.subscriptionFeaturePublish.string)
        ))
        #expect(model.benefits.contains { $0.contains(L10n.subscriptionLocked.string) })
        #expect(model.benefits.count == PlanEntitlement.Feature.allCases.count)
    }

    @Test("Every benefit line is the catalogue's, so the screen cannot over-promise")
    func benefitsFollowTheCatalogue() {
        for plan in SubscriptionPlan.allCases {
            let model = SubscriptionTermsViewModel(plan: plan, term: .monthly, origin: .plan)
            #expect(model.benefits.count == PaymentCatalogue.entitlements(for: plan).count)

            // The AI ceiling in the copy is the one the governor enforces.
            let aiCap = plan.monthlyAIGenerationLimit
            if aiCap == .max {
                #expect(model.benefits.contains("Unlimited AI generations"))
            } else {
                #expect(model.benefits.contains(
                    L10n.subscriptionBeforeBenefitAI.string(aiCap)
                ))
            }
        }
    }

    // MARK: What to know

    @Test("The six things to know are stated, and the coupon window is the rule's own")
    func whatToKnow() {
        let model = SubscriptionTermsViewModel(plan: .plus, term: .monthly, origin: .checkout)

        #expect(model.whatToKnow == [
            "Payment is simulated. No real money is taken.",
            "One discount a month: a promo code or a star coupon.",
            "Cancel at period end: you keep the plan until that date. No money back.",
            "Cancel now: you move to Free today. Unused value goes to your wallet.",
            "Wallet money pays for plans only. It cannot be taken out.",
            "Star coupons last 30 days. Stars are taken only when payment succeeds.",
        ])
        #expect(model.whatToKnow.last?.contains("\(RewardCoupon.validityDays)") == true)
    }

    // MARK: The button

    @Test("From the checkout the button agrees to the terms; from the plan it only closes")
    func actionFollowsTheOrigin() {
        let checkout = SubscriptionTermsViewModel(plan: .plus, term: .annual, origin: .checkout)
        #expect(checkout.isAgreement)
        #expect(checkout.actionTitle == "I understand and agree")

        let plan = SubscriptionTermsViewModel(plan: .pro, term: .annual, origin: .plan)
        #expect(plan.isAgreement == false)
        #expect(plan.actionTitle == L10n.commonClose.string)
    }

    @Test("The screen's own titles are the agreed copy")
    func titles() {
        let model = SubscriptionTermsViewModel(plan: .plus, term: .annual, origin: .checkout)
        #expect(model.title == "Before you subscribe")
        #expect(model.getTitle == "What you get")
        #expect(model.knowTitle == "What to know")
    }
}
