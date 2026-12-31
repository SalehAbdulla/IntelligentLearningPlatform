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

    // MARK: The one choice

    /// How this order is settled. Exactly one applies, and the default takes nothing.
    ///
    /// WHY A CHOICE RATHER THAN THREE INDEPENDENT CONTROLS
    /// ---------------------------------------------------
    /// The summary used to offer the wallet AND a code field at once, so a student could stack a
    /// discount on credit without either gesture saying so, and the wallet was spent the moment the
    /// screen opened whether they wanted it spent or not. The design asks for one decision:
    ///
    ///     Pay full price   (default — the safe one: nothing is taken that was not asked for)
    ///     Use wallet       (spends store credit; disabled when there is none)
    ///     Use coupon or promo code (the only choice that draws the code field)
    ///
    /// Changing the choice REMOVES the code, because a code belongs to the third choice only — and
    /// `rebuild()` re-prices, so the summary, the payment screen and the receipt cannot describe
    /// three different orders.
    enum CheckoutChoice: String, CaseIterable, Identifiable, Sendable {
        case fullPrice
        case wallet
        case coupon

        var id: String { rawValue }
    }

    /// Which settlement the student picked. Defaults to full price.
    ///
    /// SET ONLY THROUGH `select(_:)` AND `removeChoice()` — see the note on those. A `private(set)`
    /// property rather than a plain `var` because the LOCK has to hold in the model: a caller that
    /// could assign `.coupon` while the wallet is in use would strand the student with a discount on a
    /// wallet order, and the view's disabled card is not a rule, it is a picture of one.
    private(set) var choice: CheckoutChoice = .fullPrice {
        didSet {
            guard choice != oldValue else { return }
            // The code belongs to `.coupon`. Leaving that choice drops it, and `clearPromo` re-prices,
            // so a discount can never survive on a summary that no longer shows the field.
            clearPromo()
        }
    }

    // MARK: How much of the price comes from the wallet

    /// The percentages of the price a student may pay from the wallet, in the order they are offered.
    ///
    /// ONE list. The three chips under the wallet choice, the percentage printed on the summary's
    /// wallet row and the amounts the tests pin all come from these numbers, so an offer can never be
    /// shown that the arithmetic does not honour. Changing the offer is an edit here and nowhere else.
    static let walletPercentChoices: [Int] = [30, 50, 70]

    /// The share of the price to pay from the wallet, as a percentage.
    ///
    /// Defaults to the SMALLEST on the list — the conservative reading of "use the wallet": money not
    /// spent is money kept, and a student who wants more says so. Changing it re-prices, so the row,
    /// the total, the charge and the receipt move together.
    var walletPercent: Int = CheckoutViewModel.walletPercentChoices[0] {
        didSet {
            guard walletPercent != oldValue else { return }
            rebuild()
        }
    }

    // MARK: Taking and removing a choice

    /// Takes a choice, unless it is locked or has nothing behind it.
    ///
    /// THE LOCK, ENFORCED HERE. The view draws the locked card disabled, but a disabled control is a
    /// picture of a rule, not the rule: this guard is what makes it impossible to hold a wallet order
    /// and a discount at the same time no matter who calls. A refused selection leaves everything
    /// exactly as it was — no code cleared, no re-price — so a mistaken call cannot quietly discount an
    /// order the student asked to pay in full.
    func select(_ newChoice: CheckoutChoice) {
        guard newChoice != choice, isChoiceEnabled(newChoice) else { return }
        choice = newChoice
    }

    /// Returns to "Pay full price": unlocks both savings, clears the code and resets the wallet share.
    ///
    /// The one way out of either saving, and the reason there is exactly one. Removing in three steps
    /// (unlock, clear, reset) would let a caller reach a half-state — full price with a 50 % share
    /// still selected, say — so it is one call that leaves no trace of the choice behind. "Pay full
    /// price" calls it too: pressing the option you are already on has to do the same thing as the
    /// Remove button, or the two would disagree about what "full price" means.
    func removeChoice() {
        // The share first, so the re-price below already has the default in it.
        walletPercent = CheckoutViewModel.walletPercentChoices[0]

        let wasAlreadyFullPrice = choice == .fullPrice
        // Assigning runs `choice`'s own `didSet`, which clears the code and re-prices.
        choice = .fullPrice

        if wasAlreadyFullPrice {
            // Nothing changed, so nothing re-priced — do the same work explicitly.
            clearPromo()
        }
    }

    // MARK: Bound state

    /// The promo-code field (L03). Only drawn for the `.coupon` choice.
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

    /// The stars the account has EARNED, before anything was spent. Shown on the coupon card.
    private(set) var earnedStars = 0

    /// The stars already consumed by USED coupons.
    private(set) var spentStars = 0

    /// The three figures the coupon card's own numbers come from.
    ///
    /// One value rather than three loose integers so the card cannot show an earned count from one
    /// read beside an available count from another, and so `available` is `earned - spent` by
    /// construction rather than by a subtraction each screen would have to remember.
    struct StarLedger: Equatable, Sendable {
        var earned = 0
        var spent = 0

        /// What is left to spend. Never negative: a coupon list cannot spend more than was earned.
        var available: Int { max(0, earned - spent) }
    }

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

    /// The stars EARNED and the stars already SPENT, for the coupon card's three figures.
    ///
    /// `nil` for a caller that can only report the balance — a test, or a preview. The ledger is then
    /// derived from that balance (all of it earned, none spent), which is the only reading a single
    /// number supports, rather than a screen that says "Used before 0" from a source that never
    /// looked.
    private let starLedger: (@MainActor () async -> StarLedger)?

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
        starLedger: (@MainActor () async -> StarLedger)? = nil,
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.plan = plan
        self.term = term
        self.rewardCoupons = rewardCoupons
        self.store = store
        self.wallet = wallet
        self.starBalance = starBalance
        self.starLedger = starLedger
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

    /// Whether the reward-coupon offer is shown: the coupon choice is selected, a usable coupon
    /// exists and none is applied yet.
    var canApplyRewardCoupon: Bool {
        choice == .coupon && availableCoupon != nil && appliedRewardCoupon == nil
    }

    /// Whether the code field — and the reward-coupon offer above it — is drawn at all.
    ///
    /// The third choice owns the code, so the field does not exist on the other two: a visible field
    /// that silently refuses a code would be worse than no field.
    var showsPromoField: Bool { choice == .coupon }

    /// The store credit this order could spend: the balance already held plus the unused value of the
    /// plan being moved off. Read-only — nothing is spent until the payment succeeds.
    var availableWalletCreditFils: Int { walletBalanceFils + upgradeCreditFils }

    /// The price the wallet's percentage is taken from, in fils: the catalogue's price less any
    /// discount that is applied.
    ///
    /// Read this way rather than from `order.walletFils`, which is already net of the credit — a
    /// percentage of a number the percentage produced would shrink on every re-price. A code belongs
    /// to another choice, so in practice the discount is 0 whenever the wallet is in use; subtracting
    /// it anyway keeps the arithmetic true if the two ever meet.
    var walletBasePriceFils: Int {
        guard let list = listPriceFils else { return 0 }
        let discount = appliedPromo.map { $0.discountFils(on: list) } ?? 0
        return max(0, list - discount)
    }

    /// The chosen percentage of the price, ROUNDED DOWN to the fil.
    ///
    /// Integer division truncates, and both operands are non-negative, so the result is the floor —
    /// the only direction a credit may round, because rounding up would take a fil the student did not
    /// agree to. A share that does not divide evenly loses the remainder rather than charging for it.
    ///
    /// This is what the offer is; it is not yet what is spent. See `walletAppliedFils`.
    var walletShareFils: Int { walletBasePriceFils * walletPercent / 100 }

    /// What this order will actually take from the wallet: the chosen share, capped at the credit the
    /// account really has.
    ///
    /// The cap is what makes a 50 % choice on a small balance take the balance instead of failing, and
    /// it is the number handed to `Order.build` — so the row, the total and the charge are all this
    /// one figure.
    var walletAppliedFils: Int { min(walletShareFils, availableWalletCreditFils) }

    /// Whether the wallet choice can be taken. At zero there is nothing to spend, and the choice is
    /// drawn disabled with the reason in its own line rather than hidden.
    ///
    /// Read from the CREDIT, not from `walletBalanceFils`: an upgrade creates credit, and a student
    /// moving from Plus to Pro with an empty balance does have something to spend.
    var canUseWallet: Bool { availableWalletCreditFils > 0 }

    /// Whether the wallet line is drawn: credit is being applied, from the balance or from the plan
    /// being moved off.
    var hasWalletCredit: Bool { (order?.walletFils ?? 0) > 0 }

    /// Whether the wallet covers the whole order, so no payment method is needed at all.
    var isCoveredByWallet: Bool { order.map { $0.totalFils == 0 } ?? false }

    /// The sentence shown when this month's one discount has already been taken.
    ///
    /// Shown as standing feedback under the code field rather than only after a failed attempt, so
    /// a student does not type a code that was never going to work. Silent unless the code choice is
    /// selected, because that is the only time the field exists.
    var discountBlockedNote: String? {
        guard choice == .coupon else { return nil }
        return discountUsedThisMonth ? L10n.subscriptionDiscountUsedThisMonth.string : nil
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

    /// The summary's wallet row, named with the share it takes: "Wallet (50%)".
    ///
    /// Replaces the bare "Wallet" label the row used before the percentage existed — a row that says
    /// only "Wallet" cannot explain why the figure is what it is.
    var walletRowLabel: String { L10n.subscriptionWalletPercentLine.string(walletPercent) }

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

    // MARK: The one choice (L03)

    /// The choice group's name, used as its visible heading and as its accessible label.
    var choiceHeading: String { L10n.subscriptionChoiceHeading.string }

    /// The Remove control under the choice in use.
    var removeChoiceTitle: String { L10n.subscriptionChoiceRemove.string }

    /// What VoiceOver announces for it. "Remove" alone does not say what it removes, and next to a
    /// money summary it could be read as removing a row.
    var removeChoiceAccessibilityLabel: String { L10n.subscriptionChoiceRemoveLabel.string }

    func choiceTitle(_ choice: CheckoutChoice) -> String {
        switch choice {
        case .fullPrice: L10n.subscriptionChoiceFullPrice.string
        // The balance is IN the label, because "use wallet" without a number asks the student to
        // pick a payment they cannot size up. It is the credit this order could actually spend.
        case .wallet: L10n.subscriptionChoiceWallet.string(MoneyText.price(availableWalletCreditFils))
        case .coupon: L10n.subscriptionChoiceCoupon.string
        }
    }

    /// The supporting line under each choice — required by `SFRadioCard`, and here it carries the
    /// one fact that makes the choice answerable, including WHY a choice cannot be taken.
    ///
    /// THE LOCK COMES FIRST. When the other saving is in use, the reason this card is unavailable is
    /// the lock rather than anything about the card itself, so the sentence names the way out. The
    /// wallet's "no credit" sentence is kept for the case it has always covered — nothing to spend and
    /// nothing locked — because "you have no store credit" is the more useful truth there.
    func choiceDetail(_ choice: CheckoutChoice) -> String {
        guard !isChoiceLocked(choice) else { return L10n.subscriptionChoiceLocked.string }

        return switch choice {
        case .fullPrice:
            L10n.subscriptionChoiceFullPriceDetail.string
        case .wallet:
            canUseWallet
                ? L10n.subscriptionChoiceWalletDetail.string
                : L10n.subscriptionChoiceWalletEmpty.string
        case .coupon:
            L10n.subscriptionChoiceCouponDetail.string
        }
    }

    /// Whether a choice is locked by the one in use.
    ///
    /// The wallet and the coupon are the two SAVINGS, and an order carries one of them. "Pay full
    /// price" is never locked — it is the neutral state both of them are removed back to — and a choice
    /// never locks itself.
    func isChoiceLocked(_ candidate: CheckoutChoice) -> Bool {
        switch candidate {
        case .fullPrice:
            return false
        case .wallet:
            return choice == .coupon
        case .coupon:
            return choice == .wallet
        }
    }

    /// Whether a choice can be taken at all: not locked, and — for the wallet — something to spend.
    func isChoiceEnabled(_ choice: CheckoutChoice) -> Bool {
        guard !isChoiceLocked(choice) else { return false }
        return choice != .wallet || canUseWallet
    }

    /// Whether the Remove control is drawn under a choice: only under the one in use, and only for the
    /// two savings. "Pay full price" IS the removal, so a Remove button under it would be a button that
    /// removes nothing.
    func showsRemove(for candidate: CheckoutChoice) -> Bool {
        candidate != .fullPrice && choice == candidate
    }

    /// "30 %" — one of the three shares, as a chip.
    func walletPercentTitle(_ percent: Int) -> String {
        L10n.subscriptionWalletPercent.string(percent)
    }

    /// The chip row is drawn only when the wallet is the choice AND there is credit to divide.
    ///
    /// A disabled choice has nothing to divide, and three chips under it would offer a decision the
    /// screen will not honour.
    var showsWalletPercentChoices: Bool { choice == .wallet && canUseWallet }

    /// "You pay BHD 2.030 · BHD 1.130 stays in your wallet" — the two amounts the choice really
    /// produces.
    ///
    /// WHY THIS LINE EXISTS. The three chips name a percentage, and a percentage of a price is not a
    /// payment once the credit is capped: a 50 % choice on a BHD 2.000 balance pays less than half.
    /// This states the outcome in money — what the card is asked for, and what is left in the wallet —
    /// so the summary never asks the student to do the arithmetic that the wallet row alone hides.
    ///
    /// The first figure comes from the ORDER, which is what the pay button will charge, rather than
    /// being recomputed here; the second is the credit less what this order takes.
    var walletSplitNote: String? {
        guard showsWalletPercentChoices, let order else { return nil }
        let stays = max(0, availableWalletCreditFils - order.walletFils)
        return L10n.subscriptionChoiceWalletSplit.string(
            MoneyText.price(order.totalFils),
            MoneyText.price(stays)
        )
    }

    /// The note under the summary when an upgrade earns credit that this order does not spend.
    ///
    /// The full unused value of the old plan goes to the wallet whether or not it is used here, so a
    /// student paying full price still gains it — and a summary that stayed silent about money
    /// arriving later would be the only screen in the flow not to mention it. `nil` when there is no
    /// credit, or when it is already on screen in the wallet row.
    var upgradeCreditNote: String? {
        guard upgradeCreditFils > 0, choice != .wallet else { return nil }
        return L10n.subscriptionUpgradeCreditNote.string(MoneyText.price(upgradeCreditFils))
    }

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

    // MARK: The stars card (coupon choice)

    /// Whether the stars card is drawn: it belongs to the coupon choice, above the code field.
    var showsStarsCard: Bool { choice == .coupon }

    /// "Your stars" — the card's title.
    ///
    /// Its own key rather than `starsYouHaveLabel`: the title names the card, while "You have" is the
    /// label under one of the three numbers, and one string asked to do both would have to be wrong
    /// in one of the two places.
    var starsCardTitle: String { L10n.subscriptionStarsTitle.string }

    var starsEarnedLabel: String { L10n.subscriptionStarsEarned.string }
    var starsUsedBeforeLabel: String { L10n.subscriptionStarsUsedBefore.string }
    var starsYouHaveLabel: String { L10n.subscriptionStarsYouHave.string }

    var starsEarnedValue: String { earnedStars.formatted() }
    var starsUsedBeforeValue: String { spentStars.formatted() }
    var starsYouHaveValue: String { availableStars.formatted() }

    /// "Stars are used only after the payment succeeds." — the note the card ends on, because
    /// applying a coupon here spends nothing.
    var starsAfterPaymentNote: String { L10n.subscriptionStarsAfterPayment.string }

    /// The tier that pays for THIS plan. The card quotes its star cost and its money from here, so
    /// neither figure is typed on the screen.
    var starsTier: RewardTier? { RewardTier.tier(for: plan) }

    /// The coupon the card is describing: the one applied, else the one still on offer.
    var starsCoupon: RewardCoupon? {
        appliedRewardCoupon ?? (showsStarsCard ? availableCoupon : nil)
    }

    /// "6% off" — the coupon's share of the list price for the SELECTED term, rounded.
    ///
    /// Both operands come from the rules: `RewardTier.amountFils` for the money and
    /// `PaymentCatalogue` (through `listPriceFils`) for the price it is taken off.
    var starsPercentOffText: String? {
        let tier = starsTier ?? starsCoupon.flatMap { RewardTier.tier(for: $0.plan) }
        guard let tier, let list = listPriceFils, list > 0 else { return nil }
        let percent = Int((Double(tier.amountFils) / Double(list) * 100).rounded())
        return L10n.subscriptionStarsPercentOff.string(percent)
    }

    /// "This coupon uses 50 stars" — the coupon's own tier, not the balance.
    var couponStarsUsedText: String? {
        guard let coupon = starsCoupon, let tier = RewardTier.tier(for: coupon.plan) else { return nil }
        return L10n.subscriptionStarsCouponUses.string(tier.requiredStars)
    }

    /// "20 left" — what the account keeps once this coupon is spent.
    var couponStarsLeftText: String? {
        guard let coupon = starsCoupon, let tier = RewardTier.tier(for: coupon.plan) else { return nil }
        return L10n.subscriptionStarsLeft.string(max(0, availableStars - tier.requiredStars))
    }

    /// "You pay BHD 6.920 instead of BHD 7.500".
    ///
    /// Before it is applied the figure is the list price less the coupon's own amount; after it is
    /// applied the ORDER is the truth, so the sentence and the summary's total cannot disagree.
    var couponPayInsteadText: String? {
        guard let coupon = starsCoupon, let list = listPriceFils else { return nil }
        let pay = appliedRewardCoupon != nil
            ? (order?.totalFils ?? max(0, list - coupon.amountFils))
            : max(0, list - coupon.amountFils)
        return L10n.subscriptionStarsPayInstead.string(MoneyText.price(pay), MoneyText.price(list))
    }

    /// "30 more stars to get BHD 0.580 off Plus" — the line shown when no coupon can be offered yet.
    ///
    /// `nil` while a coupon IS available or applied, so the two statements never sit together.
    var starsShortfallText: String? {
        guard showsStarsCard, starsCoupon == nil, let tier = starsTier else { return nil }
        let remaining = max(0, tier.requiredStars - availableStars)
        guard remaining > 0 else { return nil }
        return L10n.subscriptionStarsMoreToGet.string(
            remaining,
            MoneyText.price(tier.amountFils),
            tier.plan.displayName
        )
    }

    /// "50 stars = BHD 0.580 off Plus (6% off)" for every tier, priced at the SELECTED term so the
    /// percentage quoted is the one this checkout would really take.
    var starsTierExamples: [String] {
        RewardTier.allCases.compactMap { tier in
            guard let list = PaymentCatalogue.priceInFils(tier.plan, term), list > 0 else { return nil }
            let percent = Int((Double(tier.amountFils) / Double(list) * 100).rounded())
            return L10n.subscriptionStarsTierExample.string(
                tier.requiredStars,
                MoneyText.price(tier.amountFils),
                tier.plan.displayName,
                percent
            )
        }
    }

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

    /// The wallet row: −BHD 2.250, drawn from the balance the account holds plus the unused value of
    /// the plan it is moving off, and labelled with the share the student CHOSE.
    ///
    /// One row rather than two, because both are store credit by the time the order is priced: the
    /// upgrade credit is written to the ledger by the successful payment, and the summary is showing
    /// what will have happened, not two different kinds of money.
    ///
    /// "Wallet (50%)" — the percentage is part of the label because the amount alone cannot say how the
    /// figure was arrived at, and the choice above it is the one fact the row depends on. The amount is
    /// always the APPLIED figure (`order.walletFils`), never the offer: on a small balance a 50 % choice
    /// takes less, and `walletSplitNote` under the choices says so in money.
    var walletRow: DetailRow? {
        guard let order, order.walletFils > 0 else { return nil }
        return DetailRow(
            id: "wallet",
            label: walletRowLabel,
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

        // Earned and spent, when the caller can tell them apart. A caller that cannot gets the one
        // reading a balance supports: everything earned, nothing spent.
        if let starLedger {
            let ledger = await starLedger()
            earnedStars = ledger.earned
            spentStars = ledger.spent
        } else {
            earnedStars = balance
            spentStars = 0
        }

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
        // Only the code choice takes a code. The field is not drawn on the other two, so this is a
        // guard rather than a message: a caller that got here without the field has a bug, and
        // silently discounting an order the student chose to pay in full would be the wrong fix.
        guard choice == .coupon else { return }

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

    /// Rebuilds the priced order from the current choice, discount and upgrade credit.
    ///
    /// TWO DIFFERENT KINDS OF CREDIT, and the distinction is the whole of item 3 and item 4:
    ///
    ///  · What this order SPENDS is passed to `Order.build`, and only the wallet choice spends
    ///    anything. It is the chosen PERCENTAGE of the price, capped at the credit the account holds —
    ///    `walletAppliedFils`, one figure the row, the total, the charge and the receipt all read. On
    ///    full price or a code the order carries `walletFils == 0`, so those three agree that no
    ///    credit left the account.
    ///
    ///  · What this order CREATES is the unused value of the plan being moved off, and that is
    ///    credited in FULL — `pendingCreditFils = upgradeCreditFils`, never capped at the part the
    ///    order happened to consume. A student who upgrades for a month and spends 30 % of the old
    ///    period's value keeps all of it in the wallet. The gateway writes that credit only on a
    ///    SUCCESSFUL charge (`SimulatedTapGateway.writeWalletRows`), so a declined order still
    ///    writes nothing at all.
    private func rebuild() {
        let credit = choice == .wallet ? walletAppliedFils : 0
        var priced = try? Order.build(
            uid: uid,
            plan: plan,
            term: term,
            promo: appliedPromo,
            walletCreditFils: credit,
            now: now()
        )
        // The credit this order CREATES, in full, so the gateway can write the ledger row a
        // successful plan change produces — and so a decline writes none of it.
        priced?.pendingCreditFils = upgradeCreditFils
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
