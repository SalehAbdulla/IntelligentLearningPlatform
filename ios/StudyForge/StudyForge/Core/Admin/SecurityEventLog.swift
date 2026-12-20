//
//  SecurityEventLog.swift
//  StudyForge
//
//  F12 (K04) — security events the ADMIN AREA can genuinely detect, and the redaction rule that governs
//  them.
//
//  DETECTABLE, because the check already exists in this app:
//    · an UNAUTHORISED ACCESS ATTEMPT — a session that is not an administrator reaching an admin
//      surface. F12's screens refuse it; this log records that they did.
//    · a SENSITIVE OPERATION REFUSED by one of those guards.
//
//  NOT DETECTABLE FROM THE APP, and therefore NOT claimed:
//    · Firestore/Storage rule denials. Decided server-side, and no denial is pushed back to the
//      client, so the app never learns one happened.
//    · authentication failures and rate limiting. Those live in `Core/Auth` (another lane) and are not
//      recorded anywhere today.
//    · attempts to read a sensitive file such as `.env`. There is no `.env` on a device running this
//      app and no file-access monitoring in the project at all. The ONLY protection in place is
//      dev-time — `.gitignore` and the secret scan in `tools/commit.sh` — which is a different thing
//      from runtime detection. The screen says so rather than implying a watch that does not exist.
//
//  REDACTION, ENFORCED BY THE TYPE: an event has fields for the kind, the surface, the caller's ROLE
//  and a short sentence. There is no field for a token, a password, a payload or file contents, so
//  there is nowhere for one to be written.
//

import Foundation

/// The kinds of event this app can actually observe about access.
enum SecurityEventKind: String, Sendable, CaseIterable, Codable, Identifiable {
    /// A session that is not an administrator reached an admin surface.
    case unauthorizedAccessAttempt

    /// A sensitive operation was refused by one of the admin area's guards.
    case sensitiveOperationRefused

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .unauthorizedAccessAttempt: "lock.trianglebadge.exclamationmark"
        case .sensitiveOperationRefused: "hand.raised.fill"
        }
    }
}

/// One recorded security event.
struct SecurityEvent: Identifiable, Equatable, Sendable, Codable {

    let id: String
    let kind: SecurityEventKind

    /// Where it happened, e.g. `payment-monitor`. A short tag, never a payload.
    let surface: String

    /// The role the caller actually held. A role name, never a token or an identity document.
    let actorRole: String

    /// One sentence about what was refused.
    let detail: String

    let occurredAt: Date

    init(
        id: String = UUID().uuidString,
        kind: SecurityEventKind,
        surface: String,
        actorRole: String,
        detail: String,
        occurredAt: Date = .now
    ) {
        self.id = id
        self.kind = kind
        self.surface = surface
        self.actorRole = actorRole
        self.detail = detail
        self.occurredAt = occurredAt
    }
}

/// Reads and appends to the security-event log.
protocol SecurityEventLogStore: Sendable {

    /// Every recorded event, newest first.
    func events() async throws -> [SecurityEvent]

    /// Appends one. No update, no delete: this is a record, like the audit trail.
    func record(_ event: SecurityEvent) async throws
}

/// Failures from the security log, in the app's own vocabulary.
typealias SecurityEventLogError = AdminError

// MARK: - Implementations

/// The on-device log: one JSON file in Application Support.
actor FileSecurityEventLogStore: SecurityEventLogStore {

    private let fileURL: URL
    private var cache: [SecurityEvent]?

    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("security-events.json")
    }

    func events() async throws -> [SecurityEvent] {
        try load().sorted { $0.occurredAt > $1.occurredAt }
    }

    func record(_ event: SecurityEvent) async throws {
        var stored = try load()
        stored.append(event)
        try persist(stored)
    }

    private func load() throws -> [SecurityEvent] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }
        do {
            let decoded = try JSONDecoder().decode([SecurityEvent].self, from: Data(contentsOf: fileURL))
            cache = decoded
            return decoded
        } catch {
            throw AdminError.storageFailed
        }
    }

    private func persist(_ events: [SecurityEvent]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(events).write(to: fileURL, options: .atomic)
            cache = events
        } catch {
            throw AdminError.storageFailed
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

/// An in-memory log, for previews and tests.
actor InMemorySecurityEventLogStore: SecurityEventLogStore {

    private var stored: [SecurityEvent]
    private var failure: AdminError?

    init(seededWith events: [SecurityEvent] = []) {
        self.stored = events
    }

    func events() async throws -> [SecurityEvent] {
        try failIfForced()
        return stored.sorted { $0.occurredAt > $1.occurredAt }
    }

    func record(_ event: SecurityEvent) async throws {
        try failIfForced()
        stored.append(event)
    }

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: AdminError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
