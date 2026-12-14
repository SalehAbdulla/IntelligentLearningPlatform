//
//  AICostGovernorPlanTests.swift
//  StudyForgeTests
//
//  The governor must follow the SIGNED-IN STUDENT'S PLAN, not a default.
//
//  WHY THIS FILE EXISTS
//  --------------------
//  `AICostGovernorTests` proves the budget arithmetic: exhaustion at the limit, the on-device
//  exemption, the daily reset. It never proved WHICH limit a paid account gets — and the defect
//  this file was written for was exactly that gap: the governor was built with `.free` and
//  nothing replaced it, so every Plus and Pro account was capped at 15 cloud generations a day.
//
//  These three numbers are the product decision (docs: Free 15 · Plus 100 · Pro unlimited).
//  If someone changes the table in `SubscriptionPlan.dailyAIGenerationLimit`, these tests are
//  the ones that should go red.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI cost governor — plan ceiling")
struct AICostGovernorPlanTests {

    @Test("Free allows 15 cloud generations a day, and the 15th is the last one")
    func freeCeilingIsFifteen() {
        let governor = AICostGovernor(plan: .free)

        #expect(governor.limit == 15, "Free is 15 cloud generations a day")

        governor.seed(usedToday: 14)
        #expect(governor.hasBudget, "14 of 15 is still inside the allowance")

        governor.record(tier: .firebaseAI, task: .summarize)
        #expect(governor.usedToday == 15)
        #expect(governor.hasBudget == false, "the 15th call exhausts Free")
    }

    @Test("Plus allows 100 cloud generations a day")
    func plusCeilingIsOneHundred() {
        let governor = AICostGovernor(plan: .plus)

        #expect(governor.limit == 100, "Plus is 100 cloud generations a day")

        governor.seed(usedToday: 15)
        #expect(governor.hasBudget, "15 calls is deep inside a 100 ceiling — not the Free cap")

        governor.record(tier: .firebaseAI, task: .summarize)
        #expect(governor.usedToday == 16)
        #expect(governor.hasBudget)

        governor.seed(usedToday: 99)
        governor.record(tier: .firebaseAI, task: .summarize)
        #expect(governor.hasBudget == false, "100 is Plus's ceiling")
    }

    @Test("Pro has no daily ceiling")
    func proCeilingIsUnlimited() {
        let governor = AICostGovernor(plan: .pro)

        #expect(governor.limit == .max, "Pro reports Int.max rather than a number")

        governor.seed(usedToday: 10_000)
        #expect(governor.hasBudget, "Pro cannot run out during a demo")
        #expect(governor.remaining > 0)
    }

    // MARK: - Following the session

    @Test("Applying a plan moves the ceiling without touching the day's usage")
    func applyMovesCeilingAndKeepsUsage() {
        let governor = AICostGovernor(plan: .free)
        governor.seed(usedToday: 15)
        #expect(governor.hasBudget == false, "the Free allowance is spent")

        governor.apply(plan: .plus)

        #expect(governor.plan == .plus)
        #expect(governor.limit == 100)
        #expect(governor.usedToday == 15, "usage belongs to the account, not to the plan")
        #expect(governor.hasBudget, "the same 15 calls now sit under a 100 ceiling")
    }

    @Test("Applying the same plan twice changes nothing")
    func applyIsIdempotent() {
        let governor = AICostGovernor(plan: .plus)
        governor.seed(usedToday: 7)

        governor.apply(plan: .plus)
        governor.apply(plan: .plus)

        #expect(governor.plan == .plus)
        #expect(governor.limit == 100)
        #expect(governor.usedToday == 7, "re-applying must not reset the counter")
    }

    @Test("A downgrade re-tightens the ceiling immediately")
    func downgradeTightensCeiling() {
        let governor = AICostGovernor(plan: .pro)
        governor.seed(usedToday: 20)
        #expect(governor.hasBudget)

        governor.apply(plan: .free)

        #expect(governor.plan == .free)
        #expect(governor.limit == 15)
        #expect(governor.hasBudget == false, "20 calls used is already over 15")
    }
}
