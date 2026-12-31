//
//  SystemErrorLog.swift
//  StudyForge
//
//  F12 (K03) — errors the ADMIN AREA has observed, and the redaction rule that governs them.
//
//  WHAT THIS IS NOT, AND WHY THAT MATTERS
//  -------------------------------------
//  This is not an app-wide crash reporter, and it does not pretend to be one. The project has no
//  error-reporting infrastructure (docs/04 §8 names `Core/Observability/Logger.swift` as PLANNED; the
//  directory does not exist), and the place an app-wide sink would have to live —
//  `Core/State/AppError.swift`, the one mapper every repository boundary calls — is the LOCALISATION
//  and STATE lane, not F12's. So this log records what F12's OWN surfaces catch, and the limitation is
//  stated on the screen rather than dressed up.
//
//  THE REDACTION RULE, ENFORCED BY THE TYPE
//  ---------------------------------------
//  An entry has fields for exactly four things: where it happened, the app's own user-facing title for
//  the failure, the support reference a server error carries, and when. There is NO field for a
//  payload, a token, a password or a user record, so there is nowhere for one to be written — which is
//  a stronger guarantee than remembering to scrub a string.
//

import Foundation

/// One recorded failure.
struct SystemErrorEntry: Identifiable, Equatable, Sendable, Codable {

    let id: String

    /// Where it was observed, e.g. `moderation-queue`. A short tag, never a payload.
    let source: String

    /// The app's own user-facing title for the failure — already written to be shown to a person.
    let code: String

    /// The reference a `.server` failure carries, so support can trace it. `nil` otherwise.
    let reference: String?

    let occurredAt: Date

    /// Builds an entry from a failure, keeping only what is safe to keep.
    static func from(_ error: AppError, source: String, at date: Date = .now) -> SystemErrorEntry {
        var reference: String?
        if case .server(let ref) = error { reference = ref }
        return SystemErrorEntry(
            id: UUID().uuidString,
            source: source,
            code: error.title,
            reference: reference,
            occurredAt: date
        )
    }
}

/// Reads and appends to the admin area's error log.
protocol SystemErrorLogStore: Sendable {

    /// Every recorded failure, newest first.
    func entries() async throws -> [SystemErrorEntry]

    /// Appends one. There is no update or delete: the log is a record, like the audit trail.
    func record(_ entry: SystemErrorEntry) async throws
}

/// Failures from the error-log layer, in the app's own vocabulary.
typealias SystemErrorLogError = AdminError

// MARK: - Implementations

/// The on-device log: one JSON file in Application Support.
actor FileSystemErrorLogStore: SystemErrorLogStore {

    private let fileURL: URL
    private var cache: [SystemErrorEntry]?

    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("system-errors.json")
    }

    func entries() async throws -> [SystemErrorEntry] {
        try load().sorted { $0.occurredAt > $1.occurredAt }
    }

    func record(_ entry: SystemErrorEntry) async throws {
        var stored = try load()
        stored.append(entry)
        try persist(stored)
    }

    private func load() throws -> [SystemErrorEntry] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }
        do {
            let decoded = try JSONDecoder().decode([SystemErrorEntry].self, from: Data(contentsOf: fileURL))
            cache = decoded
            return decoded
        } catch {
            throw AdminError.storageFailed
        }
    }

    private func persist(_ entries: [SystemErrorEntry]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(entries).write(to: fileURL, options: .atomic)
            cache = entries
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
actor InMemorySystemErrorLogStore: SystemErrorLogStore {

    private var stored: [SystemErrorEntry]
    private var failure: AdminError?

    init(seededWith entries: [SystemErrorEntry] = []) {
        self.stored = entries
    }

    func entries() async throws -> [SystemErrorEntry] {
        try failIfForced()
        return stored.sorted { $0.occurredAt > $1.occurredAt }
    }

    func record(_ entry: SystemErrorEntry) async throws {
        try failIfForced()
        stored.append(entry)
    }

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: AdminError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
