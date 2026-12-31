//
//  ReadingPositionStore.swift
//  StudyForge
//
//  F02-c — the reader reopens where the student left it: the last page they were looking at, per
//  material, remembered between launches.
//
//  WHY A PAGE NUMBER AND NOT A SCROLL OFFSET
//  -----------------------------------------
//  A scroll offset is a number of points, and it means different things on a different screen
//  width, a different text size or after the text was edited. A PAGE is what the student was
//  actually reading — it is stable across all of those, and it is exactly what the reader already
//  shows as a `[page N]` heading. So the position is stored as the page number, and a resume
//  clamps it to the material's pages (a shorter version of the text cannot leave the student
//  scrolled past the end).
//

import Foundation

/// Remembers the last page a student read in each material.
protocol ReadingPositionStoring: Sendable {

    /// The last page recorded for this material, or `nil` if it has never been read.
    func page(for materialID: String) -> Int?

    /// Records the page the student is on.
    func record(page: Int, for materialID: String)
}

/// The rule for which page to resume at, kept pure so it is testable without a view.
enum ReadingPosition {

    /// Which page to open at, given a stored page and the page numbers this material actually has.
    ///
    /// - Returns: the stored page when it is one of `availablePages`, otherwise `nil` — a stale
    ///   page (the text changed) falls back to the top rather than trying to scroll to nowhere.
    static func resumePage(stored: Int?, availablePages: [Int]) -> Int? {
        guard let stored, availablePages.contains(stored) else { return nil }
        return stored
    }
}

/// Production store, backed by `UserDefaults` (one small dictionary keyed by material id).
struct UserDefaultsReadingPositionStore: ReadingPositionStoring, @unchecked Sendable {

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "studyforge.reading.positions") {
        self.defaults = defaults
        self.key = key
    }

    private func table() -> [String: Int] {
        defaults.dictionary(forKey: key) as? [String: Int] ?? [:]
    }

    func page(for materialID: String) -> Int? {
        table()[materialID]
    }

    func record(page: Int, for materialID: String) {
        var current = table()
        current[materialID] = page
        defaults.set(current, forKey: key)
    }
}

/// In-memory store for tests and previews.
final class InMemoryReadingPositionStore: ReadingPositionStoring, @unchecked Sendable {

    private let lock = NSLock()
    private var positions: [String: Int] = [:]

    init(positions: [String: Int] = [:]) {
        self.positions = positions
    }

    func page(for materialID: String) -> Int? {
        lock.withLock { positions[materialID] }
    }

    func record(page: Int, for materialID: String) {
        lock.withLock { positions[materialID] = page }
    }
}
