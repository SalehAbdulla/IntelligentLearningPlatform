//
//  FileWalletStore.swift
//  StudyForge
//
//  The on-device wallet: one JSON file in Application Support, holding every account's rows.
//
//  SAME SHAPE AS `FileSubscriptionStore` — an actor, a private `Codable` aggregate, a lazily-read
//  cache, an atomic write, an injected directory and a temporary-directory fallback. Two local
//  stores that wrote differently would be a bug waiting to happen.
//
//  ONE FILE FOR EVERY ACCOUNT, because every read is uid-scoped at this layer: the file is a
//  device-level journal, not a per-user one, and that is what lets a student switch accounts on one
//  device without one wallet disappearing.
//

import Foundation

actor FileWalletStore: WalletStore {

    private struct Database: Codable {
        var entries: [WalletEntry]

        init(entries: [WalletEntry] = []) {
            self.entries = entries
        }

        /// Tolerant on purpose: a file that cannot be decoded must read as EMPTY rather than throw,
        /// so a student with an unreadable wallet sees zero credit and a working paywall instead of
        /// a screen that fails to load.
        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: Keys.self)
            entries = try container.decodeIfPresent([WalletEntry].self, forKey: .entries) ?? []
        }

        private enum Keys: String, CodingKey {
            case entries
        }
    }

    private let fileURL: URL
    private var cache: Database?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("wallet.json")
    }

    // MARK: WalletStore

    func entries(for uid: String) async throws -> [WalletEntry] {
        WalletRules.history(for: uid, in: try load().entries)
    }

    func balance(for uid: String) async throws -> Int {
        WalletRules.balance(for: uid, in: try load().entries)
    }

    func append(_ entry: WalletEntry) async throws {
        var database = try load()
        database.entries.append(entry)
        try persist(database)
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
            throw WalletError.storageFailed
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
            throw WalletError.storageFailed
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
