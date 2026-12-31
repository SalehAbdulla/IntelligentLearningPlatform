//
//  ManageSubscriptionViewModelTests.swift
//  StudyForgeTests
//
//  L10 / B13 — the plan panel, the methods on file and, most importantly, that cancelling
//  stops the renewal WITHOUT cutting off access the student has already paid for.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Manage subscription (F13)")
@MainActor
struct ManageSubscriptionViewModelTests {

    private func subscription(
        plan: SubscriptionPlan = .plus,
        status: SubscriptionStatus = .active,
        autoRenews: Bool = true,
        periodEnd: Date = Date().addingTimeInterval(60 * 60 * 24 * 20)
    ) -> Subscription {
        Subscription(
            id: "u1",
            plan: plan,
            status: status,
            periodStart: Date().addingTimeInterval(-60 * 60 * 24 * 10),
            periodEnd: periodEnd,
            tapChargeId: "ch_1",
            autoRenews: autoRenews
        )
    }

    private func receipt(id: String, method: PaymentMethod, daysAgo: Int) -> PaymentRecord {
        PaymentRecord(
            id: id,
            uid: "u1",
            plan: .plus,
            term: .monthly,
            amountFils: 1_900,
            vatFils: 173,
            currency: MoneyCurrency.bhd,
            method: method,
            last4: nil,
            tapChargeId: "ch_\(id)",
            idempotencyKey: "k_\(id)",
            status: .succeeded,
            paidAt: Date().addingTimeInterval(-Double(daysAgo) * 86_400)
        )
    }

    @Test("Cancelling stops the renewal but keeps access until the period ends")
    func cancelKeepsAccess() async throws {
        let store = InMemorySubscriptionStore(seededWith: [subscription()])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)
        await viewModel.load()
        #expect(viewModel.canCancel)

        await viewModel.cancel()

        let stored = try #require(try await store.subscription(for: "u1"))
        #expect(stored.status == .cancelled)
        #expect(stored.autoRenews == false)
        #expect(stored.isEntitled, "access continues until the period ends")
        #expect(stored.isPremium)

        #expect(viewModel.canCancel == false, "there is nothing left to cancel")
        #expect(viewModel.subscription?.isEndingAtPeriodEnd == true)
    }

    @Test("An active paid plan states the END of its period, never a renewal")
    func renewalCopy() async {
        let end = Date().addingTimeInterval(60 * 60 * 24 * 10)
        let store = InMemorySubscriptionStore(seededWith: [subscription(periodEnd: end)])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)

        await viewModel.load()

        // Nothing is charged at renewal, so the line is the date the period ENDS: "Renews on …"
        // would promise a charge the app never makes.
        let date = end.formatted(date: .abbreviated, time: .omitted)
        #expect(viewModel.renewalText == L10n.subscriptionEndsOn.string(date))
        #expect(viewModel.renewalText?.contains("Renews") == false)
        #expect(viewModel.renewalText?.contains("automatically") == false)
    }

    @Test("A plan cancelled at period end says so before the date")
    func cancelledEndsCopy() async {
        let end = Date().addingTimeInterval(60 * 60 * 24 * 10)
        let store = InMemorySubscriptionStore(seededWith: [
            subscription(status: .cancelled, autoRenews: false, periodEnd: end),
        ])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)

        await viewModel.load()

        let date = end.formatted(date: .abbreviated, time: .omitted)
        #expect(viewModel.renewalText == L10n.subscriptionCancelledEndsOn.string(date))
        #expect(viewModel.renewalText?.hasPrefix("Cancelled.") == true)

        // Resume still works: it turns the plan back on without a charge.
        #expect(viewModel.canResume)
        await viewModel.resume()
        #expect(viewModel.renewalText == L10n.subscriptionEndsOn.string(date), "no longer cancelled")
    }

    @Test("A free account has nothing to cancel and no renewal line")
    func freeCannotCancel() async {
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: InMemorySubscriptionStore())
        await viewModel.load()

        #expect(viewModel.isPremium == false)
        #expect(viewModel.canCancel == false)
        #expect(viewModel.renewalText == nil)
        #expect(viewModel.planValue == SubscriptionPlan.free.displayName)
    }

    @Test("Methods come from the receipts, newest first and de-duplicated")
    func methodsFromReceipts() async {
        let store = InMemorySubscriptionStore(receipts: [
            receipt(id: "a", method: .card, daysAgo: 40),
            receipt(id: "b", method: .benefitPay, daysAgo: 10),
            receipt(id: "c", method: .card, daysAgo: 1),
        ])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)

        await viewModel.load()

        #expect(viewModel.methods == [.card, .benefitPay], "newest first, card de-duplicated")
        #expect(viewModel.hasHistory)
        #expect(viewModel.defaultMethod == .card, "seeded from the most recent successful charge")
    }

    @Test("Making a method default updates the session choice")
    func makeDefault() async {
        let store = InMemorySubscriptionStore(receipts: [
            receipt(id: "a", method: .card, daysAgo: 1),
            receipt(id: "b", method: .knet, daysAgo: 2),
        ])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)
        await viewModel.load()

        viewModel.makeDefault(.knet)
        #expect(viewModel.defaultMethod == .knet)
    }

    @Test("A storage failure surfaces as an AppError")
    func failureMaps() async {
        let store = InMemorySubscriptionStore()
        await store.forceFailure(.storageFailed)
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)

        await viewModel.load()

        #expect(viewModel.error != nil)
    }

    // MARK: - What the plan unlocks, and what discount the stars have earned

    /// A provider that hands back fixed items — the only way a star balance exists in this suite.
    private struct Items: RewardItemProviding {
        let items: [RewardItem]
        func rewardItems(for uid: String) async throws -> [RewardItem] { items }
    }

    /// A contribution worth 25 stars: five Plus raters at 5, no competition window to wait for.
    private func perfect(_ key: String) -> RewardItem {
        RewardItem(
            key: key,
            ownerUID: "u1",
            otherPaidMembers: 5,
            ratings: (0..<5).map { .init(raterUID: "\(key)-r\($0)", stars: 5, raterPlan: .plus) }
        )
    }

    @Test("The plan's rows are the catalogue's, so the screen cannot describe a plan we do not give")
    func entitlementsAreTheCatalogueTable() async {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .plus)])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)
        await viewModel.load()

        #expect(viewModel.entitlements == PaymentCatalogue.entitlements(for: .plus))
        #expect(viewModel.entitlements.count == PlanEntitlement.Feature.allCases.count)
        #expect(viewModel.includesTitle == L10n.subscriptionIncludesTitle.string)

        // The private-group pair is the plan's, not a literal typed for this screen.
        let groups = viewModel.entitlements.first { $0.feature == .privateGroups }
        #expect(groups?.displayValue == L10n.subscriptionGroupsMembersValue.string(3, 7))
    }

    @Test("With no stars the line counts down to the first reward")
    func starsLineWithoutCoupon() async {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .plus)])
        let viewModel = ManageSubscriptionViewModel(uid: "u1", store: store)
        await viewModel.load()

        #expect(viewModel.availableStars == 0)
        #expect(viewModel.availableCoupon == nil)
        #expect(viewModel.starsAndDiscountLine == "Stars: 0 · 50 more stars to BHD\u{00A0}0.580 off Plus")
    }

    @Test("100 stars issues both coupons, and the line names the bigger one with its code")
    func starsLineWithCoupon() async throws {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .plus)])
        let coupons = InMemoryRewardCouponStore()
        let viewModel = ManageSubscriptionViewModel(
            uid: "u1",
            store: store,
            rewardItems: Items(items: [perfect("a"), perfect("b"), perfect("c"), perfect("d")]),
            rewardCoupons: coupons
        )
        await viewModel.load()

        #expect(viewModel.availableStars == 100)
        let pro = try #require(viewModel.availableCoupon)
        #expect(pro.plan == .pro, "the most valuable coupon the balance covers")
        #expect(pro.amountFils == 1_500)
        #expect(viewModel.starsAndDiscountLine
            == "Stars: 100 · Coupon \(pro.code) — BHD\u{00A0}1.500 off Pro")

        // Both tiers were issued here too, exactly as the stars screen and the checkout issue them.
        #expect(try await coupons.coupons(for: "u1").map(\.plan) == [.plus, .pro])
    }

    @Test("The terms line describes the plan and term the student actually holds")
    func termsLineInputs() async {
        let annual = Subscription(
            id: "u1", plan: .pro, status: .active,
            periodStart: Date().addingTimeInterval(-86_400),
            periodEnd: Date().addingTimeInterval(300 * 86_400),
            tapChargeId: "ch_1", autoRenews: true, term: .annual, paidFils: 49_000
        )
        let paid = ManageSubscriptionViewModel(
            uid: "u1", store: InMemorySubscriptionStore(seededWith: [annual])
        )
        await paid.load()
        #expect(paid.termsPlan == .pro)
        #expect(paid.termsTerm == .annual)

        let free = ManageSubscriptionViewModel(uid: "u1", store: InMemorySubscriptionStore())
        await free.load()
        #expect(free.termsPlan == .free)
        #expect(free.termsTerm == .monthly, "nothing has been billed, so there is no term")
    }

    // MARK: - The two usage counters (F13)

    @Test("The counters read their limits from the catalogue and their usage from the provider")
    func usageCounters() async {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .plus)])
        let viewModel = ManageSubscriptionViewModel(
            uid: "u1", store: store, planUsage: SamplePlanUsageProvider()
        )
        await viewModel.load()

        // Plus: 3 private groups, 10 competitions a month — both from `PlanEntitlement`.
        #expect(viewModel.privateGroupsUsed == 1)
        #expect(viewModel.competitionsUsed == 4)
        #expect(viewModel.privateGroupsLine == L10n.subscriptionPrivateGroupsUsed.string(1, 3))
        #expect(viewModel.competitionsLine == L10n.subscriptionCompetitionsUsed.string(4, 10))
    }

    @Test("Pro's competitions row is unlimited; Free has no competitions row at all")
    func usageCountersPerPlan() async {
        let pro = ManageSubscriptionViewModel(
            uid: "u1",
            store: InMemorySubscriptionStore(seededWith: [subscription(plan: .pro)]),
            planUsage: SamplePlanUsageProvider()
        )
        await pro.load()
        #expect(pro.competitionsLine
            == L10n.subscriptionCompetitionsUnlimitedUsed.string(4))
        #expect(pro.privateGroupsLine == L10n.subscriptionPrivateGroupsUsed.string(1, 5))

        let free = ManageSubscriptionViewModel(
            uid: "u1", store: InMemorySubscriptionStore(), planUsage: SamplePlanUsageProvider()
        )
        await free.load()
        #expect(free.competitionsLine == nil, "Free has no competitions to count")
        // …but the one group space a free account does hold is still worth showing.
        #expect(free.privateGroupsLine == L10n.subscriptionPrivateGroupsUsed.string(1, 1))
    }

    @Test("A real counter carries no Sample label, and a failed read shows zero")
    func usageWithoutSample() async {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .plus)])
        let empty = ManageSubscriptionViewModel(
            uid: "u1", store: store, planUsage: EmptyPlanUsageProvider()
        )
        await empty.load()
        #expect(empty.privateGroupsUsed == 0)

        let failing = ManageSubscriptionViewModel(
            uid: "u1", store: store, planUsage: FailingPlanUsageProvider()
        )
        await failing.load()
        #expect(failing.privateGroupsUsed == 0, "a counter that cannot be read is not a screen failure")
        #expect(failing.competitionsUsed == 0)
    }

    @Test("The real provider counts the private groups this student OWNS, and skips public ones")
    func storedProviderCountsOwnedPrivateGroups() async throws {
        let store = InMemoryGroupStore(seededWith: [
            // Owned, private → counted.
            StudyGroup(
                id: "g1", name: "Databases", kind: .privateRevision,
                members: [GroupMember(name: "Sara", isOwner: true, uid: "u1")]
            ),
            // Owned, public subject space → NOT one of the student's own revision spaces.
            StudyGroup(
                id: "g2", name: "Algorithms", kind: .publicSubject,
                members: [GroupMember(name: "Sara", isOwner: true, uid: "u1")]
            ),
            // Somebody else's → not this student's usage.
            StudyGroup(
                id: "g3", name: "Physics", kind: .privateRevision,
                members: [GroupMember(name: "Omar", isOwner: true, uid: "u2")]
            ),
        ])

        let provider = StoredPlanUsageProvider(groups: store, meName: "Sara")

        #expect(provider.isSample == false, "the real counters make no sample claim")
        #expect(try await provider.privateGroups(for: "u1") == 1)
        #expect(try await provider.privateGroups(for: "u2") == 1)
        #expect(try await provider.privateGroups(for: "u3") == 0)
    }
}

/// A provider whose every call fails, so the failure tolerance is asserted rather than assumed.
private struct FailingPlanUsageProvider: PlanUsageProviding {

    var isSample: Bool { false }

    func privateGroups(for uid: String) async throws -> Int {
        throw RewardRatingStoreError.storageFailed
    }

    func competitionsThisMonth(for uid: String) async throws -> Int {
        throw RewardRatingStoreError.storageFailed
    }
}
