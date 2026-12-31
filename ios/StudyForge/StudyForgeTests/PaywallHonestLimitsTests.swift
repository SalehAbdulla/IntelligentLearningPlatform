//
//  PaywallHonestLimitsTests.swift
//  StudyForgeTests
//
//  R25 (docs/09 §1) — the paywall must not advertise a limit the app does not enforce.
//
//  THE DEFECT
//  ----------
//  The receipt and the plan-comparison table both sold three plan limits. Only one of them —
//  cloud AI generations per day — was metered anywhere: `AICostGovernor` refuses generation past
//  the plan's `monthlyAIGenerationLimit`. The other two, *materials included* and *group spaces*,
//  existed ONLY as display values in `PaymentCatalogue`; nothing in F02's library or F09's groups
//  ever compared a count against them. A marker looking at the paywall would ask "is this limit
//  enforced, or just displayed?" — and it was just displayed.
//
//  THE DECISION (owner, 28 Oct 2026, Option 2)
//  -------------------------------------------
//  Stop advertising the two unenforced limits rather than inventing caps across two other members'
//  features at the end of the project. The catalogue VALUES stay, because `PaymentCatalogueTests`
//  asserts them and a future sprint may enforce them; what changes is that the paywall no longer
//  makes a claim it cannot keep.
//
//  WHAT THIS FILE PINS
//  -------------------
//  · the unenforced rows are gone from the receipt's entitlement list,
//  · the enforced AI allowance row is still there,
//  · and the row's value still matches the plan's real ceiling, including unlimited.
//
//  WHAT IT DOES NOT PIN
//  --------------------
//  `PlanCompareView`'s table is SwiftUI body code and is not directly assertable here; it is held
//  by the same `grep -rn 'includedMaterials\|includedGroupSpaces' ios/StudyForge/StudyForge/Features/`
//  check that R25's own "Done when" names, which now returns nothing. This file covers the
//  view-model half of the same claim.
//
//  NOTE ON TEST DIRECTION
//  ----------------------
//  These are regression PINS: they pass against the corrected code by design, and their failure
//  mode is any future change that re-advertises an unenforced limit.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("R25 — the paywall only sells what it enforces")
struct PaywallHonestLimitsTests {

    /// An order for `plan`, priced from the catalogue the way the real flow builds one.
    private func order(for plan: SubscriptionPlan = .pro) throws -> Order {
        try Order.build(uid: "uid_preview", plan: plan, term: .monthly)
    }

    private func viewModel(plan: SubscriptionPlan = .pro) throws -> PaymentViewModel {
        let store = InMemorySubscriptionStore()
        return PaymentViewModel(
            order: try order(for: plan),
            gateway: SimulatedTapGateway(store: store, latency: .zero),
            savedCards: InMemorySavedCardStore()
        )
    }

    // MARK: The rows that had to go

    @Test("The receipt no longer sells a materials or group-space limit")
    func unenforcedLimitsAreGone() throws {
        let rows = try viewModel().unlockedRows(.pro)
        let ids = rows.map(\.id)

        #expect(ids.contains("materials") == false,
                "R25: 'materials included' was never enforced, so the receipt must not promise it")
        #expect(ids.contains("groups") == false,
                "R25: 'group spaces' was never enforced, so the receipt must not promise it")
    }

    @Test("No plan advertises an unenforced limit, whichever tier was bought")
    func noPlanAdvertisesUnenforcedLimits() throws {
        for plan in SubscriptionPlan.allCases {
            let rows = try viewModel().unlockedRows(plan)
            let ids = Set(rows.map(\.id))

            #expect(ids.isSubset(of: ["ai"]),
                    "\(plan.rawValue) advertises something beyond the metered allowance: \(ids)")
        }
    }

    // MARK: The row that had to stay

    @Test("The AI allowance row is preserved, because that limit IS enforced")
    func aiAllowanceRowSurvives() throws {
        let rows = try viewModel().unlockedRows(.plus)

        #expect(rows.count == 1)
        #expect(rows.first?.id == "ai")
        #expect(rows.first?.label == L10n.subscriptionFeatureAI.string)
    }

    @Test("The AI row shows the plan's real ceiling, with unlimited spelled out")
    func aiRowMatchesTheEnforcedCeiling() throws {
        let model = try viewModel()
        let unlimited = L10n.subscriptionUnlimited.string

        // Free and Plus are numbers straight from the catalogue the governor reads.
        let free = model.unlockedRows(.free)
        #expect(free.first?.value == "\(SubscriptionPlan.free.monthlyAIGenerationLimit)")

        let plus = model.unlockedRows(.plus)
        #expect(plus.first?.value == "\(SubscriptionPlan.plus.monthlyAIGenerationLimit)")

        // Pro is `Int.max`, which must read as a word rather than a number.
        let pro = model.unlockedRows(.pro)
        #expect(pro.first?.value == unlimited)
    }

    // MARK: The catalogue the row reads from is untouched

    @Test("The catalogue values survive, so a future sprint can still enforce them")
    func catalogueValuesArePreserved() {
        // Deliberately NOT deleted when the rows were: removing them would have silently changed
        // what `PaymentCatalogueTests` asserts, and the values are the hooks any future
        // enforcement would read.
        #expect(SubscriptionPlan.free.includedMaterials != nil)
        #expect(SubscriptionPlan.plus.includedMaterials != nil)
        #expect(SubscriptionPlan.pro.includedMaterials == nil, "`nil` means unlimited")
        #expect(SubscriptionPlan.free.includedGroupSpaces != nil)
        #expect(SubscriptionPlan.plus.includedGroupSpaces != nil)
        #expect(SubscriptionPlan.pro.includedGroupSpaces == nil)
    }
}
