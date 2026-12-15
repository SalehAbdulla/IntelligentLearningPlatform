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
//  Budget is tracked in memory now; S3 moves the count to `aiUsage/{uid}/days/{date}`
//  in Firestore so it survives reinstalls and cannot be reset by clearing the app.
//

import Foundation

@MainActor
@Observable
final class AICostGovernor {

    /// The tier's daily ceiling. On-device generation is exempt (see the file header).
    ///
    /// MUTABLE, and moved only through `apply(plan:)`. It used to be a `let` initialised to
    /// `.free`, and nothing ever replaced it — so every Plus and Pro account was governed as
    /// Free, i.e. capped at 15 cloud generations a day whatever it had paid for.
    private(set) var plan: SubscriptionPlan

    /// An admin override for the daily ceiling (F12, K07).
    ///
    /// `nil` means "use the plan's own limit", which is the shipped behaviour, so an install with
    /// no admin configuration counts exactly as it did before this existed.
    var limitOverride: Int?

    private(set) var usedToday: Int = 0

    /// Local day the counter belongs to, so a stale count is discarded after midnight
    /// rather than silently carrying over.
    private var countedDay: Date

    /// Where the day's count is kept, so it survives the app being killed.
    ///
    /// Defaulted to the in-memory store: a preview, and every test written before persistence
    /// existed, then needs no disk and no temporary directory.
    @ObservationIgnored
    private let usageStore: any AIUsageStore

    /// The account the current count belongs to, or `nil` before a session is known.
    @ObservationIgnored
    private var usageUID: String?

    /// The queued write, so increments reach the store IN ORDER and a test can await them.
    @ObservationIgnored
    private var persistence: Task<Void, Never>?

    /// Supplies "now". Injected rather than called directly so the daily reset can be
    /// tested without waiting until midnight.
    @ObservationIgnored
    private let clock: @Sendable () -> Date

    init(plan: SubscriptionPlan = .free,
         clock: @escaping @Sendable () -> Date = { Date() },
         usageStore: any AIUsageStore = InMemoryAIUsageStore()) {
        self.plan = plan
        self.clock = clock
        self.usageStore = usageStore
        self.countedDay = Calendar.current.startOfDay(for: clock())
    }

    // MARK: - Budget

    /// Adopts the plan of the account that is signed in now.
    ///
    /// ONE entry point, so "the governor follows the session" is a single line at a single call
    /// site rather than a rule every screen has to remember. A no-op when the plan has not
    /// changed, which is what makes it safe to call on every auth event.
    ///
    /// It deliberately does NOT reset the day's counter: the usage belongs to the account, so
    /// five calls made as Free are still five calls after an upgrade.
    func apply(plan newPlan: SubscriptionPlan) {
        guard newPlan != plan else { return }
        plan = newPlan
    }

    /// Adopts the signed-in account AND its stored count. The one entry point after an auth event.
    ///
    /// The plan follows the same rule as `apply(plan:)`. The counter is the new part:
    ///  · a **different uid** starts from that account's own row, never the previous account's
    ///    count — before this existed, switching accounts on one device inherited the old number;
    ///  · **signing out** (`uid == nil`) zeroes the in-memory count, so the next student starts clean;
    ///  · the stored value is taken with `max`, so a load that lands after this session has already
    ///    recorded a generation can **never lower** the count and hand back free budget.
    ///
    /// A store failure is swallowed on purpose: a usage file that cannot be read must not stop the
    /// student generating, and the in-memory count is still a working (if forgetful) ceiling.
    func adopt(uid: String?, plan newPlan: SubscriptionPlan) async {
        if newPlan != plan {
            plan = newPlan
        }

        guard let uid else {
            usageUID = nil
            usedToday = 0
            return
        }

        if usageUID != uid {
            usageUID = uid
            usedToday = 0
        }

        await loadUsage(for: uid)
    }

    /// Reads this account's row for today and adopts it without ever going backwards.
    private func loadUsage(for uid: String) async {
        let today = AIUsageDay.startOfDay(clock())

        guard let stored = try? await usageStore.used(uid: uid, day: today) else { return }

        // The read is asynchronous, so it can land after midnight. Only adopt it for the day it was
        // asked about; otherwise today's fresh allowance would be seeded from yesterday's count.
        guard AIUsageDay.startOfDay(clock()) == today, usageUID == uid else { return }

        if countedDay != today {
            countedDay = today
            usedToday = 0
        }
        usedToday = max(usedToday, stored)
    }

    /// Awaits every usage write queued so far.
    ///
    /// Exposed because a caller that must know the count is on disk — a test, or code about to hand
    /// control to another process — cannot otherwise tell when the fire-and-forget write landed.
    func flushUsage() async {
        await persistence?.value
    }

    /// Daily cloud-generation ceiling for this plan, or the admin's override when one is set.
    var limit: Int { limitOverride ?? plan.dailyAIGenerationLimit }

    var hasBudget: Bool {
        resetIfNeeded()
        return usedToday < limit
    }

    var remaining: Int {
        resetIfNeeded()
        return max(0, limit - usedToday)
    }

    /// When the allowance refreshes. Shown in the quota-exceeded screen so the user
    /// is told when to come back rather than just being refused.
    var resetsAt: Date {
        Calendar.current.startOfDay(for: clock()).addingTimeInterval(86_400)
    }

    /// Records one cloud generation. On-device calls are deliberately ignored.
    ///
    /// STILL SYNCHRONOUS, on purpose: the router calls this on the generation path and has no
    /// business awaiting a disk write. The count moves in memory immediately and the write is
    /// queued behind any earlier one, so saves cannot arrive out of order; `flushUsage()` is how a
    /// caller waits for them.
    func record(tier: AITier, task: AITask) {
        guard tier != .onDevice else { return }
        resetIfNeeded()
        usedToday += 1
        persistIncrement()
    }

    /// Queues one increment for the day the count belongs to.
    ///
    /// Nothing is written when no account is known: a row keyed `"#"` would be shared by every
    /// signed-out session, and a count with no owner is worse than no count.
    private func persistIncrement() {
        guard let uid = usageUID else { return }

        let store = usageStore
        let day = countedDay
        let previous = persistence
        persistence = Task {
            // Ordered behind the previous write, so a slow save cannot be overtaken.
            await previous?.value
            _ = try? await store.increment(uid: uid, day: day)
        }
    }

    /// Exposed so tests and previews can set up a specific state without generating.
    func seed(usedToday value: Int) {
        countedDay = Calendar.current.startOfDay(for: clock())
        usedToday = value
    }

    private func resetIfNeeded() {
        let today = Calendar.current.startOfDay(for: clock())
        guard today != countedDay else { return }
        countedDay = today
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
