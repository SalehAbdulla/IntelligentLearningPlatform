//
//  MaterialCoverTests.swift
//  StudyForgeTests
//
//  F02 C08 — covers: one small JPEG per material, per account, thrown away with the account.
//
//  The store is tested for the two things that could leak or lie: a second account must not see the
//  first one's covers, and "remove offline copies" must remove these as well as the library file. The
//  renderer is tested for producing a real JPEG from real PDF and image bytes, because a cover that is
//  silently nil is the failure nobody notices until the library looks empty.
//

import Foundation
import PDFKit
import Testing
import UIKit
@testable import StudyForge

@Suite("Material covers")
struct MaterialCoverTests {

    private final class CurrentUser: @unchecked Sendable {
        var id: String?
        init(_ id: String?) { self.id = id }
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("studyforge-cover-tests-\(UUID().uuidString)", isDirectory: true)
    }

    /// A one-page PDF with a black square on it, so the rendered cover is not a blank white image.
    private func samplePDF() -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 280)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        return renderer.pdfData { context in
            context.beginPage()
            UIColor.black.setFill()
            context.fill(CGRect(x: 40, y: 40, width: 120, height: 120))
        }
    }

    private func sampleImage() -> Data {
        let size = CGSize(width: 400, height: 300)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }.jpegData(compressionQuality: 0.9)!
    }

    // MARK: Store

    @Test("A saved cover comes back, and a missing one is nil rather than an error")
    func roundTrip() async {
        let store = FileMaterialCoverStore(directory: temporaryDirectory(), ownerId: { "student-a" })
        #expect(await store.cover(id: "m1") == nil)

        await store.saveCover(Data([0xFF, 0xD8, 0xFF]), id: "m1")
        #expect(await store.cover(id: "m1") == Data([0xFF, 0xD8, 0xFF]))
    }

    @Test("Two accounts do not see each other's covers")
    func perAccount() async {
        let directory = temporaryDirectory()
        let user = CurrentUser("student-a")
        let store = FileMaterialCoverStore(directory: directory, ownerId: { user.id })

        await store.saveCover(Data([1]), id: "m1")
        #expect(await store.cover(id: "m1") != nil)

        user.id = "student-b"
        // Same material id, different account: B has no cover, and must not read A's.
        #expect(await store.cover(id: "m1") == nil)

        user.id = "student-a"
        #expect(await store.cover(id: "m1") == Data([1]))
    }

    @Test("Removing copies removes the covers too")
    func clearingRemovesCovers() async throws {
        let directory = temporaryDirectory()
        let user = CurrentUser("student-a")
        let store = FileMaterialCoverStore(directory: directory, ownerId: { user.id })
        await store.saveCover(Data([1]), id: "m1")

        // M14's choice clears every local store, not just the library file — a library-only clear
        // would leave a previous student's page images on a shared device.
        let composite = CompositeOfflineClearing(clearers: [store])
        try await composite.clearCurrentAccountCopies()

        #expect(await store.cover(id: "m1") == nil)
    }

    // MARK: Renderer

    @Test("A PDF's first page renders as a real JPEG")
    func rendersPDFCover() throws {
        let cover = try #require(MaterialCoverRenderer.cover(fromPDF: samplePDF()))
        let image = try #require(UIImage(data: cover))

        // The long edge is the render size, so a row can draw it sharply at 44 pt.
        #expect(max(image.size.width, image.size.height) == MaterialCoverRenderer.renderSize)
    }

    @Test("An image renders as a JPEG at the same long edge")
    func rendersImageCover() throws {
        let cover = try #require(MaterialCoverRenderer.cover(fromImage: sampleImage()))
        let image = try #require(UIImage(data: cover))
        #expect(max(image.size.width, image.size.height) == MaterialCoverRenderer.renderSize)
    }

    @Test("Unreadable bytes produce no cover, rather than crashing")
    func garbageProducesNoCover() {
        #expect(MaterialCoverRenderer.cover(fromPDF: Data("not a pdf".utf8)) == nil)
        #expect(MaterialCoverRenderer.cover(fromImage: Data("not an image".utf8)) == nil)
    }
}
