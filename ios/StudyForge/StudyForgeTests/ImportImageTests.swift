//
//  ImportImageTests.swift
//  StudyForgeTests
//
//  C03's Photos source and C06's success state, driven through the real view model with a stub
//  OCR and no network.
//
//  Vision's accuracy is not something a unit test can assert — the seam is `ImageTextExtraction`
//  for exactly that reason. What IS asserted is the contract around it: the course the sheet was
//  opened from is carried onto the material, a readable image becomes an `.image` material, a
//  failed read produces a named error and writes nothing, and the success state reports what was
//  read.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("C03 photo import")
@MainActor
struct ImportImageTests {

    private struct StubOCR: ImageTextExtraction {
        let text: String
        func extractText(fromImageData data: Data) async throws -> String { text }
    }

    private struct FailingOCR: ImageTextExtraction {
        func extractText(fromImageData data: Data) async throws -> String {
            throw MaterialError.noTextFound
        }
    }

    private func viewModel(
        store: any MaterialStore,
        ocr: any ImageTextExtraction,
        courseId: String? = nil
    ) -> ImportMaterialViewModel {
        ImportMaterialViewModel(
            store: store,
            media: InMemoryMediaStorageService(),
            imageExtractor: ocr,
            courseId: courseId,
            courseTitle: courseId == nil ? nil : "Data Structures"
        )
    }

    @Test("A photo lands as an image material, filed into the course it was opened from")
    func filesIntoCourse() async throws {
        let store = InMemoryMaterialStore()
        let machine = viewModel(store: store, ocr: StubOCR(text: "Trees are a kind of graph."), courseId: "cs201")

        await machine.importImage(data: Data("jpeg-bytes".utf8), fileName: "scan.jpg")

        let saved = try await store.all()
        #expect(saved.count == 1)
        #expect(saved.first?.source == .image)
        #expect(saved.first?.courseId == "cs201")
        #expect(saved.first?.text == "Trees are a kind of graph.")
        #expect(machine.didImport)
    }

    @Test("The success state reports what was read")
    func successReports() async {
        let machine = viewModel(store: InMemoryMaterialStore(), ocr: StubOCR(text: "Twelve chars"))

        await machine.importImage(data: Data("jpeg-bytes".utf8), fileName: "scan.jpg")

        #expect(machine.imported?.characterCount == "Twelve chars".count)
        // Bytes that are not a real image cannot be compressed, so there is no size to report —
        // and it must be absent rather than a made-up "0 KB".
        #expect(machine.imported?.sizeSummary == nil)
    }

    @Test("The file name becomes the title when the student typed none")
    func titleFallsBackToFileName() async throws {
        let store = InMemoryMaterialStore()
        let machine = viewModel(store: store, ocr: StubOCR(text: "Some text"))

        await machine.importImage(data: Data("jpeg-bytes".utf8), fileName: "Lecture 4.png")

        #expect(try await store.all().first?.title == "Lecture 4")
    }

    @Test("An unreadable image fails with the named error and writes nothing")
    func unreadableImage() async throws {
        let store = InMemoryMaterialStore()
        let machine = viewModel(store: store, ocr: FailingOCR())

        await machine.importImage(data: Data("jpeg-bytes".utf8), fileName: "scan.jpg")

        #expect(machine.error != nil)
        #expect(machine.didImport == false)
        #expect(try await store.all().isEmpty)
    }
}
