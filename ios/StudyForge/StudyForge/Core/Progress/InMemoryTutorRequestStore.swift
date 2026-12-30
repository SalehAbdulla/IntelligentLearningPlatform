//
//  InMemoryTutorRequestStore.swift
//  StudyForge
//
//  A `TutorRequestStore` that keeps everything in memory — previews and tests.
//
//  A REAL conformance rather than a stub, mirroring `InMemoryStudyPlanStore`, so a screen driven
//  by it behaves exactly as it does against the file store: same order, same subject filter, same
//  delete semantics.
//

import Foundation

actor InMemoryTutorRequestStore: TutorRequestStore {

    private var requests: [TutorRequest]

    /// When set, every call fails with it until cleared.
    private var failure: TutorRequestError?

    init(seededWith requests: [TutorRequest] = []) {
        self.requests = requests
    }

    // MARK: TutorRequestStore

    func all() async throws -> [TutorRequest] {
        try failIfForced()
        return requests.sorted { $0.createdAt > $1.createdAt }
    }

    func requests(for subject: String) async throws -> [TutorRequest] {
        try failIfForced()
        return requests
            .filter { $0.subject == subject }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func request(id: String) async throws -> TutorRequest? {
        try failIfForced()
        return requests.first { $0.id == id }
    }

    func add(_ request: TutorRequest) async throws {
        try failIfForced()
        if let index = requests.firstIndex(where: { $0.id == request.id }) {
            requests[index] = request
        } else {
            requests.append(request)
        }
    }

    func delete(id: String) async throws {
        try failIfForced()
        requests.removeAll { $0.id == id }
    }

    // MARK: Test and preview controls

    /// Forces every call to fail with `error`. Pass `nil` to restore success.
    func forceFailure(_ error: TutorRequestError?) {
        failure = error
    }

    private func failIfForced() throws {
        if let failure { throw failure }
    }
}
