//
//  FileRewardRatingStore.swift
//  StudyForge
//
//  The on-device store for publications and ratings: one JSON file in Application Support.
//
//  WHY ONE FILE AND NOT ONE PER USER
//  ---------------------------------
//  A rating names an item and a rater rather than the item's owner, so there is no uid to key the
//  write by (see `RewardRatingStore`). The file holds the publications this device recorded, every
//  READ filters by author uid, and the single `write(options: .atomic)` keeps the update atomic —
//  exactly how `FileRewardCouponStore` behaves, so the two are debugged the same way.
//
//  WHAT THE FILE CONTAINS
//  ----------------------
//  `RewardRating` values only: a quiz id, its author, its title and course, an audience size, a
//  publication date and whole-star ratings. Nothing here is secret, and nothing here is money the
//  app can spend without a gateway.
//

import Foundation

actor FileRewardRatingStore: RewardRatingStore {

    /// The persisted shape: every publication, in the order it was registered.
    private struct Database: Codable {
        var records: [RewardRating] = []
    }

    private let fileURL: URL

    /// The database once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: Database?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("reward-ratings.json")
    }

    // MARK: RewardRatingStore

    func records() async throws -> [RewardRating] {
        try load().records
    }

    func replace(_ records: [RewardRating]) async throws {
        var database = try load()
        database.records = records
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
            throw RewardRatingStoreError.storageFailed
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
            throw RewardRatingStoreError.storageFailed
        }
    }

    /// Application Support, with a fallback — the same directory the other F13 file stores use.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
