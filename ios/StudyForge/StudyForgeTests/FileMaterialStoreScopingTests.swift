//
//  FileMaterialStoreScopingTests.swift
//  StudyForgeTests
//
//  One shelf per account. The bug these guard against is the one that made F01's "keep offline
//  copies?" question unanswerable: a single `materials.json` meant the second student to sign in on
//  a shared device saw the first one's library — their titles, their extracted text, their PDFs.
//
//  Each test drives the store's owner closure, because that is the seam the app uses: the store is
//  built once and asks "who is signed in?" at every call.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Material store scoping")
struct FileMaterialStoreScopingTests {

    /// A directory of its own per test, so runs cannot see each other's shelves.
    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("studyforge-scoping-tests-\(UUID().uuidString)", isDirectory: true)
    }

    /// The signed-in account, mutable so a test can switch it the way sign-out does.
    private final class CurrentUser: @unchecked Sendable {
        var id: String?
        init(_ id: String?) { self.id = id }
    }

    private func material(id: String, title: String = "Untitled") -> Material {
        Material(id: id, title: title, source: .pdf, text: "body", tags: [], createdAt: .init())
    }

    @Test("Two accounts do not see each other's library")
    func accountsAreIsolated() async throws {
        let directory = temporaryDirectory()
        let user = CurrentUser("student-a")
        let store = FileMaterialStore(directory: directory, ownerId: { user.id })

        try await store.add(material(id: "a-1", title: "Ahmed's lecture notes"))
        #expect(try await store.all().count == 1)

        // Same device, second student: their library is empty, not borrowed.
        user.id = "student-b"
        #expect(try await store.all().isEmpty)

        try await store.add(material(id: "b-1", title: "Bella's lab report"))

        // And signing back in restores only A's shelf — B's material is not in it.
        user.id = "student-a"
        let titles = try await store.all().map(\.title)
        #expect(titles == ["Ahmed's lecture notes"])
    }

    @Test("Signed out, the store sees no account's materials")
    func signedOutIsEmpty() async throws {
        let directory = temporaryDirectory()
        let user = CurrentUser("student-a")
        let store = FileMaterialStore(directory: directory, ownerId: { user.id })
        try await store.add(material(id: "a-1"))

        user.id = nil
        // Not a crash and not the previous student's shelf: the anonymous shelf is empty, because
        // the library is unreachable without a session.
        #expect(try await store.all().isEmpty)
    }

    @Test("Clearing removes the current account's shelf and leaves the other one intact")
    func clearIsScopedToCurrentOwner() async throws {
        let directory = temporaryDirectory()
        let user = CurrentUser("student-a")
        let store = FileMaterialStore(directory: directory, ownerId: { user.id })
        try await store.add(material(id: "a-1"))

        user.id = "student-b"
        try await store.add(material(id: "b-1"))
        try await store.deleteEverythingForCurrentOwner()
        #expect(try await store.all().isEmpty)

        user.id = "student-a"
        #expect(try await store.all().count == 1)
    }

    @Test("The pre-scoping library is adopted by the first account that reads it")
    func legacyFileIsMigrated() async throws {
        let directory = temporaryDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        // What the previous version of the app would have left behind.
        let legacy = try JSONEncoder().encode([material(id: "old-1", title: "Imported before the update")])
        try legacy.write(to: directory.appendingPathComponent("materials.json"), options: .atomic)

        let store = FileMaterialStore(directory: directory, ownerId: { "student-a" })
        let titles = try await store.all().map(\.title)
        #expect(titles == ["Imported before the update"])

        // Moved, not copied: a second account must not inherit it too.
        #expect(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("materials.json").path))
        let other = FileMaterialStore(directory: directory, ownerId: { "student-b" })
        #expect(try await other.all().isEmpty)
    }
}
