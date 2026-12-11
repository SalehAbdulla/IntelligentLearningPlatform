//
//  AchievementStore.swift
//  StudyForge
//
//  F07 G12 — where EARNED achievements are kept.
//
//  WHY A STORE AT ALL
//  ------------------
//  `AchievementEvaluator` answers "which rules does this snapshot satisfy right now", and it is
//  deliberately a pure function over a snapshot. It cannot answer the two questions a student asks:
//  *when* did I earn this, and is it still mine if my streak lapses tomorrow? Those need persistence,
//  and persistence needs a seam — the same `File…Store` / `InMemory…Store` pair every other durable
//  artefact in this app uses.
//
//  WHAT IS PERSISTED, AND WHAT IS NOT
//  ----------------------------------
//  Persisted: the achievement id, the instant it was awarded, and the value that earned it. NOT
//  persisted: the thresholds. Thresholds are SUPPLIED to the evaluator (see `Achievement`), because no
//  threshold in this project is approved, and storing one would freeze an unapproved rule into every
//  future build's data.
//
//  IDEMPOTENCE AND ACCOUNT ISOLATION ARE THE TWO HARD RULES
//  --------------------------------------------------------
//  · `award` refuses to change an already-earned achievement. Re-evaluating on every refresh — which
//    the dashboard does — must never move an earned timestamp, or "earned on" would silently track the
//    last refresh instead of the moment it happened.
//  · Every record carries the owning `userID`, and every read filters by it. One device can be shared
//    between two students (the developer switcher proves it), and a badge earned by one must never
//    appear for the other.
//

import Foundation

/// One earned achievement.
struct EarnedAchievement: Identifiable, Equatable, Sendable, Codable {

    /// The achievement's own id — the identity the evaluator reports.
    let id: String

    /// Who earned it. The second half of the key: two students may earn the same id.
    let userID: String

    /// When it was awarded. Written once, never moved.
    let earnedAt: Date

    /// The value that satisfied the rule at the moment it was awarded (a streak in days, a percent, a
    /// card count). Kept so the achievement can be explained without re-deriving it from a snapshot
    /// that has since changed.
    let value: Int
}

/// Reads and writes earned achievements.
protocol AchievementStore: Sendable {

    /// Every achievement `userID` has earned, most recently earned first.
    func earned(for userID: String) async throws -> [EarnedAchievement]

    /// Records one award. Idempotent: an id the student already holds is left exactly as it was.
    ///
    /// - Returns: `true` when this call created the record, `false` when it already existed. The
    ///   distinction is what lets a screen animate "new badge" without re-animating on every refresh.
    @discardableResult
    func award(_ achievement: EarnedAchievement) async throws -> Bool

    /// Removes one achievement for one student. Present for completeness and for tests; nothing in the
    /// UI calls it, because an earned badge is not something a student can take back.
    func delete(id: String, userID: String) async throws
}

/// Failures from the achievement layer, in the app's own vocabulary.
enum AchievementError: Error, Equatable {

    /// The store could not be read or written.
    case storageFailed

    /// Maps to the app's single user-facing error type.
    var asAppError: AppError {
        switch self {
        case .storageFailed: .server(reference: "achievement-store-failed")
        }
    }
}


/// The on-device store: one JSON file in Application Support, like every other derived artefact.
actor FileAchievementStore: AchievementStore {

    private let fileURL: URL

    /// The records once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: [EarnedAchievement]?

    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("achievements.json")
    }

    func earned(for userID: String) async throws -> [EarnedAchievement] {
        try load()
            .filter { $0.userID == userID }
            .sorted { $0.earnedAt > $1.earnedAt }
    }

    @discardableResult
    func award(_ achievement: EarnedAchievement) async throws -> Bool {
        var records = try load()

        // IDEMPOTENT BY (id, userID). Re-evaluating on refresh must not move the earned instant.
        let exists = records.contains {
            $0.id == achievement.id && $0.userID == achievement.userID
        }
        guard !exists else { return false }

        records.append(achievement)
        try persist(records)
        return true
    }

    func delete(id: String, userID: String) async throws {
        var records = try load()
        records.removeAll { $0.id == id && $0.userID == userID }
        try persist(records)
    }

    // MARK: Storage

    private func load() throws -> [EarnedAchievement] {
        if let cache { return cache }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode([EarnedAchievement].self, from: data)
            cache = decoded
            return decoded
        } catch {
            throw AchievementError.storageFailed
        }
    }

    private func persist(_ records: [EarnedAchievement]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(records)
            try data.write(to: fileURL, options: .atomic)
            cache = records
        } catch {
            throw AchievementError.storageFailed
        }
    }

    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}

/// A real in-memory conformance for previews and tests, mirroring `InMemoryStudyPlanStore` — so a
/// screen driven by it behaves exactly as it does against the file store.
actor InMemoryAchievementStore: AchievementStore {

    private var records: [EarnedAchievement]
    private var failure: AchievementError?

    init(seededWith records: [EarnedAchievement] = []) {
        self.records = records
    }

    func earned(for userID: String) async throws -> [EarnedAchievement] {
        try failIfForced()
        return records
            .filter { $0.userID == userID }
            .sorted { $0.earnedAt > $1.earnedAt }
    }

    @discardableResult
    func award(_ achievement: EarnedAchievement) async throws -> Bool {
        try failIfForced()
        let exists = records.contains {
            $0.id == achievement.id && $0.userID == achievement.userID
        }
        guard !exists else { return false }
        records.append(achievement)
        return true
    }

    func delete(id: String, userID: String) async throws {
        try failIfForced()
        records.removeAll { $0.id == id && $0.userID == userID }
    }

    // MARK: Test and preview controls

    func forceFailure(_ error: AchievementError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}


/// Turns an evaluation into the awards that should be written.
///
/// WHY THIS IS SEPARATE FROM `AchievementEvaluator`
/// -----------------------------------------------
/// The evaluator answers a question about NOW ("does this snapshot satisfy the rule?"). Awarding asks a
/// question about HISTORY ("has this student already been given this badge?"), and that is the one that
/// needs a clock and a store. Keeping them apart leaves the evaluator a pure function — which is what
/// makes it executable in the Windows harness — while the award path is the only thing that has to be
/// idempotent.
enum AchievementAwarder {

    /// The awards that should be created for `userID`, given what they already hold.
    ///
    /// Only NEWLY earned badges are returned, so a refresh that changes nothing writes nothing. A badge
    /// the student already holds is never re-awarded and never removed, even if its rule is withdrawn
    /// from `rules`: they earned it, and a configuration change must not take it away.
    ///
    /// - Parameters:
    ///   - rules: the SUPPLIED badge rules. No threshold in this project is approved production
    ///     business logic, which is why they arrive as parameters rather than as constants.
    ///   - existing: what the store already holds for this student.
    ///   - now: the award instant, injected so a test can pin it.
    static func newAwards(
        rules: [Achievement],
        snapshot: ProgressSnapshot,
        userID: String,
        existing: [EarnedAchievement],
        now: Date
    ) -> [EarnedAchievement] {

        let held = Set(existing.map(\.id))
        return AchievementEvaluator.evaluate(rules, snapshot: snapshot)
            .filter(\.isEarned)
            .filter { !held.contains($0.achievement.id) }
            .map { state in
                EarnedAchievement(
                    id: state.achievement.id,
                    userID: userID,
                    earnedAt: now,
                    // The measured value at the moment of the award. A badge is only awarded when the
                    // figure is a MEASUREMENT (`isEarned` refuses an unassessed metric), so the fallback
                    // to the threshold is unreachable in practice and exists only to keep the stored
                    // record an `Int`.
                    //
                    // THE CAST IS NOT DECORATION (10 December 2026). `AchievementState.current` became
                    // `Int?` in the same batch, and this line is committed BEFORE that change so no
                    // intermediate commit is knowingly broken: `x as Int?` is a valid upcast whether `x`
                    // is `Int` or already `Int?`, so this file compiles on both sides of the migration
                    // and then needs no second edit. Written as `current ?? threshold` it would only
                    // compile after the type change, which is exactly the broken-commit window this
                    // avoids.
                    value: (state.current as Int?) ?? state.achievement.threshold
                )
            }
    }

    /// The screen's model: every rule with its progress, PLUS whether it is held and when.
    ///
    /// One row per rule, so the grid can show a locked badge with its progress bar beside an unlocked
    /// one with its date — the two states the design asks for, computed once.
    static func rows(
        rules: [Achievement],
        snapshot: ProgressSnapshot,
        existing: [EarnedAchievement]
    ) -> [AchievementRow] {
        let byID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return AchievementEvaluator.evaluate(rules, snapshot: snapshot).map { state in
            AchievementRow(state: state, earned: byID[state.achievement.id])
        }
    }

    // MARK: Production award path (added 10 December 2026)

    /// Read what the student holds, award what is newly earned, and return the held set.
    ///
    /// WHY THIS EXISTS: `newAwards` computed the awards but nothing wrote them, so the pipeline
    /// `evaluate → award → persist` stopped at the first arrow and no badge was ever durable in
    /// production. This is the one call a composition root or a view model needs, and it keeps all four
    /// hard rules in a single place rather than at each call site:
    ///
    /// - **Idempotent.** `store.award` refuses an id the student already holds, so a refresh that
    ///   changes nothing writes nothing and never moves an earned instant.
    /// - **Account-scoped.** Every read and every record carries `userID`; switching accounts therefore
    ///   changes the answer without any state to reset, and one account's badge can never appear for
    ///   the other (`FileAchievementStore` and `InMemoryAchievementStore` both filter by it).
    /// - **Durable.** It writes through whatever `AchievementStore` it is given — the file store in
    ///   production, the in-memory one in a preview — and throws if the write fails, so a caller can
    ///   report "could not save" instead of claiming a badge it did not store.
    /// - **Never subtractive.** A badge already held is returned even if its rule has since been
    ///   withdrawn, because `newAwards` only ever adds.
    ///
    /// - Returns: everything `userID` holds AFTER the write, most recent first — the authoritative set
    ///   to draw, not a delta the caller has to merge itself.
    static func refresh(
        store: any AchievementStore,
        rules: [Achievement],
        snapshot: ProgressSnapshot,
        userID: String,
        now: Date
    ) async throws -> [EarnedAchievement] {
        let held = try await store.earned(for: userID)
        for award in newAwards(rules: rules, snapshot: snapshot, userID: userID, existing: held, now: now) {
            _ = try await store.award(award)
        }
        return try await store.earned(for: userID)
    }
}

/// One badge as the achievements screen draws it.
struct AchievementRow: Identifiable, Equatable, Sendable {

    /// The evaluation — threshold, current value, progress, `isEarned`.
    let state: AchievementState

    /// The stored record, present only when the student actually holds the badge.
    let earned: EarnedAchievement?

    var id: String { state.achievement.id }

    /// Whether the badge is UNLOCKED BY THE STORE.
    ///
    /// NOT the same question as `state.isEarned`: a rule can be satisfied this instant while the award
    /// has not been written yet. The screen keys its locked/unlocked presentation off the stored record,
    /// so a badge cannot appear unlocked on one device and locked on another because a write was slow.
    var isUnlocked: Bool { earned != nil }

    /// When it was earned, for the row's caption. `nil` on a locked badge.
    var earnedAt: Date? { earned?.earnedAt }

    /// Progress toward the threshold, 0…1 — shown on locked rows so the student sees the distance.
    var progress: Double { state.progress }

    /// Units still missing, `0` once unlocked, or `nil` while the metric has not been assessed.
    ///
    /// `nil` rather than `0` because "0 away from it" would read as "you are there" — the one claim a
    /// locked row must not make about a figure nobody measured.
    var remaining: Int? { isUnlocked ? 0 : state.remaining }
}
