//
//  InMemoryMediaStorageService.swift
//  StudyForge
//
//  The media store a preview, a test and a `-seedDemo` launch use instead of the network.
//
//  WHY THIS IS NOT A MOCK IN THE TEST TARGET
//  ----------------------------------------
//  Because the app itself needs it. `AppContainer`'s default for `media` is this type, so a
//  preview of the import screen uploads into memory and touches no network, exactly as
//  `InMemoryMaterialStore` is the default for `materials`. A test target that had to bring its
//  own double would mean two behaviours to keep in step, and the preview would drift.
//
//  It also records what it was asked to store, which is the property the import screen's tests
//  assert on: *did the tap actually hand the bytes over, with the right kind and the right
//  name*, a question the real adapter cannot answer without a network.
//

import Foundation
import Synchronization

/// A `MediaStorageService` that keeps uploads in memory.
///
/// Thread-safe through a `Mutex`, because a view model may call it from a detached task while
/// the main actor reads `uploads` to render a summary. `@unchecked Sendable` is avoided on
/// purpose, all shared state lives behind the lock.
final class InMemoryMediaStorageService: MediaStorageService {

    /// One recorded upload.
    struct Upload: Sendable, Equatable {
        let fileName: String
        let kind: MediaKind
        let byteCount: Int
        let stored: StoredMedia
    }

    private struct State {
        var uploads: [Upload] = []
        var failure: MediaStorageError?
        /// The bytes of each upload, keyed by the path that was returned for it, so `fetch` can give
        /// back exactly what a caller stored. Without this the double could only ever be WRITTEN to,
        /// and every read path would need its own fake.
        var contents: [String: Data] = [:]
    }

    private let state = Mutex(State())

    /// Whether this double claims to be configured. Configurable so a test can exercise the
    /// "no cloud configured" branch of any caller without touching the environment.
    let isConfigured: Bool

    init(isConfigured: Bool = true, failure: MediaStorageError? = nil) {
        self.isConfigured = isConfigured
        state.withLock { $0.failure = failure }
    }

    /// Everything uploaded so far, in the order it was sent.
    var uploads: [Upload] { state.withLock { $0.uploads } }

    func upload(_ data: Data, fileName: String, kind: MediaKind) async throws -> StoredMedia {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        guard isConfigured else { throw MediaStorageError.notConfigured }
        guard data.count <= MediaUploadLimits.maxBytes else {
            throw MediaStorageError.fileTooLarge(bytes: data.count, limit: MediaUploadLimits.maxBytes)
        }

        let stored = StoredMedia(
            // `.invalid` is reserved by RFC 2606, so a URL recorded by a test can never be
            // mistaken for, or accidentally resolve to, a real host.
            path: "studyforge/memory/\(UUID().uuidString.lowercased())",
            url: URL(string: "https://media.example.invalid/\(fileName)")!,
            byteCount: data.count
        )
        state.withLock {
            $0.uploads.append(
                Upload(fileName: fileName, kind: kind, byteCount: data.count, stored: stored)
            )
            $0.contents[stored.path] = data
        }
        return stored
    }

    /// Reads back exactly what was uploaded to this path.
    ///
    /// Throws `rejected(status: 404)` for an unknown path, which is the same shape the provider
    /// gives — so a caller written against this double handles the real miss correctly instead of
    /// discovering it only in production.
    func fetch(_ storedPath: String, kind: MediaKind) async throws -> Data {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        guard isConfigured else { throw MediaStorageError.notConfigured }

        guard let data = state.withLock({ $0.contents[storedPath] }) else {
            throw MediaStorageError.rejected(status: 404, providerMessage: "no such object")
        }
        return data
    }
}
