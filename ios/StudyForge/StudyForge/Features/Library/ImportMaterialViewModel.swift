//
//  ImportMaterialViewModel.swift
//  StudyForge
//
//  Presentation logic for the import path — C03's source choice, C05's on-device extraction,
//  C06's success and C07's error, in one sheet rather than four screens.
//
//  WHY TWO SOURCES AND NOT FIVE
//  ---------------------------
//  Paste text, and a PDF chosen from Files. docs/03 §C also draws Photos, a camera scan and a
//  pasted link: the first two need Vision and a camera session, neither of which this build has
//  wired, and a link needs a network fetch with failure modes of its own. The two here are the
//  ones that run end to end TODAY, on the device, with no new capability — and the PDF is the one
//  the sprint gate names.
//
//  WHY THE STEPS ARE ONE SHEET
//  --------------------------
//  The design splits them so each can carry its own progress and error state. With two sources
//  and sub-second extraction, four screens would be four dismissals for one action; the states the
//  design cares about (working, failed, done) are all present, they are just drawn in place.
//

import Foundation

//  WHY A DUPLICATE IS CAUGHT BEFORE IT IS WRITTEN
//  ---------------------------------------------
//  The same material imported twice is almost never wanted: it doubles the library entry, and every
//  AI feature would then generate from it twice: two summaries, two decks, two sets of cards for one
//  piece of material. So the extracted text's hash (the same `textHash` the AI cache keys on) is
//  checked against the library before the write, and the student chooses Replace or Keep both
//  (docs/02 §6, the F02 "duplicate file" edge case) rather than the app guessing on their behalf.

@MainActor
@Observable
final class ImportMaterialViewModel {

    /// What the student chose to bring in.
    enum Source: String, CaseIterable, Identifiable {
        case photo
        case pdf
        case text
        case link

        var id: String { rawValue }

        var symbolName: String {
            switch self {
            case .photo: "photo"
            case .pdf: "doc.richtext"
            case .text: "text.alignleft"
            case .link: "link"
            }
        }
    }

    /// What the import produced, for the success state (C06).
    struct Imported: Equatable, Sendable {
        /// The material's id, so C06's "Generate now" can open the generators on the material
        /// that was JUST imported rather than the library at large.
        let id: String
        let title: String
        let characterCount: Int
        /// "3.1 MB → 240 KB" for a photo; `nil` for the other sources, which have nothing to shrink.
        let sizeSummary: String?
    }

    // MARK: Bound state

    var source: Source

    var title = ""
    var pastedText = ""

    /// The pasted URL for C05. Kept separate from `pastedText` so a link is never mistaken for
    /// document text on its way into the library.
    var linkText = ""

    /// Why the pasted link was rejected, if it was.
    private(set) var linkError: String?
    var tagsText = ""

    // MARK: Derived state

    private(set) var isImporting = false
    private(set) var error: AppError?
    private(set) var titleError: String?
    private(set) var textError: String?

    /// Set once something was imported, so the sheet can close itself and the library reload.
    private(set) var didImport = false

    /// What was imported, so C06 can report it instead of dismissing with nothing said.
    private(set) var imported: Imported?

    /// The material that was just written, kept so C06's "Generate now" can hand the generators
    /// the material itself instead of re-reading the store. Set wherever `imported` is.
    private(set) var importedMaterial: Material?

    /// The course this import is filed under, when the sheet was opened from C02.
    ///
    /// Carried as a value rather than looked up again: the sheet must not depend on the profile
    /// still listing the course while it is open.
    private let courseId: String?

    /// Shown in the sheet so the student can see WHERE the material will land.
    let courseTitle: String?

    /// The library item a pending import would duplicate, when one was found. Non-`nil` means the
    /// student is being asked what to do, and the import is held until they answer.
    private(set) var duplicate: Material?

    /// The import waiting on that answer.
    private var pendingImport: Material?

    /// "3.1 MB → 240 KB" from the photo path, carried until the write lands so the success state
    /// can report it without re-running the compressor.
    private var pendingSizeSummary: String?

    var isResolvingDuplicate: Bool { duplicate != nil }

    private let store: any MaterialStore
    private let extractor: any TextExtractor

    /// OCR for the Photos source. A seam rather than a direct call, so the import path is testable
    /// without asking Vision to be right about handwriting in a unit test.
    private let imageExtractor: any ImageTextExtraction

    /// C04's downscale, injected so a test can pin the ceiling.
    private let compressor: ImageCompressor

    /// The media host the SOURCE FILE is sent to (D29). Injected rather than reached for, so a
    /// test drives the upload path with `InMemoryMediaStorageService` and no network at all.
    private let media: any MediaStorageService

    /// C08's cover images. Optional: a preview or a test without one simply has no covers, and the
    /// library falls back to the type icon.
    private let covers: (any MaterialCoverStore)?

    init(
        store: any MaterialStore,
        media: any MediaStorageService,
        extractor: any TextExtractor = PdfKitTextExtractor(),
        imageExtractor: any ImageTextExtraction = VisionImageTextExtractor(),
        compressor: ImageCompressor = ImageCompressor(),
        covers: (any MaterialCoverStore)? = nil,
        source: Source = .text,
        courseId: String? = nil,
        courseTitle: String? = nil
    ) {
        self.store = store
        self.media = media
        self.extractor = extractor
        self.imageExtractor = imageExtractor
        self.compressor = compressor
        self.covers = covers
        self.source = source
        self.courseId = courseId
        self.courseTitle = courseTitle
    }

    // MARK: Copy

    var sheetTitle: String { L10n.importTitle.string }
    var pasteTextTitle: String { L10n.importSourceTextTitle.string }
    var pasteTextDetail: String { L10n.importSourceTextDetail.string }
    var choosePdfTitle: String { L10n.importSourcePdfTitle.string }
    var choosePdfDetail: String { L10n.importSourcePdfDetail.string }
    var nameLabel: String { L10n.importNameLabel.string }
    var namePlaceholder: String { L10n.importNamePlaceholder.string }
    var textLabel: String { L10n.importTextLabel.string }
    var linkLabel: String { L10n.importLinkLabel.string }
    var linkPlaceholder: String { L10n.importLinkPlaceholder.string }
    var linkHint: String { L10n.importLinkHint.string }
    var linkSubmitTitle: String { L10n.importLinkSubmit.string }
    var pasteLinkTitle: String { L10n.importSourceLinkTitle.string }
    var pasteLinkDetail: String { L10n.importSourceLinkDetail.string }
    var textHint: String { L10n.importTextHint.string }
    var tagsLabel: String { L10n.importTagsLabel.string }
    var tagsHint: String { L10n.importTagsHint.string }
    var submitTitle: String { L10n.importSubmit.string }
    var submittingTitle: String { L10n.importSubmitting.string }
    var duplicateTitle: String { L10n.importDuplicateTitle.string }
    var duplicateReplaceTitle: String { L10n.importDuplicateReplace.string }
    var duplicateKeepBothTitle: String { L10n.importDuplicateKeepBoth.string }

    /// The prompt's message, naming the item already in the library so the student knows what it is.
    var duplicateMessage: String { L10n.importDuplicateBody.string(duplicate?.title ?? "") }

    var isSubmitEnabled: Bool { !isImporting }

    // MARK: Actions

    func importPastedText() async {
        guard !isImporting else { return }
        reset()

        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = pastedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validate(name: name, text: text) else { return }

        isImporting = true
        defer { isImporting = false }

        await addIfUnique(
            Material(
                title: name,
                courseId: courseId,
                source: .text,
                text: text,
                tags: parsedTags()
            )
        )
    }

    /// Imports a pasted link as a REFERENCE (C05).
    ///
    /// WHY THE PAGE IS NOT FETCHED
    ///   Fetching it would turn someone else's HTML — adverts, cookie banners, navigation — into
    ///   "material", which then goes into summaries, quizzes and search as if the student had
    ///   imported a document. It would also require a policy on paywalled and redirected content that
    ///   this app has no basis to invent. So the link is stored as what it is: a reference with a
    ///   title, sitting in the same library as everything else, openable from the reader.
    ///
    /// WHY `text` HOLDS THE URL
    ///   `Material.text` is what the reader shows and what the AI layer reads. Putting the URL there
    ///   means a summary of a link says so ("this is a link to …") rather than inventing content that
    ///   was never fetched, and the duplicate check compares links by their URL — the same link
    ///   pasted twice is a duplicate, which is what a student expects.
    func importPastedLink() async {
        guard !isImporting else { return }
        reset()

        let raw = linkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = Self.referenceURL(from: raw) else {
            linkError = L10n.importLinkInvalid.string
            return
        }

        let typedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        isImporting = true
        defer { isImporting = false }

        await addIfUnique(
            Material(
                title: typedTitle.isEmpty ? Self.derivedTitle(from: url) : typedTitle,
                courseId: courseId,
                source: .link,
                text: url.absoluteString,
                tags: parsedTags()
            )
        )
    }

    /// A pasted link, if it is one worth keeping: an http(s) URL with a host and nothing else.
    ///
    /// Scheme-restricted rather than "anything URL(string:) accepts": `mailto:` and `javascript:`
    /// both parse as URLs, and neither is study material. Being strict here is also what lets the
    /// reader offer "open" without the app launching something surprising.
    static func referenceURL(from raw: String) -> URL? {
        guard !raw.contains(" "),
              let url = URL(string: raw),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              !host.isEmpty else { return nil }
        return url
    }

    /// A readable title from a URL, for a student who did not type one.
    ///
    /// The last path component, de-hyphenated, else the host: "…/lecture-4-graphs.pdf" reads as
    /// "Lecture 4 Graphs", and "example.com" as "example.com". Ugly-but-true beats an empty row.
    static func derivedTitle(from url: URL) -> String {
        let last = url.lastPathComponent
            .removingPercentEncoding?
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        // A bare "/" or nothing at all: the host is the only honest name left.
        guard last.count > 1 else { return url.host ?? url.absoluteString }
        return last.prefix(1).uppercased() + last.dropFirst()
    }

    /// Imports a PDF the student chose from Files.
    ///
    /// The title falls back to the file's name, because a student who just wants the text in
    /// should not have to type a name it already has.
    func importPDF(at url: URL) async {
        guard !isImporting else { return }
        reset()

        // A file from Files or iCloud lives outside this app's container, so it has to be opened
        // through a security-scoped grant — released afterwards whatever the outcome, or the
        // grant leaks for the life of the process.
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        isImporting = true
        defer { isImporting = false }

        do {
            let extracted = try await extractor.extractText(fromPDFAt: url)

            let typed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let fromFile = url.deletingPathExtension().lastPathComponent

            let material = Material(
                title: typed.isEmpty ? fromFile : typed,
                courseId: courseId,
                source: .pdf,
                text: extracted.text,
                pageCount: extracted.pageCount,
                tags: parsedTags(),
                storagePath: await cloudPath(forFileAt: url)
            )

            // The bytes are in hand right now and never again — the file is not kept — so this is the
            // only moment a cover can be rendered. A failure leaves the row with its type icon.
            await saveCover(id: material.id, render: {
                (try? Data(contentsOf: url)).flatMap { MaterialCoverRenderer.cover(fromPDF: $0) }
            })

            await addIfUnique(material)
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Imports a photo or a scan (C03's Photos source).
    ///
    /// Two on-device steps the student never sees: Vision reads the text, then C04 downscales the
    /// image before anything is stored or uploaded. The order matters — OCR runs on the ORIGINAL
    /// bytes, because downscaling first is exactly the kind of "optimisation" that turns readable
    /// 12 pt print into mush.
    func importImage(data: Data, fileName: String) async {
        guard !isImporting else { return }
        reset()

        isImporting = true
        defer { isImporting = false }

        do {
            let text = try await imageExtractor.extractText(fromImageData: data)
            let compressed = compressor.process(data)
            pendingSizeSummary = compressed?.sizeSummary

            let typed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let fallbackName = fileName.isEmpty
                ? L10n.importPhotoDefaultName.string
                : (fileName as NSString).deletingPathExtension

            let material = Material(
                title: typed.isEmpty ? fallbackName : typed,
                courseId: courseId,
                source: .image,
                text: text,
                tags: parsedTags(),
                storagePath: await cloudPath(
                    forData: compressed?.data ?? data,
                    fileName: fileName.isEmpty ? "scan.jpg" : fileName
                )
            )

            // The photo's bytes are also the cover: no second render pass, no second read.
            await saveCover(id: material.id, render: {
                MaterialCoverRenderer.cover(fromImage: compressed?.data ?? data)
            })

            await addIfUnique(material)
        } catch {
            self.error = AppError.from(error)
        }
    }

    // MARK: Helpers

    /// Renders and stores a cover, if this view model has a cover store and the render succeeds.
    ///
    /// The render is a closure so the expensive part only runs when a store exists — a preview with no
    /// covers must not draw a PDF page it will then throw away.
    private func saveCover(id: String, render: () -> Data?) async {
        guard let covers else { return }
        guard let data = render() else { return }
        await covers.saveCover(data, id: id)
    }

    /// Sends the chosen file to the media host and returns its path, or `nil`.
    ///
    /// WHY THIS CANNOT FAIL THE IMPORT
    /// -------------------------------
    /// The library's job is to get the text in. The cloud copy is what makes that text findable
    /// from a second device and shareable with a group (docs/21 §3), which is valuable but never
    /// a reason to refuse an import: a student on a train, a build with no preset configured, or
    /// a provider having a bad afternoon must all still end with the material in their library.
    /// So every failure here is swallowed and recorded as `nil`, and the material is stored with
    /// `storagePath == nil`, which reads honestly as "on this device only".
    ///
    /// WHY THE SIZE IS CHECKED BEFORE THE BYTES ARE READ
    /// ------------------------------------------------
    /// A 40 MB scan would otherwise be loaded into memory only for the service to refuse it, on
    /// the main actor's behalf, on a phone. `MediaUploadLimits` is the single place that ceiling
    /// lives, so this check cannot drift from the one the service applies.
    private func cloudPath(forFileAt url: URL) async -> String? {
        guard media.isConfigured else { return nil }
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0, size <= MediaUploadLimits.maxBytes else { return nil }

        do {
            // Off the main actor: reading a file is IO, and the bytes are not needed here.
            let data = try await Task.detached(priority: .utility) {
                try Data(contentsOf: url)
            }.value
            let stored = try await media.upload(
                data,
                fileName: url.lastPathComponent,
                kind: .document
            )
            return stored.path
        } catch {
            return nil
        }
    }

    /// Uploads in-memory bytes — the compressed JPEG from the Photos path.
    ///
    /// Same rule as the file version above: the cloud copy is a saving, never a gate, so every
    /// failure returns `nil` and the material is kept with `storagePath == nil`.
    private func cloudPath(forData data: Data, fileName: String) async -> String? {
        guard media.isConfigured, data.count <= MediaUploadLimits.maxBytes else { return nil }
        do {
            let stored = try await media.upload(data, fileName: fileName, kind: .image)
            return stored.path
        } catch {
            return nil
        }
    }

    /// Writes the material, unless its text is already in the library, in which case it is held and
    /// the student is asked instead. See the note at the top of the file.
    private func addIfUnique(_ material: Material) async {
        do {
            let existing = try await store.all().first {
                $0.textHash == material.textHash && $0.id != material.id
            }

            guard let existing else {
                try await store.add(material)
                didImport = true
                imported = Imported(
                    id: material.id,
                    title: material.title,
                    characterCount: material.characterCount,
                    sizeSummary: pendingSizeSummary
                )
                importedMaterial = material
                pendingSizeSummary = nil
                return
            }

            duplicate = existing
            pendingImport = material
        } catch {
            self.error = AppError.from(error)
        }
    }

    /// Replaces the copy already in the library with the new one: the student meant to update it.
    func replaceDuplicate() async {
        guard let pendingImport, let duplicate else { return }
        await resolve {
            try await self.store.delete(id: duplicate.id)
            try await self.store.add(pendingImport)
        }
    }

    /// Keeps both: the student knows they have two versions and wants the second one too.
    func keepBoth() async {
        guard let pendingImport else { return }
        await resolve { try await self.store.add(pendingImport) }
    }

    /// Dismisses the prompt without importing, leaving the filled-in form on screen.
    func cancelDuplicate() {
        duplicate = nil
        pendingImport = nil
    }

    /// Runs the chosen write, reports a failure, and clears the held import either way: a prompt
    /// that outlived its decision would be worse than an error.
    private func resolve(_ write: () async throws -> Void) async {
        do {
            try await write()
            didImport = true
            if let pendingImport {
                imported = Imported(
                    id: pendingImport.id,
                    title: pendingImport.title,
                    characterCount: pendingImport.characterCount,
                    sizeSummary: pendingSizeSummary
                )
                importedMaterial = pendingImport
            }
            pendingSizeSummary = nil
        } catch {
            self.error = AppError.from(error)
        }
        duplicate = nil
        pendingImport = nil
    }

    private func reset() {
        error = nil
        titleError = nil
        textError = nil
        linkError = nil
    }

    private func validate(name: String, text: String) -> Bool {
        if name.isEmpty { titleError = L10n.importErrorName.string }
        if text.isEmpty { textError = L10n.importErrorText.string }
        return titleError == nil && textError == nil
    }

    /// Tags from the comma-separated field: trimmed, blanks dropped, de-duplicated
    /// case-insensitively while keeping the student's own spelling of the first one they typed.
    private func parsedTags() -> [String] {
        var seen = Set<String>()
        return tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { seen.insert($0.lowercased()).inserted }
    }
}
