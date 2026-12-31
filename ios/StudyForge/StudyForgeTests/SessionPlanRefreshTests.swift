//
//  SessionPlanRefreshTests.swift
//  StudyForgeTests
//
//  F13 — the session's plan follows the ENTITLEMENT RECORD, not just the token claim.
//
//  WHAT THIS PROVES
//  ----------------
//  `UserSession.plan` is read from the ID-token claim, and the provider refreshes that token on its
//  own schedule — not when a purchase completes. A student who has just paid would therefore still
//  be `free` until the next refresh: Home would say Free and the AI daily cap would stay at Free's.
//  `AppContainer.refreshPlan()` re-reads `subscriptions/{uid}` and moves BOTH the session and the
//  governor. These cases are that rule, in the two directions it can go: an active paid record
//  upgrades, and a lapsed one does not.
//
//  The subscription's own `isEntitled` compares `periodEnd` with the clock, so the fixtures sit at
//  the ends of the century rather than "a week from now": an active record cannot lapse mid-test and
//  an expired one cannot become current, whatever day CI runs on.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F13 session plan refresh")
@MainActor
struct SessionPlanRefreshTests {

    /// A signed-in student whose CLAIM says Free — exactly the state a purchase leaves behind,
    /// because the token has not been refreshed yet.
    private var signedIn: UserSession {
        UserSession(
            id: "u1",
            displayName: "Test Student",
            role: .student,
            plan: .free,
            groupIds: [],
            isEmailVerified: true
        )
    }

    /// An entitlement for `plan`: in force until 2100, or lapsed in 2001.
    private func subscription(plan: SubscriptionPlan, inForce: Bool) -> Subscription {
        Subscription(
            id: "u1",
            plan: plan,
            status: .active,
            periodStart: Date(timeIntervalSince1970: 1_000_000_000),
            periodEnd: inForce
                ? Date(timeIntervalSince1970: 4_102_444_800)     // 2100-01-01
                : Date(timeIntervalSince1970: 1_000_000_000),    // 2001-09-09
            autoRenews: inForce
        )
    }

    /// A real container with mocks, the way `ProfileGateTests` builds one: the wiring under test is
    /// the app's rather than a stand-in for it.
    private func container(store: any SubscriptionStore) -> AppContainer {
        AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(signedIn), latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: store,
            onboarding: InMemoryOnboardingStore()
        )
    }

    @Test("An active Plus record gives the session AND the governor .plus")
    func activeSubscriptionUpgradesBoth() async {
        let container = container(store: InMemorySubscriptionStore(
            seededWith: [subscription(plan: .plus, inForce: true)]
        ))

        // The claim is all the container has at launch, so this is the bug's starting state.
        #expect(container.session?.plan == .free, "the token still says Free")
        #expect(container.ai.governor.plan == .free)

        await container.refreshPlan()

        #expect(container.session?.plan == .plus, "Home reads the session's plan")
        #expect(container.ai.governor.plan == .plus, "and the AI ceiling follows it")
        #expect(
            container.ai.governor.limit == SubscriptionPlan.plus.monthlyAIGenerationLimit,
            "the allowance the student paid for, not Free's"
        )
        #expect(
            container.session?.displayName == "Test Student",
            "the rest of the session is untouched by the plan"
        )
    }

    @Test("An expired record leaves the session and the governor on the claim")
    func expiredSubscriptionKeepsFree() async {
        let container = container(store: InMemorySubscriptionStore(
            seededWith: [subscription(plan: .plus, inForce: false)]
        ))

        await container.refreshPlan()

        #expect(container.session?.plan == .free, "a lapsed Plus record entitles nobody")
        #expect(container.ai.governor.plan == .free)
        #expect(container.ai.governor.limit == SubscriptionPlan.free.monthlyAIGenerationLimit)
    }

    @Test("An account with no record at all keeps the claim's plan")
    func noRecordKeepsTheClaim() async {
        let container = container(store: InMemorySubscriptionStore())

        await container.refreshPlan()

        #expect(container.session?.plan == .free)
        #expect(container.ai.governor.plan == .free)
    }

    @Test("Signed out, there is no plan to apply")
    func signedOutDoesNothing() async {
        let store = InMemorySubscriptionStore(seededWith: [subscription(plan: .pro, inForce: true)])
        let container = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedOut, latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: store,
            onboarding: InMemoryOnboardingStore()
        )

        await container.refreshPlan()

        #expect(container.session == nil)
        #expect(container.ai.governor.plan == .free, "no session, so nothing to upgrade")
    }
}
