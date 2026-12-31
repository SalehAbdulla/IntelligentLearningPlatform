//
//  RewardCouponsViewModel.swift
//  StudyForge
//
//  F13 — presentation logic for "My stars & coupons": how many stars the account has, how far the
//  next reward is, and the simulated coupons the earned tiers issued.
//
//  WHY THE SCREEN IS WHERE A TIER IS ISSUED
//  ----------------------------------------
//  A coupon is issued when the account HAS the stars, and the only place that knows is a read of the
//  star rule. Doing it here — on load, before the coupons are listed — means the student sees the
//  reward the moment it is earned, and "once per account" is enforced by `RewardCouponRules` rather
//  than by a screen remembering what it did last time.
//
//  WHERE THE STARS COME FROM
//  -------------------------
//  `RewardItemProviding`, which the app implements as `EmptyRewardItemProvider` until ratings are
//  aggregated somewhere. So this screen shows zero stars in a real build and NOT invented ones: a
//  preview or a test passes items, and that is the only way stars appear.
//

import Foundation

@MainActor
@Observable
final class RewardCouponsViewModel {

    // MARK: Bound state

    /// The stars the account has EARNED, as the rule counts them — before anything is spent.
    private(set) var earnedStars = 0

    /// The stars already spent on USED coupons.
    private(set) var spentStars = 0

    /// The rows the stars screen lists: one per contribution, with its state and its figures.
    private(set) var contributions: [ContributionRow] = []

    /// The stars the account may still SPEND: earned minus what used coupons consumed.
    ///
    /// Derived rather than stored, so it cannot drift from the coupon list underneath it: marking a
    /// coupon used on a successful payment is the same fact read from the other side.
    var stars: Int { StarRedemption.availableStars(earned: earnedStars, coupons: coupons) }

    /// The account's coupons, in the order they were issued.
    private(set) var coupons: [RewardCoupon] = []

    private(set) var state: LoadState<[RewardCoupon]> = .idle

    /// A store failure, kept apart from the load state so a failed write does not blank a screen
    /// that was already showing coupons.
    private(set) var actionError: AppError?

    private let uid: String
    private let items: any RewardItemProviding
    private let store: any RewardCouponStore

    /// The clock the expiry rule reads. Injected so "last month is expired" is asserted against a
    /// pinned date rather than today's machine clock (house rule, CONTRIBUTING §7).
    private let now: () -> Date

    init(
        uid: String,
        items: any RewardItemProviding,
        store: any RewardCouponStore,
        now: @escaping () -> Date = { .now }
    ) {
        self.uid = uid
        self.items = items
        self.store = store
        self.now = now
    }

    // MARK: Derived

    var isLoading: Bool { state.isLoading }
    var error: AppError? { state.error ?? actionError }

    /// Where the account sits on the tier ladder.
    var progress: StarProgress { StarRewards.progress(for: stars) }

    /// Whether there is anything to reward yet. Zero stars is the screen's empty state.
    var isEmpty: Bool { stars == 0 && coupons.isEmpty }

    /// The coupons, newest first — the one just issued at the top.
    var listedCoupons: [RewardCoupon] { coupons.sorted { $0.issuedAt > $1.issuedAt } }

    // MARK: Copy

    var title: String { L10n.rewardTitle.string }
    var starsLabel: String { L10n.rewardStarsLabel.string }
    var couponsTitle: String { L10n.rewardCouponsTitle.string }
    var simulatedNote: String { L10n.rewardSimulatedNote.string }
    var emptyTitle: String { L10n.rewardEmptyTitle.string }
    var emptyBody: String { L10n.rewardEmptyBody.string }
    var noCoupons: String { L10n.rewardNoCoupons.string }
    var allUnlocked: String { L10n.rewardAllUnlocked.string }

    /// "49 of 50 stars" — the count against the tier being climbed, or against itself once every
    /// tier is earned, so the sentence never has to say "of nil".
    var progressText: String {
        L10n.rewardProgressOf.string(stars, progress.nextTier?.requiredStars ?? stars)
    }

    /// "1 more to unlock BHD 1.500 off Pro", or `nil` when everything is unlocked.
    var progressRemaining: String? {
        guard let tier = progress.nextTier else { return nil }
        return L10n.rewardProgressRemaining.string(progress.starsRemaining, tierLine(tier))
    }

    /// "BHD 1.500 off Pro" — one tier, as the student reads it.
    ///
    /// The amount is money, from the tier rather than from a literal, so the sentence cannot promise
    /// a discount the coupon would not apply.
    func tierLine(_ tier: RewardTier) -> String {
        couponText(amountFils: tier.amountFils, plan: tier.plan)
    }

    /// "BHD 1.500 off Pro" — one coupon, read from the coupon rather than from the tier, because the
    /// coupon is what was actually issued.
    func couponLine(_ coupon: RewardCoupon) -> String {
        couponText(amountFils: coupon.amountFils, plan: coupon.plan)
    }

    /// "BHD 1.500 off Pro" — the one place that sentence is built, so a coupon row and a tier row
    /// cannot word the same discount two ways.
    func couponText(amountFils: Int, plan: SubscriptionPlan) -> String {
        L10n.rewardCouponLine.string(MoneyText.price(amountFils), plan.displayName)
    }

    /// "Code: STARS-PRO-7K3M9Q" — the text the student types at checkout.
    ///
    /// Shown on every row, spent and lapsed ones included: the code is what the coupon IS, and a
    /// student looking at a used one is usually checking which code they already spent.
    func couponCodeLine(_ coupon: RewardCoupon) -> String {
        L10n.rewardCouponCode.string(coupon.code)
    }

    /// "Expires 18 Jan 2027" — the coupon's own end date, by the same clock the rules read.
    func expiryLine(_ coupon: RewardCoupon) -> String {
        L10n.rewardCouponExpiry.string(coupon.expiresAt.formatted(date: .abbreviated, time: .omitted))
    }

    /// Where a coupon stands: usable, spent, or out of time.
    ///
    /// An enum rather than a pair of `if` checks in the view, because the ticket card picks the
    /// badge's symbol and tint from the same fact its words come from — two independent reads could
    /// disagree, and a "Ready" coupon with an x-mark beside it is worse than no badge at all.
    enum CouponStatus: Equatable, Sendable {
        case ready
        case used
        case expired
    }

    /// Spent beats expired: a coupon used inside its window is history, not a missed opportunity.
    func status(of coupon: RewardCoupon) -> CouponStatus {
        if coupon.isUsed { return .used }
        if coupon.isExpired(at: now()) { return .expired }
        return .ready
    }

    /// The badge every coupon carries — "Ready", "Used" or "Expired".
    ///
    /// Ready is a STATE, not the absence of one. The row used to leave a usable coupon unbadged,
    /// which made the one coupon a student can still spend the only one that said nothing about
    /// itself.
    func statusLabel(_ coupon: RewardCoupon) -> String {
        switch status(of: coupon) {
        case .ready: L10n.rewardCouponReady.string
        case .used: L10n.rewardCouponUsed.string
        case .expired: L10n.rewardCouponExpired.string
        }
    }

    /// The row as one spoken sentence, so a VoiceOver user hears the discount, the code, the window
    /// and the state instead of four fragments.
    func rowAccessibilityLabel(_ coupon: RewardCoupon) -> String {
        "\(couponLine(coupon)), \(couponCodeLine(coupon)), \(expiryLine(coupon)), \(statusLabel(coupon))"
    }

    // MARK: How to earn

    /// The section's heading and its steps, computed from the rules rather than typed as a page of
    /// literals.
    ///
    /// Everything the section shows is READ, never retyped: `StarRewards.requiredRaters` answers the
    /// quorum, `qualifyingAverage` the bar, `starsPerAveragePoint` and `maxStarsPerContribution` what
    /// a quiz is worth, `value(average:)` what a given average earns, and `RewardTier` what each
    /// coupon costs and is worth. A screen that hard-coded "4.5 → 23" would keep promising 23 the
    /// day the scale moved, which is exactly the drift this avoids.
    var howToEarnTitle: String { L10n.rewardHowToEarnTitle.string }
    var howRatingHeading: String { L10n.rewardHowRatingHeading.string }
    var howCouponHeading: String { L10n.rewardHowCouponHeading.string }

    /// The collapsed disclosure that holds the notes and the simulated-coupon warning.
    var rulesTitle: String { L10n.rewardRulesTitle.string }

    /// One of the three steps that earn a star, in the order the rule applies them.
    enum EarnStep: String, CaseIterable, Identifiable, Sendable {
        /// Start a quiz competition in a group.
        case share
        /// Enough paid members rate it.
        case ratings
        /// Its average, times five, becomes stars.
        case value

        var id: String { rawValue }
    }

    var earnSteps: [EarnStep] { EarnStep.allCases }

    func stepTitle(_ step: EarnStep) -> String {
        switch step {
        case .share: L10n.rewardEarnShareTitle.string
        case .ratings: L10n.rewardEarnRatingsTitle.string
        case .value: L10n.rewardEarnValueTitle.string
        }
    }

    /// The step's sentence, with every figure asked of the rule.
    func stepDetail(_ step: EarnStep) -> String {
        switch step {
        case .share:
            L10n.rewardEarnShareBody.string
        case .ratings:
            L10n.rewardEarnRatingsBody.string(
                StarRewards.requiredRaters(otherMembers: 0),
                StarRewards.requiredRaters(otherMembers: .max),
                averageText(Double(StarRewards.qualifyingAverage))
            )
        case .value:
            L10n.rewardEarnValueBody.string(
                StarRewards.starsPerAveragePoint,
                StarRewards.maxStarsPerContribution
            )
        }
    }

    /// What an average earns: below the bar, at the bar, midway to perfect, and perfect.
    ///
    /// The four averages are DERIVED (the bar, the bar minus a tenth, the midpoint, the top of the
    /// scale), so a scale change moves the rows with it instead of leaving four stale numbers.
    var howRatingRows: [DetailRow] {
        let bar = Double(StarRewards.qualifyingAverage)
        let top = Double(StarRewards.maxStarsPerContribution / StarRewards.starsPerAveragePoint)
        let middle = (bar + top) / 2

        return [
            row(
                "rating-below",
                L10n.rewardHowBelowQualifying.string(averageText(bar)),
                average: bar - 0.1
            ),
            row("rating-bar", averageText(bar), average: bar),
            row("rating-mid", averageText(middle), average: middle),
            row("rating-top", averageText(top), average: top),
        ]
    }

    /// What each tier costs, and what its coupon is worth.
    var howTierRows: [DetailRow] {
        RewardTier.allCases.map { tier in
            DetailRow(
                id: "tier-\(tier.rawValue)",
                label: L10n.rewardHowTierStars.string(tier.requiredStars),
                // The coupon's own value, quoted in money by the function the coupon rows use.
                value: couponText(amountFils: tier.amountFils, plan: tier.plan)
            )
        }
    }

    /// The five rules a student needs to make sense of the tables.
    ///
    /// Two of them are about the same thing — WHO may rate, and HOW MANY must — so they sit together.
    /// The third sentence is the SAME key the checkout's terms screen uses: it is one rule, so it is
    /// one string — a second copy here would be a second place for it to drift.
    var howNotes: [String] {
        // The quorum's floor and cap, asked of the rule itself: a small group must have everybody
        // rate (never fewer than the floor), and a large one still only needs the cap.
        let fewest = StarRewards.requiredRaters(otherMembers: 0)
        let most = StarRewards.requiredRaters(otherMembers: .max)

        return [
            L10n.rewardHowNotePaidOnly.string,
            L10n.rewardHowNoteQuorum.string(fewest, most),
            L10n.rewardHowNoteValidity.string(RewardCoupon.validityDays),
            L10n.subscriptionBeforeKnowOneDiscount.string,
            // WHEN the stars arrive. `ratingWindowDays` is the window the award rule itself waits
            // out, so the sentence cannot promise stars sooner than the rule pays them.
            L10n.rewardStarsAddedNote.string(StarRewards.ratingWindowDays),
        ]
    }

    /// One average→stars line, with the stars asked of the rule.
    private func row(_ id: String, _ label: String, average: Double) -> DetailRow {
        DetailRow(id: id, label: label, value: "\(StarRewards.value(average: average) ?? 0)")
    }

    // MARK: Actions

    /// Reads the stars, issues any tier they have earned, and lists the coupons.
    ///
    /// Idempotent by construction: issuing is a no-op for a tier this account already holds, so a
    /// second visit never adds a second coupon and never writes to disk.
    func load() async {
        state = .loading
        actionError = nil

        do {
            let earnedItems = try await items.rewardItems(for: uid)
            earnedStars = StarRewards.stars(from: earnedItems, at: now())
            contributions = earnedItems.map(row(for:)).sorted(by: Self.rowsInReadingOrder)

            // The coupons first, so `spentStars` is the truth before anything is issued: a tier whose
            // stars were spent must not be re-issued until the balance covers it again.
            coupons = try await store.coupons(for: uid)
            spentStars = StarRedemption.spentStars(coupons)

            // A tier whose coupon is spent, or lapsed unused, is issuable again — `issuing` blocks
            // only a coupon that is still live.
            for tier in RewardTier.reached(at: stars) {
                try await store.issueIfNeeded(tier, for: uid, at: now())
            }

            coupons = try await store.coupons(for: uid)
            spentStars = StarRedemption.spentStars(coupons)
            state = .loaded(coupons)
        } catch {
            state = .failed(AppError.from(error))
        }
    }

    // MARK: Contribution rows

    /// One contribution as the screen lists it: its title, how many people rated it, the average they
    /// gave, the stars it is worth and where it stands.
    struct ContributionRow: Identifiable, Equatable {

        enum State: Equatable {
            case pending
            case awarded(stars: Int)
            case rejected
        }

        let id: String
        let title: String
        let ratingsCount: Int
        let average: Double
        let state: State
        let isSample: Bool
    }

    /// One item as a row. The counts are the COUNTED ratings — the owner's own dropped and the latest
    /// per person kept — because those are the ratings the value is actually computed from.
    private func row(for item: RewardItem) -> ContributionRow {
        let counted = StarRewards.countedRatings(of: item)
        let total = counted.reduce(0) { $0 + $1.stars }
        let average = counted.isEmpty ? 0 : Double(total) / Double(counted.count)

        let state: ContributionRow.State
        switch StarRewards.state(of: item, at: now()) {
        case .pending: state = .pending
        case .awarded(let stars): state = .awarded(stars: stars)
        case .rejected: state = .rejected
        }

        return ContributionRow(
            id: item.key,
            title: item.title.isEmpty ? L10n.rewardContributionUntitled.string : item.title,
            ratingsCount: counted.count,
            average: average,
            state: state,
            isSample: item.isSample
        )
    }

    /// Awarded first (the ones that paid), then pending, then refused; alphabetical inside a group so
    /// the order never depends on the provider's dictionary.
    private static func rowsInReadingOrder(_ a: ContributionRow, _ b: ContributionRow) -> Bool {
        func rank(_ row: ContributionRow) -> Int {
            switch row.state {
            case .awarded: 0
            case .pending: 1
            case .rejected: 2
            }
        }
        return rank(a) == rank(b) ? a.title < b.title : rank(a) < rank(b)
    }

    var hasContributions: Bool { !contributions.isEmpty }
    var contributionsTitle: String { L10n.rewardContributionsTitle.string }
    var noContributionsTitle: String { L10n.rewardNoContributions.string }
    var balanceLabel: String { L10n.rewardBalanceLabel.string }
    var sampleLabel: String { L10n.rewardSample.string }

    /// "4.7" — one decimal, because a rating average is not a whole number and rounding it to one
    /// would make 4.4 and 4.4 look like different contributions.
    func averageText(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    func ratingsLine(_ row: ContributionRow) -> String {
        L10n.rewardContributionRatings.string(row.ratingsCount)
    }

    func averageLine(_ row: ContributionRow) -> String {
        L10n.rewardContributionAverage.string(averageText(row.average))
    }

    func starsLine(_ row: ContributionRow) -> String {
        switch row.state {
        case .awarded(let stars): L10n.rewardContributionStars.string(stars)
        case .pending, .rejected: L10n.rewardContributionStars.string(0)
        }
    }

    func stateLabel(_ row: ContributionRow) -> String {
        switch row.state {
        case .pending: L10n.rewardStatePending.string
        case .awarded: L10n.rewardStateAwarded.string
        case .rejected: L10n.rewardStateNotEligible.string
        }
    }

    func rowAccessibilityLabel(_ row: ContributionRow) -> String {
        [row.title, ratingsLine(row), averageLine(row), starsLine(row), stateLabel(row),
         row.isSample ? sampleLabel : nil]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}
