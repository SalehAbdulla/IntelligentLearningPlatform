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
//  `PromoCode` — one that carries a FIXED amount rather than a percentage, because that is what a
//  star coupon is worth. That is the whole integration: the discount row, the total and the VAT
//  portion keep the arithmetic they already had, and there is no second discount type to keep in
//  step. Only one discount can be applied at a time, so a coupon and a typed code are mutually
//  exclusive — said out loud in the field's feedback rather than silently replacing what the
//  student already entered.
//
//  WHY THE STUDENT'S OWN COUPON IS ISSUED HERE TOO
//  -----------------------------------------------
//  A tier is earned by the star balance, not by visiting a screen. The stars screen issues on open,
//  but a student who earns the tier and goes straight to checkout would otherwise arrive with a
//  discount they are entitled to and cannot see, so the checkout issues what the balance covers
//  before it offers anything.
//
//  WHY A TYPED STAR CODE IS RESOLVED AGAINST THIS ACCOUNT'S LIST
//  ------------------------------------------------------------
//  A star coupon's code identifies one coupon for one account. Matching it against the loaded list
//  — rather than against a pattern — is what makes a code belonging to somebody else fail exactly
//  as an unknown code does, with no rule of its own to get wrong.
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

    /// Every coupon this account holds, as last read — including the spent and lapsed ones.
    ///
    /// Kept because a TYPED star code has to be resolved against the account's own list: a code
    /// that belongs to somebody else is not in here, so it is refused exactly as an unknown code
    /// is, and a code that was used or has lapsed is refused with the reason said out loud.
    private(set) var accountCoupons: [RewardCoupon] = []

    /// The reward coupon currently applied, or `nil`.
    ///
    /// Held so the payment screen can mark it spent — and only once a payment has actually
    /// succeeded. Applying it to the summary spends nothing.
    private(set) var appliedRewardCoupon: RewardCoupon?

    /// The account's store credit available for this order, in fils, excluding any credit this
    /// order creates.
    private(set) var walletBalanceFils = 0

    /// The unused value of the plan the student is moving off, in fils — the credit THIS order
    /// creates, and the number the summary shows inside its wallet line.
    private(set) var upgradeCreditFils = 0

    /// The entitlement the account holds, as last read. `nil` for Free, or before the read.
    private(set) var currentSubscription: Subscription?

    /// Whether this account has already taken its one discount for the calendar month.
    ///
    /// Read from the receipts, not from a flag: a successful discounted charge IS the record.
    private(set) var discountUsedThisMonth = false

    /// The stars the account may still spend, as read when this checkout loaded its coupons.
    ///
    /// Kept because a TYPED star code is validated here, synchronously: without the number a coupon
    /// whose stars were spent on the other tier would be accepted and then buy nothing.
    private(set) var availableStars = 0

    let plan: SubscriptionPlan
    let term: BillingTerm

    private let uid: String
    private let rewardCoupons: any RewardCouponStore
    private let store: (any SubscriptionStore)?
    private let wallet: (any WalletStore)?

    /// The stars the account may still spend, read on demand.
    ///
    /// A closure rather than a value so this view model never holds the reward rule, and so the
    /// checkout sees the balance as it is AT THE MOMENT the offer is made. Defaulted to zero: a
    /// caller that cannot say what the balance is gets no coupon offered, rather than a discount the
    /// student no longer has the stars to pay for.
    ///
    /// `@MainActor` because the project builds in Swift 6 language mode: the closure reads the
    /// reward stores through the container, which is main-actor isolated, and a plain `() async -> Int`
    /// would be a non-isolated function type that cannot call into it.
    private let starBalance: @MainActor () async -> Int

    /// The clock the coupon's expiry, the month's discount and the upgrade credit are judged
    /// against, injected so a test can pin it.
    private let now: () -> Date

    init(
        uid: String,
        plan: SubscriptionPlan,
        term: BillingTerm,
        rewardCoupons: any RewardCouponStore = InMemoryRewardCouponStore(),
        store: (any SubscriptionStore)? = nil,
        wallet: (any WalletStore)? = nil,
        starBalance: @escaping @MainActor () async -> Int = { 0 },
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.plan = plan
        self.term = term
        self.rewardCoupons = rewardCoupons
        self.store = store
        self.wallet = wallet
        self.starBalance = starBalance
        self.now = now
        rebuild()
    }

    // MARK: Derived

    var hasDiscount: Bool { (order?.discountFils ?? 0) > 0 }

    /// Whether this plan and term may be bought from the period the account is in.
    ///
    /// Read from `PlanChange`, the same rule the paywall asked before it offered the button: an
    /// upgrade and the monthly → annual change are allowed, a same-plan annual → monthly waits for
    /// the period to end, and Pro blocks Plus. Unknown (nothing read yet, or Free) is allowed,
    /// because refusing on missing information would lock a first purchase out of checkout.
    var changeAllowed: Bool {
        guard let current = PlanChange.current(of: currentSubscription) else { return true }
        return PlanChange.isAllowed(
            from: current.plan, currentTerm: current.term, to: plan, term: term
        )
    }

    var canProceed: Bool { order != nil && termsAccepted && changeAllowed }

    /// Whether the reward-coupon offer is shown: a usable coupon exists and none is applied yet.
    var canApplyRewardCoupon: Bool { availableCoupon != nil && appliedRewardCoupon == nil }

    /// Whether the wallet line is drawn: credit is being applied, from the balance or from the plan
    /// being moved off.
    var hasWalletCredit: Bool { (order?.walletFils ?? 0) > 0 }

    /// Whether the wallet covers the whole order, so no payment method is needed at all.
    var isCoveredByWallet: Bool { order.map { $0.totalFils == 0 } ?? false }

    /// The sentence shown when this month's one discount has already been taken.
    ///
    /// Shown as standing feedback under the code field rather than only after a failed attempt, so
    /// a student does not type a code that was never going to work.
    var discountBlockedNote: String? {
        discountUsedThisMonth ? L10n.subscriptionDiscountUsedThisMonth.string : nil
    }

    // MARK: Copy

    var title: String { L10n.subscriptionCheckoutTitle.string }
    var planLabel: String { L10n.subscriptionPlanLabel.string }
    var termLabel: String { L10n.subscriptionTermLabel.string }
    var listPriceLabel: String { L10n.subscriptionListPrice.string }
    var totalLabel: String { L10n.subscriptionTotal.string }

    /// "Total to pay" — the row the design puts after the wallet, and the number the pay button
    /// charges. Named separately from `totalLabel` because a summary that says "Total" twice, once
    /// before and once after credit, is a summary nobody trusts.
    var totalToPayLabel: String { L10n.subscriptionTotalToPay.string }
    var walletLabel: String { L10n.subscriptionWallet.string }

    /// "Your wallet covers this order." — shown instead of a payment method when the credit is
    /// enough, because asking for a card to charge BHD 0.000 would be theatre.
    var walletCoversNote: String { L10n.subscriptionWalletCoversOrder.string }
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

    /// "Your reward coupon: BHD 1.500 off Pro" — `nil` when there is nothing to offer.
    ///
    /// Composed from the COUPON rather than from the tier, because the coupon is what would actually
    /// be applied: a coupon issued at BHD 1.500 keeps saying BHD 1.500 even if the tier moves later.
    var rewardCouponOffer: String? {
        guard canApplyRewardCoupon, let coupon = availableCoupon else { return nil }
        return L10n.subscriptionRewardCouponOffer.string(
            MoneyText.price(coupon.amountFils),
            coupon.plan.displayName
        )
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

    /// The wallet row: −BHD 1.450, drawn from the balance the account holds plus the unused value of
    /// the plan it is moving off.
    ///
    /// One row rather than two, because both are store credit by the time the order is priced: the
    /// upgrade credit is written to the ledger by the successful payment, and the summary is showing
    /// what will have happened, not two different kinds of money.
    var walletRow: DetailRow? {
        guard let order, order.walletFils > 0 else { return nil }
        return DetailRow(
            id: "wallet",
            label: walletLabel,
            value: "−\(MoneyText.price(order.walletFils))"
        )
    }

    /// Whether the Remove control is offered. Derived from the row, so the button and the row it
    /// sits under can never disagree about whether a code is applied.
    var canRemovePromo: Bool { appliedDiscountRow != nil }

    // MARK: Actions

    /// Reads everything the summary needs beyond the catalogue: the account's coupons, this month's
    /// discount usage, its wallet balance and the plan it currently holds.
    ///
    /// Every read is failure-tolerant on purpose. A checkout must not fail to open because a
    /// discount could not be listed or a wallet could not be read — the worst case is full price
    /// and no credit, which is a working screen and an honest one.
    func load() async {
        await loadCoupons()

        let payments = (try? await store?.payments(for: uid)) ?? []
        discountUsedThisMonth = DiscountRules.hasUsedDiscountThisMonth(in: payments, now: now())

        walletBalanceFils = (try? await wallet?.balance(for: uid)) ?? 0

        if let store {
            currentSubscription = try? await store.subscription(for: uid)
        } else {
            currentSubscription = nil
        }
        upgradeCreditFils = currentPlanCreditFils()

        rebuild()
    }

    /// Reads the account's coupons and offers the one this plan can use — if the balance covers it.
    ///
    /// A store failure is deliberately silent: no offer means no coupon, which is exactly what a
    /// student with none sees, and a checkout must not fail because a discount could not be listed.
    func loadCoupons() async {
        // The balance is read here, not at init: the student may have spent it on the other tier a
        // moment ago, and offering a discount they cannot pay for would fail at the last step.
        let balance = await starBalance()
        availableStars = balance

        // Issue first. A tier is earned by the balance, so a student who reached it and came
        // straight here is owed a coupon whether or not they ever opened the stars screen. The
        // rule is idempotent — a live coupon blocks a second issue — so this writes once.
        for tier in RewardTier.reached(at: balance) {
            _ = try? await rewardCoupons.issueIfNeeded(tier, for: uid, at: now())
        }

        accountCoupons = (try? await rewardCoupons.coupons(for: uid)) ?? []
        availableCoupon = RewardCouponRules.offering(
            for: plan,
            in: accountCoupons,
            at: now(),
            withinBalance: balance
        )
    }

    /// Validates the typed code and re-prices the order.
    ///
    /// Two kinds of code are accepted, and neither is guessed at: a device-only typed promo, and one
    /// of THIS account's star coupons. A star code is looked up in the loaded list rather than
    /// matched by its shape, so a code issued to somebody else is not found and is refused as an
    /// unknown code — which is the whole of the "another account's code" rule.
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

        // One discount per account per CALENDAR MONTH. Read from the receipts, so it is the same
        // fact the billing history shows. The order keeps its full price and the refusal is said
        // plainly, rather than the code appearing to work and the total not moving.
        guard !discountUsedThisMonth else {
            appliedPromo = nil
            promoMessage = L10n.subscriptionDiscountUsedThisMonth.string
            promoIsError = true
            rebuild()
            return
        }

        if let code = PromoSandbox.validate(normalised) {
            appliedPromo = code
            promoMessage = L10n.subscriptionPromoApplied.string(code.code)
            promoIsError = false
        } else if let coupon = RewardCouponRules.matching(normalised, in: accountCoupons) {
            applyTyped(coupon)
        } else {
            appliedPromo = nil
            promoMessage = L10n.subscriptionPromoInvalid.string
            promoIsError = true
        }

        rebuild()
    }

    /// Takes a typed star coupon into the discount slot, or says why it cannot.
    ///
    /// Three refusals. Only the wrong-plan one needs its own sentence; spent, lapsed and
    /// no-longer-affordable are all "you cannot use this any more", which is what the student
    /// needs to know in each case.
    private func applyTyped(_ coupon: RewardCoupon) {
        let cost = RewardTier.tier(for: coupon.plan)?.requiredStars ?? 0
        guard coupon.isAvailable(at: now()), availableStars >= cost else {
            appliedPromo = nil
            promoMessage = L10n.subscriptionRewardCouponUnavailable.string
            promoIsError = true
            return
        }
        guard coupon.plan == plan else {
            appliedPromo = nil
            promoMessage = L10n.subscriptionRewardCouponOtherPlan.string(coupon.plan.displayName)
            promoIsError = true
            return
        }

        appliedPromo = coupon.asPromoCode
        appliedRewardCoupon = coupon
        promoInput = ""
        promoMessage = L10n.subscriptionRewardCouponApplied.string(coupon.code)
        promoIsError = false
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

        // The same monthly limit as a typed code: a coupon is a discount, and the rule is one
        // discount a month whatever form it arrives in.
        guard !discountUsedThisMonth else {
            promoMessage = L10n.subscriptionDiscountUsedThisMonth.string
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

    /// Rebuilds the priced order from the current discount, wallet balance and upgrade credit.
    private func rebuild() {
        let credit = walletBalanceFils + upgradeCreditFils
        var priced = try? Order.build(
            uid: uid,
            plan: plan,
            term: term,
            promo: appliedPromo,
            walletCreditFils: credit,
            now: now()
        )
        // The part of the credit this order CREATES, so the gateway can write the ledger rows a
        // successful plan change produces — and so a decline writes none of them.
        let walletFils = priced?.walletFils ?? 0
        priced?.pendingCreditFils = min(upgradeCreditFils, walletFils)
        order = priced
    }

    /// The unused value of the period the student is leaving, in fils — 0 when there is nothing to
    /// move off, when this purchase is not a change that returns value, or when the store cannot say.
    ///
    /// This is the credit that is shown on the summary and written to the ledger by the successful
    /// payment. It applies to the two changes that buy MORE: a step up the ladder, and the same plan
    /// monthly → annual. Anything else earns nothing — a downgrade keeps what it paid for, and a
    /// refused change must not produce credit it would never be allowed to use.
    private func currentPlanCreditFils() -> Int {
        guard let current = PlanChange.current(of: currentSubscription),
              let subscription = currentSubscription,
              let start = subscription.periodStart,
              let end = subscription.periodEnd,
              PlanChange.returnsUnusedValue(
                  from: current.plan,
                  currentTerm: current.term,
                  to: plan,
                  term: term
              ) else { return 0 }

        return SubscriptionValue.unusedValueFils(
            paidFils: subscription.paidFils,
            periodStart: start,
            periodEnd: end,
            now: now()
        )
    }
}
