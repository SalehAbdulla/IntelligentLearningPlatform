//
//  ImportMaterialTests.swift
//  StudyForgeTests
//
//  Tests for the import path: a source in, a library item out.
//
//  The two that matter are `pastedTextIsCleanedAndDeDuplicated` — the tags a student types are
//  messy, and a library full of "Databases" and "databases" is a library nobody can filter — and
//  `aChosenPDFKeepsItsFileNameAsTheTitle`, because making someone name a file that already has a
//  name is how an import screen becomes a chore.
//

import Foundation
import Testing
@testable import StudyForge

/// A stand-in extractor, so the PDF path can be tested without a real file.
private struct StubExtractor: TextExtractor {
    func extractText(fromPDFAt url: URL) async throws -> ExtractedText {
        ExtractedText(text: "extracted body", pageCount: 12)
    }
}

private struct FailingExtractor: TextExtractor {
    let error: MaterialError
    func extractText(fromPDFAt url: URL) async throws -> ExtractedText {
        throw error
    }
}

@Suite("Import material")
@MainActor
struct ImportMaterialTests {

    private func model(
        store: InMemoryMaterialStore = InMemoryMaterialStore(),
        media: InMemoryMediaStorageService = InMemoryMediaStorageService()
    ) -> ImportMaterialViewModel {
        ImportMaterialViewModel(store: store, media: media)
    }

    // MARK: Pasted text

    @Test("Pasted text becomes a material, trimmed, with its tags tidied")
    func pastedTextIsCleanedAndDeDuplicated() async {
        let store = InMemoryMaterialStore()
        let viewModel = model(store: store)
        viewModel.title = "  Lecture 4  "
        viewModel.pastedText = "  Normalisation removes redundancy.  "
        viewModel.tagsText = "databases, , Databases , normalisation"

        await viewModel.importPastedText()

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(all?.count == 1)
        #expect(all?.first?.title == "Lecture 4")
        #expect(all?.first?.text == "Normalisation removes redundancy.")
        #expect(all?.first?.source == .text)
        // Blanks dropped, de-duplicated case-insensitively, the student's own spelling kept.
        #expect(all?.first?.tags == ["databases", "normalisation"])
    }

    @Test("A blank title or a blank body is refused, and nothing is written")
    func blanksAreRefused() async {
        let store = InMemoryMaterialStore()
        let viewModel = model(store: store)

        await viewModel.importPastedText()

        #expect(viewModel.titleError == L10n.importErrorName.string)
        #expect(viewModel.textError == L10n.importErrorText.string)
        #expect(viewModel.didImport == false)
        let all = try? await store.all()
        #expect(all?.isEmpty == true)
    }

    /// C06's "Generate now" needs the material itself, not just its title — so the view model
    /// keeps the one it just wrote. Without this the success state could only show `Done`.
    @Test("The imported material is carried for the success state's Generate now")
    func importedMaterialIsCarried() async {
        let store = InMemoryMaterialStore()
        let viewModel = model(store: store)
        viewModel.title = "Lecture 4"
        viewModel.pastedText = "Normalisation removes redundancy."

        await viewModel.importPastedText()

        let stored = try? await store.all()
        #expect(viewModel.importedMaterial != nil)
        #expect(viewModel.importedMaterial?.id == stored?.first?.id)
        #expect(viewModel.importedMaterial?.title == "Lecture 4")
    }

    // MARK: A chosen PDF

    @Test("A chosen PDF is extracted, and its file name becomes the title")
    func aChosenPDFKeepsItsFileNameAsTheTitle() async {
        let store = InMemoryMaterialStore()
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: InMemoryMediaStorageService(),
            extractor: StubExtractor()
        )

        await viewModel.importPDF(at: URL(fileURLWithPath: "/tmp/Lecture 7 - Indexing.pdf"))

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(all?.first?.title == "Lecture 7 - Indexing")
        #expect(all?.first?.source == .pdf)
        #expect(all?.first?.text == "extracted body")
        #expect(all?.first?.pageCount == 12)
    }

    @Test("A typed title beats the file name")
    func aTypedTitleBeatsTheFileName() async {
        let store = InMemoryMaterialStore()
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: InMemoryMediaStorageService(),
            extractor: StubExtractor()
        )
        viewModel.title = "Indexing (week 7)"

        await viewModel.importPDF(at: URL(fileURLWithPath: "/tmp/lecture7.pdf"))

        let all = try? await store.all()
        #expect(all?.first?.title == "Indexing (week 7)")
    }

    @Test("A file that cannot be read is reported, and nothing is written")
    func anUnreadableFileIsReported() async {
        let store = InMemoryMaterialStore()
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: InMemoryMediaStorageService(),
            extractor: FailingExtractor(error: .noTextFound)
        )

        await viewModel.importPDF(at: URL(fileURLWithPath: "/tmp/blank-scan.pdf"))

        #expect(viewModel.error == MaterialError.noTextFound.asAppError)
        #expect(viewModel.didImport == false)
        let all = try? await store.all()
        #expect(all?.isEmpty == true)
    }

    @Test("A store that refuses the write is reported rather than swallowed")
    func aStoreFailureIsReported() async {
        let store = InMemoryMaterialStore()
        await store.forceFailure(.storageFailed)
        let viewModel = model(store: store)
        viewModel.title = "Lecture 4"
        viewModel.pastedText = "body"

        await viewModel.importPastedText()

        #expect(viewModel.error == AppError.server(reference: "material-store-failed"))
        #expect(viewModel.didImport == false)
    }

    // MARK: Duplicates

    @Test("The same text twice asks, and Replace swaps the copy")
    func duplicatePromptsAndReplaceSwaps() async {
        let store = InMemoryMaterialStore()
        let first = model(store: store)
        first.title = "Lecture 4"
        first.pastedText = "Normalisation removes redundancy."
        await first.importPastedText()
        #expect(first.didImport)

        // The same body under a new title is still a duplicate of what is already in the library.
        let second = model(store: store)
        second.title = "Lecture 4 (updated)"
        second.pastedText = "Normalisation removes redundancy."
        await second.importPastedText()

        #expect(second.isResolvingDuplicate, "a duplicate must prompt, not silently add a copy")
        #expect(second.didImport == false)

        await second.replaceDuplicate()

        let all = try? await store.all()
        #expect(second.didImport)
        #expect(all?.count == 1)
        #expect(all?.first?.title == "Lecture 4 (updated)")
    }

    @Test("Keep both adds the second copy alongside")
    func duplicateKeepBothKeepsTwo() async {
        let store = InMemoryMaterialStore()
        let first = model(store: store)
        first.title = "A"
        first.pastedText = "same body"
        await first.importPastedText()

        let second = model(store: store)
        second.title = "B"
        second.pastedText = "same body"
        await second.importPastedText()
        #expect(second.isResolvingDuplicate)
        await second.keepBoth()

        let all = try? await store.all()
        #expect(second.didImport)
        #expect(all?.count == 2)
        // The carried material is the one the student just kept, not the copy it duplicated.
        #expect(second.importedMaterial?.title == "B")
    }

    @Test("Cancelling the prompt imports nothing and changes nothing")
    func duplicateCancelChangesNothing() async {
        let store = InMemoryMaterialStore()
        let first = model(store: store)
        first.title = "A"
        first.pastedText = "same body"
        await first.importPastedText()

        let second = model(store: store)
        second.title = "B"
        second.pastedText = "same body"
        await second.importPastedText()
        second.cancelDuplicate()

        let all = try? await store.all()
        #expect(second.isResolvingDuplicate == false)
        #expect(second.didImport == false)
        #expect(all?.count == 1)
    }

    // MARK: Copy

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = model()

        #expect(viewModel.sheetTitle == L10n.importTitle.string)
        #expect(viewModel.pasteTextTitle == L10n.importSourceTextTitle.string)
        #expect(viewModel.pasteTextDetail == L10n.importSourceTextDetail.string)
        #expect(viewModel.choosePdfTitle == L10n.importSourcePdfTitle.string)
        #expect(viewModel.choosePdfDetail == L10n.importSourcePdfDetail.string)
        #expect(viewModel.nameLabel == L10n.importNameLabel.string)
        #expect(viewModel.namePlaceholder == L10n.importNamePlaceholder.string)
        #expect(viewModel.textLabel == L10n.importTextLabel.string)
        #expect(viewModel.textHint == L10n.importTextHint.string)
        #expect(viewModel.tagsLabel == L10n.importTagsLabel.string)
        #expect(viewModel.tagsHint == L10n.importTagsHint.string)
        #expect(viewModel.submitTitle == L10n.importSubmit.string)
        #expect(viewModel.submittingTitle == L10n.importSubmitting.string)
    }

    // MARK: The cloud copy (D29)

    /// A real file on disk, because the upload path checks the size and then reads the bytes.
    private func temporaryFile(named name: String, bytes: Int) throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("studyforge-import-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(name)
        try Data(repeating: 0x41, count: bytes).write(to: url)
        return url
    }

    @Test("A PDF that uploads carries the provider's path, and the upload is recorded")
    func aSuccessfulUploadRecordsTheStoragePath() async throws {
        let store = InMemoryMaterialStore()
        let media = InMemoryMediaStorageService()
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: media,
            extractor: StubExtractor()
        )
        let file = try temporaryFile(named: "Lecture 7.pdf", bytes: 64)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

        await viewModel.importPDF(at: file)

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(all?.first?.storagePath != nil)
        #expect(all?.first?.isInCloud == true)
        #expect(media.uploads.count == 1)
        #expect(media.uploads.first?.fileName == "Lecture 7.pdf")
        #expect(media.uploads.first?.kind == .document)
        #expect(media.uploads.first?.byteCount == 64)
        #expect(all?.first?.storagePath == media.uploads.first?.stored.path)
    }

    @Test("With no cloud configured the import still lands, marked as local only")
    func anUnconfiguredCloudStillImports() async throws {
        let store = InMemoryMaterialStore()
        let media = InMemoryMediaStorageService(isConfigured: false)
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: media,
            extractor: StubExtractor()
        )
        let file = try temporaryFile(named: "notes.pdf", bytes: 32)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

        await viewModel.importPDF(at: file)

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(viewModel.error == nil)
        #expect(all?.count == 1)
        #expect(all?.first?.storagePath == nil)
        #expect(all?.first?.isInCloud == false)
        #expect(media.uploads.isEmpty)
    }

    @Test("An upload that fails never fails the import, which is the point of D29")
    func aFailedUploadStillImports() async throws {
        let store = InMemoryMaterialStore()
        let media = InMemoryMediaStorageService(
            failure: .rejected(status: 500, providerMessage: nil)
        )
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: media,
            extractor: StubExtractor()
        )
        let file = try temporaryFile(named: "lecture.pdf", bytes: 16)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

        await viewModel.importPDF(at: file)

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(viewModel.error == nil)
        #expect(all?.first?.storagePath == nil)
        #expect(all?.first?.text == "extracted body")
    }

    @Test("A file over the upload limit is not read and not sent")
    func anOversizedFileSkipsTheUpload() async throws {
        let store = InMemoryMaterialStore()
        let media = InMemoryMediaStorageService()
        let viewModel = ImportMaterialViewModel(
            store: store,
            media: media,
            extractor: StubExtractor()
        )
        let file = try temporaryFile(named: "huge.pdf", bytes: MediaUploadLimits.maxBytes + 1)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }

        await viewModel.importPDF(at: file)

        let all = try? await store.all()
        #expect(viewModel.didImport)
        #expect(all?.first?.storagePath == nil)
        #expect(media.uploads.isEmpty)
    }
}
