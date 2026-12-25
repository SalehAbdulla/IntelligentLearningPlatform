//
//  StaffAnnouncementStore.swift
//  StudyForge
//
//  F14-g — where staff-authored announcements are kept (one shared, audience-addressed feed).
//
//  The store is read by every signed-in user's app (to fold the announcements addressed to them
//  into their own inbox) and written by a tutor/admin's composer. It is a separate collection from
//  the personal `notifications` docs because a client may only write its own notification document
//  (`request.resource.data.uid == uid()` in firestore.rules) — an announcement addressed to a
//  group cannot be fanned out at write time. See `StaffAnnouncement.swift` for the reasoning.
//

import Foundation

protocol StaffAnnouncementStore: Sendable {

    /// Every announcement, newest first.
    func all() async throws -> [StaffAnnouncement]

    /// Stores one announcement, replacing any with the same id.
    func add(_ announcement: StaffAnnouncement) async throws
}

/// The local-first store: one JSON file in Application Support.
actor FileStaffAnnouncementStore: StaffAnnouncementStore {

    private let fileURL: URL
    private var cache: [StaffAnnouncement]?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? FileStaffAnnouncementStore.defaultDirectory
        self.fileURL = base.appendingPathComponent("staffAnnouncements.json")
    }

    func all() async throws -> [StaffAnnouncement] {
        try load().sorted { $0.createdAt > $1.createdAt }
    }

    func add(_ announcement: StaffAnnouncement) async throws {
        var all = try load()
        if let index = all.firstIndex(where: { $0.id == announcement.id }) {
            all[index] = announcement
        } else {
            all.append(announcement)
        }
        try persist(all)
    }

    private func load() throws -> [StaffAnnouncement] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }
        let data = try Data(contentsOf: fileURL)
        // Same date strategy as `persist` — `createdAt` is written as ISO-8601, so the decoder must
        // read it that way or every relaunch fails to decode and the feed looks empty (the bug
        // `StaffAnnouncementFlowTests`' relaunch case caught).
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([StaffAnnouncement].self, from: data)
        cache = decoded
        return decoded
    }

    private func persist(_ announcements: [StaffAnnouncement]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(announcements).write(to: fileURL, options: .atomic)
        cache = announcements
    }

    private static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("StudyForge", isDirectory: true)
    }
}

/// In-memory store for tests and previews.
actor InMemoryStaffAnnouncementStore: StaffAnnouncementStore {

    private var announcements: [StaffAnnouncement]

    init(seededWith announcements: [StaffAnnouncement] = []) {
        self.announcements = announcements
    }

    func all() async throws -> [StaffAnnouncement] {
        announcements.sorted { $0.createdAt > $1.createdAt }
    }

    func add(_ announcement: StaffAnnouncement) async throws {
        if let index = announcements.firstIndex(where: { $0.id == announcement.id }) {
            announcements[index] = announcement
        } else {
            announcements.append(announcement)
        }
    }
}