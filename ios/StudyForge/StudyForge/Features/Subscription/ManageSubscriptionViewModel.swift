//
//  ManageSubscriptionViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for L10 (`127_Subscription_Manage_Cancel_{M3}`) and the
//  settings row B13 (`23_Settings_Subscription_{M1}`).
//
//  WHY CANCELLING DOES NOT REVOKE ACCESS IMMEDIATELY
//  -------------------------------------------------
//  L10's retention dialog promises the student keeps what they paid for until the period
//  ends. That is not a nicety — taking money for a month and ending access on the cancel
//  tap would be the wrong thing to do, and it is also what `Subscription.isEntitled`
//  encodes. So cancel flips the status to `.cancelled` and turns off auto-renew; the
//  entitlement itself is untouched.
//
//  WHY THE SCREEN ALSO ANSWERS "WHAT DO I GET?" AND "WHAT DISCOUNT DO I HAVE?"
//  ------------------------------------------------------------------------
//  This is the screen a student opens to check what they are paying for, and it used to
//  answer only "which plan, until when". The entitlement rows come from `PlanEntitlement`,
//  so the answer is the table the app enforces; the stars line comes from the same rule the
//  stars screen and the checkout read, so the balance and the coupon named here are the ones
//  they will see when they try to spend it. Neither is a counter of groups or competitions
//  used — a counter would be a second thing to keep right and would answer a question
//  nobody asked here.
//

import Foundation

@MainActor
@Observable
final class ManageSubscriptionViewModel {

    // MARK: Bound state

    private(set) var state: LoadState<Subscription?> = .idle

    /// The account's receipts, most recent first (L10's billing history).
    private(set) var receipts: [PaymentRecord] = []

    /// The method marked default in this session. Seeded from the most recently used one.
    ///
    /// Not persisted yet: it belongs on `subscriptionPrefs/{uid}` alongside the account's
    /// other preferences, which is a later feature — recorded rather than faked with a
    /// `UserDefaults` write that would silently disagree with the server.
    private(set) var defaultMethod: PaymentMethod?

    private(set) var isCancelling = false
    private(set) var actionError: AppError?

    /// The account's store-credit ledger, newest first, and the balance summed from it.
    private(set) var walletEntries: [WalletEntry] = []
    private(set) var walletBalanceFils = 0

    /// The stars the account has earned, and the balance left after the coupons it has spent.
    private(set) var earnedStars = 0
    private(set) var availableStars = 0

    /// The most valuable coupon the balance still covers, or `nil` when it covers none.
    private(set) var availableCoupon: RewardCoupon?

    /// What the account has used of its plan's allowance — counted, not sampled.
    private(set) var privateGroupsUsed = 0
    private(set) var competitionsUsed = 0

    private let uid: String
    private let store: any SubscriptionStore
    private let wallet: (any WalletStore)?

    /// The counters behind the "Private groups" and "Competitions this month" rows.
    ///
    /// A seam rather than a store, because the two numbers come from two different places: the group
    /// store and the competition usage counter. `StoredPlanUsageProvider` is the real conformance and
    /// `ManageSubscriptionView` passes it; the default here is `EmptyPlanUsageProvider`, so a caller
    /// that only cares about the plan panel — a test, a preview — gets zeroes rather than invented
    /// usage.
    private let planUsage: any PlanUsageProviding

    /// Where the star balance comes from, and where its coupons live.
    ///
    /// Both defaulted so a caller that only cares about the plan panel — a test, a preview — needs
    /// neither: the defaults report zero stars and hold no coupons, which is exactly what the
    /// shipping build shows until ratings are aggregated.
    private let rewardItems: any RewardItemProviding
    private let rewardCoupons: any RewardCouponStore

    /// The account's AI usage for the current month, used to floor a cancel-now credit on a monthly
    /// Plus period. Injected as a closure so this type does not depend on the governor — and
    /// defaulted to "nothing used, nothing limited", which makes the floor inert in a test.
    ///
    /// Main-actor isolated because it reads the governor, which is main-actor isolated, and this
    /// view model only ever calls it from its own main-actor methods.
    private let aiUsage: @MainActor () -> (used: Int, limit: Int)

    /// The clock the credit and the renewal copy are judged against, injected so a test can pin it.
    private let now: () -> Date

    init(
        uid: String,
        store: any SubscriptionStore,
        wallet: (any WalletStore)? = nil,
        rewardItems: any RewardItemProviding = EmptyRewardItemProvider(),
        rewardCoupons: any RewardCouponStore = InMemoryRewardCouponStore(),
        planUsage: any PlanUsageProviding = EmptyPlanUsageProvider(),
        aiUsage: @escaping @MainActor () -> (used: Int, limit: Int) = { (0, 0) },
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.store = store
        self.wallet = wallet
        self.rewardItems = rewardItems
        self.rewardCoupons = rewardCoupons
        self.planUsage = planUsage
        self.aiUsage = aiUsage
        self.now = now
    }

    // MARK: Derived

    var subscription: Subscription? { state.value ?? nil }

    /// The plan the account is ON — an EXPIRED paid period reads as Free here too, so this screen
    /// and the paywall cannot disagree about what the student holds, and the allowance line below
    /// quotes the ceiling that actually applies.
    var plan: SubscriptionPlan {
        guard let subscription, subscription.isEntitled else { return .free }
        return subscription.plan
    }
    var isPremium: Bool { subscription?.isPremium ?? false }
    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error ?? actionError }

    /// The distinct methods that actually appear in the history, most recent first.
    var methods: [PaymentMethod] {
        var seen: [PaymentMethod] = []
        for receipt in receipts where !seen.contains(receipt.method) {
            seen.append(receipt.method)
        }
        return seen
    }

    var hasHistory: Bool { !receipts.isEmpty }

    // MARK: Wallet and plan changes

    /// What cancelling NOW would return to the wallet, in fils.
    ///
    /// The alert shows this number before the student commits, because "cancel now" that silently
    /// keeps the money is the sort of thing a support queue is made of.
    var cancelNowCreditFils: Int {
        guard let subscription else { return 0 }
        let usage = aiUsage()
        return SubscriptionValue.cancelNowCreditFils(
            for: subscription,
            aiUsed: usage.used,
            aiLimit: usage.limit,
            now: now()
        )
    }

    /// "Cancel now adds BHD 1.450 to your wallet" — the line the alert shows.
    var cancelNowCreditNote: String {
        L10n.subscriptionCancelNowCredit.string(MoneyText.price(cancelNowCreditFils))
    }

    /// Whether the plan can be resumed: cancelled, but still inside the paid period.
    ///
    /// Resuming turns the renewal back ON and charges nothing — the student is still inside the
    /// period they already paid for.
    var canResume: Bool { subscription?.isEndingAtPeriodEnd == true }

    /// Whether this account can move from Plus to Pro.
    ///
    /// Pro, once bought, BLOCKS Plus until its period ends — the ladder only goes up while a Pro
    /// period is live, and the paywall says so rather than offering a button that cannot work.
    var canUpgradeToPro: Bool {
        guard let subscription, subscription.isEntitled else { return false }
        return subscription.plan == .plus
    }

    /// Whether the account is on Pro (active or cancelled) — the state that hides Plus.
    var proBlocksPlus: Bool {
        guard let subscription, subscription.isEntitled else { return false }
        return subscription.plan == .pro
    }

    /// The wallet history, newest first.
    var walletHistoryRows: [WalletEntry] { walletEntries }

    var hasWalletHistory: Bool { !walletEntries.isEmpty }

    /// The balance as money, for the panel.
    var walletBalanceValue: String { MoneyText.price(walletBalanceFils) }

    // MARK: What the plan includes

    /// The plan's entitlement rows: what it unlocks, and what it locks.
    ///
    /// Straight from `PaymentCatalogue.entitlements`, the same table the paywall, the compare screen
    /// and the governor read — so this screen cannot describe a plan the app does not actually give.
    /// A locked feature appears as "Locked" rather than being left out, because "what I do not get"
    /// is half of what a student opens this screen to check.
    var entitlements: [PlanEntitlement] { PaymentCatalogue.entitlements(for: plan) }

    var includesTitle: String { L10n.subscriptionIncludesTitle.string }

    /// The stars and the discount they have earned, in one line.
    ///
    /// Either the coupon the balance can pay for, named with the code the student will type, or how
    /// many stars are still missing from the next one. Never both: a student with a coupon in hand is
    /// not waiting for the next tier, and showing the two together would read as two promises.
    var starsAndDiscountLine: String {
        let balance = L10n.subscriptionStarsBalance.string(availableStars)

        if let coupon = availableCoupon {
            let couponPart = L10n.subscriptionStarsCoupon.string(
                coupon.code,
                MoneyText.price(coupon.amountFils),
                coupon.plan.displayName
            )
            return "\(balance) · \(couponPart)"
        }

        let progress = StarRewards.progress(for: availableStars)
        guard let tier = progress.nextTier else {
            return "\(balance) · \(L10n.rewardAllUnlocked.string)"
        }

        let next = L10n.rewardCouponLine.string(
            MoneyText.price(tier.amountFils),
            tier.plan.displayName
        )
        return "\(balance) · \(L10n.subscriptionStarsToNext.string(progress.starsRemaining, next))"
    }

    /// The plan and term the terms screen describes when it is opened from here.
    ///
    /// The period the student is actually in, so "Before you subscribe" answers "what am I on?" as
    /// well as "what would I be buying?". A free account has no term, and monthly is the honest
    /// default: nothing has been billed yet.
    var termsPlan: SubscriptionPlan { plan }
    var termsTerm: BillingTerm { subscription?.term ?? .monthly }

    /// One billing row per receipt: the date, the plan, what it cost, what the wallet paid, and
    /// whether it was declined.
    var billingRows: [BillingRow] {
        receipts.map { receipt in
            BillingRow(
                id: receipt.id,
                date: receipt.paidAt.formatted(date: .abbreviated, time: .omitted),
                plan: receipt.plan.displayName,
                // The FULL price of the order, wallet and card added back together. The receipt's
                // own `amountFils` is only the part the card was charged, so a purchase paid
                // entirely from credit read "BHD 0.000" — a row that looked like a failure rather
                // than a purchase. `walletFils` is stored on the receipt, so this is arithmetic on
                // two recorded facts, not an estimate.
                amount: MoneyText.price(receipt.amountFils + receipt.walletFils),
                wallet: receipt.walletFils > 0 ? MoneyText.price(receipt.walletFils) : nil,
                isDeclined: receipt.isDeclined
            )
        }
    }

    // MARK: Copy

    var title: String { L10n.subscriptionTitle.string }
    var currentPlanLabel: String { L10n.subscriptionCurrentPlanLabel.string }
    var paymentMethodsTitle: String { L10n.subscriptionPaymentMethods.string }
    var defaultBadge: String { L10n.subscriptionDefaultBadge.string }
    var makeDefaultTitle: String { L10n.subscriptionMakeDefault.string }
    var cancelTitle: String { L10n.subscriptionCancel.string }
    var cancelConfirmTitle: String { L10n.subscriptionCancelConfirmTitle.string }
    var keepPlanTitle: String { L10n.subscriptionKeepPlan.string }
    var confirmCancelTitle: String { L10n.subscriptionConfirmCancel.string }
    var cancelledNote: String { L10n.subscriptionCancelledNote.string }
    var freeBody: String { L10n.subscriptionFreeBody.string }
    var upgradeTitle: String { L10n.subscriptionUpgrade.string }
    var historyTitle: String { L10n.subscriptionHistory.string }
    var noHistoryTitle: String { L10n.subscriptionNoHistory.string }

    /// L10's cancellation dialog: three ways out, in the design's words.
    var cancelAtPeriodEndTitle: String { L10n.subscriptionConfirmCancel.string }
    var cancelNowTitle: String { L10n.subscriptionCancelNow.string }
    var resumeTitle: String { L10n.subscriptionResume.string }
    var declinedTitle: String { L10n.subscriptionDeclined.string }
    var upgradeToProTitle: String { L10n.subscriptionUpgradeToPro.string }
    var walletTitle: String { L10n.subscriptionWallet.string }
    var walletBalanceTitle: String { L10n.subscriptionWalletBalance.string }
    var walletEmptyTitle: String { L10n.subscriptionWalletEmpty.string }
    var walletUsedTitle: String { L10n.subscriptionWalletUsed.string }

    /// "+BHD 1.450" for money in, "−BHD 1.450" for money out.
    ///
    /// The minus is the entry's own (`amountValue` has carried it since the ledger was written); the
    /// plus is added here so the two directions are symmetric on screen and a VoiceOver user hears
    /// which way the money moved.
    func walletAmountText(_ entry: WalletEntry) -> String {
        entry.kind == .credit ? "+\(entry.amountValue)" : entry.amountValue
    }

    /// Whether the row moved money INTO the account. The view tints on this fact rather than on the
    /// glyph, so colour and sign cannot disagree.
    func walletIsCredit(_ entry: WalletEntry) -> Bool { entry.kind == .credit }

    var planValue: String { plan.displayName }

    /// "AI generations: used 12 of 15 this month" — the ceiling the plan gives and what the month
    /// has spent. Both numbers are live: the cap from the catalogue, the usage from the governor
    /// through `aiUsage`, so the line cannot quote an allowance the app does not enforce.
    var aiUsageLine: String {
        let usage = aiUsage()
        let cap = plan.monthlyAIGenerationLimit
        guard cap != .max else {
            return L10n.subscriptionAIUsageUnlimited.string(usage.used)
        }
        return L10n.subscriptionAIUsageLine.string(usage.used, cap)
    }

    /// "Private groups: 1 of 3" — the spaces the account owns against the plan's allowance.
    ///
    /// The limit is the catalogue's, the used count is `planUsage`'s. Free has one space, so the row
    /// is drawn for every tier: a free student comparing plans needs to see what they have now.
    var privateGroupsLine: String {
        let limit = PaymentCatalogue.privateGroups(for: plan) ?? 0
        return L10n.subscriptionPrivateGroupsUsed.string(privateGroupsUsed, limit)
    }

    /// "Competitions this month: 4 of 10", or the unlimited form on Pro — `nil` on Free.
    ///
    /// Free has no competitions at all, so a "0 of 0" row would be a row about nothing: the feature is
    /// LOCKED, and the plan summary already says so. That is the one tier where the row is left out
    /// rather than drawn empty.
    var competitionsLine: String? {
        guard let entitlement = PaymentCatalogue.entitlement(.competitions, for: plan),
              entitlement.isUnlocked else { return nil }

        guard let cap = entitlement.cap else {
            return L10n.subscriptionCompetitionsUnlimitedUsed.string(competitionsUsed)
        }
        return L10n.subscriptionCompetitionsUsed.string(competitionsUsed, cap)
    }

    // MARK: Usage bars

    /// One labelled usage bar: what the account has used against the plan's ceiling.
    ///
    /// `fraction` is `nil` in the two cases where a bar would be a picture of something nobody
    /// measured — an unlimited feature (no bar; the line says "Unlimited") and one the app cannot
    /// count (the line then states the limit alone).
    struct UsageRow: Identifiable, Equatable {
        let id: String
        let title: String
        let line: String
        let fraction: Double?
    }

    /// The three counters the plan card draws, each from the source that enforces it.
    var usageRows: [UsageRow] {
        var rows: [UsageRow] = []

        // AI generations — the ceiling the governor enforces, and the month's spend when it is known.
        let usage = aiUsage()
        let aiCap = plan.monthlyAIGenerationLimit
        if aiCap == .max {
            rows.append(UsageRow(
                id: "ai",
                title: L10n.subscriptionFeatureAI.string,
                line: usage.limit > 0
                    ? L10n.subscriptionAIUsageUnlimited.string(usage.used)
                    : L10n.subscriptionUnlimited.string,
                fraction: nil
            ))
        } else {
            // `limit == 0` is the provider saying it does not count this account: state the ceiling
            // rather than draw a bar at zero, which would read as "used nothing".
            let tracked = usage.limit > 0
            rows.append(UsageRow(
                id: "ai",
                title: L10n.subscriptionFeatureAI.string,
                line: tracked
                    ? L10n.subscriptionAIUsageLine.string(usage.used, aiCap)
                    : "\(aiCap)",
                fraction: tracked && aiCap > 0
                    ? min(1, Double(usage.used) / Double(aiCap))
                    : nil
            ))
        }

        // Private groups — counted from the group store, so always known.
        if let limit = PaymentCatalogue.privateGroups(for: plan) {
            rows.append(UsageRow(
                id: "groups",
                title: L10n.subscriptionFeatureGroupsMembers.string,
                line: L10n.subscriptionPrivateGroupsUsed.string(privateGroupsUsed, limit),
                fraction: limit > 0 ? min(1, Double(privateGroupsUsed) / Double(limit)) : nil
            ))
        }

        // Competitions — LOCKED on Free, so absent there rather than drawn at zero.
        if let entitlement = PaymentCatalogue.entitlement(.competitions, for: plan),
           entitlement.isUnlocked {
            if let cap = entitlement.cap {
                rows.append(UsageRow(
                    id: "competitions",
                    title: L10n.subscriptionFeatureCompetitions.string,
                    line: L10n.subscriptionCompetitionsUsed.string(competitionsUsed, cap),
                    fraction: cap > 0 ? min(1, Double(competitionsUsed) / Double(cap)) : nil
                ))
            } else {
                rows.append(UsageRow(
                    id: "competitions",
                    title: L10n.subscriptionFeatureCompetitions.string,
                    line: L10n.subscriptionCompetitionsUnlimitedUsed.string(competitionsUsed),
                    fraction: nil
                ))
            }
        }

        return rows
    }

    // The "Sample" badge that used to sit beside the two counters is gone: `usageSampleLabel` and
    // `usageIsSample` with it. The counts are read from the group store and the competition usage
    // counter now, so there is no sample left to label — and a badge saying "Sample" over a real
    // count would be the worse error of the two.

    /// When the paid period ends — the only date this app can honestly state.
    ///
    /// NOTHING IS CHARGED AT RENEWAL. `SimulatedTapGateway` takes money on a checkout and on nothing
    /// else, so "Renews on …" and "Renews automatically" were promises the app could not keep: a
    /// student who read them would expect a charge on that date and, one month later, find their plan
    /// simply over. The line therefore states the END of the period, and a plan cancelled at period
    /// end says so before the date rather than leaving the student to infer it.
    ///
    /// `nil` on a free account, where there is no period to end.
    var renewalText: String? {
        guard let subscription, let end = subscription.periodEnd, subscription.isEntitled else {
            return nil
        }
        let date = end.formatted(date: .abbreviated, time: .omitted)

        return subscription.isEndingAtPeriodEnd
            ? L10n.subscriptionCancelledEndsOn.string(date)
            : L10n.subscriptionEndsOn.string(date)
    }

    /// The retention dialog's body, naming the plan and the date access ends.
    var cancelConfirmBody: String {
        let date = subscription?.periodEnd?.formatted(date: .abbreviated, time: .omitted) ?? "—"
        return L10n.subscriptionCancelConfirmBody.string(plan.displayName, date)
    }

    /// Can the account be cancelled at all? Only a paid, still-renewing subscription can.
    var canCancel: Bool {
        guard let subscription, subscription.plan.isPaid else { return false }
        return subscription.isEntitled && subscription.status != .cancelled
    }

    func methodName(_ method: PaymentMethod) -> String {
        switch method {
        case .card: L10n.subscriptionMethodCard.string
        case .benefitPay: L10n.subscriptionMethodBenefitPay.string
        case .applePay: L10n.subscriptionMethodApplePay.string
        case .knet: L10n.subscriptionMethodKnet.string
        }
    }

    // MARK: Actions

    func load() async {
        state = .loading
        actionError = nil
        do {
            let subscription = try await store.subscription(for: uid)
            let payments = try await store.payments(for: uid)
            receipts = payments
            if defaultMethod == nil {
                defaultMethod = payments.first(where: { $0.status == .succeeded })?.method
            }
            if let wallet {
                walletEntries = (try? await wallet.entries(for: uid)) ?? []
                walletBalanceFils = WalletRules.balance(walletEntries)
            }
            await loadStars()
            await loadUsage()
            state = .loaded(subscription)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    /// Reads the star balance and the coupon it has earned.
    ///
    /// Issuing happens here for the same reason it happens on the stars screen and in the checkout:
    /// a tier is earned by the BALANCE, not by visiting a screen. The rule is idempotent, so the
    /// three entry points cannot hand out two coupons for one reward, and a store failure simply
    /// leaves the line reporting the stars alone.
    private func loadStars() async {
        let items = (try? await rewardItems.rewardItems(for: uid)) ?? []
        earnedStars = StarRewards.stars(from: items, at: now())

        var coupons = (try? await rewardCoupons.coupons(for: uid)) ?? []
        let affordable = StarRedemption.availableStars(earned: earnedStars, coupons: coupons)

        for tier in RewardTier.reached(at: affordable) {
            _ = try? await rewardCoupons.issueIfNeeded(tier, for: uid, at: now())
        }
        coupons = (try? await rewardCoupons.coupons(for: uid)) ?? []

        availableStars = StarRedemption.availableStars(earned: earnedStars, coupons: coupons)
        availableCoupon = RewardCouponRules.best(
            in: coupons,
            at: now(),
            withinBalance: availableStars
        )
    }

    /// Reads the two used-of-limit counters.
    ///
    /// Failure-tolerant like the other reads: a counter that could not be read shows zero rather than
    /// blanking a screen whose real subject is the plan. The zeroes say "we know of none", which is
    /// the honest reading — not a sample dressed up as a count.
    private func loadUsage() async {
        privateGroupsUsed = (try? await planUsage.privateGroups(for: uid)) ?? 0
        competitionsUsed = (try? await planUsage.competitionsThisMonth(for: uid)) ?? 0
    }

    /// Cancels at period end: turns off auto-renew but leaves the entitlement in force.
    func cancel() async {
        guard var subscription = subscription, !isCancelling else { return }

        isCancelling = true
        defer { isCancelling = false }

        subscription.status = .cancelled
        subscription.autoRenews = false

        do {
            try await store.upsert(subscription)
            await load()
        } catch {
            actionError = AppError.from(error)
        }
    }

    /// Marks a method as the session default. See the note on `defaultMethod` for why this
    /// is not yet persisted.
    func makeDefault(_ method: PaymentMethod) {
        defaultMethod = method
    }

    /// Ends the plan now: Free at once, and the unused value goes to the wallet.
    ///
    /// The credit is the smaller of the days-left share and the AI allowance left (for a MONTHLY
    /// Plus period) — see `SubscriptionValue`. It is written at most once per period because the
    /// period it was computed from stops existing here: after this the account holds no paid period
    /// to value, so a second "cancel now" has nothing to refund.
    func cancelNow() async {
        guard var subscription = subscription,
              !isCancelling,
              subscription.plan.isPaid else { return }

        isCancelling = true
        defer { isCancelling = false }

        let credit = cancelNowCreditFils
        let cancelledAt = now()

        subscription.plan = .free
        subscription.status = .expired
        subscription.autoRenews = false
        subscription.periodStart = nil
        subscription.periodEnd = nil

        do {
            // The entitlement first: the credit is only written once the cancellation it pays for
            // has actually happened, so a failed write cannot leave credit with no change behind it.
            try await store.upsert(subscription)

            if credit > 0 {
                try? await wallet?.append(WalletEntry(
                    uid: uid,
                    kind: .credit,
                    amountFils: credit,
                    reason: .cancelledNow,
                    createdAt: cancelledAt
                ))
            }

            await load()
        } catch {
            actionError = AppError.from(error)
        }
    }

    /// Turns the renewal back on, with NO charge: the student is inside a period they already paid
    /// for, so resuming is a change of mind rather than a second purchase.
    func resume() async {
        guard var subscription = subscription,
              subscription.isEndingAtPeriodEnd,
              !isCancelling else { return }

        isCancelling = true
        defer { isCancelling = false }

        subscription.status = .active
        subscription.autoRenews = true

        do {
            try await store.upsert(subscription)
            await load()
        } catch {
            actionError = AppError.from(error)
        }
    }
}

/// One line of the billing history: what was bought, when, for how much, and what the wallet paid.
///
/// A type rather than a `DetailRow` because a receipt line carries three facts the two-column row
/// cannot: the plan's name, the wallet portion and the "Declined" marker. Shoehorning them into a
/// label string would make the row unreadable to VoiceOver.
struct BillingRow: Identifiable, Equatable {
    let id: String
    let date: String
    let plan: String
    let amount: String
    let wallet: String?
    let isDeclined: Bool
}
