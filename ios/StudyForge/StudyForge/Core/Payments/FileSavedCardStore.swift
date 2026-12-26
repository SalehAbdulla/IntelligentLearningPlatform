//
//  FileSavedCardStore.swift
//  StudyForge
//
//  The on-device store for saved cards: one JSON file in Application Support.
//
//  WHY ONE FILE AND NOT ONE PER USER
//  ---------------------------------
//  "Per user" is enforced by the API, not by the file layout: every method is uid-scoped, and
//  the database is keyed by uid, so no read can cross accounts. One file keeps the write path
//  atomic (a single `write(options: .atomic)`) and mirrors `FileSubscriptionStore` exactly, which
//  is what makes the two stores read the same way when someone has to debug them at 2 a.m.
//
//  WHAT THE FILE CONTAINS
//  ----------------------
//  `SavedCard` values only: brand, last four, expiry, holder, default flag. No pan, no CVV —
//  see `SavedCard`. A leaked copy of this file costs the student nothing beyond four digits.
//

import Foundation

actor FileSavedCardStore: SavedCardStore {

    /// The persisted shape: every account's cards, in the order they were added.
    private struct Database: Codable {
        var cards: [String: [SavedCard]] = [:]
    }

    private let fileURL: URL

    /// The database once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: Database?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a
    ///   temporary directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("saved-cards.json")
    }

    // MARK: SavedCardStore

    func cards(for uid: String) async throws -> [SavedCard] {
        try load().cards[uid] ?? []
    }

    func replace(_ cards: [SavedCard], for uid: String) async throws {
        var database = try load()
        database.cards[uid] = cards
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
            throw SavedCardStoreError.storageFailed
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
            throw SavedCardStoreError.storageFailed
        }
    }

    /// Application Support, with a fallback — the same directory `FileSubscriptionStore` uses.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
