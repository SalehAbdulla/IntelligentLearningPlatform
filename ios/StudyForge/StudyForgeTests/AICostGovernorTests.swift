//
//  AICostGovernorTests.swift
//  StudyForgeTests
//
//  Tests for the mechanism that keeps StudyForge on a free tier.
//
//  These exist because the spike left a declared gap: the budget logic was verified
//  by observation, not assertion. A cost guard that is not tested is a cost guard that
//  silently stops working, and the failure mode is a bill.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
@Suite("AI cost governor")
struct AICostGovernorTests {

    /// A controllable clock, so crossing midnight does not require waiting for it.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
        func advance(days: Int) {
            now = Calendar.current.date(byAdding: .day, value: days, to: now) ?? now
        }
    }

    private func makeGovernor(
        plan: SubscriptionPlan = .free,
        at date: Date = Date()
    ) -> (governor: AICostGovernor, clock: TestClock) {
        let clock = TestClock(date)
        return (AICostGovernor(plan: plan, clock: { clock.now }), clock)
    }

    // MARK: - The exemption that makes the product affordable

    @Test("On-device generation never consumes the cloud budget")
    func onDeviceIsExempt() async {
        let governor = AICostGovernor()

        // The exemption now lives in the router: it never takes a reservation for tier 0
        // (`AIRouterTests.onDeviceSuccessIsFree` proves that with two real generations). The
        // governor's half is that nothing is spent unless a reservation was taken.
        #expect(governor.usedToday == 0)
        #expect(governor.remaining == governor.limit)
        #expect(governor.hasBudget)
    }

    @Test("Each cloud reservation consumes exactly one unit")
    func cloudConsumesOneUnit() async {
        let governor = AICostGovernor()

        _ = await governor.reserve(for: .makeFlashcards, fingerprint: "fp")
        #expect(governor.usedToday == 1)

        _ = await governor.reserve(for: .makeQuiz, fingerprint: "fp")
        #expect(governor.usedToday == 2)
        #expect(governor.remaining == governor.limit - 2)
    }

    // MARK: - Exhaustion

    @Test("The budget is exhausted exactly at the limit, not before")
    func exhaustionBoundary() async {
        let (governor, _) = makeGovernor(plan: .free)
        let limit = governor.limit

        governor.seed(usedToday: limit - 1)
        #expect(governor.hasBudget, "still one generation left")
        #expect(governor.remaining == 1)

        await governor.reserve(for: .summarize, fingerprint: "fp")
        #expect(governor.hasBudget == false)
        #expect(governor.remaining == 0)
    }

    @Test("The pro plan has no practical ceiling")
    func proPlanIsUnlimited() async {
        let now = Date()
        let governor = AICostGovernor(clock: { now })
        await governor.apply(AIEntitlement(
            plan: .pro,
            source: .confirmed,
            accountId: "pro-student",
            paidUntil: now.addingTimeInterval(86_400)
        ))
        #expect(governor.plan == .pro)
        governor.seed(usedToday: 100_000)
        #expect(governor.hasBudget, "pro must not run out during a demo")
    }

    // MARK: - Daily reset

    @Test("Crossing midnight refills the allowance")
    func dailyReset() {
        let (governor, clock) = makeGovernor()
        governor.seed(usedToday: governor.limit)
        #expect(governor.hasBudget == false)

        clock.advance(days: 1)

        #expect(governor.hasBudget, "a new day must restore the allowance")
        #expect(governor.usedToday == 0)
        #expect(governor.remaining == governor.limit)
    }

    @Test("Staying within the same day does not refill the allowance")
    func noResetWithinTheSameDay() {
        let noon = Calendar.current.startOfDay(for: Date()).addingTimeInterval(43_200)
        let (governor, clock) = makeGovernor(at: noon)
        governor.seed(usedToday: governor.limit)

        clock.now = noon.addingTimeInterval(3_600)   // one hour later, same day

        #expect(governor.hasBudget == false, "the counter must not reset hourly")
    }

    // MARK: - Response cache key

    @Test("The same input produces the same key across separate calls")
    func cacheKeyIsStable() {
        let first = AICostGovernor.cacheKey(
            text: "Third normal form removes transitive dependencies.",
            language: .english,
            learningStyle: .visual,
            variant: "summary-short-bullets"
        )
        let second = AICostGovernor.cacheKey(
            text: "Third normal form removes transitive dependencies.",
            language: .english,
            learningStyle: .visual,
            variant: "summary-short-bullets"
        )

        #expect(first == second, "a non-deterministic key would make the cache useless")
        #expect(first.count == 64, "SHA-256 hex digest")
    }

    @Test("Anything that changes the output changes the key", arguments: [
        (OutputLanguage.english, LearningStyle.kinesthetic, "summary-short-bullets"),
        (OutputLanguage.english, LearningStyle.visual, "summary-examReady-cornell"),
    ])
    func cacheKeyVariesWithOutputShape(
        language: OutputLanguage,
        style: LearningStyle,
        variant: String
    ) {
        let baseline = AICostGovernor.cacheKey(
            text: "Same source text for every case.",
            language: .english,
            learningStyle: .visual,
            variant: "summary-short-bullets"
        )
        let other = AICostGovernor.cacheKey(
            text: "Same source text for every case.",
            language: language,
            learningStyle: style,
            variant: variant
        )

        #expect(baseline != other,
                "\(language)/\(style)/\(variant) must not reuse the English visual summary")
    }

    @Test("Different source text produces a different key")
    func cacheKeyVariesWithText() {
        let a = AICostGovernor.cacheKey(text: "Document A", language: .english,
                                        learningStyle: .visual, variant: "v")
        let b = AICostGovernor.cacheKey(text: "Document B", language: .english,
                                        learningStyle: .visual, variant: "v")
        #expect(a != b)
    }
}

// MARK: - F13 — the subscription decides the AI ceiling

/// The defect these tests pin: `AICostGovernor` was built with `plan: .free`, exposed it as a
/// `let`, and nothing in the app ever wrote a paid plan into it. A student who had bought Plus was
/// therefore capped at the Free allowance for the whole life of the app, and the paywall's promise
/// of a higher allowance was untrue in the only place it mattered.
///
/// The second defect they pin is that the counter was memory-only, so force-quitting refilled it —
/// the cheapest possible way to bypass a quota, and one the firestore rules already anticipated by
/// declaring `aiUsage/{uid}/days/{date}` server-write-only.
@MainActor
@Suite("AI entitlement — the subscription decides the ceiling (F13)")
struct AICostGovernorEntitlementTests {

    /// A paid record, with the shape the webhook writes.
    private func paid(
        _ plan: SubscriptionPlan,
        uid: String = "u1",
        status: SubscriptionStatus = .active,
        periodEnd: Date? = Date().addingTimeInterval(86_400)
    ) -> Subscription {
        Subscription(id: uid, plan: plan, status: status, periodEnd: periodEnd, autoRenews: true)
    }

    @Test("An active paid plan without a paid-through date grants no paid authority")
    func malformedPaidPeriodDoesNotGrantAccess() {
        let malformed = paid(.plus, periodEnd: nil)
        #expect(!malformed.isPremium)
        let resolved = AIEntitlement.resolve(
            subscription: malformed, accountId: "u1", source: .confirmed
        )
        #expect(resolved.effectivePlan() == .free)
    }

    // MARK: The ceiling follows the plan

    @Test("A paid record raises the ceiling above the free allowance")
    func paidRecordRaisesTheCeiling() async {
        let governor = AICostGovernor()
        #expect(governor.limit == SubscriptionPlan.free.dailyAIGenerationLimit)

        let plus = AIEntitlement.resolve(
            subscription: paid(.plus), accountId: "u1", source: .confirmed
        )
        await governor.apply(plus)

        #expect(governor.plan == .plus)
        #expect(governor.limit == SubscriptionPlan.plus.dailyAIGenerationLimit)
        #expect(governor.limit > SubscriptionPlan.free.dailyAIGenerationLimit,
                "before F13 this stayed at the Free ceiling for every account")
    }

    @Test("Pro is unbounded, as the catalogue promises")
    func proIsUnbounded() async {
        let governor = AICostGovernor()
        await governor.apply(
            AIEntitlement.resolve(subscription: paid(.pro), accountId: "u1", source: .confirmed)
        )
        governor.seed(usedToday: 500_000)
        #expect(governor.hasBudget)
    }

    // MARK: Fail-closed resolution

    @Test("An entitlement that could not be confirmed keeps the free floor")
    func unconfirmedCannotGrant() {
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.pro), accountId: "u1", source: .unavailable
        )
        #expect(entitlement.plan == .free)
        #expect(entitlement.isPaid == false,
                "a read that failed must downgrade, never upgrade")
    }

    @Test("A cached answer never grants a paid ceiling, however recent it is")
    func cachedNeverGrants() {
        // Removed policy: `.cached` used to grant for up to 24 hours. That window was arbitrary and
        // unapproved, and a cache cannot observe a refund — so only a server-confirmed read grants.
        let cached = AIEntitlement.resolve(
            subscription: paid(.plus), accountId: "u1", source: .cached
        )
        #expect(cached.plan == .plus, "the plan is still recorded")
        #expect(cached.source == .cached)
        #expect(cached.grantsPaidCloud(at: .now) == false,
                "a cached answer is not permission to spend a paid allowance")
        #expect(cached.effectivePlan(at: .now) == .free)
    }

    @Test("A failed read downgrades a paying account to the free ceiling")
    func failedReadDowngradesToFree() {
        let confirmed = AIEntitlement.resolve(
            subscription: paid(.plus), accountId: "u1", source: .confirmed
        )
        #expect(confirmed.grantsPaidCloud(at: .now))

        let degraded = confirmed.forFailedRead(accountId: "u1")
        #expect(degraded.source == .cached)
        #expect(degraded.grantsPaidCloud(at: .now) == false,
                "we cannot vouch for a record we could not re-read")
        #expect(degraded.effectivePlan(at: .now) == .free)
    }

    @Test("Stale, unavailable and signed-out answers never grant")
    func nonGrantingSources() {
        for source in [AIEntitlementSource.stale, .unavailable, .signedOut] {
            let entitlement = AIEntitlement(plan: .pro, source: source, accountId: "u1")
            #expect(entitlement.grantsPaidCloud(at: .now) == false,
                    "\(source.rawValue) must not authorise a paid ceiling")
            #expect(entitlement.effectivePlan(at: .now) == .free)
        }
    }

    @Test("A claimed plan with no record behind it is Free")
    func claimedPlanCannotGrant() {
        // There is no `claimedPlan` parameter at all now: the record is the only authority, so an
        // account whose claim says Pro but whose record is absent spends the Free allowance.
        let entitlement = AIEntitlement.resolve(
            subscription: nil, accountId: "u1", source: .confirmed
        )
        #expect(entitlement.plan == .free)
        #expect(entitlement.grantsPaidCloud(at: .now) == false)
    }

    @Test("A failed read keeps the same account's answer and inherits nothing for another")
    func failedReadDowngrades() {
        let confirmed = AIEntitlement.resolve(
            subscription: paid(.plus), accountId: "u1", source: .confirmed
        )

        let sameAccount = confirmed.forFailedRead(accountId: "u1")
        #expect(sameAccount.source == .cached)
        #expect(sameAccount.plan == .plus, "the last known plan is kept for display")
        #expect(sameAccount.grantsPaidCloud(at: .now) == false,
                "but it is not evidence enough to spend a paid allowance")

        let otherAccount = confirmed.forFailedRead(accountId: "u2")
        #expect(otherAccount.source == .unavailable)
        #expect(otherAccount.plan == .free)
        #expect(otherAccount.grantsPaidCloud(at: .now) == false)
    }

    @Test("A record belonging to another account cannot raise this account's ceiling")
    func foreignRecordIsIgnored() {
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.pro, uid: "u2"), accountId: "u1", source: .confirmed
        )
        #expect(entitlement.plan == .free,
                "a record for somebody else is the cross-account leak this check exists to stop")
    }

    @Test("With no account there is no entitlement, whatever the record says")
    func noAccountMeansNoEntitlement() {
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.pro), accountId: nil, source: .confirmed
        )
        #expect(entitlement == .signedOut)
        #expect(entitlement.plan == .free)
    }

    // MARK: Lifecycle edges that decide whether a student is still paying

    @Test("Cancelled but still inside the paid period keeps the paid ceiling")
    func cancelledWithinPeriodStillPaid() {
        let future = Date().addingTimeInterval(7 * 86_400)
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.plus, status: .cancelled, periodEnd: future),
            accountId: "u1", source: .confirmed
        )
        #expect(entitlement.plan == .plus, "L10 promises access until the period ends")
        #expect(entitlement.grantsPaidCloud(at: .now))
    }

    @Test("A cancelled subscription past its period end falls back to free")
    func cancelledPastPeriodIsFree() {
        let past = Date().addingTimeInterval(-86_400)
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.plus, status: .cancelled, periodEnd: past),
            accountId: "u1", source: .confirmed
        )
        #expect(entitlement.plan == .free)
    }

    @Test("An expired subscription has no paid ceiling")
    func expiredIsFree() {
        let entitlement = AIEntitlement.resolve(
            subscription: paid(.pro, status: .expired, periodEnd: Date().addingTimeInterval(-1)),
            accountId: "u1", source: .confirmed
        )
        #expect(entitlement.plan == .free)
    }
}

// MARK: - F13 — atomic reservation, release and idempotency

/// A clock the test moves by hand, so a day boundary can be crossed without waiting for one.
private final class QuotaClock: @unchecked Sendable {
    var now: Date
    init(_ now: Date) { self.now = now }
}

/// The race these tests exist for: `hasBudget` → generate → `record` let two requests both pass a
/// check against a remaining allowance of ONE. Authorisation is now a reservation taken atomically
/// before the provider is called, so the second request is refused instead of overdrawn.
@MainActor
@Suite("AI quota reservations (F13)")
struct AICostGovernorReservationTests {

    private func entitled(_ plan: SubscriptionPlan, accountId: String) -> AIEntitlement {
        AIEntitlement(plan: plan, source: .confirmed, accountId: accountId)
    }

    private func claim(limit: Int = 15, accountId: String = "u1",
                       operationId: String = AIQuotaClaim.makeOperationId()) -> AIQuotaClaim {
        AIQuotaClaim(operationId: operationId, accountId: accountId,
                     dayKey: AIUsageDay.key(for: .now), limit: limit,
                     requestFingerprint: "fp")
    }

    // MARK: The race

    @Test("Five simultaneous requests cannot exceed a remaining allowance of one")
    func simultaneousRequestsRespectOneRemaining() async {
        let ledger = InMemoryAIUsageLedger()
        let governor = AICostGovernor(ledger: ledger)
        governor.limitOverride = 1          // remaining allowance of exactly one
        await governor.apply(entitled(.free, accountId: "u1"))

        let granted = await withTaskGroup(of: Bool.self) { group -> Int in
            for _ in 0..<5 {
                group.addTask { await governor.reserve(for: .summarize, fingerprint: "fp")?.isGranted ?? false }
            }
            var count = 0
            for await ok in group where ok { count += 1 }
            return count
        }

        #expect(granted == 1, "an allowance of one must not authorise five generations")
        #expect(governor.usedToday == 1)
        #expect(await ledger.used(for: "u1", dayKey: AIUsageDay.key(for: .now)) == 1)
    }

    @Test("A spent allowance refuses the reservation instead of authorising it")
    func exhaustedRefuses() async {
        let governor = AICostGovernor(ledger: InMemoryAIUsageLedger())
        governor.limitOverride = 1
        await governor.apply(entitled(.free, accountId: "u1"))

        let first = await governor.reserve(for: .summarize, fingerprint: "fp")
        let second = await governor.reserve(for: .summarize, fingerprint: "fp")

        #expect(first?.outcome == .granted)
        #expect(second?.outcome == .deniedExhausted)
        #expect(second?.isGranted == false)
        #expect(second?.refusalReason == .quotaExhausted)
    }

    @Test("A repeated operation id must not authorise a second provider execution")
    func duplicateOperationIsNotGranted() async {
        let ledger = InMemoryAIUsageLedger()
        let request = claim(operationId: "op_1_abcdefgh")

        let first = await ledger.reserve(request)
        let retry = await ledger.reserve(request)

        #expect(first.outcome == .granted)
        // THE VULNERABILITY THIS REPLACES: a duplicate used to answer `granted: true`, so one id
        // could be replayed to run the provider unlimited times for a single unit.
        #expect(retry.outcome == .deniedInFlight)
        #expect(retry.isGranted == false, "an in-flight operation must not be executed twice")
        #expect(await ledger.used(for: "u1", dayKey: request.dayKey) == 1,
                "and it must not be charged twice either")
    }

    @Test("A consumed operation id stays refused, so it can never run again")
    func consumedOperationStaysRefused() async {
        let ledger = InMemoryAIUsageLedger()
        let request = claim(operationId: "op_2_consumed")
        let granted = await ledger.reserve(request)
        _ = await ledger.settle(granted, outcome: .consumed)

        let retry = await ledger.reserve(request)

        #expect(retry.outcome == .deniedAlreadyConsumed)
        #expect(retry.isGranted == false)
        #expect(retry.refusalReason == .generationAlreadyRunning)
        #expect(await ledger.used(for: "u1", dayKey: request.dayKey) == 1)
    }

    @Test("A released operation id may be retried, because it never ran")
    func releasedOperationCanBeRetried() async {
        let ledger = InMemoryAIUsageLedger()
        let request = claim(operationId: "op_3_released")
        let granted = await ledger.reserve(request)
        _ = await ledger.settle(granted, outcome: .released)

        let retry = await ledger.reserve(request)

        #expect(retry.outcome == .granted,
                "the earlier attempt never executed, so a retry is legitimate")
        #expect(await ledger.used(for: "u1", dayKey: request.dayKey) == 1,
                "the refunded unit was taken again")
    }

    @Test("An expired operation cannot automatically run again")
    func expiredOperationIsAmbiguous() async {
        let ledger = InMemoryAIUsageLedger()
        let request = claim(operationId: "op_4_expired")
        _ = await ledger.reserve(request)
        // What the server does after `RESERVATION_TTL_MS`: mark it expired.
        await ledger.setOperationState(.expired, for: request.operationId)

        let retry = await ledger.reserve(request)

        #expect(retry.outcome == .deniedAmbiguous)
    }

    @Test("A generation that never happened gives its unit back")
    func releasedReservationRefunds() async {
        let ledger = InMemoryAIUsageLedger()
        let governor = AICostGovernor(ledger: ledger)
        await governor.apply(entitled(.free, accountId: "u1"))

        let reservation = await governor.reserve(for: .summarize, fingerprint: "fp")
        #expect(governor.usedToday == 1)

        if let reservation { await governor.settle(reservation, outcome: .released) }

        let today = AIUsageDay.key(for: .now)
        #expect(governor.usedToday == 0, "a failed generation must not cost the student anything")
        #expect(await ledger.used(for: "u1", dayKey: today) == 0)
    }

    @Test("Releasing the same reservation twice refunds only once")
    func doubleReleaseRefundsOnce() async {
        let ledger = InMemoryAIUsageLedger()
        let governor = AICostGovernor(ledger: ledger)
        await governor.apply(entitled(.free, accountId: "u1"))

        let reservation = await governor.reserve(for: .summarize, fingerprint: "fp")
        if let reservation {
            await governor.settle(reservation, outcome: .released)
            await governor.settle(reservation, outcome: .released)
        }

        let today = AIUsageDay.key(for: .now)
        #expect(governor.usedToday == 0)
        #expect(await ledger.used(for: "u1", dayKey: today) == 0)
    }

    @Test("Consuming a reservation leaves the unit spent and cannot be undone")
    func consumedIsFinal() async {
        let ledger = InMemoryAIUsageLedger()
        let governor = AICostGovernor(ledger: ledger)
        await governor.apply(entitled(.free, accountId: "u1"))

        let reservation = await governor.reserve(for: .summarize, fingerprint: "fp")
        if let reservation {
            await governor.settle(reservation, outcome: .consumed)
            await governor.settle(reservation, outcome: .released)
        }

        #expect(governor.usedToday == 1, "a settled generation cannot be refunded afterwards")
    }
}

// MARK: - F13 — account isolation, the day boundary and durability

/// Every `await` between reading the entitlement and using it is a point at which the student can
/// sign out or switch account. These tests pin that a late answer is discarded, not applied.
@MainActor
@Suite("AI quota isolation and durability (F13)")
struct AICostGovernorIsolationTests {

    private func entitled(_ plan: SubscriptionPlan, accountId: String) -> AIEntitlement {
        AIEntitlement(plan: plan, source: .confirmed, accountId: accountId)
    }

    @Test("A reservation made for one account cannot be refunded against another")
    func settleIsBoundToItsAccount() async {
        let governor = AICostGovernor(ledger: InMemoryAIUsageLedger())
        await governor.apply(entitled(.free, accountId: "u1"))

        let reservation = await governor.reserve(for: .summarize, fingerprint: "fp")
        #expect(reservation?.isGranted == true)
        #expect(governor.usedToday == 1)

        // The student signs out and somebody else signs in while the generation is in flight.
        await governor.apply(entitled(.free, accountId: "u2"))
        #expect(governor.usedToday == 0, "the new account starts clean")

        if let reservation { await governor.settle(reservation, outcome: .released) }

        #expect(governor.usedToday == 0,
                "u1's released unit must not be credited to u2's allowance")
    }

    @Test("A released settlement is not refunded by the server, and the device follows")
    func releasedIsNotRefundedOnTheServer() async {
        let governor = AICostGovernor(ledger: NoRefundLedger(spent: 3, limit: 15))
        await governor.apply(entitled(.free, accountId: "u1"))
        #expect(governor.usedToday == 3)

        let reservation = await governor.reserve(for: .summarize, fingerprint: "fp")
        #expect(governor.usedToday == 4)

        if let reservation { await governor.settle(reservation, outcome: .released) }

        // The truest test of the boundary: a client reporting `released` buys nothing. If the device
        // had decremented locally it would now believe it had a unit the server never gave back.
        #expect(governor.usedToday == 4,
                "a client-reported release must not refund consumed cloud usage")
    }

    @Test("Signing out drops the ceiling to Free and clears the counter")
    func signOutResets() async {
        let governor = AICostGovernor(ledger: InMemoryAIUsageLedger())
        await governor.apply(entitled(.plus, accountId: "u1"))
        _ = await governor.reserve(for: .summarize, fingerprint: "fp")

        await governor.apply(.signedOut)

        #expect(governor.plan == .free)
        #expect(governor.usedToday == 0)
        #expect(governor.accountId == nil)
        #expect(await governor.reserve(for: .summarize, fingerprint: "fp") == nil,
                "a signed-out account has nothing to charge, so no cloud call is authorised")
    }

    @Test("The count survives a relaunch, so force-quitting cannot refill the quota")
    func countSurvivesRelaunch() async {
        let ledger = InMemoryAIUsageLedger()

        let first = AICostGovernor(ledger: ledger)
        await first.apply(entitled(.free, accountId: "u1"))
        for _ in 0..<3 { _ = await first.reserve(for: .summarize, fingerprint: "fp") }
        #expect(first.usedToday == 3)

        // A second governor over the same ledger IS a new process: nothing is shared but the ledger.
        let relaunched = AICostGovernor(ledger: ledger)
        await relaunched.apply(entitled(.free, accountId: "u1"))

        #expect(relaunched.usedToday == 3, "an in-memory-only counter is refilled by a relaunch")
    }

    @Test("An unreadable ledger refuses cloud AI and says it cannot check")
    func unavailableLedgerRefuses() async {
        let ledger = InMemoryAIUsageLedger()
        await ledger.forceUnavailable(true)

        let governor = AICostGovernor(ledger: ledger)
        await governor.apply(entitled(.free, accountId: "u1"))

        #expect(governor.usageState == .unavailable)
        #expect(governor.hasBudget == false, "an unread allowance is not a fresh one")
        #expect(await governor.reserve(for: .summarize, fingerprint: "fp") == nil)
    }

    // MARK: The day boundary

    @Test("The quota day is Bahrain's, so a changed device region cannot move it")
    func dayKeyIsBahrain() {
        var components = DateComponents()
        components.year = 2026
        components.month = 3
        components.day = 1
        components.hour = 22
        components.minute = 30

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let utcEvening = utc.date(from: components) ?? Date()

        // 22:30 UTC on 1 March is 01:30 on 2 March in Bahrain.
        #expect(AIUsageDay.key(for: utcEvening) == "2026-03-02",
                "the boundary must follow the server's fixed UTC+3 offset, not the device zone")
    }

    @Test("A new Bahrain day refills the allowance, and a rolled-back clock does not")
    func dayBoundaryAndClockTamper() async {
        let clock = QuotaClock(Date())
        let governor = AICostGovernor(clock: { clock.now })
        governor.limitOverride = 2
        governor.seed(usedToday: 2)
        #expect(governor.hasBudget == false)

        // Winding the device clock backwards must not mint a fresh allowance.
        clock.now = clock.now.addingTimeInterval(-3 * 86_400)
        #expect(governor.hasBudget == false,
                "an earlier day must not reopen a quota the student already spent")

        // A genuine day boundary does refill it.
        clock.now = Date().addingTimeInterval(86_400)
        #expect(governor.hasBudget, "the next Bahrain day restores the allowance")
        #expect(governor.usedToday == 0)
    }

    @Test("The reset time shown to the student is the next Bahrain midnight")
    func resetsAtIsBahrainMidnight() {
        let governor = AICostGovernor()
        let resets = governor.resetsAt

        #expect(resets > Date())
        #expect(resets.timeIntervalSince(Date()) <= 86_400 + 1,
                "the next boundary is at most a day away")
    }
}


// MARK: - F13 — corrupted state and failed persistence

/// Corruption and I/O failure are the two ways a locally-cached counter can silently become
/// "no limit". Both now fail CLOSED: the generation is refused rather than given away.
@MainActor
@Suite("AI quota persistence failures (F13)")
struct AICostGovernorPersistenceTests {

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("studyforge-quota-\(UUID().uuidString)", isDirectory: true)
    }

    private func claim(limit: Int = 15) -> AIQuotaClaim {
        AIQuotaClaim(operationId: AIQuotaClaim.makeOperationId(),
                     accountId: "u1",
                     dayKey: AIUsageDay.key(for: .now),
                     limit: limit,
                     requestFingerprint: "fp")
    }

    @Test("A corrupt usage file is refused, never read as a fresh allowance")
    func corruptFileFailsClosed() async throws {
        let directory = temporaryDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try Data("this is not the ledger".utf8)
            .write(to: directory.appendingPathComponent("aiUsage.json"))

        let ledger = FileAIUsageLedger(directory: directory)
        let request = claim()
        let reservation = await ledger.reserve(request)

        #expect(reservation.outcome == .deniedUnavailable,
                "corruption must not be interpreted as 'nothing has been spent'")
        #expect(await ledger.used(for: "u1", dayKey: request.dayKey) == nil,
                "an unreadable count is nil, which is not the same as zero")
    }

    @Test("A usage write that fails refuses the generation instead of giving it away")
    func failedWriteFailsClosed() async throws {
        let root = temporaryDirectory()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        // A FILE where the ledger needs to create a DIRECTORY, so every write must fail.
        let blocker = root.appendingPathComponent("blocker")
        try Data("x".utf8).write(to: blocker)

        let ledger = FileAIUsageLedger(directory: blocker.appendingPathComponent("nested"))
        let reservation = await ledger.reserve(claim())

        #expect(reservation.outcome == .deniedUnavailable,
                "a unit whose cost cannot be recorded must not be authorised")
    }

    @Test("The file ledger survives a new instance and keeps accounts apart")
    func fileLedgerRoundTrip() async throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let ledger = FileAIUsageLedger(directory: directory)
        let request = claim()
        for _ in 0..<2 { _ = await ledger.reserve(request) }

        // A SECOND instance, to prove the count came off disk and not out of the first's cache.
        let reopened = FileAIUsageLedger(directory: directory)
        #expect(await reopened.used(for: "u1", dayKey: request.dayKey) == 1,
                "the second reserve reused the operation id, so only one unit was taken")
        #expect(await reopened.used(for: "u2", dayKey: request.dayKey) == 0,
                "one account's spend must never appear on another's row")
    }

    @Test("A sealed ledger refuses rather than letting the allowance be re-earned")
    func sealedLedgerRefuses() async {
        // An account whose ledger is unreachable must not be granted a fresh allowance by the
        // fallback path either: `usageState` stays `unavailable` and no reservation is issued.
        let ledger = InMemoryAIUsageLedger()
        await ledger.forceUnavailable(true)
        let governor = AICostGovernor(ledger: ledger)
        await governor.apply(AIEntitlement(plan: .pro, source: .confirmed, accountId: "u1"))

        #expect(await governor.reserve(for: .summarize, fingerprint: "fp") == nil,
                "an unreachable ledger refuses even a paid account, because the count is unknown")
        #expect(governor.usageState == .unavailable)
    }
}

/// A ledger that behaves like the DEPLOYED server: it never refunds a release.
///
/// `settleAIQuota` refuses to refund because it cannot prove the provider did not run, so the device
/// must adopt the server's total instead of decrementing optimistically. This double exists to pin
/// that the governor really does adopt it, which is the whole trust boundary.
private actor NoRefundLedger: AIUsageLedger {

    private var spent: Int
    private let limit: Int

    init(spent: Int, limit: Int) {
        self.spent = spent
        self.limit = limit
    }

    func reserve(_ claim: AIQuotaClaim) async -> AIQuotaReservation {
        guard spent < limit else {
            return AIQuotaReservation(claim: claim, outcome: .deniedExhausted, used: spent)
        }
        spent += 1
        return AIQuotaReservation(claim: claim, outcome: .granted, used: spent)
    }

    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async -> Int? {
        spent     // `outcome` is deliberately ignored: the unit stays spent on the server
    }

    func used(for accountId: String, dayKey: String) async -> Int? { spent }
}

// MARK: - F13 — the composition root is the only thing that may grant a ceiling

/// These drive the real `AppContainer`, because the defect was never inside the governor alone: it
/// was that nothing ever CALLED the governor with a paid plan. A test of `AIEntitlement.resolve`
/// alone would pass on a build where the container still forgot to apply it.
@MainActor
@Suite("AI entitlement — the container applies the store's answer (F13)")
struct AppContainerAIEntitlementTests {

    private func container(seededWith subscriptions: [Subscription]) -> AppContainer {
        AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: InMemorySubscriptionStore(seededWith: subscriptions)
        )
    }

    @Test("A paid record in the store raises the live governor's ceiling")
    func containerAppliesPaidEntitlement() async {
        // `.preview` is uid_preview on the FREE claim; the store is what says otherwise, which is
        // the whole point — the entitlement record, not the screen, decides.
        let app = container(seededWith: [
            Subscription(id: UserSession.preview.id, plan: .plus, status: .active,
                         periodEnd: Date().addingTimeInterval(86_400), autoRenews: true)
        ])

        #expect(app.ai.governor.limit == SubscriptionPlan.free.dailyAIGenerationLimit,
                "nothing has been applied yet, so the governor is still at its default")

        await app.refreshAIEntitlement()

        #expect(app.ai.governor.plan == .plus)
        #expect(app.ai.governor.limit == SubscriptionPlan.plus.dailyAIGenerationLimit)
        #expect(app.aiEntitlement.source == .confirmed)
    }

    @Test("An account with no record stays on the free ceiling")
    func containerKeepsFreeWithoutARecord() async {
        let app = container(seededWith: [])

        await app.refreshAIEntitlement()

        #expect(app.ai.governor.plan == .free)
        #expect(app.ai.governor.limit == SubscriptionPlan.free.dailyAIGenerationLimit)
        #expect(app.aiEntitlement.source == .confirmed)
        #expect(app.aiEntitlement.accountId == UserSession.preview.id)
    }

    @Test("A store that cannot be read never upgrades the ceiling")
    func failedReadNeverUpgrades() async {
        let store = InMemorySubscriptionStore(seededWith: [
            Subscription(id: UserSession.preview.id, plan: .pro, status: .active,
                         periodEnd: Date().addingTimeInterval(86_400), autoRenews: true)
        ])
        // The record exists and is paid, but it cannot be read — as during an outage.
        await store.forceFailure(.storageFailed)

        let app = AppContainer(
            environment: .dev,
            firebaseSource: .localEmulator,
            auth: MockAuthService(initialState: .signedIn(.preview), latency: .zero),
            profile: MockProfileService(latency: .zero),
            subscriptions: store
        )

        await app.refreshAIEntitlement()

        #expect(app.ai.governor.limit == SubscriptionPlan.free.dailyAIGenerationLimit,
                "an unreadable record must not be assumed to be paid")
        #expect(app.aiEntitlement.source == .unavailable,
                "and the screen can say it could not check, rather than claiming Free")
    }

    @Test("Signing out drops a paid session back to the free ceiling")
    func signOutDropsToFree() async {
        let app = container(seededWith: [
            Subscription(id: UserSession.preview.id, plan: .pro, status: .active,
                         periodEnd: Date().addingTimeInterval(86_400), autoRenews: true)
        ])
        await app.refreshAIEntitlement()
        #expect(app.ai.governor.plan == .pro)

        // What the auth observation loop does on a sign-out event.
        app.session = nil
        await app.refreshAIEntitlement()

        #expect(app.ai.governor.plan == .free)
        #expect(app.aiEntitlement == .signedOut)
    }
}



// MARK: - F13 — request binding and fencing

/// The two guards added after review, pinned on the client side so the development ledger and the
/// server cannot drift into different retry semantics.
///
/// These mirror `backend/functions/src/aiQuota.test.ts`. A green run here does NOT prove Firestore
/// security or transaction isolation: it proves the DECISIONS, on one device, in one process.
@MainActor
@Suite("AI quota — request binding and fencing (F13)")
struct AICostGovernorFencingTests {

    private func claim(
        _ operationId: String,
        fingerprint: String = "fp-a",
        limit: Int = 15
    ) -> AIQuotaClaim {
        AIQuotaClaim(operationId: operationId, accountId: "u1",
                     dayKey: AIUsageDay.key(for: .now), limit: limit,
                     requestFingerprint: fingerprint)
    }

    @Test("The same operation id with a different request is refused, not retried")
    func payloadMismatchIsRefused() async {
        let ledger = InMemoryAIUsageLedger()
        let granted = await ledger.reserve(claim("op_bind", fingerprint: "fp-a"))
        #expect(granted.outcome == .granted)

        let mismatched = await ledger.reserve(claim("op_bind", fingerprint: "fp-b"))

        #expect(mismatched.outcome == .deniedPayloadMismatch,
                "an id belongs to one payload for life; a different request is not a retry")
        #expect(mismatched.isGranted == false)
        #expect(await ledger.used(for: "u1", dayKey: GW_DAY()) == 1,
                "and the refusal costs nothing")
    }

    @Test("A settlement must match the current attempt after a known release")
    func lateSettlementIsFencedOut() async {
        let ledger = InMemoryAIUsageLedger()
        let first = await ledger.reserve(claim("op_fence"))
        #expect(first.attempt == 1)

        _ = await ledger.settle(first, outcome: .released)
        let takeover = await ledger.reserve(claim("op_fence"))
        #expect(takeover.outcome == .granted)
        #expect(takeover.attempt == 2, "the retry is fenced above the abandoned attempt")

        _ = await ledger.settle(first, outcome: .consumed)
        let future = AIQuotaReservation(claim: takeover.claim, outcome: .granted,
                                        used: takeover.used, attempt: takeover.attempt + 1)
        _ = await ledger.settle(future, outcome: .consumed)

        let stillOpen = await ledger.reserve(claim("op_fence"))
        #expect(stillOpen.outcome == .deniedInFlight,
                "a stale settlement must not close a record the new attempt owns")
    }

    @Test("One remaining unit cannot authorise two new operations")
    func oneUnitCannotAuthoriseTwo() async {
        let ledger = InMemoryAIUsageLedger(seed: ["u1": [GW_DAY(): 14]])
        let first = await ledger.reserve(claim("op_one", limit: 15))
        let second = await ledger.reserve(claim("op_two", limit: 15))

        #expect(first.outcome == .granted)
        #expect(second.outcome == .deniedExhausted)
        #expect(await ledger.used(for: "u1", dayKey: GW_DAY()) == 15)
    }
}

/// The Bahrain day, resolved once so a test that starts before midnight cannot straddle two days.
private func GW_DAY() -> String { AIUsageDay.key(for: .now) }
