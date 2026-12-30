//
//  FileTutorRequestStore.swift
//  StudyForge
//
//  The on-device store for tutor requests: one JSON file in Application Support.
//
//  WHY A FILE AND NOT FIRESTORE
//  ----------------------------
//  There is no tutor inbox to write to yet. Until there is, the file is the whole store, and the
//  student can see and delete their own requests offline. When tutor accounts exist, a backend
//  implementation of `TutorRequestStore` swaps in behind the protocol, and this file's contents
//  become the thing that gets uploaded — never the other way round, so nothing already written is
//  lost when the backend appears.
//

import Foundation

actor FileTutorRequestStore: TutorRequestStore {

    private let fileURL: URL

    /// The requests once read. `nil` until then, so the file is touched at most once per launch.
    private var cache: [TutorRequest]?

    /// - Parameter directory: where to keep the file. Injected so a test can point at a temporary
    ///   directory rather than the real Application Support folder.
    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("tutor-requests.json")
    }

    // MARK: TutorRequestStore

    func all() async throws -> [TutorRequest] {
        try load().sorted { $0.createdAt > $1.createdAt }
    }

    func requests(for subject: String) async throws -> [TutorRequest] {
        try load()
            .filter { $0.subject == subject }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func request(id: String) async throws -> TutorRequest? {
        try load().first { $0.id == id }
    }

    func add(_ request: TutorRequest) async throws {
        var requests = try load()
        if let index = requests.firstIndex(where: { $0.id == request.id }) {
            requests[index] = request
        } else {
            requests.append(request)
        }
        try persist(requests)
    }

    func delete(id: String) async throws {
        var requests = try load()
        requests.removeAll { $0.id == id }
        try persist(requests)
    }

    // MARK: Storage

    private func load() throws -> [TutorRequest] {
        if let cache { return cache }

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode([TutorRequest].self, from: data)
            cache = decoded
            return decoded
        } catch {
            throw TutorRequestError.storageFailed
        }
    }

    private func persist(_ requests: [TutorRequest]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(requests)
            try data.write(to: fileURL, options: .atomic)
            cache = requests
        } catch {
            throw TutorRequestError.storageFailed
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
