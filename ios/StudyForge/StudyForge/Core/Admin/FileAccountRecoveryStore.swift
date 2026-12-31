//
//  FileAccountRecoveryStore.swift
//  StudyForge
//
//  F12 (K02) — the on-device store for recovery requests: one JSON file in Application Support.
//
//  WHY A FILE. A recovery request is the admin's own working record, made on this device, and it
//  holds personal data (a name and an address). Keeping it local means the console is demonstrable
//  with no project configured and nothing leaves the device until a backend owns the workflow. The
//  protocol is the seam that real store swaps in behind.
//

import Foundation

actor FileAccountRecoveryStore: AccountRecoveryStore {

    private let fileURL: URL

    /// Read once per launch, like the other file stores.
    private var cache: [RecoveryCase]?

    init(directory: URL? = nil) {
        let base = directory ?? Self.defaultDirectory
        self.fileURL = base.appendingPathComponent("recovery-cases.json")
    }

    // MARK: AccountRecoveryStore

    func cases() async throws -> [RecoveryCase] {
        try load().sorted { $0.openedAt > $1.openedAt }
    }

    func save(_ recoveryCase: RecoveryCase) async throws {
        var stored = try load()
        if let index = stored.firstIndex(where: { $0.id == recoveryCase.id }) {
            stored[index] = recoveryCase
        } else {
            stored.append(recoveryCase)
        }
        try persist(stored)
    }

    // MARK: Storage

    private func load() throws -> [RecoveryCase] {
        if let cache { return cache }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cache = []
            return []
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode([RecoveryCase].self, from: data)
            cache = decoded
            return decoded
        } catch {
            throw AdminError.storageFailed
        }
    }

    private func persist(_ cases: [RecoveryCase]) throws {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(cases)
            try data.write(to: fileURL, options: .atomic)
            cache = cases
        } catch {
            throw AdminError.storageFailed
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
