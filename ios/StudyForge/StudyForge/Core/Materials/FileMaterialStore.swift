//
//  FileMaterialStore.swift
//  StudyForge
//
//  The on-device store: one JSON file in Application Support.
//
//  WHY A FILE AND NOT FIRESTORE
//  ---------------------------
//  D24 (docs/09): materials stay local. A PDF's text does not need to leave the device to be
//  useful, because the model that reads it runs here — so the durable home for a library is the
//  device. This is also what makes the library work in aeroplane mode, which is the brief's own
//  requirement rather than a nicety.
//
//  `actor`, for two reasons: it owns mutable state (the loaded library), and file IO must not run
//  on the main actor.
//
//  ONE FILE PER ACCOUNT
//  --------------------
//  The library used to be a single `materials.json`, which meant a second student signing in on the
//  same device inherited the first one's PDFs — their material list, their extracted text, their
//  titles. On a shared device (a lab machine, a family iPad) that is a privacy failure, not a
//  cosmetic one, and it is why F01's "keep offline copies?" question could not be answered honestly:
//  there was nothing per-account to keep or clear.
//
//  So the file is named for its owner. The owner is resolved **per call** rather than at
//  construction, because the store outlives a sign-out: the same instance serves whoever is signed
//  in now. Signed out there is no owner, and the anonymous shelf is what an un-signed-in launch sees.
//

import Foundation

actor FileMaterialStore: MaterialStore {

    private let directory: URL

    /// Resolves the current account's id. A closure rather than a value: sign-out and sign-in happen
    /// while this instance is alive, and a captured uid would go stale on the first switch.
    private let ownerId: @Sendable () -> String?

    /// Files already read, keyed by owner. Absence means "not read yet", so each account's file is
    /// touched at most once per launch — and switching accounts does not reuse the other one's cache.
    private var caches: [String: [Material]] = [:]

    /// - Parameters:
    ///   - directory: where to keep the files. Injected so a test can point at a temporary
    ///     directory rather than the real Application Support folder.
    ///   - ownerId: which account's shelf to use. Defaults to `nil`, which is the anonymous shelf —
    ///     the behaviour a store used without a session has always had.
    init(directory: URL? = nil, ownerId: @escaping @Sendable () -> String? = { nil }) {
        self.directory = directory ?? Self.defaultDirectory
        self.ownerId = ownerId
    }

    // MARK: MaterialStore

    func all() async throws -> [Material] {
        // Newest first: the library is read most-recently-imported first, and the sort lives
        // here rather than in each screen so every caller agrees.
        try load().sorted { $0.createdAt > $1.createdAt }
    }

    func material(id: String) async throws -> Material? {
        try load().first { $0.id == id }
    }

    func add(_ material: Material) async throws {
        var library = try load()
        if let index = library.firstIndex(where: { $0.id == material.id }) {
            library[index] = material
        } else {
            library.append(material)
        }
        try persist(library)
    }

    func delete(id: String) async throws {
        var library = try load()
        library.removeAll { $0.id == id }
        try persist(library)
    }

    /// Deletes the signed-in account's shelf and nothing else.
    ///
    /// This is the operation F01's "keep offline copies?" choice needs: clearing has to mean *this
    /// account's copies*. Before the file was per-owner, there was no such thing to offer.
    func deleteEverythingForCurrentOwner() async throws {
        let owner = currentOwner()
        let url = fileURL(for: owner)
        caches[owner] = []
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw MaterialError.storageFailed
        }
    }

    // MARK: Storage

    /// The account the current call belongs to.
    ///
    /// Signed out is the anonymous shelf rather than an error: the library is unreachable without a
    /// session, so this is a state only a stray background caller can observe, and throwing there
    /// would be noise in a log rather than something a student could act on.
    private func currentOwner() -> String {
        guard let id = ownerId(), !id.isEmpty else { return "anonymous" }
        return id
    }

    private func fileURL(for owner: String) -> URL {
        // A Firebase uid is alphanumeric, but this becomes a filename: anything else turns into a
        // dash, so no id can ever name a path outside the directory.
        let safe = String(owner.map { $0.isLetter || $0.isNumber ? $0 : "-" })
        return directory.appendingPathComponent("materials-\(safe).json")
    }

    /// The pre-scoping file.
    private var legacyURL: URL { directory.appendingPathComponent("materials.json") }

    /// The old single file belonged to exactly one account, so it is handed to the first owner that
    /// touches the store and then disappears. The alternative — ignoring it — abandons a student's
    /// entire library on upgrade.
    private func migrateLegacyFileIfNeeded(to url: URL) throws {
        let manager = FileManager.default
        guard manager.fileExists(atPath: legacyURL.path),
              !manager.fileExists(atPath: url.path) else { return }
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            try manager.moveItem(at: legacyURL, to: url)
        } catch {
            throw MaterialError.storageFailed
        }
    }

    private func load() throws -> [Material] {
        let owner = currentOwner()
        if let cache = caches[owner] { return cache }

        let url = fileURL(for: owner)
        try migrateLegacyFileIfNeeded(to: url)

        // No file is not a failure: it is a student who has not imported anything yet.
        guard FileManager.default.fileExists(atPath: url.path) else {
            caches[owner] = []
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([Material].self, from: data)
            caches[owner] = decoded
            return decoded
        } catch {
            throw MaterialError.storageFailed
        }
    }

    private func persist(_ library: [Material]) throws {
        let owner = currentOwner()
        let url = fileURL(for: owner)
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(library)
            // `.atomic`: an interrupted write must not leave a half-written library behind,
            // which is the failure this file exists to avoid.
            try data.write(to: url, options: .atomic)
            caches[owner] = library
        } catch {
            throw MaterialError.storageFailed
        }
    }

    /// Application Support, with a fallback.
    ///
    /// The fallback is defensive rather than expected: the directory is always present on iOS,
    /// but a `[0]` on an empty array is a crash, and a store that cannot be constructed is worse
    /// than one in an odd place.
    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
