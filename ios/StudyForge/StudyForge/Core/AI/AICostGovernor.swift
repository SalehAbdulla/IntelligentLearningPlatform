//
//  AICostGovernor.swift
//  StudyForge
//
//  The **AI cost governor**, the mechanism that keeps StudyForge on a free tier.
//
//  TWO INDEPENDENT SAVINGS, AND WHY BOTH ARE NEEDED
//  -----------------------------------------------
//  1. **Only cloud calls spend budget.** Tier 0 runs on the device: it costs nothing
//     and is therefore unlimited. Counting it would make the free plan look scarce
//     while changing nothing about the actual bill, and would push users onto the
//     metered tier for no reason.
//
//  2. **Identical input is never generated twice.** The cache key is the SHA-256 of
//     the extracted text, so re-summarising the same PDF is answered with the stored
//     result. Without this, a student tapping "Generate" three times costs three
//     calls for one artefact.
//
//  Budget is tracked against an ACCOUNT and a DAY through `AIUsageLedger`, whose shape is
//  `aiUsage/{uid}/days/{date}` — the collection `backend/firestore.rules` already declares
//  server-write-only. The file ledger is the local half of that contract, so a force-quit no
//  longer refills the allowance.
//
//  AND THE CEILING ITSELF COMES FROM THE SUBSCRIPTION (F13)
//  -------------------------------------------------------
//  `limit` used to read a `let plan: SubscriptionPlan` that defaulted to `.free` and was never
//  written by anything, so a student who had bought Plus was still capped at the Free allowance.
//  The ceiling is now derived from an `AIEntitlement` applied by the composition root from the
//  entitlement record — never from a client Boolean and never from a UI selection. One governor
//  is spent by the summaries (F03), the flashcards (F04), the quizzes (F05) and the coach (F15),
//  so there is exactly one quota contract in the app.
//

import Foundation
import FirebaseFirestore
import FirebaseFunctions

@MainActor
@Observable
final class AICostGovernor {

    /// The entitlement the governor is enforcing (F13).
    ///
    /// This replaced a `let plan: SubscriptionPlan = .free`. The old shape was a defect rather
    /// than a shortcut: because the property could not change, no code path could ever raise a
    /// paid student's ceiling, and the Free allowance silently applied to everybody.
    ///
    /// It carries the ACCOUNT it belongs to as well as the plan, so one account's spend can never
    /// be charged to another's allowance on a shared device.
    private(set) var entitlement: AIEntitlement

    /// The plan whose ceiling is actually in force.
    ///
    /// Read through `effectivePlan`, not `entitlement.plan`: a paid answer that has gone stale, or
    /// that came from a read nobody could confirm, collapses to the free floor here rather than
    /// being enforced as paid because the record once said so.
    var plan: SubscriptionPlan { entitlement.effectivePlan(at: clock()) }

    /// The account the counter belongs to, or `nil` when nobody is signed in.
    var accountId: String? { entitlement.accountId }

    /// An admin override for the daily ceiling (F12, K07).
    ///
    /// `nil` means "use the plan's own limit", which is the shipped behaviour, so an install with
    /// no admin configuration counts exactly as it did before this existed.
    var limitOverride: Int?

    private(set) var usedToday: Int = 0

    /// Whether the authoritative ledger could actually be consulted.
    ///
    /// `unavailable` means the number in `usedToday` is NOT evidence of anything — an unreadable
    /// ledger must never be read as "zero spent", because that would hand out a fresh allowance to
    /// whoever corrupts the file. Cloud generation is refused while this is not `.ok`.
    private(set) var usageState: AIUsageState = .ok

    /// The Bahrain-local day key the counter belongs to (see `AIUsageDay`), so a stale count is
    /// discarded when the day rolls over instead of being carried into the next allowance.
    private var countedDayKey: String

    /// The highest day key this session has ever seen.
    ///
    /// Exists to defeat a rolled-back device clock: without it, winding the date backwards would
    /// mint a fresh allowance every time. A key EARLIER than this one is refused, and the counter
    /// keeps the day it already had.
    private var seenDayKey: String?

    /// Bumped every time a different entitlement is applied.
    ///
    /// Every `await` in this file is a suspension point at which the signed-in account can change
    /// underneath the call. Work that resumes after one validates this token before touching any
    /// state, so a slow response for account A can never write into account B's counter.
    private var generation: Int = 0
    private(set) var accountGeneration = 0

    /// Reservations already settled this session, so a retry cannot refund a unit twice.
    /// Cleared when the account changes, because it is scoped to one account's operations.
    private var settledReservations: Set<String> = []

    /// The durable per-account, per-day record of what has been spent.
    ///
    /// `nil` keeps the governor purely in memory, which is correct for a preview and for a unit
    /// test and wrong for a shipping build: an in-memory counter is refilled by force-quitting the
    /// app, which is the cheapest way there is to bypass a quota. `AppContainer.live` supplies the
    /// file ledger, so the count survives relaunch.
    @ObservationIgnored
    private let ledger: (any AIUsageLedger)?

    var usesServerQuota: Bool { ledger is FirestoreAIUsageLedger }

    /// Whether a cloud generation can be authorised at all.
    ///
    /// A server ledger can prove the account's total on every device, so the cloud tier is open.
    /// No ledger at all is the preview and unit-test configuration, where the session counter is
    /// the whole truth — the same behaviour the app shipped with before the server ledger existed,
    /// and `reserve` still refuses an overdraft there. A ledger that is present but is NOT the
    /// server's (a Debug build's file ledger) cannot answer another device, so the cloud tier
    /// stays shut and the student is told the allowance is unreadable rather than being handed a
    /// ceiling that nothing enforces.
    var authorisesCloudGeneration: Bool { ledger == nil || usesServerQuota }

    /// Supplies "now". Injected rather than called directly so the daily reset can be
    /// tested without waiting until midnight.
    @ObservationIgnored
    private let clock: @Sendable () -> Date

    init(plan: SubscriptionPlan = .free,
         accountId: String? = nil,
         ledger: (any AIUsageLedger)? = nil,
         clock: @escaping @Sendable () -> Date = { Date() }) {
        self.entitlement = AIEntitlement(plan: plan, source: .confirmed, accountId: accountId)
        self.ledger = ledger
        self.clock = clock
        self.countedDayKey = AIUsageDay.key(for: clock())
        self.seenDayKey = self.countedDayKey
    }

    // MARK: - Budget

    /// Daily cloud-generation ceiling for this plan, or the admin's override when one is set.
    var limit: Int { limitOverride ?? plan.dailyAIGenerationLimit }

    /// Whether a cloud generation could be authorised right now.
    ///
    /// Fail-closed on `usageState`: an allowance that could not be read is not a fresh one. This is
    /// a PREDICTION for disabling a button, never the authorisation itself — `reserve` is, and it
    /// is atomic. Between this returning `true` and a request arriving, another device can spend
    /// the last unit, which is exactly why the check alone cannot be trusted.
    var hasBudget: Bool {
        resetIfNeeded()
        guard usageState == .ok else { return false }
        return usedToday < limit
    }

    var remaining: Int {
        resetIfNeeded()
        return max(0, limit - usedToday)
    }

    /// When the allowance refreshes. Shown in the quota-exceeded screen so the user
    /// is told when to come back rather than just being refused.
    ///
    /// The boundary is the start of the next BAHRAIN day, matching `AIUsageDay`, so the time shown
    /// and the row that resets are the same instant.
    var resetsAt: Date {
        AIUsageDay.startOfNextDay(after: clock())
    }

    /// Claims one cloud generation BEFORE the provider is called.
    ///
    /// This replaces `hasBudget` → generate → `record`, which had a window in which two requests
    /// could both pass the check against a remaining allowance of ONE and both proceed. The claim
    /// is atomic in the ledger, so the second request is refused instead of overdrawn.
    ///
    /// Returns `nil` only when there is no account to charge — the signed-out case, where the
    /// caller must not reach a cloud tier at all.
    func reserve(for task: AITask, fingerprint: String) async -> AIQuotaReservation? {
        resetIfNeeded()

        guard let ledger else {
            // No ledger at all — previews and pure-logic tests. The session counter is the whole
            // truth here, and an overdraft is still refused. `AppContainer.live` always supplies a
            // ledger, so this branch is never a shipping path.
            let localClaim = AIQuotaClaim(
                operationId: AIQuotaClaim.makeOperationId(),
                accountId: entitlement.accountId ?? "local",
                dayKey: currentDayKey(),
                limit: limit,
                requestFingerprint: fingerprint
            )
            guard usedToday < limit else {
                return AIQuotaReservation(claim: localClaim, outcome: .deniedExhausted,
                                          used: usedToday)
            }
            usedToday += 1
            return AIQuotaReservation(claim: localClaim, outcome: .granted,
                                      used: usedToday, attempt: 1)
        }

        // A ledger exists, so there must be an account to debit. A signed-out session has no row to
        // charge, which means no cloud generation is authorised at all.
        guard let account = entitlement.accountId else { return nil }

        let token = currentToken
        let claim = AIQuotaClaim(
            operationId: AIQuotaClaim.makeOperationId(),
            accountId: account,
            dayKey: currentDayKey(),
            limit: limit,
            requestFingerprint: fingerprint
        )

        let reservation = await ledger.reserve(claim)

        // The account or the entitlement may have changed while the ledger was being consulted.
        // The reservation is REAL — it exists on the server — so it is given back rather than
        // abandoned, and this instance refuses to adopt a count that belongs to somebody else.
        guard isCurrent(token) else {
            await ledger.settle(reservation, outcome: .released)
            return nil
        }

        switch reservation.outcome {
        case .granted, .deniedExhausted, .deniedInFlight, .deniedAlreadyConsumed:
            // Adopt the ledger's figure rather than the local one: a second device, or a request
            // that raced this one, leaves the server better informed than this copy. A refusal
            // still reports the real count, so the mirror stays honest either way.
            usedToday = max(usedToday, reservation.used)
        case .deniedUnavailable, .deniedPayloadMismatch, .deniedAmbiguous, .deniedBlocked, .deniedCapacity:
            usageState = .unavailable
            return nil
        }
        return reservation
    }

    /// Records how a granted reservation ended.
    ///
    /// `released` gives the unit back, so a declined request, a cancelled task or a provider that
    /// died mid-call does not silently consume the student's day. The reservation is settled
    /// against the account and day it was MADE for — never the current ones — which is what stops a
    /// sign-out at the wrong moment from crediting the next account.
    /// Records how a granted reservation ended.
    ///
    /// The ledger's returned total is ADOPTED rather than trusted locally. That is the point: the
    /// server does not refund a released unit (it cannot prove the generation did not run), so a
    /// device that decremented optimistically would believe it had an allowance the server had
    /// already spent. The development ledger does refund, and says so by returning the lower number.
    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async {
        let operationId = reservation.claim.operationId

        // Idempotent, locally as well as upstream: a retried settlement must not move state twice.
        guard reservation.outcome == .granted,
              !settledReservations.contains(operationId) else { return }
        settledReservations.insert(operationId)

        let authoritative = await ledger?.settle(reservation, outcome: outcome)

        guard let authoritative,
              // Adopt only for the account and day the unit was TAKEN for, never the current ones:
              // that is what stops a sign-out at the wrong moment from rewriting the next account's
              // count.
              reservation.claim.accountId == entitlement.accountId,
              reservation.claim.dayKey == currentDayKey() else { return }

        usedToday = max(0, authoritative)
    }

    /// Applies a freshly resolved entitlement and loads that account's spend.
    ///
    /// Switching ACCOUNT clears the counter before anything is loaded. Carrying one student's usage
    /// into another's allowance would either punish the second student for generations they did not
    /// make, or hand them a refill they never earned. A plan change (an upgrade) deliberately keeps
    /// the count: the upgrade buys a higher ceiling, not a clean slate.
    func apply(_ entitlement: AIEntitlement) async {
        let previous = self.entitlement
        self.entitlement = entitlement

        // Every later suspension point compares against this, so a response that arrives after the
        // account has changed is discarded rather than written into the new account's state.
        generation &+= 1
        let token = currentToken

        if previous.accountId != entitlement.accountId {
            accountGeneration &+= 1
            usedToday = 0
            countedDayKey = currentDayKey()
            usageState = .ok
            // Operation ids belong to one account's history; carrying them over would let a new
            // account's first settlement be swallowed as a duplicate of the old one's.
            settledReservations.removeAll()
        }

        await loadToday(token: token)
    }

    /// Seeds today's count from the ledger, never lowering what this session already knows.
    ///
    /// The token check on the far side of the `await` is the whole point: `ledger.used` can take a
    /// network round trip, and the student may sign out during it. Adopting that number afterwards
    /// would attribute one account's spend to another.
    private func loadToday(token: AccountToken) async {
        resetIfNeeded()
        guard let ledger, let account = token.accountId else { return }

        let used = await ledger.used(for: account, dayKey: countedDayKey)

        guard isCurrent(token) else { return }

        guard let used else {
            // Unreadable is not zero. Refusing to claim an allowance is the only honest answer.
            usageState = .unavailable
            return
        }
        resetIfNeeded()
        usageState = .ok
        usedToday = max(usedToday, used)
    }

    /// Exposed so tests and previews can set up a specific state without generating.
    func seed(usedToday value: Int) {
        countedDayKey = currentDayKey()
        usedToday = value
    }

    // MARK: Day and account identity

    /// The day key to charge, guarded against a change to the device clock.
    ///
    /// The key is Bahrain-local (see `AIUsageDay`), so the device TIME ZONE cannot move the
    /// boundary. A rolled-back CLOCK could still try to revisit yesterday, so the highest key this
    /// session has seen is remembered and an earlier one is refused: the counter keeps the day it
    /// already had instead of minting a second allowance.
    private func currentDayKey() -> String {
        let today = AIUsageDay.key(for: clock())
        if let seenDayKey, today < seenDayKey { return seenDayKey }
        seenDayKey = today
        return today
    }

    private struct AccountToken: Equatable {
        let accountId: String?
        let generation: Int
    }

    private var currentToken: AccountToken {
        AccountToken(accountId: entitlement.accountId, generation: generation)
    }

    private func isCurrent(_ token: AccountToken) -> Bool {
        token.generation == generation && token.accountId == entitlement.accountId
    }

    private func resetIfNeeded() {
        let key = currentDayKey()
        guard key != countedDayKey else { return }
        countedDayKey = key
        usedToday = 0
    }

    // MARK: - Response cache

    /// Stable cache key for a piece of source text.
    ///
    /// SHA-256 rather than `hashValue`, because Swift's `Hashable` is randomly seeded
    /// per process: the same document would produce a different key on every launch,
    /// and the cache would never hit.
    ///
    /// The dimensions that change output are folded in, so a short exam-ready summary
    /// summary never serves a long English bulleted one.
    static func cacheKey(
        text: String,
        language: OutputLanguage,
        learningStyle: LearningStyle,
        variant: String
    ) -> String {
        let material = [text, language.rawValue, learningStyle.rawValue, variant]
            .joined(separator: "\u{1F}")
        return ContentHash.sha256Hex(of: material)
    }

    /// Number of cloud generations a document would cost if not cached.
    /// Used by the UI to warn before an expensive action.
    static func estimatedCostMicros(textLength: Int) -> Int {
        // Rough: the tier-1 free quota is limited by requests, not tokens, so the
        // meaningful estimate is "one request", kept as a hook for tier-2 pricing,
        // where tokens do cost money.
        textLength > 60_000 ? 2 : 1
    }
}

// MARK: - The canonical entitlement contract (F13)

/// Where an entitlement answer came from, so a screen can be honest about how sure it is.
///
/// Five states, not two, because they mean genuinely different things to a student and to an
/// auditor: "we just read your record", "we are re-using yesterday's answer", "that answer is now
/// too old to rely on", "we could not reach the record at all", and "nobody is signed in".
enum AIEntitlementSource: String, Sendable, Equatable, CaseIterable {

    /// Read from the entitlement store in this session. The only state that may be shown as
    /// current.
    case confirmed

    /// The last CONFIRMED answer, re-used because a fresh read failed and it is still recent.
    case cached

    /// A previously confirmed answer that is now too old to justify a paid ceiling.
    case stale

    /// Nothing could be confirmed, so the free floor applies.
    case unavailable

    /// Nobody is signed in; there is no entitlement to speak of.
    case signedOut
}

/// The single canonical answer to "what may this account spend on AI today".
///
/// One type, applied to one governor, spent by every AI feature (F03, F04, F05, F15). That is what
/// makes "one canonical entitlement and quota contract" true in the code rather than a claim in a
/// document: there is no second place a feature could ask, so no two features can disagree.
struct AIEntitlement: Sendable, Equatable {

    /// The plan the account HOLDS. Whether it may be spent is `grantsPaidCloud(at:)`, which also
    /// weighs provenance and age — a paid plan on a stale answer is not permission to spend.
    let plan: SubscriptionPlan

    let source: AIEntitlementSource

    /// The uid the entitlement belongs to. `nil` when signed out.
    let accountId: String?

    /// When this answer was last confirmed against the store, or `nil` if it never was.
    let confirmedAt: Date?

    /// The record's paid-through date, when it carried one. A date the app can compare is more
    /// reliable than a status flag that depends on a nightly job having run.
    let paidUntil: Date?

    init(
        plan: SubscriptionPlan,
        source: AIEntitlementSource,
        accountId: String?,
        confirmedAt: Date? = nil,
        paidUntil: Date? = nil
    ) {
        self.plan = plan
        self.source = source
        self.accountId = accountId
        self.confirmedAt = confirmedAt
        self.paidUntil = paidUntil
    }

    /// The state the governor starts in and returns to on sign-out.
    static let signedOut = AIEntitlement(plan: .free, source: .signedOut, accountId: nil)


    /// Whether this answer justifies spending a PAID cloud allowance at `now`.
    ///
    /// **Only a `.confirmed` answer does.** An earlier revision also honoured `.cached` for up to 24
    /// hours, and that was removed: the window was arbitrary, it had no approved basis, and a cached
    /// paid record cannot observe a refund — so it was a duration invented to keep paying students
    /// working at the cost of letting a refunded one keep premium AI by staying offline.
    ///
    /// The consequence is deliberate and fail-closed: while the entitlement record cannot be read,
    /// a paid account spends the FREE allowance. On-device generation is unaffected (free and
    /// unlimited on every tier), so the student is never blocked outright.
    func grantsPaidCloud(at now: Date = .now) -> Bool {
        guard isPaid else { return false }

        switch source {
        case .confirmed:
            // The record's own paid-through date is the authority, checked against `now` rather
            // than trusted as a status flag a nightly job may not have updated.
            return paidUntil.map { $0.timeIntervalSince1970.isFinite && $0 > now } ?? false
        case .cached, .stale, .unavailable, .signedOut:
            return false
        }
    }

    /// The plan whose ceiling is actually in force at `now` — the free floor whenever a paid answer
    /// no longer justifies itself.
    func effectivePlan(at now: Date = .now) -> SubscriptionPlan {
        grantsPaidCloud(at: now) ? plan : .free
    }

    /// The daily ceiling in force at `now`.
    func dailyLimit(at now: Date = .now) -> Int {
        effectivePlan(at: now).dailyAIGenerationLimit
    }

    /// Whether the account holds a paid tier, regardless of whether it may be spent right now.
    var isPaid: Bool { plan.isPaid }

    /// Whether the answer was read from the store in this session.
    var isConfirmed: Bool { source == .confirmed }

    /// The one place a `Subscription` becomes an AI entitlement.
    ///
    /// Three rules, and each closes a specific bypass:
    ///
    /// 1. **No account, no entitlement.** A signed-out governor is Free, so a stale paid answer can
    ///    never survive a sign-out.
    /// 2. **Only a confirmed read can grant.** `unavailable`/`signedOut` resolve to the free floor,
    ///    so a failed or absent read downgrades rather than upgrades.
    /// 3. **The record must belong to the account.** `subscription.id == accountId` is checked
    ///    rather than assumed, so a record for somebody else can never be spent by this account.
    ///
    /// **There is deliberately no `claimedPlan` fallback.** An earlier revision granted a paid
    /// ceiling from the ID token's `plan` claim when the store held no record. That was removed:
    /// the claim's provenance cannot be verified from inside the app, custom claims are only
    /// refreshed when the token is, and a claim that outlives its subscription IS a stale paid
    /// entitlement. The entitlement RECORD is the authority, and nothing else is.
    static func resolve(
        subscription: Subscription?,
        accountId: String?,
        source: AIEntitlementSource,
        confirmedAt: Date = .now
    ) -> AIEntitlement {
        guard let accountId else { return .signedOut }

        guard source == .confirmed || source == .cached else {
            return AIEntitlement(plan: .free, source: source, accountId: accountId)
        }

        // `.expired`, and `.cancelled` past its `periodEnd`, fail `isPremium` — so a cancelled
        // subscription still inside its paid window is the only paid case that reaches here.
        guard let subscription,
              subscription.id == accountId,
              subscription.isPremium else {
            return AIEntitlement(plan: .free, source: source, accountId: accountId,
                                 confirmedAt: confirmedAt)
        }

        return AIEntitlement(
            plan: subscription.plan,
            source: source,
            accountId: accountId,
            confirmedAt: confirmedAt,
            paidUntil: subscription.periodEnd
        )
    }

    /// What to fall back to when a fresh read FAILED.
    ///
    /// Never an upgrade, and never another account's answer: a failed read re-uses the last
    /// confirmed result only for the SAME account, and labels it `.cached` so a screen can say "we
    /// could not re-check". It does **not** keep granting a paid ceiling — `grantsPaidCloud` accepts
    /// only `.confirmed`, because no approved rule says how stale a paid answer may be.
    func forFailedRead(accountId: String?, now: Date = .now) -> AIEntitlement {
        guard
            let accountId,
            self.accountId == accountId,
            source == .confirmed || source == .cached,
            let confirmedAt
        else {
            return AIEntitlement(plan: .free, source: .unavailable, accountId: accountId)
        }

        return AIEntitlement(
            plan: plan,
            source: .cached,
            accountId: accountId,
            confirmedAt: confirmedAt,
            paidUntil: paidUntil
        )
    }
}

// MARK: - The authoritative usage ledger

/// Whether the ledger could be consulted at all.
enum AIUsageState: String, Sendable, Equatable, CaseIterable {

    /// The count is real and current.
    case ok

    /// The ledger could not be read or written. NOT the same as "nothing spent": the ceiling must
    /// be treated as unavailable rather than fresh, or corrupting the store would mint an allowance.
    case unavailable
}

/// One request's claim on one account's daily allowance.
///
/// `operationId` is the idempotency key. A retry that reuses it resolves to the SAME reservation
/// instead of taking a second unit, which is what makes a duplicated tap, a re-sent callable
/// invocation or a retried upload harmless.
struct AIQuotaClaim: Sendable, Equatable {

    let operationId: String
    let accountId: String
    /// Bahrain-local `YYYY-MM-DD`, from `AIUsageDay` — the same key the backend rolls up on.
    let dayKey: String
    /// The ceiling in force when the claim was made, so the ledger can refuse without knowing plans.
    let limit: Int
    /// A stable digest of the REQUEST this operation is for.
    ///
    /// An operation id alone proves nothing about what was asked for, so the id is bound to its
    /// payload: the same id presented for a different request is refused rather than treated as a
    /// retry. Mirrors `requestFingerprint` in `backend/functions/src/aiQuota.ts`.
    let requestFingerprint: String

    /// A fresh id for a fresh attempt.
    ///
    /// Time-ordered prefix plus a random suffix rather than a bare UUID: the prefix makes two ids
    /// sortable in a log, and the suffix keeps collisions impossible. The backend treats the whole
    /// string as opaque.
    static func makeOperationId(now: Date = .now) -> String {
        let stamp = Int(now.timeIntervalSince1970 * 1_000)
        return "op_\(stamp)_\(UUID().uuidString.prefix(8))"
    }

    /// A deterministic digest of the request parts, so the same request always binds the same way.
    ///
    /// SHA-256 rather than `hashValue`, for the reason `cacheKey` documents: Swift's hashing is
    /// randomly seeded per process, so a fingerprint built from it would differ on every launch and
    /// the binding would be meaningless.
    static func fingerprint(task: AITask, parts: [String]) -> String {
        ContentHash.sha256Hex(of: ([task.rawValue] + parts).joined(separator: "\u{1F}"))
    }
}

/// What the ledger answered for a claim.
struct AIQuotaReservation: Sendable, Equatable {

    enum Outcome: String, Sendable, Equatable {
        /// A unit was taken for this operation id. The provider MAY run.
        case granted
        /// The same operation id is still `pending` — its holder is mid-flight. Nothing is taken
        /// and the provider MUST NOT run a second copy.
        case deniedInFlight
        /// The same operation id already ran and was consumed. Nothing is taken, and re-running it
        /// would be a second generation for one unit.
        case deniedAlreadyConsumed
        /// The allowance is spent.
        case deniedExhausted
        /// The ledger could not be reached, so nothing can be authorised.
        case deniedUnavailable
        case deniedPayloadMismatch
        case deniedAmbiguous
        case deniedBlocked
        case deniedCapacity
    }

    let claim: AIQuotaClaim
    let outcome: Outcome
    /// The account's total for the day after this claim was applied.
    let used: Int
    /// The FENCING token to present at settlement. 0 when not granted.
    ///
    /// A takeover of an abandoned reservation returns a HIGHER attempt, which is what makes the old
    /// attempt's late settlement invalid.
    let attempt: Int

    init(claim: AIQuotaClaim, outcome: Outcome, used: Int, attempt: Int = 0) {
        self.claim = claim
        self.outcome = outcome
        self.used = used
        self.attempt = attempt
    }

    /// Whether the caller may execute the provider. **Only `granted`.** An existing operation id is
    /// NOT permission to run: treating it as such let one id be replayed to execute the provider
    /// unlimited times for a single unit.
    var isGranted: Bool { outcome == .granted }

    /// Why a refusal should be reported, in the AI layer's own vocabulary.
    var refusalReason: AIUnavailableReason? {
        switch outcome {
        case .granted: nil
        case .deniedInFlight, .deniedAlreadyConsumed: .generationAlreadyRunning
        case .deniedExhausted: .quotaExhausted
        case .deniedUnavailable, .deniedPayloadMismatch, .deniedAmbiguous, .deniedBlocked, .deniedCapacity: .quotaUnavailable
        }
    }
}

/// How a granted reservation ended.
enum AISettlement: String, Sendable, Equatable {

    /// The generation reached the provider and produced a result.
    case consumed

    /// It did not: a decline, a timeout, a cancellation or a crash. In the DEVELOPMENT ledger the
    /// unit goes back; on the server it does not, because the server cannot prove the provider never
    /// ran (`settleAIQuota` explains why).
    case released
}

/// A reservation's state in a ledger, mirroring `AiOperationState` in
/// `backend/functions/src/aiQuota.ts` exactly.
///
/// Four states, not a `Bool`, because `pending` and `consumed` must behave differently on a retry:
/// `pending` means "somebody is mid-flight, do not run a second copy", `consumed` means "it already
/// ran, do not bill twice OR run again", and only `released`/`expired` make a retry legitimate.
enum AIOperationState: String, Sendable, Equatable, Codable {
    case pending
    case consumed
    case released
    case expired
}

/// One stored operation: its state, its FENCING attempt and the REQUEST it is bound to.
///
/// Mirrors `OperationRecord` in `backend/functions/src/aiQuota.ts` field for field, so the development
/// ledger and the server cannot drift into different retry semantics.
struct AIOperationRecord: Sendable, Equatable, Codable {
    var state: AIOperationState
    /// 1 on the first grant, +1 on every takeover. A settlement must present the current value.
    var attempt: Int
    /// The request fingerprint this operation id is bound to, for life.
    var fingerprint: String
}

/// The authoritative record of how many cloud generations an ACCOUNT has spent on a DAY.
///
/// The shape is `aiUsage/{uid}/days/{day}`, which `backend/firestore.rules` already declares
/// readable by its owner and writeable by nobody but the server. Three points follow from that:
///
/// 1. **The server is the authority.** `FirestoreAIUsageLedger` goes through the `reserveAIQuota`
///    callable, where one Firestore transaction does the check and the increment. A client-side
///    actor cannot make that atomic across devices, so it is not offered as the answer.
/// 2. **`reserve` is check-and-take in ONE step.** Splitting it into "read the count" then "add
///    one" is exactly the race this protocol exists to remove.
/// 3. **`settle` is idempotent per operation id**, so a retried settlement cannot refund twice.
protocol AIUsageLedger: Sendable {

    /// Atomically claims one unit for `claim`, or refuses.
    ///
    /// An existing operation id is NOT an automatic grant: `pending` and `consumed` both refuse,
    /// because only the ledger knows whether the provider may safely run again.
    func reserve(_ claim: AIQuotaClaim) async -> AIQuotaReservation

    /// Records the terminal outcome of a reservation and returns the account's AUTHORITATIVE total
    /// afterwards, or `nil` when it could not be settled.
    ///
    /// Returning the total matters: the server does not refund a released unit (it cannot prove the
    /// generation did not run), so the device must adopt the server's figure rather than its own
    /// optimistic decrement.
    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async -> Int?

    /// Today's total for display and for seeding the in-memory mirror.
    ///
    /// `nil` means "could not be read", which is deliberately distinct from `0`: an unreadable
    /// ledger must never be presented as a fresh allowance.
    func used(for accountId: String, dayKey: String) async -> Int?
}

/// The day key the quota is counted on: `YYYY-MM-DD` for the **Bahrain** calendar day.
///
/// This is deliberately NOT `TimeZone.current`. `backend/functions/src/index.ts` already rolls
/// metrics up on a fixed UTC+3 offset — *"Bahrain is UTC+3 with no daylight saving, so a fixed
/// offset is exact"* — and this mirrors it exactly, so the app and the server can never disagree
/// about which row a generation belongs to.
///
/// Keying on the DEVICE time zone would have been a defect twice over: a student who changed the
/// phone's region would move their own quota boundary, and one who set it backwards would be handed
/// a second allowance without spending anything. A fixed offset cannot be moved from the device.
enum AIUsageDay {

    /// Bahrain is UTC+3 with no daylight saving, so a fixed offset is exact.
    static let bahrainOffset: TimeInterval = 3 * 60 * 60

    /// UTC, so the arithmetic is done on the shifted instant and no local zone can leak in.
    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    /// The Bahrain-local `YYYY-MM-DD` containing `date` — the same key the backend writes.
    static func key(for date: Date) -> String {
        let parts = utc.dateComponents(
            [.year, .month, .day],
            from: date.addingTimeInterval(bahrainOffset)
        )
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// When the allowance refreshes: the next Bahrain midnight, as an absolute instant.
    static func startOfNextDay(after date: Date) -> Date {
        let shifted = date.addingTimeInterval(bahrainOffset)
        let start = utc.startOfDay(for: shifted)
        let nextDay = utc.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return nextDay.addingTimeInterval(-bahrainOffset)
    }
}

/// A ledger that forgets everything when the process ends — previews and unit tests.
///
/// A real conformance rather than a stub, so a test which exercises reservation, release and
/// idempotency is exercising the same protocol the Firestore ledger implements.
actor InMemoryAIUsageLedger: AIUsageLedger {

    private var counts: [String: [String: Int]]
    /// operationId → record. Mirrors the server's `taken` map, so a retry behaves identically
    /// against either ledger.
    private var operations: [String: AIOperationRecord] = [:]
    /// When set, every call answers `deniedUnavailable`, as an unreachable server would.
    private var unavailable = false

    init(seed: [String: [String: Int]] = [:]) {
        self.counts = seed
    }

    func reserve(_ claim: AIQuotaClaim) async -> AIQuotaReservation {
        if unavailable {
            return AIQuotaReservation(claim: claim, outcome: .deniedUnavailable, used: 0)
        }

        let current = counts[claim.accountId]?[claim.dayKey] ?? 0
        let existing = operations[claim.operationId]

        if let existing {
            // Request binding outranks state, exactly as on the server.
            guard existing.fingerprint == claim.requestFingerprint else {
                return AIQuotaReservation(claim: claim, outcome: .deniedPayloadMismatch, used: current)
            }
            if existing.state == .consumed {
                return AIQuotaReservation(claim: claim, outcome: .deniedAlreadyConsumed, used: current)
            }
            if existing.state == .expired {
                return AIQuotaReservation(claim: claim, outcome: .deniedAmbiguous, used: current)
            }
            if existing.state == .pending {
                return AIQuotaReservation(claim: claim, outcome: .deniedInFlight, used: current)
            }

            // A known release returned its local unit. A new attempt must reacquire it.
            guard current < claim.limit, existing.attempt < Int.max else {
                return AIQuotaReservation(claim: claim, outcome: .deniedExhausted, used: current)
            }
            let used = current + 1
            let attempt = existing.attempt + 1
            counts[claim.accountId, default: [:]][claim.dayKey] = used
            operations[claim.operationId] = AIOperationRecord(
                state: .pending, attempt: attempt, fingerprint: existing.fingerprint
            )
            return AIQuotaReservation(claim: claim, outcome: .granted, used: used, attempt: attempt)
        }

        guard current < claim.limit else {
            return AIQuotaReservation(claim: claim, outcome: .deniedExhausted, used: current)
        }

        let used = current + 1
        counts[claim.accountId, default: [:]][claim.dayKey] = used
        operations[claim.operationId] = AIOperationRecord(
            state: .pending, attempt: 1, fingerprint: claim.requestFingerprint
        )
        return AIQuotaReservation(claim: claim, outcome: .granted, used: used, attempt: 1)
    }

    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async -> Int? {
        let id = reservation.claim.operationId
        let current = counts[reservation.claim.accountId]?[reservation.claim.dayKey] ?? 0

        guard let record = operations[id],
              record.state == .pending,
              reservation.attempt == record.attempt else { return current }

        operations[id] = AIOperationRecord(
            state: outcome == .consumed ? .consumed : .released,
            attempt: record.attempt,
            fingerprint: record.fingerprint
        )

        // The DEVELOPMENT ledger does refund a released unit — there is no money behind it and the
        // test suite depends on the honest accounting. The server does not, and that asymmetry is
        // deliberate: see `settleAIQuota` for why a client-controlled refund cannot be trusted.
        guard outcome == .released else { return current }
        let refunded = max(0, current - 1)
        counts[reservation.claim.accountId, default: [:]][reservation.claim.dayKey] = refunded
        return refunded
    }

    func used(for accountId: String, dayKey: String) async -> Int? {
        unavailable ? nil : (counts[accountId]?[dayKey] ?? 0)
    }

    // MARK: Test and preview controls

    /// Makes every call answer `deniedUnavailable`, as an outage would.
    func forceUnavailable(_ value: Bool) { unavailable = value }

    /// Forces a reservation into a terminal state, so an abandoned or stale one can be exercised.
    func setOperationState(_ state: AIOperationState, for operationId: String) {
        guard let existing = operations[operationId] else { return }
        operations[operationId] = AIOperationRecord(
            state: state, attempt: existing.attempt, fingerprint: existing.fingerprint
        )
    }
}

/// The DEVELOPMENT half of `aiUsage/{uid}/days/{date}`: one JSON file in Application Support.
///
/// **This is not the authority.** `FirestoreAIUsageLedger` is, because only the server can make
/// the check-and-take atomic across devices. This ledger exists for two honest reasons:
///
///   · a Debug build has no deployed function and still has to demonstrate the quota (the same
///     reason `SimulatedTapGateway` serves the paywall), and
///   · it doubles as the offline cache a screen can show while the server is unreachable.
///
/// `AppContainer.live` therefore selects it for `.dev` only. Staging and production use the
/// Firestore ledger, so no shipping build ever treats a device-local counter as permission to
/// spend money.
///
/// A corrupt file is NOT read as "nothing spent yet" — that would hand a fresh allowance to
/// whoever damages the file, and it would also make the quota silently unenforceable. Corruption
/// answers `.deniedUnavailable`, which refuses cloud generation while leaving on-device AI (free on
/// every tier) working. A failed WRITE is refused the same way, for the same reason: authorising a
/// generation whose cost cannot be recorded is indistinguishable from having no budget at all.
actor FileAIUsageLedger: AIUsageLedger {

    private struct Database: Codable {
        /// accountId → day key → generations spent.
        var counts: [String: [String: Int]] = [:]
        /// operationId → record, so a retry is refused even across a relaunch.
        var operations: [String: AIOperationRecord] = [:]
    }

    private enum ReadResult {
        case missing
        case readable(Database)
        case corrupt
    }

    private let fileURL: URL

    /// The database once read, so the file is touched at most once per launch.
    private var cache: Database?

    /// operationId → the reservation it produced, so a retry resolves to the same answer.
    private var reservations: [String: AIQuotaReservation] = [:]
    /// Operations already settled in this session, so a retried release cannot refund twice.
    private var settled: Set<String> = []

    /// Whether the last persist attempt failed, exposed for diagnostics and tests.
    private(set) var lastPersistenceFailed = false

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("aiUsage.json")
    }

    func reserve(_ claim: AIQuotaClaim) async -> AIQuotaReservation {
        let database: Database
        switch read() {
        case .missing:
            database = Database()
        case .readable(let readable):
            database = readable
        case .corrupt:
            // Fail closed. See the type note: unreadable is not zero.
            return AIQuotaReservation(claim: claim, outcome: .deniedUnavailable, used: 0)
        }

        let current = database.counts[claim.accountId]?[claim.dayKey] ?? 0

        if let existing = database.operations[claim.operationId] {
            guard existing.fingerprint == claim.requestFingerprint else {
                return AIQuotaReservation(claim: claim, outcome: .deniedPayloadMismatch, used: current)
            }
            if existing.state == .consumed {
                return AIQuotaReservation(claim: claim, outcome: .deniedAlreadyConsumed, used: current)
            }
            if existing.state == .expired {
                return AIQuotaReservation(claim: claim, outcome: .deniedAmbiguous, used: current)
            }
            if existing.state == .pending {
                return AIQuotaReservation(claim: claim, outcome: .deniedInFlight, used: current)
            }

            // A known release returned its local unit. A new attempt must reacquire it.
            guard current < claim.limit, existing.attempt < Int.max else {
                return AIQuotaReservation(claim: claim, outcome: .deniedExhausted, used: current)
            }
            let used = current + 1
            let attempt = existing.attempt + 1
            var updated = database
            updated.counts[claim.accountId, default: [:]][claim.dayKey] = used
            updated.operations[claim.operationId] = AIOperationRecord(
                state: .pending, attempt: attempt, fingerprint: existing.fingerprint
            )
            guard persist(updated) else {
                lastPersistenceFailed = true
                return AIQuotaReservation(claim: claim, outcome: .deniedUnavailable, used: current)
            }
            lastPersistenceFailed = false
            return AIQuotaReservation(claim: claim, outcome: .granted, used: used, attempt: attempt)
        }

        guard current < claim.limit else {
            return AIQuotaReservation(claim: claim, outcome: .deniedExhausted, used: current)
        }

        let used = current + 1
        var updated = database
        updated.counts[claim.accountId, default: [:]][claim.dayKey] = used
        updated.operations[claim.operationId] = AIOperationRecord(
            state: .pending, attempt: 1, fingerprint: claim.requestFingerprint
        )

        guard persist(updated) else {
            lastPersistenceFailed = true
            // The unit was not recorded, so it is not authorised. Reporting `used` as the old
            // count keeps the caller's mirror honest about what was actually spent.
            return AIQuotaReservation(claim: claim, outcome: .deniedUnavailable, used: current)
        }
        lastPersistenceFailed = false

        return AIQuotaReservation(claim: claim, outcome: .granted, used: used, attempt: 1)
    }

    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async -> Int? {
        guard case .readable(var database) = read() else { return nil }

        let id = reservation.claim.operationId
        guard let record = database.operations[id],
              record.state == .pending,
              reservation.attempt == record.attempt else {
            return database.counts[reservation.claim.accountId]?[reservation.claim.dayKey] ?? 0
        }

        database.operations[id] = AIOperationRecord(
            state: outcome == .consumed ? .consumed : .released,
            attempt: record.attempt,
            fingerprint: record.fingerprint
        )

        var total = database.counts[reservation.claim.accountId]?[reservation.claim.dayKey] ?? 0
        if outcome == .released {
            // Development only: see `settleAIQuota` for why the server refuses to refund.
            total = max(0, total - 1)
            database.counts[reservation.claim.accountId, default: [:]][reservation.claim.dayKey] = total
        }

        if !persist(database) { lastPersistenceFailed = true }
        return total
    }

    func used(for accountId: String, dayKey: String) async -> Int? {
        switch read() {
        case .missing: return 0
        case .readable(let database): return database.counts[accountId]?[dayKey] ?? 0
        case .corrupt: return nil     // "could not read" — never "nothing spent"
        }
    }

    // MARK: Storage

    private func read() -> ReadResult {
        if let cache { return .readable(cache) }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            let empty = Database()
            cache = empty
            return .missing
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode(Database.self, from: data)
            guard decoded.counts.values.allSatisfy({ $0.values.allSatisfy { $0 >= 0 } }),
                  decoded.operations.values.allSatisfy({ $0.attempt > 0 && !$0.fingerprint.isEmpty }) else {
                return .corrupt
            }
            cache = decoded
            return .readable(decoded)
        } catch {
            // NOT cached: a later read may succeed if the file is repaired, and caching an empty
            // database here is exactly the "corruption equals a fresh allowance" bug.
            return .corrupt
        }
    }

    /// Writes the database, reporting success rather than throwing.
    ///
    /// A `Bool` and not `throws` because the caller's decision is binary — authorise the generation
    /// only if its cost was actually recorded — and because a throw here would have to be caught
    /// and converted to exactly this anyway.
    @discardableResult
    private func persist(_ database: Database) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(database)
            try data.write(to: fileURL, options: .atomic)
            cache = database
            return true
        } catch {
            return false
        }
    }

    /// Application Support, with a fallback — the same rule `FileSubscriptionStore` uses.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}

// MARK: - The authoritative ledger (server-side)

/// What the `reserveAIQuota` callable answered.
struct AIQuotaCallResult: Sendable, Equatable {
    /// `granted`, `deniedInFlight`, `deniedAlreadyConsumed` or `deniedExhausted`.
    ///
    /// Deliberately a string from the server rather than a client-side guess: whether a provider may
    /// run is the server's decision, and an unknown value is treated as a refusal.
    let outcome: String
    let used: Int
    /// The server's FENCING token for this grant. Must be presented at settlement.
    let attempt: Int
    /// The SERVER's Bahrain day key. The client adopts it so settlement lands on the document the
    /// unit was actually charged to, instead of on whichever day the device believed it was.
    let dayKey: String
}

/// What the `settleAIQuota` callable answered.
struct AIQuotaSettlementResult: Sendable, Equatable {
    let settled: Bool
    /// Always `false` today: the server does not refund, because it cannot prove the generation
    /// did not run. Kept in the payload so a future server-side proxy can answer honestly.
    let refunded: Bool
    /// The account's authoritative total for the day, adopted by the device so its mirror cannot
    /// drift away from the server.
    let used: Int
}

/// The quota callables, behind a seam — the same shape as `ChargeCaller`.
///
/// Abstracted for the same two reasons: the ledger must be testable with no deployed function, and
/// the decision must live on the server. Nothing here decides whether a unit is available; it only
/// asks and reports the answer, which is the whole point of `aiUsage` being server-write-only.
///
/// `reserve` deliberately takes ONLY the operation id: the ceiling and the day are the server's to
/// decide, so there is nothing a tampered client could send to enlarge its allowance.
protocol AIQuotaCaller: Sendable {

    func reserve(operationId: String, requestFingerprint: String) async throws -> AIQuotaCallResult

    /// Reports the terminal outcome, presenting the FENCE the grant returned.
    func settle(
        operationId: String,
        dayKey: String,
        attempt: Int,
        outcome: String
    ) async throws -> AIQuotaSettlementResult
}

/// Failures from the quota callables.
enum AIQuotaCallerError: Error, Equatable {
    /// Unreachable, denied, or an unexpected response shape.
    case unavailable
}

/// The real caller: invokes the `reserveAIQuota` and `settleAIQuota` callables.
struct FirebaseAIQuotaCaller: AIQuotaCaller {

    func reserve(operationId: String, requestFingerprint: String) async throws -> AIQuotaCallResult {
        do {
            let result = try await Functions.functions()
                .httpsCallable("reserveAIQuota")
                .call(["operationId": operationId, "requestFingerprint": requestFingerprint])

            guard let data = result.data as? [String: Any],
                  let outcome = data["outcome"] as? String,
                  let used = data["used"] as? Int, used >= 0,
                  let attempt = data["attempt"] as? Int, attempt >= 0,
                  (outcome == "granted") == (attempt > 0),
                  let dayKey = data["dayKey"] as? String,
                  dayKey.range(of: #"^[0-9]{4}-[0-9]{2}-[0-9]{2}$"#, options: .regularExpression) != nil else {
                throw AIQuotaCallerError.unavailable
            }
            return AIQuotaCallResult(outcome: outcome, used: used, attempt: attempt, dayKey: dayKey)
        } catch {
            throw AIQuotaCallerError.unavailable
        }
    }

    func settle(
        operationId: String,
        dayKey: String,
        attempt: Int,
        outcome: String
    ) async throws -> AIQuotaSettlementResult {
        do {
            let result = try await Functions.functions()
                .httpsCallable("settleAIQuota")
                .call([
                    "operationId": operationId,
                    "dayKey": dayKey,
                    "attempt": attempt,
                    "outcome": outcome,
                ])

            guard let data = result.data as? [String: Any] else {
                throw AIQuotaCallerError.unavailable
            }
            return AIQuotaSettlementResult(
                settled: data["settled"] as? Bool ?? false,
                refunded: data["refunded"] as? Bool ?? false,
                used: data["used"] as? Int ?? 0
            )
        } catch {
            throw AIQuotaCallerError.unavailable
        }
    }
}

/// The production ledger: one Firestore transaction on the server does the check AND the increment.
///
/// **Why the client cannot do this itself.** A "read the count, then write count + 1" implemented
/// in an actor is atomic only within one process on one device. Two devices, or the same student on
/// a phone and an iPad, each hold their own actor and each believe they are the only writer — so
/// both spend the last unit. `backend/firestore.rules` already denies every client write to
/// `aiUsage`, which is the correct posture: the counter is server-owned, and the callable is how
/// the app asks the owner to spend one.
///
/// **Reading is allowed.** The same rules let an owner read their own `aiUsage/{uid}/days/{day}`,
/// so `used(for:dayKey:)` goes straight to the document. That read is for display and for seeding
/// the mirror; it never authorises anything.
///
/// **A failed call refuses.** If the server cannot be reached, `reserve` answers
/// `.deniedUnavailable` rather than granting. That costs the student nothing they could have had:
/// the cloud provider is reached over the same network, so a cloud generation was impossible
/// anyway, and on-device AI is free and unlimited on every tier.
actor FirestoreAIUsageLedger: AIUsageLedger {

    private let caller: any AIQuotaCaller
    private let db = Firestore.firestore()

    init(caller: any AIQuotaCaller = FirebaseAIQuotaCaller()) {
        self.caller = caller
    }

    func reserve(_ claim: AIQuotaClaim) async -> AIQuotaReservation {
        do {
            let result = try await caller.reserve(
                operationId: claim.operationId,
                requestFingerprint: claim.requestFingerprint
            )

            // The server owns the day, so the reservation adopts ITS key: settlement must land on
            // the document the unit was charged to, even when the device's idea of "today" differs
            // (a changed clock, a different region, a generation that crossed Bahrain midnight).
            let authoritative = AIQuotaClaim(
                operationId: claim.operationId,
                accountId: claim.accountId,
                dayKey: result.dayKey,
                limit: claim.limit,
                requestFingerprint: claim.requestFingerprint
            )

            // An UNKNOWN outcome is a refusal, not a grant: a server that starts answering with a
            // new value must not silently authorise spending.
            let outcome = AIQuotaReservation.Outcome(rawValue: result.outcome) ?? .deniedUnavailable
            return AIQuotaReservation(
                claim: authoritative,
                outcome: outcome,
                used: result.used,
                attempt: result.attempt
            )
        } catch {
            return AIQuotaReservation(claim: claim, outcome: .deniedUnavailable, used: 0)
        }
    }

    func settle(_ reservation: AIQuotaReservation, outcome: AISettlement) async -> Int? {
        // Only a unit that was actually taken can be settled.
        guard reservation.outcome == .granted else { return nil }

        do {
            let result = try await caller.settle(
                operationId: reservation.claim.operationId,
                dayKey: reservation.claim.dayKey,
                attempt: reservation.attempt,
                outcome: outcome.rawValue
            )
            // The server's total is authoritative. `refunded` is always false today, which is why
            // the device must adopt this number instead of decrementing optimistically.
            return result.settled ? result.used : nil
        } catch {
            return nil
        }
    }

    func used(for accountId: String, dayKey: String) async -> Int? {
        do {
            // `.server`, not the default: a cached snapshot is NOT evidence. Firestore will happily
            // return a locally-cached document while offline, and treating that as the confirmed
            // count would let a device that has been offline for a day present yesterday's number
            // as today's authority.
            let snapshot = try await db.collection("aiUsage")
                .document(accountId)
                .collection("days")
                .document(dayKey)
                .getDocument(source: .server)

            guard snapshot.exists else { return 0 }
            guard let count = snapshot.data()?["count"] as? Int, count >= 0 else { return nil }
            return count
        } catch {
            return nil     // unreachable is not zero
        }
    }
}
