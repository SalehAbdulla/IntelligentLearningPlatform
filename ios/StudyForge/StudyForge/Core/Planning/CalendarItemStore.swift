//
//  CalendarItemStore.swift
//  StudyForge
//
//  F06 — where calendar items are saved. Same shape as the study plan stores.
//

import Foundation

protocol CalendarItemStore: Sendable {
    func all() async throws -> [CalendarItem]
    /// Adds the item, replacing any item with the same id.
    func add(_ item: CalendarItem) async throws
    func delete(id: String) async throws
}

enum CalendarItemStoreError: Error {
    case storageFailed
}

actor InMemoryCalendarItemStore: CalendarItemStore {

    private var items: [CalendarItem]

    init(items: [CalendarItem] = []) {
        self.items = items
    }

    func all() async throws -> [CalendarItem] {
        items.sorted { $0.date < $1.date }
    }

    func add(_ item: CalendarItem) async throws {
        items.removeAll { $0.id == item.id }
        items.append(item)
    }

    func delete(id: String) async throws {
        items.removeAll { $0.id == id }
    }
}

actor FileCalendarItemStore: CalendarItemStore {

    private let fileURL: URL

    init(directory: URL? = nil) {
        let base = directory
            ?? FileManager.default
                .urls(for: .applicationSupportDirectory, in: .userDomainMask)
                .first
                .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
        self.fileURL = base.appendingPathComponent("calendar-items.json")
    }

    func all() async throws -> [CalendarItem] {
        try load().sorted { $0.date < $1.date }
    }

    func add(_ item: CalendarItem) async throws {
        var items = try load()
        items.removeAll { $0.id == item.id }
        items.append(item)
        try persist(items)
    }

    func delete(id: String) async throws {
        var items = try load()
        items.removeAll { $0.id == id }
        try persist(items)
    }

    private func load() throws -> [CalendarItem] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        do {
            return try JSONDecoder().decode([CalendarItem].self, from: Data(contentsOf: fileURL))
        } catch {
            throw CalendarItemStoreError.storageFailed
        }
    }

    private func persist(_ items: [CalendarItem]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(items).write(to: fileURL, options: .atomic)
        } catch {
            throw CalendarItemStoreError.storageFailed
        }
    }
}
