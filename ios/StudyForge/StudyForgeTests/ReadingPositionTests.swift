//
//  ReadingPositionTests.swift
//  StudyForgeTests
//
//  F02-c — the reader reopens where the student left it.
//
//  The failure these guard: the reader always opens at page 1, so a student 40 pages into a
//  lecture has to find their place again on every launch.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Reading position (F02-c)")
@MainActor
struct ReadingPositionTests {

    @Test("A stored page in range is the page the reader resumes at")
    func inRangeResumes() {
        #expect(ReadingPosition.resumePage(stored: 4, availablePages: [1, 2, 3, 4, 5]) == 4)
    }

    @Test("No stored page resumes at nil (the reader starts at the top)")
    func noStoredResumesNil() {
        #expect(ReadingPosition.resumePage(stored: nil, availablePages: [1, 2, 3]) == nil)
    }

    @Test("A stored page the material no longer has falls back to nil rather than a dead page")
    func stalePageFallsBack() {
        #expect(ReadingPosition.resumePage(stored: 9, availablePages: [1, 2, 3]) == nil)
        #expect(ReadingPosition.resumePage(stored: 0, availablePages: [1, 2, 3]) == nil)
    }

    @Test("An unpaged material has nothing to resume at")
    func unpagedResumesNil() {
        #expect(ReadingPosition.resumePage(stored: 1, availablePages: []) == nil)
    }

    @Test("Recording a page and reading it back, per material")
    func storeRoundTrip() {
        let store = InMemoryReadingPositionStore()
        #expect(store.page(for: "m1") == nil)

        store.record(page: 3, for: "m1")
        store.record(page: 7, for: "m2")

        #expect(store.page(for: "m1") == 3)
        #expect(store.page(for: "m2") == 7)
        #expect(store.page(for: "m3") == nil)
    }

    @Test("Recording a later page replaces the earlier one for that material")
    func laterPageReplaces() {
        let store = InMemoryReadingPositionStore()
        store.record(page: 3, for: "m1")
        store.record(page: 5, for: "m1")
        #expect(store.page(for: "m1") == 5)
    }

    @Test("The production store round-trips through UserDefaults")
    func userDefaultsRoundTrip() {
        let defaults = UserDefaults(suiteName: "test.reading.position.\(UUID().uuidString)")!
        let store = UserDefaultsReadingPositionStore(defaults: defaults)

        #expect(store.page(for: "m1") == nil)
        store.record(page: 6, for: "m1")
        #expect(store.page(for: "m1") == 6)
        store.record(page: 9, for: "m2")
        #expect(store.page(for: "m1") == 6)   // another material does not disturb this one
        #expect(store.page(for: "m2") == 9)
    }
}
