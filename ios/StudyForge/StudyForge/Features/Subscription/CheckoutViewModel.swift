//
//  CheckoutViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for L03 (`120_Checkout_OrderSummary_BHD_{M3}`).
//
//  WHY THE TOTAL IS COMPUTED HERE AND NOT TYPED INTO THE VIEW
//  ----------------------------------------------------------
//  The summary is the one screen where the numbers must add up in front of the user: list price,
//  discount and total, with the VAT portion stated under the total. `Order.build` derives the
//  discount, the total and the VAT from the catalogue and the promo, so a change to a price or a
//  promo rate moves every figure together and the screen cannot show an arithmetic error. The view
//  only formats.
//
//  WHY THE LIST PRICE COMES FROM THE CATALOGUE, NOT FROM `Order`
//  ------------------------------------------------------------
//  `Order` stores the POST-discount, VAT-EXCLUSIVE `subtotalFils` and never the gross, so the
//  design's first row cannot be read out of it: for Plus annual with a 20 % code the order holds
//  13.818, and 13.818 − 3.800 is not 15.200. The gross is `PaymentCatalogue.priceInFils(plan,
//  term)` — the same call `Order.build` starts from — so `list − discount == total` holds exactly
//  as `Order.build` computes it (`Order:94-95`), and the screen adds up.
//
//  WHY A REWARD COUPON IS APPLIED AS A `PromoCode`
//  -----------------------------------------------
//  It is offered here as one more discount, and it is applied by handing `Order.build` a
//  `PromoCode`. That is the whole integration: the discount row, the total and the VAT portion keep
//  the arithmetic they already had, and there is no second discount type to keep in step. Only one
//  discount can be applied at a time, so a coupon and a typed code are mutually exclusive — said out
//  loud in the field's feedback rather than silently replacing what the student already entered.
//

import Foundation

@MainActor
@Observable
final class CheckoutViewModel {

    // MARK: Bound state

    /// The promo-code field (L03).
    var promoInput = ""

    /// The terms checkbox. Proceeding is gated on it.
    var termsAccepted = false

    private(set) var appliedPromo: PromoCode?

    /// Inline feedback under the promo field — a valid code or a rejection.
    private(set) var promoMessage: String?

    /// Whether `promoMessage` is a rejection, so the field can colour it as an error.
    private(set) var promoIsError = false

    /// The priced order. Rebuilt whenever the promo changes.
    private(set) var order: Order?

    /// The reward coupon this checkout may apply: unused, unexpired and for THIS plan.
    private(set) var availableCoupon: RewardCoupon?

    /// The reward coupon currently applied, or `nil`.
    ///
    /// Held so the payment screen can mark it spent — and only once a payment has actually
    /// succeeded. Applying it to the summary spends nothing.
    private(set) var appliedRewardCoupon: RewardCoupon?

    let plan: SubscriptionPlan
    let term: BillingTerm

    private let uid: String
    private let rewardCoupons: any RewardCouponStore

    /// The clock the coupon's expiry is judged against, injected so a test can pin it.
    private let now: () -> Date

    init(
        uid: String,
        plan: SubscriptionPlan,
        term: BillingTerm,
        rewardCoupons: any RewardCouponStore = InMemoryRewardCouponStore(),
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.plan = plan
        self.term = term
        self.rewardCoupons = rewardCoupons
        self.now = now
        rebuild()
    }

    // MARK: Derived

    var hasDiscount: Bool { (order?.discountFils ?? 0) > 0 }
    var canProceed: Bool { order != nil && termsAccepted }

    /// Whether the reward-coupon offer is shown: a usable coupon exists and none is applied yet.
    var canApplyRewardCoupon: Bool { availableCoupon != nil && appliedRewardCoupon == nil }

    // MARK: Copy

    var title: String { L10n.subscriptionCheckoutTitle.string }
    var planLabel: String { L10n.subscriptionPlanLabel.string }
    var termLabel: String { L10n.subscriptionTermLabel.string }
    var listPriceLabel: String { L10n.subscriptionListPrice.string }
    var totalLabel: String { L10n.subscriptionTotal.string }
    var promoLabel: String { L10n.subscriptionPromoLabel.string }
    var promoPlaceholder: String { L10n.subscriptionPromoPlaceholder.string }
    var promoApplyTitle: String { L10n.subscriptionPromoApply.string }
    var promoRemoveTitle: String { L10n.subscriptionPromoRemove.string }

    /// What VoiceOver announces for the Remove control. The visible word alone does not say what
    /// is being removed, and "Remove" next to a money row could be read as removing the row.
    var promoRemoveAccessibilityLabel: String { L10n.subscriptionPromoRemoveLabel.string }

    /// The standing note under the code field: which codes are device-only test codes.
    ///
    /// It says exactly that and nothing more. There is no expiry and no single-use flag —
    /// `PromoCode` is a code and a percentage, full stop — so the screen must not imply either.
    var promoSandboxNote: String { L10n.subscriptionPromoSandboxNote.string }

    /// "You choose how to pay on the next screen: card, BenefitPay or Apple Pay."
    ///
    /// Said here because the summary is the last screen that looks like a receipt: without it the
    /// pay button reads as the step that takes the money with no say in how.
    var paymentChoiceNote: String { L10n.subscriptionPaymentChoiceNote.string }

    /// "Simulated payment. No money will be charged." — the disclaimer above the pay button.
    var simulatedChargeNote: String { L10n.subscriptionSimulatedCharge.string }

    var termsTitle: String { L10n.subscriptionTerms.string }
    var proceedTitle: String { L10n.subscriptionProceed.string }

    /// "Your reward coupon: 20% off Plus" — `nil` when there is nothing to offer.
    ///
    /// Composed from the COUPON rather than from the tier, because the coupon is what would actually
    /// be applied: a coupon issued at 20 % keeps saying 20 % even if the tier moves later.
    var rewardCouponOffer: String? {
        guard canApplyRewardCoupon, let coupon = availableCoupon else { return nil }
        return L10n.subscriptionRewardCouponOffer.string(coupon.percentOff, coupon.plan.displayName)
    }

    var rewardCouponApplyTitle: String { L10n.subscriptionRewardCouponApply.string }

    var planValue: String { plan.displayName }

    var termValue: String {
        term == .annual ? L10n.subscriptionTermAnnual.string : L10n.subscriptionTermMonthly.string
    }

    /// The gross list price for the plan and term, in fils.
    ///
    /// Read from the CATALOGUE rather than from `Order`: the order stores the post-discount,
    /// VAT-exclusive subtotal and never the gross, and deriving one from the other is how a
    /// summary ends up showing three numbers that do not reconcile. `nil` only when the pair is
    /// not sold — the same condition that leaves `order` nil.
    var listPriceFils: Int? { PaymentCatalogue.priceInFils(plan, term) }

    var listPriceValue: String { listPriceFils.map { MoneyText.price($0) } ?? "" }

    var totalValue: String { order.map { MoneyText.price($0.totalFils) } ?? "" }

    /// "Includes VAT 10%: BHD 1.382" — the tax PORTION inside the total, under the total row.
    ///
    /// The rate comes from the catalogue and the amount from `order.vatFils`, so the sentence
    /// cannot disagree with the total above it. A sentence rather than a row because the VAT is
    /// not an addition: the prices are inclusive, and a line item sitting between the discount and
    /// the total reads as if it were one.
    var includesVatNote: String {
        guard let order else { return "" }
        return L10n.subscriptionIncludesVat.string(
            PaymentCatalogue.vatPercent,
            MoneyText.price(order.vatFils)
        )
    }

    /// The discount row, labelled with the code that produced it — "Promo code (STUDY20)",
    /// −BHD 3.800.
    ///
    /// One optional rather than a flag plus two loose strings, so the view cannot draw a code with
    /// no amount or an amount with no code. The code is read from the ORDER, not the field, because
    /// the order is what the payment will actually carry. `nil` whenever no code is applied, which
    /// is exactly when `discountFils` is 0 — a discount here only ever comes from a code.
    var appliedDiscountRow: DetailRow? {
        guard let order, order.discountFils > 0, let code = order.promoCode else { return nil }
        return DetailRow(
            id: "discount",
            label: L10n.subscriptionPromoLine.string(code),
            value: "−\(MoneyText.price(order.discountFils))"
        )
    }

    /// Whether the Remove control is offered. Derived from the row, so the button and the row it
    /// sits under can never disagree about whether a code is applied.
    var canRemovePromo: Bool { appliedDiscountRow != nil }

    // MARK: Actions

    /// Reads the account's coupons and offers the one this plan can use.
    ///
    /// A store failure is deliberately silent: no offer means no coupon, which is exactly what a
    /// student with none sees, and a checkout must not fail because a discount could not be listed.
    func loadCoupons() async {
        let coupons = (try? await rewardCoupons.coupons(for: uid)) ?? []
        availableCoupon = RewardCouponRules.offering(for: plan, in: coupons, at: now())
    }

    /// Validates the typed code and re-prices the order.
    ///
    /// A rejection is inline feedback, not a thrown error: the checkout stays usable, and
    /// the student can simply correct the code.
    func applyPromo() {
        let normalised = PromoCode.normalise(promoInput)
        guard !normalised.isEmpty else { return }

        // One discount per order. A reward coupon already applied owns the slot, so a typed code is
        // refused and SAID SO rather than quietly replacing the discount on screen.
        guard appliedRewardCoupon == nil else {
            promoMessage = L10n.subscriptionRewardCouponExclusive.string
            promoIsError = true
            return
        }

        if let code = PromoSandbox.validate(normalised) {
            appliedPromo = code
            promoMessage = L10n.subscriptionPromoApplied.string(code.code)
            promoIsError = false
        } else {
            appliedPromo = nil
            promoMessage = L10n.subscriptionPromoInvalid.string
            promoIsError = true
        }

        rebuild()
    }

    /// Applies the account's reward coupon as a `PromoCode` and re-prices the order.
    ///
    /// Refused while a typed code is applied, for the same one-discount reason `applyPromo` refuses
    /// in the other direction. Nothing is spent here: the coupon is marked used by a successful
    /// payment, never by this call.
    func applyRewardCoupon() {
        guard canApplyRewardCoupon, let coupon = availableCoupon else { return }

        guard appliedPromo == nil else {
            promoMessage = L10n.subscriptionRewardCouponExclusive.string
            promoIsError = true
            return
        }

        appliedPromo = coupon.asPromoCode
        appliedRewardCoupon = coupon
        promoInput = ""
        promoMessage = L10n.subscriptionRewardCouponApplied.string(coupon.code)
        promoIsError = false
        rebuild()
    }

    /// Removes an applied code or coupon and restores the list price.
    func clearPromo() {
        appliedPromo = nil
        appliedRewardCoupon = nil
        promoMessage = nil
        promoIsError = false
        promoInput = ""
        rebuild()
    }

    // MARK: Internals

    private func rebuild() {
        order = try? Order.build(uid: uid, plan: plan, term: term, promo: appliedPromo)
    }
}
