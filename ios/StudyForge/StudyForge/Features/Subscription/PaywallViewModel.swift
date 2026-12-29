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
    var currentPlan: SubscriptionPlan { subscription?.plan ?? .free }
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

    /// The three limits the card lists under the price, as "label value" rows: AI generations
    /// a month, saved materials and group spaces.
    ///
    /// WHY THE WORDS COME FROM `L10n` AND NOT A NEW STRING
    /// ---------------------------------------------------
    /// The compare screen already names these three limits, so the card reuses the same keys.
    /// Nothing is added to the string catalogue, and the rows follow the app's language
    /// automatically once that language's catalogue is present in the bundle.
    ///
    /// `nil` and `Int.max` both read as "Unlimited": the catalogue uses `nil` for a limit it
    /// does not cap and `.max` for the AI ceiling, and a student should not have to know which
    /// is which.
    ///
    /// The proposed member row is deliberately NOT in this array. These three are entitlements
    /// the catalogue grants; that one is a proposal the app does not enforce, it is worded
    /// differently ("Proposed: up to …") and it is styled differently, so folding it in here
    /// would make one list hold two different kinds of claim.
    func limitRows(_ plan: SubscriptionPlan) -> [String] {
        [
            "\(L10n.subscriptionFeatureAI.string) \(capLabel(plan.monthlyAIGenerationLimit))",
            "\(L10n.subscriptionFeatureMaterials.string) \(capLabel(plan.includedMaterials))",
            "\(L10n.subscriptionFeatureGroups.string) \(capLabel(plan.includedGroupSpaces))",
        ]
    }

    /// One limit's value: the number, or "Unlimited" for the two sentinels the catalogue uses.
    private func capLabel(_ value: Int?) -> String {
        guard let value, value != .max else { return L10n.subscriptionUnlimited.string }
        return "\(value)"
    }

    // MARK: Proposed member caps (DISPLAY ONLY)

    /// The PROPOSED cap on members per group, one per plan — **display only**.
    ///
    /// NOT ENFORCED, NOT MIRRORED ON THE SERVER. No code path reads this to admit or refuse a
    /// group member: `Core/Groups/StudyGroup` has no capacity, `GroupStore` has no count check,
    /// and `backend/functions` has no copy of these numbers. It lives here, in the view model,
    /// precisely because it is COPY — a limit the design asks the screens to state ("Up to 15
    /// members per group (coming soon)") — and putting it in `PaymentCatalogue` would present it as
    /// an entitlement the app does not implement.
    ///
    /// When the cap becomes real it has to move: into `PaymentCatalogue` as an entitlement, into
    /// the group join/create path as an enforced limit, and into the backend table so a client
    /// cannot raise its own ceiling. Until then this is the single place to edit the limit, and
    /// every string that shows one says it is coming soon for exactly that reason.
    private static let proposedMemberCaps: [SubscriptionPlan: Int] = [
        .free: 5,
        .plus: 15,
        .pro: 30,
    ]

    /// The proposed member cap as a plain number — L02's table cell, which has no room for the
    /// word "Proposed" and carries the footnote instead.
    func proposedMemberCap(_ plan: SubscriptionPlan) -> Int {
        Self.proposedMemberCaps[plan] ?? 0
    }

    /// "Up to 15 members per group (coming soon)" — the fourth row on the card.
    func proposedMembersRow(_ plan: SubscriptionPlan) -> String {
        L10n.subscriptionProposedMembers.string(proposedMemberCap(plan))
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
    /// The numbers are read from the catalogue and the proposed caps rather than typed into the
    /// sentence, so a price-list change cannot leave this card describing the old limits. The
    /// words are the agreed design copy; only the figures are substituted. Free's materials limit
    /// is non-optional in the catalogue, and `?? 0` only keeps the format call total.
    func leavesOutBody(_ plan: SubscriptionPlan) -> String {
        switch plan {
        case .free:
            return L10n.subscriptionLeavesOutFree.string(
                plan.monthlyAIGenerationLimit,
                plan.includedMaterials ?? 0,
                proposedMemberCap(plan)
            )
        case .plus:
            return L10n.subscriptionLeavesOutPlus.string(proposedMemberCap(plan))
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
