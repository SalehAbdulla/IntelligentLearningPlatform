//
//  MaterialCoverStore.swift
//  StudyForge
//
//  F02 C08 — the cover a library row shows instead of a generic PDF glyph.
//
//  WHY A COVER AND NOT THE ORIGINAL FILE
//  -------------------------------------
//  The app deliberately does not keep the uploaded file: a material is its extracted text (D24), and
//  keeping every PDF and photo as well would double the device's storage to serve one picture. So the
//  cover is a *derived* artifact — one small JPEG, rendered once at import, thrown away with the
//  account. That is why this is its own store rather than a path on `Material`: a path implies bytes
//  the app would have to keep, and it does not.
//
//  WHY PER ACCOUNT
//  ---------------
//  Same rule as the library itself (`FileMaterialStore`): a second student on a shared device must not
//  see the first one's covers, and "remove offline copies" must remove these too. Owner is resolved per
//  call, because the store outlives a sign-out.
//

import Foundation

/// Stores the small preview image shown for a material in the library.
protocol MaterialCoverStore: Sendable {

    /// The cover for one material, or `nil` when it has none (text, links, and anything imported
    /// before covers existed).
    func cover(id: String) async -> Data?

    /// Stores a cover, replacing any existing one.
    func saveCover(_ data: Data, id: String) async

    /// Removes one material's cover. Removing one that is absent is not an error.
    func deleteCover(id: String) async
}

/// The on-device cover store: one directory per account, one JPEG per material.
actor FileMaterialCoverStore: MaterialCoverStore, OfflineCopyClearing {

    private let directory: URL
    private let ownerId: @Sendable () -> String?

    /// Covers already read, keyed by **owner and material**.
    ///
    /// The owner is part of the key because this store outlives a sign-out: keyed by material id
    /// alone, a second account asking for the same id would be served the first one's cover from
    /// memory after the file was correctly refused. (The library store had the same bug; the test
    /// that catches it there catches it here.)
    private var cache: [String: Data] = [:]

    init(directory: URL? = nil, ownerId: @escaping @Sendable () -> String? = { nil }) {
        self.directory = directory ?? Self.defaultDirectory
        self.ownerId = ownerId
    }

    // MARK: MaterialCoverStore

    func cover(id: String) async -> Data? {
        let key = cacheKey(id)
        if let cached = cache[key] { return cached }
        let url = fileURL(for: id)
        // A missing file is the ordinary case — most materials have no cover — so it is `nil`, not an
        // error, and never a reason to fail a screen.
        guard let data = try? Data(contentsOf: url) else { return nil }
        cache[key] = data
        return data
    }

    func saveCover(_ data: Data, id: String) async {
        let url = fileURL(for: id)
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: url, options: .atomic)
            cache[cacheKey(id)] = data
        } catch {
            // A cover is decoration: a failure here must never fail the import that produced it, and
            // the row falls back to the type icon.
            cache[cacheKey(id)] = nil
        }
    }

    func deleteCover(id: String) async {
        cache[cacheKey(id)] = nil
        try? FileManager.default.removeItem(at: fileURL(for: id))
    }

    // MARK: OfflineCopyClearing

    /// Removes every cover belonging to the signed-in account, for M14's "remove offline copies".
    func clearCurrentAccountCopies() async throws {
        cache.removeAll()
        let folder = folderURL()
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        do {
            try FileManager.default.removeItem(at: folder)
        } catch {
            throw MaterialError.storageFailed
        }
    }

    // MARK: Paths

    private func currentOwner() -> String {
        guard let id = ownerId(), !id.isEmpty else { return "anonymous" }
        return id
    }

    /// Owner and material, together: see the note on `cache`.
    private func cacheKey(_ id: String) -> String {
        "\(currentOwner())|\(id)"
    }

    private func folderURL() -> URL {
        let safe = String(currentOwner().map { $0.isLetter || $0.isNumber ? $0 : "-" })
        return directory.appendingPathComponent("covers-\(safe)", isDirectory: true)
    }

    private func fileURL(for id: String) -> URL {
        let safe = String(id.map { $0.isLetter || $0.isNumber || $0 == "-" ? $0 : "-" })
        return folderURL().appendingPathComponent("\(safe).jpg")
    }

    private static var defaultDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
            .map { $0.appendingPathComponent("StudyForge", isDirectory: true) }
            ?? FileManager.default.temporaryDirectory
    }
}
