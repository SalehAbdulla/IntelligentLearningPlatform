//
//  SystemHealth.swift
//  StudyForge
//
//  F12 (K03) — the ONE piece of real server-side monitoring data this project produces: the nightly
//  roll-up's last run.
//
//  REUSED, NOT INVENTED
//  --------------------
//  `rollupDailyMetrics` — the scheduled Cloud Function — writes `aiConfig/rollupStatus` after every run
//  (`backend/functions/src/index.ts`): status, when it started and finished, how long it took and how
//  many accounts were active. `firestore.rules` already lets an admin read `aiConfig/{docId}`, so this
//  file only names the document; it adds no collection, no function and no rule.
//
//  AND WHEN THERE IS NO RUN: the document is absent, and the screen says so. That is the honest answer
//  for a project whose functions are written but not deployed (docs/09 D22) — a job that has never run
//  is exactly what an operator needs to know, and a blank card would hide it.
//

import Foundation

/// The nightly roll-up's last recorded run.
struct RollupRun: Equatable, Sendable {

    /// As recorded by the function (`ok` today). Kept verbatim rather than coerced.
    let status: String

    let startedAt: Date?
    let finishedAt: Date?
    let durationMs: Int?
    let usersActive: Int?

    /// Whether the run reported success. Anything else is surfaced as a problem rather than ignored.
    var didSucceed: Bool { status.lowercased() == "ok" }

    /// Decodes `aiConfig/rollupStatus`.
    ///
    /// Foundation-only, and the store normalises Firestore `Timestamp`s to numbers before calling in, so
    /// the field layout is proved by a unit test with no project and no SDK.
    init?(from data: [String: Any]) {
        guard let status = data["status"] as? String else { return nil }

        self.status = status
        self.startedAt = Self.date(data["lastRunStartedAt"])
        self.finishedAt = Self.date(data["lastRunFinishedAt"])
        self.durationMs = Self.int(data["durationMs"])
        self.usersActive = Self.int(data["usersActive"])
    }

    private static func date(_ value: Any?) -> Date? {
        double(value).map { Date(timeIntervalSince1970: $0) }
    }

    private static func double(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }

    private static func int(_ value: Any?) -> Int? {
        if let value = value as? Int { return value }
        if let value = value as? NSNumber { return value.intValue }
        return nil
    }
}

/// Reads the platform's recorded system health.
protocol SystemHealthStore: Sendable {

    /// The last recorded run, or `nil` when the job has never recorded one.
    func lastRollup() async throws -> RollupRun?
}

/// Failures from the health layer, in the app's own vocabulary.
typealias SystemHealthError = AdminError

/// An in-memory health store, for previews and tests.
actor InMemorySystemHealthStore: SystemHealthStore {

    private var stored: RollupRun?
    private var failure: AdminError?

    init(seededWith run: RollupRun? = nil) {
        self.stored = run
    }

    func lastRollup() async throws -> RollupRun? {
        try failIfForced()
        return stored
    }

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: AdminError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
