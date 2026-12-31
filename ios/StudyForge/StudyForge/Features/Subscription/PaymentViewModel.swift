//
//  PaymentViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for the payment flow: L04 method select, L07 processing,
//  L08 success receipt and L09 failure (docs/03 §L, all P0).
//
//  WHY THE FOUR SCREENS ARE ONE PHASE MACHINE
//  ------------------------------------------
//  The design draws them as separate frames, but they are one transaction with one state:
//  choosing a method, the charge in flight, and then either a receipt or a reason. Modelling
//  them as an enum means the UI cannot show a receipt and a failure at once, and it cannot
//  forget to stop showing "processing" — the two bugs this kind of flow actually ships with.
//

import Foundation

@MainActor
@Observable
final class PaymentViewModel {

    /// Where the transaction is (L04 → L07 → L08 / L09).
    enum Phase: Equatable {
        case choosing
        case processing
        case succeeded(receipt: PaymentRecord, subscription: Subscription)
        case failed(reason: PaymentFailureReason)
    }

    /// The outcome a simulated payment sheet asks the student to choose.
    ///
    /// The academic delivery path shows a clearly labelled simulation for Card, BenefitPay and
    /// Apple Pay (docs/F13-FINAL-IMPLEMENTATION.md). The sheet reports which outcome the student
    /// picked and the view model decides what that means — so the sheet never touches the gateway
    /// or the phase itself, and every outcome stays reachable without a real provider.
    enum DemoResult: Sendable {
        case confirmed
        case failed(PaymentFailureReason)
        case pending
        case cancelled
    }

    // MARK: Bound state

    /// The selected payment method (L04), or `nil` until the student picks one.
    ///
    /// NOTHING IS PRE-SELECTED. The screen asks "how would you like to pay?", and a pre-ticked Card is
    /// an answer the student never gave — the one that also starts a charge against a card they may
    /// not have. So the picker starts empty and Pay starts disabled; the only order that needs no
    /// answer is one the wallet already covers, and `canPay` is the single place that says so.
    var method: PaymentMethod?

    private(set) var phase: Phase = .choosing

    /// A failure that happened BEFORE a charge — e.g. no signed-in account. Distinct from
    /// a declined payment, which the failure screen renders.
    private(set) var error: AppError?

    let order: Order

    private let gateway: any PaymentGateway

    /// Where the student's saved cards live, read to resolve which card a Card payment uses.
    ///
    /// Injected like the gateway, and for the same reason: this type has to be constructible in a
    /// test with no container, no disk and no Firebase project. Every read is scoped to
    /// `order.uid`, which is why no uid parameter is needed — the order already names the account
    /// the money comes from, and a card read for any other account would be a bug.
    private let savedCards: any SavedCardStore

    /// Where the account's reward coupons live, and the coupon this checkout offered.
    ///
    /// The coupon is spent HERE and nowhere earlier: applying it to the order summary writes
    /// nothing, so a decline — or a student who changes their mind on this screen — must leave the
    /// reward usable. Optional so a payment that carries no coupon needs no store at all.
    private let rewardCoupons: (any RewardCouponStore)?
    private let rewardCoupon: RewardCoupon?

    /// The clock the coupon's `usedAt` is stamped with, injected so a test can pin it.
    private let now: () -> Date

    /// The card a Card payment would use, or `nil` when the student has saved none.
    private(set) var defaultCard: SavedCard?

    /// Whether `defaultCard` reflects a completed read.
    ///
    /// Kept apart from `defaultCard == nil` so the screen can tell "no card saved" from "not read
    /// yet": the hint belongs to the first and must not flash during the second.
    private(set) var hasLoadedCards = false

    init(
        order: Order,
        gateway: any PaymentGateway,
        savedCards: any SavedCardStore,
        rewardCoupons: (any RewardCouponStore)? = nil,
        rewardCoupon: RewardCoupon? = nil,
        now: @escaping () -> Date = { .now }
    ) {
        self.order = order
        self.gateway = gateway
        self.savedCards = savedCards
        self.rewardCoupons = rewardCoupons
        self.rewardCoupon = rewardCoupon
        self.now = now
    }

    // MARK: Derived

    /// The methods L04 offers, in the enum's declarative order.
    ///
    /// KNET is deliberately NOT offered in this sprint's simulated flow: the order summary on L03
    /// names card, BenefitPay and Apple Pay, and a fourth row on the next screen would contradict
    /// the sentence the student just read. This filters the MENU, not the data model — the `knet`
    /// case, `PaymentRecord`, every gateway, the backend and `methodName(_:)` still understand it,
    /// so a stored KNET receipt (from Tap, or from a student's history) still renders and is still
    /// labelled "KNET". Removing the case instead would break reading those records.
    var methods: [PaymentMethod] { PaymentMethod.allCases.filter { $0 != .knet } }

    var isProcessing: Bool { if case .processing = phase { return true }; return false }

    /// Whether the selected method cannot be charged without a saved card.
    ///
    /// Only Card: BenefitPay and Apple Pay hand the student off to their own flow, and the card
    /// list has nothing to say about them. `false` while nothing is selected — Card's requirement
    /// only applies once Card is the choice.
    var requiresSavedCard: Bool { method == PaymentMethod.card }

    /// Whether a payment method is needed at all.
    ///
    /// A wallet that covers the order needs no card: charging BHD 0.000 to a card to satisfy a
    /// screen would be theatre, and the design says so — "if it covers the total, no payment method
    /// is needed".
    var requiresPaymentMethod: Bool { order.totalFils > 0 }

    /// The credit this order spends, for the note on the method screen.
    var walletAppliedFils: Int { order.walletFils }

    /// "Your wallet covers this order." — the note shown instead of a method picker.
    var walletCoversNote: String { L10n.subscriptionWalletCoversOrder.string }

    /// The sandbox hint: which card number the simulated gateway declines.
    ///
    /// Said on the method screen rather than discovered by the tester, because an unexplained
    /// decline reads as a bug in the app rather than as a feature of the sandbox.
    var sandboxDeclineHint: String { L10n.subscriptionSandboxDeclineHint.string }

    /// Whether Pay can start.
    ///
    /// THREE CONDITIONS, in the order the screen asks them: an order the wallet covers needs no method
    /// at all; any other order needs one to have been CHOSEN — nothing is pre-selected; and a Card
    /// payment needs a card to charge.
    ///
    /// False until the card read completes, which is the safe direction: a button that starts
    /// disabled cannot charge a card the app has not confirmed exists.
    var canPay: Bool {
        guard requiresPaymentMethod else { return true }
        guard let chosen = method else { return false }
        return chosen != PaymentMethod.card || defaultCard != nil
    }

    /// The hint under Pay when no method has been chosen yet: "Choose how to pay".
    ///
    /// The one thing standing between the student and a payment whose price they have already accepted.
    /// `nil` once a method is chosen, and `nil` on a wallet-covered order — which needs no answer at all,
    /// so telling the student to choose one would be asking for something that does not matter.
    var chooseMethodHint: String? {
        requiresPaymentMethod && method == nil ? L10n.subscriptionChooseMethodHint.string : nil
    }

    /// The Card row's second line: "Visa •••• 4242 · default", or "Add a card" when none is saved.
    ///
    /// It names the DEFAULT card rather than the first one, because that is the card `pay()` would
    /// use — the row and the button must not disagree about which card is behind the payment.
    var cardRowSummary: String {
        guard let defaultCard else { return L10n.savedCardsAdd.string }
        let line = L10n.savedCardsCardLine.string(defaultCard.brand, defaultCard.last4)
        // "default" belongs to the DEFAULT METHOD alone. While another method holds that role the
        // Card row still says which card would be used, but must not claim a status it does not have.
        return method == .card ? L10n.savedCardsDefaultLine.string(line) : line
    }

    /// The hint under Pay when a Card payment has no card to use.
    ///
    /// `nil` in every other state: no card selected, a card already saved, or a read that has not
    /// finished — none of those is something the student has to fix.
    var cardRequiredHint: String? {
        requiresPaymentMethod && requiresSavedCard && hasLoadedCards && defaultCard == nil
            ? L10n.subscriptionCardRequiredHint.string
            : nil
    }

    var receipt: PaymentRecord? {
        if case .succeeded(let receipt, _) = phase { return receipt }
        return nil
    }

    var failureReason: PaymentFailureReason? {
        if case .failed(let reason) = phase { return reason }
        return nil
    }

    /// Whether the L09 failure screen should offer "Retry" for the SAME method or only
    /// "Try another method". A declined card will decline again; a timeout may not.
    var canRetrySameMethod: Bool { failureReason?.isRetryable ?? false }

    // MARK: Copy

    var title: String { L10n.subscriptionPaymentTitle.string }
    var methodTitle: String { L10n.subscriptionMethodTitle.string }
    var secureNote: String { L10n.subscriptionSecureNote.string }
    var redirectNote: String { L10n.subscriptionRedirectNote.string }
    var processingTitle: String { L10n.subscriptionProcessing.string }
    var processingNote: String { L10n.subscriptionProcessingNote.string }
    var neverDoubleTitle: String { L10n.subscriptionNeverDouble.string }
    var successTitle: String { L10n.subscriptionSuccessTitle.string }
    var receiptTitle: String { L10n.subscriptionReceipt.string }
    var unlockedTitle: String { L10n.subscriptionUnlocked.string }
    var failedTitle: String { L10n.subscriptionFailedTitle.string }
    var retryTitle: String { L10n.commonRetry.string }
    var otherMethodTitle: String { L10n.subscriptionOtherMethod.string }
    var doneTitle: String { L10n.commonDone.string }

    /// The primary button: "Pay BHD 4.900", or "Complete order" when the wallet covers everything.
    var payTitle: String {
        requiresPaymentMethod
            ? L10n.subscriptionPay.string(MoneyText.price(order.totalFils))
            : L10n.subscriptionCompleteOrder.string
    }

    var successBody: String {
        guard let subscription = subscriptionFromPhase else { return "" }
        return L10n.subscriptionSuccessBody.string(subscription.plan.displayName)
    }

    private var subscriptionFromPhase: Subscription? {
        if case .succeeded(_, let subscription) = phase { return subscription }
        return nil
    }

    // MARK: Labels

    func methodName(_ method: PaymentMethod) -> String {
        switch method {
        case .card: L10n.subscriptionMethodCard.string
        case .benefitPay: L10n.subscriptionMethodBenefitPay.string
        case .applePay: L10n.subscriptionMethodApplePay.string
        case .knet: L10n.subscriptionMethodKnet.string
        }
    }

    /// The method as the receipt shows it — with the last four when there is a card.
    ///
    /// A wallet-only order names the WALLET: no payment method took any money, and printing "Card"
    /// over a charge the card never saw would be a receipt that lies about how it was paid.
    func receiptMethodLabel(_ receipt: PaymentRecord) -> String {
        if receipt.amountFils == 0 && receipt.walletFils > 0 {
            return L10n.subscriptionWallet.string
        }
        var label = methodName(receipt.method)
        if let last4 = receipt.last4 {
            label += " \(L10n.subscriptionCardEnding.string(last4))"
        }
        return label
    }

    /// The receipt's money rows, in the order a receipt reads: total, wallet, charge.
    ///
    /// THREE AMOUNTS, NOT ONE. `amountFils` is what the card was charged and `walletFils` is what
    /// store credit covered, so a receipt that printed only the charge would report a wallet-covered
    /// order as free, and one that printed only the total would never say what left the card. The
    /// total comes first because it is what the period cost; the two rows under it explain it.
    func receiptRows(_ receipt: PaymentRecord) -> [DetailRow] {
        var rows = [
            DetailRow(
                id: "total",
                label: L10n.subscriptionReceiptTotal.string,
                value: MoneyText.price(receipt.fullTotalFils)
            ),
        ]

        // Only when the wallet actually paid part of it: a "From wallet BHD 0.000" row on every receipt
        // is noise, and noise on a receipt is what makes people stop reading it.
        if receipt.walletFils > 0 {
            rows.append(DetailRow(
                id: "wallet",
                label: L10n.subscriptionReceiptWallet.string,
                value: MoneyText.price(receipt.walletFils)
            ))
        }

        rows.append(contentsOf: [
            DetailRow(
                id: "charged",
                label: L10n.subscriptionReceiptChargedNow.string,
                value: MoneyText.price(receipt.amountFils)
            ),
            DetailRow(
                id: "method",
                label: L10n.subscriptionReceiptMethod.string,
                value: receiptMethodLabel(receipt)
            ),
            DetailRow(
                id: "reference",
                label: L10n.subscriptionReceiptReference.string,
                value: receipt.tapChargeId
            ),
            DetailRow(
                id: "date",
                label: L10n.subscriptionReceiptDate.string,
                value: receipt.paidAt.formatted(date: .abbreviated, time: .shortened)
            ),
        ])

        return rows
    }

    /// L08's "unlocked features" — the entitlements of the plan just bought, read from the
    /// catalogue so the receipt cannot promise something the plan does not include.
    ///
    /// R25. This list used to carry two more rows, *materials included* and *group spaces*, and
    /// neither limit was enforced anywhere in the app — the catalogue values behind them existed
    /// only for display. A receipt that promises a limit nobody applies is a promise the product
    /// does not keep, so the owner's decision (docs/09 §1, 28 Oct 2026) was to stop advertising
    /// them rather than to invent caps across F02's library and F09's groups at the last minute.
    ///
    /// What remains is only what is genuinely true: the cloud-generation allowance, which
    /// `AICostGovernor` enforces, and — from the footer of the same screen — on-device AI, which is
    /// unlimited on every tier including Free.
    func unlockedRows(_ plan: SubscriptionPlan) -> [DetailRow] {
        let unlimited = L10n.subscriptionUnlimited.string

        // `monthlyAIGenerationLimit` uses `Int.max` for unlimited, so it is masked here.
        let ai = plan.monthlyAIGenerationLimit == .max ? unlimited : "\(plan.monthlyAIGenerationLimit)"

        return [
            DetailRow(id: "ai", label: L10n.subscriptionFeatureAI.string, value: ai),
        ]
    }

    // MARK: Actions

    /// Reads the account's saved cards so the Card row can name the card a payment would use.
    ///
    /// A store failure is deliberately NOT surfaced as a screen error: the picker still works for
    /// BenefitPay and Apple Pay, and a card list that could not be read must not look like a
    /// declined payment. It leaves `defaultCard` nil, which disables Card — the safe direction,
    /// because a disabled button charges nothing.
    func loadSavedCards() async {
        let cards = (try? await savedCards.cards(for: order.uid)) ?? []
        defaultCard = SavedCardRules.normalised(cards).first(where: \.isDefault)
        hasLoadedCards = true
    }

    /// Takes the card the student chose (or just saved) on the saved-cards screen.
    ///
    /// It does NOT charge: the card selects what Pay would use, and pressing Pay stays the
    /// student's decision. `hasLoadedCards` is set because the card came from the store, which the
    /// saved-cards screen has just read and written.
    func selectCard(_ card: SavedCard) {
        defaultCard = card
        hasLoadedCards = true
        error = nil
    }

    /// Requests the charge. On success the ENTITLEMENT comes back from the gateway, which
    /// is the only writer of it — this view model never decides that a plan is owned.
    func pay() async {
        guard !isProcessing else { return }
        // A Card payment with no saved card has nothing to charge: refuse BEFORE the gateway is
        // asked, so the screen cannot begin a payment the student has no card for. The button is
        // disabled in this state too; this is the second lock, not the only one.
        guard canPay else { return }
        error = nil
        phase = .processing

        // `method` is nil ONLY on an order the wallet covers outright — `canPay` above let us through
        // without one. The gateway's signature takes a method, because a receipt records how a payment
        // was made, so that case keeps the value this flow has always written for it. It surfaces
        // nowhere: a zero charge is labelled "Wallet" by `receiptMethodLabel`, because its credit paid
        // it and no card ever saw it.
        let payingMethod: PaymentMethod = method ?? .card

        do {
            var charged = order
            // The card's last four are attached ONLY when a card is what pays: a wallet-only order
            // has no card behind it, and attaching the default card's digits would both put the
            // wrong method on the receipt and hand the sandbox's 0002 rule a card that was never
            // used. That rule therefore only ever sees a real card charge.
            if payingMethod == .card && order.totalFils > 0 {
                charged.cardLast4 = defaultCard?.last4
            }
            switch try await gateway.startCheckout(order: charged, method: payingMethod) {
            case .succeeded(let subscription, let receipt):
                phase = .succeeded(receipt: receipt, subscription: subscription)
                // Spent LAST, and only now: the reward is consumed by money actually moving, so a
                // decline below leaves the coupon usable.
                await spendRewardCoupon()
            case .failed(let reason):
                phase = .failed(reason: reason)
            case .cancelled:
                phase = .choosing
            }
        } catch {
            // A thrown error means the charge never started (no session, bad plan). Show it
            // and return to choosing, so the student can act on it.
            self.error = AppError.from(error)
            phase = .choosing
        }
    }

    /// Marks the checkout's reward coupon spent, once the payment has succeeded.
    ///
    /// Marked by the coupon's unique id, not its code: a tier can be issued more than once, and a
    /// lapsed coupon sharing the code must not be the row that gets stamped. That is also what makes
    /// the stars leave the balance at the right moment — the voucher is spent here and nowhere else.
    ///
    /// A store failure is deliberately swallowed: the payment HAS gone through, and turning a
    /// successful purchase into a failed screen because a discount marker could not be written would
    /// be a worse outcome than a coupon that stays usable. No money moves either way.
    private func spendRewardCoupon() async {
        guard let coupon = rewardCoupon, let rewardCoupons else { return }
        _ = try? await rewardCoupons.markUsed(coupon.id, for: order.uid, at: now())
    }

    /// L09's "try another method" — back to the picker with the failure cleared.
    func chooseAnotherMethod() {
        error = nil
        phase = .choosing
    }
}
