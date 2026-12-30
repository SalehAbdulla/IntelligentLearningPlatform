//
//  SubscriptionTermsViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for "Before you subscribe", the screen that says what a plan gives and
//  what the student is agreeing to before any money is asked for.
//
//  WHY THIS SCREEN EXISTS AT ALL
//  ----------------------------
//  The order summary is one tick box that says "I agree to the subscription terms" and, until now,
//  nowhere to read them. A checkbox whose terms exist only as a sentence is a consent nobody can
//  give informed, and this app takes money — simulated, but the promise made to the student is the
//  same.
//
//  WHY THE BENEFITS COME FROM `PlanEntitlement`
//  -------------------------------------------
//  Every number here is read from `PaymentCatalogue.entitlements(for:)` — the same table the paywall,
//  the compare screen and the AI governor read. A terms screen that typed its own figures would be
//  the one place able to promise an allowance the app does not enforce, which is exactly what a
//  terms screen must never do.
//
//  WHY THE SAME SCREEN OPENS FROM TWO PLACES
//  ----------------------------------------
//  From the checkout it is a gate: its button ticks the box and closes. From the subscription screen
//  it is a reference: its button only closes, because there is no purchase in flight to agree to.
//  The difference is `Origin` and nothing else — the plan, the price and the promises are the same
//  words both times.
//

import Foundation

@MainActor
@Observable
final class SubscriptionTermsViewModel {

    /// Which screen opened this, because the only difference is what the button does.
    enum Origin: Equatable, Sendable {

        /// From the order summary. The button AGREES to the terms and closes.
        case checkout

        /// From the subscription screen. The button only closes: there is nothing to agree to yet,
        /// and a tick that changed nothing would be worse than no tick at all.
        case plan
    }

    /// The plan the student is about to buy, or the one they already hold.
    let plan: SubscriptionPlan

    /// The period being priced — the checkout's chosen term, or the term of the live period.
    let term: BillingTerm

    let origin: Origin

    init(plan: SubscriptionPlan, term: BillingTerm, origin: Origin) {
        self.plan = plan
        self.term = term
        self.origin = origin
    }

    // MARK: Copy

    var title: String { L10n.subscriptionBeforeTitle.string }
    var getTitle: String { L10n.subscriptionBeforeGetTitle.string }
    var knowTitle: String { L10n.subscriptionBeforeKnowTitle.string }

    /// "Plus — BHD 19.000 per year" — the plan and the price for the CHOSEN period.
    ///
    /// The price is the catalogue's gross, which is what the student pays before any discount, so
    /// this line cannot disagree with the order summary that follows it. A plan with no price (Free)
    /// names itself and stops: there is no period to price.
    var planLine: String {
        guard let fils = PaymentCatalogue.priceInFils(plan, term) else { return plan.displayName }
        let period = term == .annual
            ? L10n.subscriptionPerYear.string
            : L10n.subscriptionPerMonth.string
        return L10n.subscriptionBeforePlanLine.string(
            plan.displayName,
            MoneyText.price(fils),
            period
        )
    }

    /// What the tier gives, one line per entitlement row, in the catalogue's display order.
    var benefits: [String] {
        PaymentCatalogue.entitlements(for: plan).map(line(for:))
    }

    /// What the student is agreeing to. Six statements, and each one is a rule the app actually
    /// implements — the simulated charge, the one discount a month, the two ways to cancel, the
    /// wallet that never pays out, and the coupon's own 30-day window.
    var whatToKnow: [String] {
        [
            L10n.subscriptionBeforeKnowSimulated.string,
            L10n.subscriptionBeforeKnowOneDiscount.string,
            L10n.subscriptionBeforeKnowCancelAtEnd.string,
            L10n.subscriptionBeforeKnowCancelNow.string,
            L10n.subscriptionBeforeKnowWallet.string,
            L10n.subscriptionBeforeKnowCoupons.string(RewardCoupon.validityDays),
        ]
    }

    /// "I understand and agree" from the checkout, "Close" from the subscription screen.
    var actionTitle: String {
        isAgreement ? L10n.subscriptionBeforeAccept.string : L10n.commonClose.string
    }

    /// Whether the button accepts the terms or only dismisses the screen.
    var isAgreement: Bool { origin == .checkout }

    // MARK: Benefit lines

    /// One entitlement as a sentence.
    ///
    /// A LOCKED row keeps the tier's own label and says "Locked", rather than going missing: a
    /// student about to buy is owed the list of what the plan does not include as well as what it
    /// does.
    private func line(for entitlement: PlanEntitlement) -> String {
        guard entitlement.isUnlocked else {
            return L10n.subscriptionBeforeBenefitLocked.string(entitlement.feature.title)
        }

        switch entitlement.feature {
        case .aiGenerations:
            return entitlement.cap.map { L10n.subscriptionBeforeBenefitAI.string($0) }
                ?? L10n.subscriptionBeforeBenefitAIUnlimited.string

        case .savedMaterials:
            return entitlement.cap.map { L10n.subscriptionBeforeBenefitMaterials.string($0) }
                ?? L10n.subscriptionBeforeBenefitMaterialsUnlimited.string

        case .privateGroups:
            // The pair is both-or-neither in the catalogue; the fallback keeps the sentence total
            // without inventing a number.
            guard let groups = entitlement.cap, let members = entitlement.perUnit else {
                return L10n.subscriptionUnlimited.string
            }
            return L10n.subscriptionBeforeBenefitGroups.string(groups, members)

        case .publishQuiz:
            return L10n.subscriptionBeforeBenefitPublish.string

        case .competitions:
            return entitlement.cap.map { L10n.subscriptionBeforeBenefitCompetitions.string($0) }
                ?? L10n.subscriptionBeforeBenefitCompetitionsUnlimited.string
        }
    }
}
