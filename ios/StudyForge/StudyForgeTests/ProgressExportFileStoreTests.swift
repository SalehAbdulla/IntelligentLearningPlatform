//
//  ProgressExportFileStoreTests.swift
//  StudyForgeTests
//
//  F07 G13 — the lifetime of the exported PDF: unique naming, refcounted ownership, in-flight
//  protection and the sweep of last resort.
//
//  HOW TO RUN THESE (the reproducible path)
//  ----------------------------------------
//      xcodebuild test -scheme StudyForge \
//        -only-testing:StudyForgeTests/ProgressExportFileStoreTests
//
//  WHAT WAS ALREADY EXECUTED, AND WHERE
//  -----------------------------------
//  `Core/Progress/ProgressExportFileStore.swift` is Foundation-only, so the same arithmetic runs on
//  Windows. It was compiled from the repository file with a throwaway harness (42 assertions covering
//  this suite and `ProgressAddToPlanTests`, 0 failures) before this file existed. The harness is not
//  committed — `tools/` is outside the progress lane — so this suite is the reproducible form of those
//  assertions, written to pass or fail identically on macOS.
//
//  The UIKit drawing is NOT covered: `UIGraphicsPDFRenderer` needs a device. Nothing here claims a
//  rendered page, only the file that a successful render would produce.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Export file store")
struct ProgressExportFileStoreTests {

    /// A directory this test owns, so no assertion can depend on what else is in `/tmp`.
    private func makeStore() throws -> (ProgressExportFileStore, URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("progress-export-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return (ProgressExportFileStore(directory: root), root)
    }

    private func payload(_ text: String) -> Data { Data(text.utf8) }

    @Test("a .pdf stem is not double-suffixed and a blank nonce adds no hyphen")
    func naming() {
        #expect(ProgressExportFileStore.uniqueName(stem: "progress-a.pdf", nonce: "X1") == "progress-a-X1.pdf")
        #expect(ProgressExportFileStore.uniqueName(stem: "progress-a", nonce: "X1") == "progress-a-X1.pdf")
        #expect(ProgressExportFileStore.uniqueName(stem: "progress-a.pdf", nonce: "  ") == "progress-a.pdf")
    }

    @Test("releasing the only hold deletes the file immediately, and a double release is a no-op")
    func releaseDeletesAtOnce() throws {
        let (store, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let token = try store.write(payload("report"), stem: "progress-window", nonce: "AAAA1111")
        #expect(FileManager.default.fileExists(atPath: token.url.path))
        #expect(store.inFlightCount == 1)

        store.endShare(token)
        #expect(!FileManager.default.fileExists(atPath: token.url.path))
        #expect(store.inFlightCount == 0)

        // Teardown must not fail because the file already went: a cancelled share is the same event.
        store.endShare(token)
        #expect(store.inFlightCount == 0)
    }

    @Test("a file is deleted only when its LAST holder lets go")
    func refcountHoldsTheFile() throws {
        let (store, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let first = try store.write(payload("shared"), stem: "progress-shared", nonce: "BBBB2222")
        let second = try #require(store.retain(url: first.url))
        #expect(store.inFlightCount == 2)

        store.endShare(first)
        #expect(FileManager.default.fileExists(atPath: first.url.path), "still held by the second token")

        store.endShare(second)
        #expect(!FileManager.default.fileExists(atPath: first.url.path))
        #expect(store.retain(url: root.appendingPathComponent("progress-other.pdf")) == nil)
    }

    @Test("an in-flight file is never pruned, however old it looks")
    func inFlightBeatsAge() throws {
        let (store, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let token = try store.write(payload("held"), stem: "progress-held", nonce: "CCCC3333")
        try FileManager.default.setAttributes(
            [.modificationDate: Date(timeIntervalSinceNow: -86_400)],
            ofItemAtPath: token.url.path
        )

        #expect(store.prune(olderThan: 3_600).isEmpty)
        #expect(FileManager.default.fileExists(atPath: token.url.path))
    }

    @Test("writing to a name that is in flight is refused and the shared bytes survive")
    func liveNameIsNotClobbered() throws {
        let (store, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let token = try store.write(payload("original"), stem: "progress-fixed", nonce: "DDDD4444")
        #expect(throws: ProgressExportFileError.nameInUse("progress-fixed-DDDD4444.pdf")) {
            _ = try store.write(payload("truncating"), stem: "progress-fixed", nonce: "DDDD4444")
        }
        #expect(try String(contentsOf: token.url, encoding: .utf8) == "original")
        #expect(store.inFlightCount == 1)
    }

    @Test("the sweep removes old unheld exports and touches nothing it does not own")
    func pruneIsScoped() throws {
        let (store, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let old = root.appendingPathComponent("progress-orphan-EEEE5555.pdf")
        try payload("orphan").write(to: old)
        let foreign = root.appendingPathComponent("other-feature-1.pdf")
        try payload("foreign").write(to: foreign)
        let ancient = Date(timeIntervalSinceNow: -86_400)
        for url in [old, foreign] {
            try FileManager.default.setAttributes([.modificationDate: ancient], ofItemAtPath: url.path)
        }

        #expect(store.prune(olderThan: 3_600) == [old])
        #expect(!FileManager.default.fileExists(atPath: old.path))
        #expect(FileManager.default.fileExists(atPath: foreign.path))
        #expect(store.prune(olderThan: 3_600).isEmpty)
    }

    @Test("a failed write throws, registers nothing and leaves no partial file")
    func failureLeavesNoState() throws {
        let (_, root) = try makeStore()
        defer { try? FileManager.default.removeItem(at: root) }

        let missing = root.appendingPathComponent("does-not-exist")
        let broken = ProgressExportFileStore(directory: missing)
        #expect(throws: (any Error).self) {
            _ = try broken.write(payload("x"), stem: "progress-x", nonce: "FFFF6666")
        }
        #expect(broken.inFlightCount == 0)
        #expect(!FileManager.default.fileExists(
            atPath: missing.appendingPathComponent("progress-x-FFFF6666.pdf").path
        ))
    }
}
