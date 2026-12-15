//
//  FileAIUsageStore.swift
//  StudyForge
//
//  The on-device AI usage store: one JSON file in Application Support, keyed by account and day.
//
//  SAME SHAPE AS `FileSubscriptionStore`
//  -------------------------------------
//  An actor, a private `Codable` aggregate, a lazily-read cache, an atomic write, an injected
//  directory so a test never touches the real Application Support folder, and a temporary-directory
//  fallback. Anything that reads like a copy is meant to: two local stores that disagree about how
//  they write would be a bug waiting to happen.
//
//  IT IS AGGRESSIVE ABOUT BEING CHEAP
//  ---------------------------------
//  The file is read once per launch (`cache`) and rewritten only on an increment, which happens at
//  most `dailyAIGenerationLimit` times a day. That is one small write per cloud generation, not per
//  screen.
//
//  WHAT IT IS NOT
//  --------------
//  A guardrail, not enforcement. Reinstalling, clearing app data or editing the file all reset the
//  counter, and two devices keep two counters. Real enforcement is server-side, which is exactly
//  what `AICostGovernor`'s header points at.
//

import Foundation

actor FileAIUsageStore: AIUsageStore {

    /// The persisted shape: every account-day pair's count, in one file.
    ///
    /// Keyed by `AIUsageDay.key` — the account and day folded into a string — rather than by a nested
    /// dictionary, so the format cannot drift between "one row per day" and "one row per account".
    private struct Database: Codable {
        var days: [String: Int] = [:]
    }

    private let fileURL: URL

    /// The database once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: Database?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("aiUsage.json")
    }

    // MARK: AIUsageStore

    func used(uid: String, day: Date) async throws -> Int {
        try load().days[AIUsageDay.key(uid: uid, day: day)] ?? 0
    }

    /// One atomic read-modify-write, because the whole body is actor-isolated and never suspends:
    /// two increments racing on the same key cannot interleave and lose one.
    @discardableResult
    func increment(uid: String, day: Date) async throws -> Int {
        let key = AIUsageDay.key(uid: uid, day: day)
        var database = try load()
        let newValue = (database.days[key] ?? 0) + 1
        database.days[key] = newValue
        try persist(database)
        return newValue
    }

    // MARK: Storage

    private func load() throws -> Database {
        if let cache { return cache }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            let empty = Database()
            cache = empty
            return empty
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode(Database.self, from: data)
            cache = decoded
            return decoded
        } catch {
            throw AIUsageError.storageFailed
        }
    }

    private func persist(_ database: Database) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(database)
            try data.write(to: fileURL, options: .atomic)
            cache = database
        } catch {
            throw AIUsageError.storageFailed
        }
    }

    /// Application Support, with a fallback.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
