//
//  PaywallViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for L01 (`118_Paywall_Plans_{M3}`), the plan chooser.
//
//  WHY IT READS THE ENTITLEMENT ON APPEAR
//  --------------------------------------
//  "Restore purchases" is not a rare recovery action here; it is the normal path, because
//  the entitlement lives server-side and the device remembers nothing about it. So the
//  screen starts by asking the source of truth what the account owns, and marks the
//  current plan from that answer rather than from anything it was told.
//

import Foundation

@MainActor
@Observable
final class PaywallViewModel {

    // MARK: Bound state

    /// The monthly / annual toggle (L01).
    var term: BillingTerm = .annual

    /// The plan the carets flow into checkout from.
    var selectedPlan: SubscriptionPlan = PaymentCatalogue.recommendedPlan

    /// The entitlement as last read. `loaded(nil)` means "no subscription yet".
    private(set) var state: LoadState<Subscription?> = .idle

    private(set) var isRestoring = false

    private let uid: String
    private let gateway: any PaymentGateway

    init(uid: String, store: any SubscriptionStore, gateway: any PaymentGateway) {
        self.uid = uid
        self.gateway = gateway
        // `store` is accepted for symmetry with the other screens and so a caller can pass
        // the same pair everywhere; the paywall itself only reads through the gateway, so
        // that there is exactly one way to learn what an account owns.
    }

    // MARK: Derived

    var plans: [SubscriptionPlan] { PaymentCatalogue.purchasablePlans }
    var subscription: Subscription? { state.value ?? nil }

    /// The plan the account is ON — and an EXPIRED paid plan is not one.
    ///
    /// An ended Pro period must read as Free, or the paywall would mark Pro "Current plan", refuse
    /// to sell it again, and hide Plus behind a period that is over — a student locked out of
    /// everything they could actually buy. A CANCELLED plan still inside its period stays current,
    /// which is the whole point of cancelling at period end.
    var currentPlan: SubscriptionPlan {
        guard let subscription, subscription.isEntitled else { return .free }
        return subscription.plan
    }
    var isPremium: Bool { subscription?.isPremium ?? false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error }

    // MARK: Copy

    var title: String { L10n.subscriptionPaywallTitle.string }
    var subtitle: String { L10n.subscriptionPaywallSubtitle.string }
    var monthlyTitle: String { L10n.subscriptionTermMonthly.string }
    var annualTitle: String { L10n.subscriptionTermAnnual.string }
    var recommendedTitle: String { L10n.subscriptionRecommended.string }
    var restoreTitle: String { L10n.subscriptionRestore.string }
    var compareTitle: String { L10n.subscriptionCompareTitle.string }
    var currentTitle: String { L10n.subscriptionCurrent.string }
    var perMonthTitle: String { L10n.subscriptionPerMonth.string }

    /// "Continue with Plus" — the primary action names the plan it buys, so the button cannot
    /// disagree with the card that is highlighted above it.
    ///
    /// It re-reads `selectedPlan` on every render, which is why selecting a different card
    /// renames the button instead of leaving it on whatever was selected at first paint.
    var continueTitle: String { continueWithTitle(selectedPlan) }

    /// "Continue with %@" for a named plan. The compare screen's one action always means Plus, so
    /// it asks for Plus by name rather than relying on what happens to be selected.
    func continueWithTitle(_ plan: SubscriptionPlan) -> String {
        L10n.subscriptionContinueWith.string(planName(plan))
    }

    /// "Simulated payment. No money will be charged. VAT 10% is included in the price." — the
    /// footer under the cards.
    ///
    /// Two facts in one sentence on purpose: the flow is simulated (nothing is charged) AND the
    /// prices already contain the tax. The rate comes from the catalogue, never a literal, so the
    /// sentence cannot disagree with the VAT `Order.build` extracts from the same number.
    var simulatedPaymentNote: String {
        L10n.subscriptionSimulatedPayment.string(PaymentCatalogue.vatPercent)
    }

    var upgradeTitle: String { L10n.subscriptionUpgrade.string }

    /// The plan's display name. Reuses `SubscriptionPlan.displayName`, the same value the
    /// home screen and the admin directory already show.
    func planName(_ plan: SubscriptionPlan) -> String { plan.displayName }

    /// The one-line description under each plan's name (L01).
    ///
    /// Three whole sentences rather than one template: they differ in structure, not just in a
    /// number — Free sells the trial, Plus sells the size of the allowance, Pro sells the absence
    /// of a ceiling and owns up to the safeguard it does not have yet. A `%@`-template would
    /// force those three into one shape and lose exactly the distinction the copy is making.
    func tagline(_ plan: SubscriptionPlan) -> String {
        switch plan {
        case .free: L10n.subscriptionTaglineFree.string
        case .plus: L10n.subscriptionTaglinePlus.string
        case .pro: L10n.subscriptionTaglinePro.string
        }
    }

    func isRecommended(_ plan: SubscriptionPlan) -> Bool {
        plan == PaymentCatalogue.recommendedPlan
    }

    func isCurrent(_ plan: SubscriptionPlan) -> Bool { plan == currentPlan }

    /// Whether the account holds Pro (active OR cancelled-but-still-entitled).
    ///
    /// The cancelled case matters: a Pro student who has cancelled still owns Pro until the period
    /// ends, so buying Plus now would take money for a downgrade they did not ask for.
    var proBlocksPlus: Bool { isPremium && currentPlan == .pro }

    /// The term the CURRENT period is billed on, or `nil` when there is no paid period.
    ///
    /// Read because the same plan can still be bought for the OTHER term: a monthly subscriber may
    /// switch to annual now, and an annual one may not switch to monthly until the period ends.
    var currentTerm: BillingTerm? {
        guard let subscription, subscription.isEntitled, subscription.plan.isPaid else {
            return nil
        }
        return subscription.term
    }

    /// Whether `plan` can be bought right now.
    ///
    /// Four refusals, and each is a different sentence on the screen: Free is not bought, the plan
    /// the account already holds cannot be bought again — except monthly → annual, which buys MORE
    /// of the same plan and starts the annual period now — Plus cannot be bought while Pro is
    /// running, and annual → monthly waits until the annual period ends.
    func canBuy(_ plan: SubscriptionPlan) -> Bool {
        guard plan.isPaid else { return false }

        if plan == currentPlan {
            return currentTerm == .monthly && term == .annual
        }

        if plan == .plus && proBlocksPlus { return false }
        return true
    }

    /// "This is your current plan" — what the primary action says instead of a disabled "Continue
    /// with", because a dead button leaves the student guessing why.
    var currentPlanButtonTitle: String { L10n.subscriptionCurrentPlanButton.string }

    /// "Available when your Pro period ends" — the reason Plus is not offered.
    var availableAfterProTitle: String { L10n.subscriptionAvailableAfterPro.string }

    /// "Available when your annual period ends" — the reason a monthly term is not offered to an
    /// annual subscriber. Saying "this is your current plan" there would be true and useless: what
    /// they asked for is the monthly price, and the answer is a date.
    var availableAfterAnnualTitle: String { L10n.subscriptionAvailableAfterAnnual.string }

    /// The primary action's label for whatever is selected.
    var primaryActionTitle: String {
        if canContinue { return continueTitle }
        if selectedPlan == .plus && proBlocksPlus { return availableAfterProTitle }
        if selectedPlan == currentPlan && currentTerm == .annual && term == .monthly {
            return availableAfterAnnualTitle
        }
        return currentPlanButtonTitle
    }

    /// Whether the primary action is a STATEMENT rather than a button.
    ///
    /// True whenever the selected plan cannot be bought: the plan the account already holds, Plus
    /// while Pro runs, or the monthly term while an annual period is live. In each case the screen
    /// has something to say, and a disabled button would say it as a greyed-out "Continue with" —
    /// which reads like a bug rather than an explanation.
    var showsPrimaryAsLabel: Bool { !canContinue }

    /// Whether the primary action can be pressed at all.
    var canContinue: Bool { canBuy(selectedPlan) }

    /// The price for the selected term, or `nil` when the plan is not sold for it.
    ///
    /// Free resolves to `BHD 0.000` rather than `nil`, because L01 shows a price even on
    /// the free card — "no price" reads as a bug, not as "free".
    func priceLabel(_ plan: SubscriptionPlan) -> String? {
        if plan == .free { return MoneyText.price(0) }
        guard let fils = PaymentCatalogue.priceInFils(plan, term) else { return nil }
        return MoneyText.price(fils)
    }

    /// The per-month figure shown under an annual price, so the two terms are comparable.
    /// Only shown for the annual term — on monthly it is the price again.
    func perMonthLabel(_ plan: SubscriptionPlan) -> String? {
        guard term == .annual, plan.isPaid,
              let annual = PaymentCatalogue.priceInFils(plan, .annual) else { return nil }
        return MoneyText.price(annual / BillingTerm.annual.months)
    }

    /// L01's "save %" badge, annual term only.
    func savingLabel(_ plan: SubscriptionPlan) -> String? {
        guard term == .annual, let percent = PaymentCatalogue.annualSavingPercent(plan) else {
            return nil
        }
        return L10n.subscriptionSavePercent.string(percent)
    }

    /// What follows the price on the same line.
    ///
    /// Monthly names the term — "BHD 2.900 / month" — because a price with no term is the
    /// ambiguity the toggle exists to remove. Annual keeps the per-month equivalent it has always
    /// shown, so the two terms stay comparable in the one place a student compares them.
    ///
    /// Free returns `nil`: it has no term to name (it is never billed) and "BHD 0.000 / month"
    /// would invent a subscription to something that costs nothing.
    func priceSuffixLabel(_ plan: SubscriptionPlan) -> String? {
        guard plan.isPaid else { return nil }
        if term == .monthly { return L10n.subscriptionPerMonthShort.string }
        guard let perMonth = perMonthLabel(plan) else { return nil }
        return "\(perMonth) \(perMonthTitle)"
    }

    /// Monthly term only: the annual alternative, priced from the catalogue with the saving it is
    /// computed to carry — "or BHD 19.000 a year, save 45%".
    ///
    /// Both numbers come from `PaymentCatalogue`, so this line cannot quote a discount the
    /// catalogue would not honour: the price is the annual list price, and the percentage is
    /// `annualSavingPercent` — the same function the annual term's badge reads.
    func annualAlternativeLabel(_ plan: SubscriptionPlan) -> String? {
        guard term == .monthly, plan.isPaid,
              let annual = PaymentCatalogue.priceInFils(plan, .annual),
              let percent = PaymentCatalogue.annualSavingPercent(plan) else { return nil }
        return L10n.subscriptionOrAnnual.string(MoneyText.price(annual), percent)
    }

    /// The limits the card lists under the price, as "label: value" rows.
    ///
    /// Read straight from `PaymentCatalogue.entitlements`, which is the one table: the AI ceiling,
    /// the material cap, the private-group pair, publishing a quiz and competitions all come from
    /// there, so the card cannot promise a limit the compare table or the governor contradicts. A
    /// tier that does not have a feature reads "Locked" rather than "0" — "0 a month" sounds like a
    /// quota, and it is not one.
    func limitRows(_ plan: SubscriptionPlan) -> [String] {
        PaymentCatalogue.entitlements(for: plan)
            .map { "\($0.feature.title): \($0.displayValue)" }
    }

    /// Every entitlement row, in display order — the compare table's rows.
    var entitlementFeatures: [PlanEntitlement.Feature] { PlanEntitlement.Feature.allCases }

    /// One feature's title, for the compare table's first column.
    func entitlementTitle(_ feature: PlanEntitlement.Feature) -> String { feature.title }

    /// One feature's cell for one tier: a number, "Unlimited" or "Locked".
    func entitlementValue(_ feature: PlanEntitlement.Feature, _ plan: SubscriptionPlan) -> String {
        PaymentCatalogue.entitlement(feature, for: plan)?.displayValue
            ?? L10n.subscriptionLocked.string
    }

    // MARK: Members per group (F13)

    /// Members a private group may hold on this plan, read from the catalogue.
    ///
    /// This replaces the "proposed" 5 / 15 / 30 caps the card used to show. The limits are real now
    /// — Free 5, Plus 7, Pro 10 — and they live in `PaymentCatalogue` with every other limit, so the
    /// card states them as entitlements rather than as a promise the app does not keep.
    func membersPerGroup(_ plan: SubscriptionPlan) -> Int {
        PaymentCatalogue.membersPerGroup(for: plan) ?? 0
    }

    // MARK: Compare screen (L02)

    /// The compare table's AI cell: "Unlimited*" on Pro, where the asterisk points at the
    /// fair-use footnote under the table. Every other tier is the plain number.
    func compareAIText(_ plan: SubscriptionPlan) -> String {
        plan.monthlyAIGenerationLimit == .max
            ? L10n.subscriptionUnlimitedMarked.string
            : "\(plan.monthlyAIGenerationLimit)"
    }

    /// The body of one tier's "leaves out" card on L02.
    ///
    /// The numbers are read from the catalogue rather than typed into the sentence, so a change to
    /// the limits cannot leave this card describing the old ones. The words are the agreed design
    /// copy; only the figures are substituted. Free's materials limit is non-optional in the
    /// catalogue, and `?? 0` only keeps the format call total.
    func leavesOutBody(_ plan: SubscriptionPlan) -> String {
        switch plan {
        case .free:
            return L10n.subscriptionLeavesOutFree.string(
                plan.monthlyAIGenerationLimit,
                plan.includedMaterials ?? 0,
                membersPerGroup(plan)
            )
        case .plus:
            return L10n.subscriptionLeavesOutPlus.string(membersPerGroup(plan))
        case .pro:
            return L10n.subscriptionLeavesOutPro.string
        }
    }

    // MARK: Actions

    /// Reads the entitlement the account actually holds.
    func load() async {
        state = .loading
        do {
            let subscription = try await gateway.restoreEntitlements(uid: uid)
            state = .loaded(subscription)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// L01's "restore purchases" — a re-read with a visible in-progress state, because a
    /// user who taps it expects something to happen even when the answer is unchanged.
    func restore() async {
        isRestoring = true
        defer { isRestoring = false }
        await load()
    }
}
