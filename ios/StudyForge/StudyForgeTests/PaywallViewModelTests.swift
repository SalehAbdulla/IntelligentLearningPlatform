//
//  PaywallViewModelTests.swift
//  StudyForgeTests
//
//  L01's presentation logic: what a free vs. paid account sees, how the term toggle drives the
//  price, the per-month figure and the saving badge together, and — since the design match — the
//  per-tier tagline, the PROPOSED member row and the one plan-named action.
//
//  L02's copy lives on the same view model (the compare screen is handed one), so its cells and
//  "leaves out" bodies are asserted here too rather than in a suite of their own: they are the same
//  object's answers to the same catalogue.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Paywall (F13)")
@MainActor
struct PaywallViewModelTests {

    private func makeViewModel(subscription: Subscription? = nil) -> PaywallViewModel {
        let store = InMemorySubscriptionStore(seededWith: subscription.map { [$0] } ?? [])
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        return PaywallViewModel(uid: "u1", store: store, gateway: gateway)
    }

    @Test("A fresh account reads as free, with no premium entitlement")
    func freeByDefault() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        #expect(viewModel.currentPlan == .free)
        #expect(viewModel.isPremium == false)
        #expect(viewModel.isCurrent(.free))
    }

    @Test("An active paid entitlement marks the current plan")
    func paidEntitlement() async {
        let viewModel = makeViewModel(subscription: Subscription(
            id: "u1",
            plan: .pro,
            status: .active,
            periodEnd: Date().addingTimeInterval(60 * 60),
            autoRenews: true
        ))
        await viewModel.load()

        #expect(viewModel.currentPlan == .pro)
        #expect(viewModel.isPremium)
        #expect(viewModel.isCurrent(.pro))
    }

    @Test("The annual term shows the annual price and a computed saving; monthly shows neither")
    func termDrivesPricing() {
        let viewModel = makeViewModel()

        viewModel.term = .monthly
        #expect(viewModel.priceLabel(.plus)?.contains("2.900") == true)
        #expect(viewModel.savingLabel(.plus) == nil, "there is no saving to claim on monthly")
        #expect(viewModel.perMonthLabel(.plus) == nil)

        viewModel.term = .annual
        #expect(viewModel.priceLabel(.plus)?.contains("19.000") == true)
        #expect(viewModel.perMonthLabel(.plus)?.contains("1.583") == true, "19.000 / 12")
        #expect(viewModel.savingLabel(.plus) == L10n.subscriptionSavePercent.string(45))
    }

    @Test("Free still shows a price rather than a blank card")
    func freeShowsZero() {
        let viewModel = makeViewModel()
        #expect(viewModel.priceLabel(.free)?.contains("0.000") == true)
        #expect(viewModel.savingLabel(.free) == nil)
    }

    @Test("Plus carries the recommended ribbon")
    func recommendedPlan() {
        let viewModel = makeViewModel()
        #expect(viewModel.isRecommended(.plus))
        #expect(viewModel.isRecommended(.pro) == false)
    }

    @Test("A subscription-store failure surfaces as an AppError")
    func failureMaps() async {
        let store = InMemorySubscriptionStore()
        await store.forceFailure(.storageFailed)
        let gateway = SimulatedTapGateway(store: store, latency: .zero)
        let viewModel = PaywallViewModel(uid: "u1", store: store, gateway: gateway)

        await viewModel.load()

        #expect(viewModel.error != nil)
    }

    // MARK: - The three limit rows on the card (L01)

    @Test("A free card lists 15 AI generations, 20 materials and 1 group space")
    func freeLimitRows() {
        let viewModel = makeViewModel()

        #expect(viewModel.limitRows(.free) == [
            "AI generations a month: 15",
            "Saved materials: 20",
            "Private groups × members: 1 groups, 5 members each",
            "Publish a quiz and earn stars: Locked",
            "Competitions: Locked",
        ])
    }

    @Test("A plus card lists 100 AI generations, 200 materials and 5 group spaces")
    func plusLimitRows() {
        let viewModel = makeViewModel()

        #expect(viewModel.limitRows(.plus) == [
            "AI generations a month: 100",
            "Saved materials: 200",
            "Private groups × members: 3 groups, 7 members each",
            "Publish a quiz and earn stars: Unlimited",
            "Competitions: 10 a month",
        ])
    }

    @Test("A pro card reads Unlimited on all three rows")
    func proLimitRows() {
        let viewModel = makeViewModel()
        #expect(viewModel.limitRows(.pro) == [
            "AI generations a month: Unlimited",
            "Saved materials: Unlimited",
            "Private groups × members: 5 groups, 10 members each",
            "Publish a quiz and earn stars: Unlimited",
            "Competitions: Unlimited",
        ])
    }

    // MARK: - The tagline and the proposed member row (L01)

    @Test("Each card carries the agreed one-line tagline for its tier")
    func taglines() {
        let viewModel = makeViewModel()

        #expect(viewModel.tagline(.free).contains("Try StudyForge"))
        #expect(viewModel.tagline(.free).contains("15"))
        #expect(viewModel.tagline(.plus).contains("For regular study"))
        #expect(viewModel.tagline(.plus).contains("100"))
        #expect(viewModel.tagline(.pro).contains("For exam season"))
        // The wording is deliberately tentative: nothing enforces a fair-use limit yet, so the
        // card must not claim one. See PART 1 of the F13 copy change.
        #expect(viewModel.tagline(.pro).lowercased().contains("a fair-use limit may apply"))
    }

    @Test("The member limits are the catalogue's, and the card states them as entitlements")
    func memberLimits() {
        let viewModel = makeViewModel()

        #expect(viewModel.membersPerGroup(.free) == 5)
        #expect(viewModel.membersPerGroup(.plus) == 7)
        #expect(viewModel.membersPerGroup(.pro) == 10)

        // One row per limit, and the private-group row carries both numbers.
        for plan in SubscriptionPlan.allCases {
            let rows = viewModel.limitRows(plan)
            #expect(rows.count == PlanEntitlement.Feature.allCases.count)
            #expect(rows.contains { $0.contains("\(viewModel.membersPerGroup(plan)) members") })
        }

        // Free has no publishing and no competitions, and the card says so in words.
        #expect(viewModel.entitlementValue(.publishQuiz, .free) == L10n.subscriptionLocked.string)
        #expect(viewModel.entitlementValue(.competitions, .plus)
            == L10n.subscriptionPerMonthValue.string(10))
    }

    // MARK: - The price lines (L01)

    @Test("Monthly names the term and quotes the annual alternative with its computed saving")
    func monthlyPriceLines() {
        let viewModel = makeViewModel()
        viewModel.term = .monthly

        #expect(viewModel.priceSuffixLabel(.plus) == L10n.subscriptionPerMonthShort.string)
        #expect(viewModel.priceSuffixLabel(.pro) == L10n.subscriptionPerMonthShort.string)

        let plus = viewModel.annualAlternativeLabel(.plus)
        #expect(plus?.contains("19.000") == true, "the annual list price, from the catalogue")
        #expect(plus?.contains("45") == true, "34.800 vs 19.000 is 45%, not a typed literal")

        let pro = viewModel.annualAlternativeLabel(.pro)
        #expect(pro?.contains("49.000") == true)
        #expect(pro?.contains("46") == true)

        // Free is never billed, so there is no term to name and no annual price to compare.
        #expect(viewModel.priceSuffixLabel(.free) == nil)
        #expect(viewModel.annualAlternativeLabel(.free) == nil)
    }

    @Test("Annual keeps its per-month equivalent and shows no annual alternative")
    func annualPriceLines() {
        let viewModel = makeViewModel()
        viewModel.term = .annual

        let suffix = viewModel.priceSuffixLabel(.plus)
        #expect(suffix?.contains("1.583") == true, "19.000 / 12")
        #expect(suffix?.contains(L10n.subscriptionPerMonth.string) == true)
        #expect(viewModel.annualAlternativeLabel(.plus) == nil, "the card is already on annual")
    }

    // MARK: - The one primary action (L01 and L02)

    @Test("The primary button names the selected plan, and defaults to Plus")
    func continueTitleFollowsSelection() {
        let viewModel = makeViewModel()

        #expect(viewModel.selectedPlan == .plus)
        #expect(viewModel.continueTitle == L10n.subscriptionContinueWith.string(
            SubscriptionPlan.plus.displayName
        ))
        #expect(viewModel.continueTitle.contains(SubscriptionPlan.plus.displayName))

        viewModel.selectedPlan = .pro
        #expect(viewModel.continueTitle.contains(SubscriptionPlan.pro.displayName))
    }

    // MARK: - The compare screen (L02)

    @Test("Pro's AI cell is Unlimited*, so the footnote has something to point at")
    func compareAICell() {
        let viewModel = makeViewModel()

        #expect(viewModel.compareAIText(.free) == "15")
        #expect(viewModel.compareAIText(.plus) == "100")
        #expect(viewModel.compareAIText(.pro) == "\(L10n.subscriptionUnlimited.string)*")
    }

    @Test("Each leaves-out card names its tier and quotes the limits above it")
    func leavesOutCards() {
        let viewModel = makeViewModel()

        #expect(L10n.subscriptionLeavesOutTitle.string(viewModel.planName(.free))
            == "\(SubscriptionPlan.free.displayName) leaves out")

        // The figures are the catalogue's and the proposed caps', not a second copy.
        let free = viewModel.leavesOutBody(.free)
        #expect(free.contains("\(SubscriptionPlan.free.monthlyAIGenerationLimit)"))
        #expect(free.contains("\(SubscriptionPlan.free.includedMaterials ?? 0)"))
        #expect(free.contains("\(viewModel.membersPerGroup(.free))"))

        #expect(viewModel.leavesOutBody(.plus).contains("Unlimited AI generations"))
        #expect(viewModel.leavesOutBody(.plus).contains("\(viewModel.membersPerGroup(.plus))"))

        #expect(viewModel.leavesOutBody(.pro).contains("Nothing in the limits above"))
        #expect(viewModel.leavesOutBody(.pro).lowercased().contains("a fair-use limit may apply"))
    }
}
