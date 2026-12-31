//
//  TutorRequestStoreTests.swift
//  StudyForgeTests
//
//  Tests for the student-side tutor requests: the form's rules (a question needs words, a booking
//  needs a future date) and the two stores behind them (newest-first order, subject filter, save
//  and load, delete). Nothing here can assert delivery, because nothing in the feature claims it.
//

import Foundation
import Testing
@testable import StudyForge

// MARK: - Validation

@Suite("Tutor request validation")
struct TutorRequestValidationTests {

    /// One fixed instant for every rule, so a boundary test cannot depend on how long the test run
    /// has taken.
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("A question needs words")
    func questionRequiresMessage() {
        #expect(
            TutorRequest.validationError(
                kind: .question,
                message: "  \n\t",
                preferredDate: nil,
                now: now
            ) == .messageRequired
        )
    }

    @Test("A question at the character ceiling is accepted")
    func questionAtTheLimitIsAccepted() {
        let message = String(repeating: "a", count: TutorRequest.maxMessageLength)

        #expect(
            TutorRequest.validationError(
                kind: .question,
                message: message,
                preferredDate: nil,
                now: now
            ) == nil
        )
    }

    @Test("A message over the ceiling is refused for either kind")
    func messageOverTheLimitIsRefused() {
        let message = String(repeating: "a", count: TutorRequest.maxMessageLength + 1)

        #expect(
            TutorRequest.validationError(
                kind: .question,
                message: message,
                preferredDate: nil,
                now: now
            ) == .messageTooLong
        )
        #expect(
            TutorRequest.validationError(
                kind: .session,
                message: message,
                preferredDate: now.addingTimeInterval(3_600),
                now: now
            ) == .messageTooLong
        )
    }

    @Test("A booking with no date is refused")
    func sessionRequiresDate() {
        #expect(
            TutorRequest.validationError(
                kind: .session,
                message: "",
                preferredDate: nil,
                now: now
            ) == .dateRequired
        )
    }

    @Test("A booking in the past is rejected")
    func pastDateIsRejected() {
        #expect(
            TutorRequest.validationError(
                kind: .session,
                message: "",
                preferredDate: now.addingTimeInterval(-60),
                now: now
            ) == .dateInPast
        )
    }

    @Test("A booking at the current moment is rejected too")
    func dateAtNowIsRejected() {
        #expect(
            TutorRequest.validationError(
                kind: .session,
                message: "",
                preferredDate: now,
                now: now
            ) == .dateInPast
        )
    }

    @Test("A booking in the future is accepted with no note at all")
    func futureDateIsAccepted() {
        #expect(
            TutorRequest.validationError(
                kind: .session,
                message: "",
                preferredDate: now.addingTimeInterval(3_600),
                now: now
            ) == nil
        )
    }

    @Test("A request round-trips through JSON")
    func codableRoundTrip() throws {
        let original = TutorRequest(
            id: "r1",
            subject: "Database systems",
            kind: .session,
            message: "Chapter 4, please.",
            preferredDate: now.addingTimeInterval(3_600),
            createdAt: now
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(TutorRequest.self, from: data)

        #expect(decoded == original)
        #expect(decoded.kind == .session)
        #expect(decoded.preferredDate != nil)
    }
}

// MARK: - Stores

@Suite("Tutor request store")
struct TutorRequestStoreTests {

    private func request(
        id: String,
        subject: String = "Database systems",
        kind: TutorRequestKind = .question,
        createdAt: Date
    ) -> TutorRequest {
        TutorRequest(
            id: id,
            subject: subject,
            kind: kind,
            message: "Why does normalisation matter?",
            preferredDate: kind == .session ? createdAt.addingTimeInterval(3_600) : nil,
            createdAt: createdAt
        )
    }

    @Test("The in-memory store returns requests newest first")
    func inMemoryOrdersNewestFirst() async throws {
        let store = InMemoryTutorRequestStore(seededWith: [
            request(id: "old", createdAt: .now.addingTimeInterval(-3_600)),
            request(id: "new", createdAt: .now),
        ])

        #expect(try await store.all().map(\.id) == ["new", "old"])
    }

    @Test("Only the chosen subject's requests are returned, newest first")
    func filtersBySubject() async throws {
        let store = InMemoryTutorRequestStore(seededWith: [
            request(id: "db-old", subject: "Database systems", createdAt: .now.addingTimeInterval(-3_600)),
            request(id: "db-new", subject: "Database systems", createdAt: .now),
            request(id: "os", subject: "Operating systems", createdAt: .now.addingTimeInterval(-60)),
        ])

        let filtered = try await store.requests(for: "Database systems")

        #expect(filtered.map(\.id) == ["db-new", "db-old"])
    }

    @Test("Saving a request makes it loadable by id")
    func savesAndLoads() async throws {
        let store = InMemoryTutorRequestStore()
        let saved = request(id: "r1", kind: .session, createdAt: .now)

        try await store.add(saved)

        #expect(try await store.request(id: "r1") == saved)
        #expect(try await store.all() == [saved])
    }

    @Test("Deleting removes only the chosen request")
    func deletesOnlyTheChosenRequest() async throws {
        let store = InMemoryTutorRequestStore(seededWith: [
            request(id: "keep", createdAt: .now),
            request(id: "remove", createdAt: .now.addingTimeInterval(-60)),
        ])

        try await store.delete(id: "remove")

        #expect(try await store.all().map(\.id) == ["keep"])
        #expect(try await store.request(id: "remove") == nil)
    }

    @Test("The file store saves, filters and deletes across instances")
    func fileStorePersists() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("tutor-request-tests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        try await FileTutorRequestStore(directory: directory)
            .add(request(id: "r1", subject: "Database systems", createdAt: .now))
        try await FileTutorRequestStore(directory: directory)
            .add(request(id: "r2", subject: "Accounting", createdAt: .now))

        // A second instance reads what the first wrote: this is "save and load" on disk, not on an
        // actor's own cache.
        let reopened = FileTutorRequestStore(directory: directory)
        #expect(try await reopened.requests(for: "Database systems").map(\.id) == ["r1"])

        try await reopened.delete(id: "r1")
        #expect(try await FileTutorRequestStore(directory: directory).all().map(\.id) == ["r2"])
    }

    @Test("The in-memory store surfaces a forced failure")
    func inMemoryFailureIsReported() async {
        let store = InMemoryTutorRequestStore()
        await store.forceFailure(.storageFailed)

        await #expect(throws: TutorRequestError.self) {
            try await store.all()
        }
    }

    @Test("Store failures map to the app's single user-facing error")
    func errorMapsToAppError() {
        let expected = AppError.server(reference: "tutor-request-store-failed")

        #expect(TutorRequestError.storageFailed.asAppError == expected)
        #expect(AppError.from(TutorRequestError.storageFailed) == expected)
    }
}
