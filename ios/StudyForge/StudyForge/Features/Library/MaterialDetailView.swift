//
//  MaterialDetailView.swift
//  StudyForge
//
//  C10 — `33_Material_Detail_Viewer`: the material itself, read on the device.
//
//  WHY IT SHOWS EXTRACTED TEXT AND NOT THE PDF PAGE
//  ------------------------------------------------
//  `FileMaterialStore` owns where the source file lives and deliberately does not expose that
//  path: under D24 nothing uploads, so the store is the only thing that knows the bytes exist. A
//  PDF canvas here would mean widening that seam to hand a view a filesystem URL — a data-layer
//  change for a rendering preference.
//
//  What the app actually uses, everywhere else, is the EXTRACTED text: search matches it,
//  summaries quote it, citations point into it. So the reader shows the text the student's other
//  features read, split at the page markers the extractor wrote (`PageMarker`), and says plainly
//  that the original file stays on the device. When the store grows a URL, this screen can grow a
//  page canvas without moving anything else.
//

import SwiftUI

struct MaterialDetailView: View {

    let container: AppContainer

    /// The material as it currently stands. Seeded from the value the caller has in hand and
    /// replaced in place when an edit is saved, so the header and the navigation title reflect the
    /// new name without leaving the reader (or re-reading the store on every body pass).
    @State private var material: Material

    init(container: AppContainer, material: Material) {
        self.container = container
        _material = State(initialValue: material)
    }

    @State private var showingActions = false

    /// The edit sheet — rename, retag or refile this material.
    @State private var showingEdit = false

    /// Whether this material is already filed in one of the student's collections. `nil` until
    /// the store answers, so the button is never a filled bookmark on a guess.
    @State private var isBookmarked: Bool?

    @State private var showingBookmarkSheet = false

    /// F02-c — the page the reader is scrolled to (a `[page N]` number), for "reopen where I left
    /// off". `nil` until the view has appeared and read the stored position.
    @State private var visiblePage: Int?

    /// The text split where the extractor marked a page. An import with no pages comes back as one
    /// segment with `page == nil`, which is exactly what it is.
    private var segments: [(page: Int?, body: String)] { PageMarker.parse(material.text) }

    /// The page numbers this material actually has (no `nil`, which is an unpaged import).
    private var pageNumbers: [Int] { segments.compactMap(\.page) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header
                reader
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        // F02-c: resume at the page the student last read, and remember whichever page they are
        // scrolled to. The page is a `[page N]` number, not a pixel offset, so it survives a
        // different screen width or text size (see ReadingPositionStore).
        .scrollPosition(id: $visiblePage)
        .onAppear {
            visiblePage = ReadingPosition.resumePage(
                stored: container.readingPosition.page(for: material.id),
                availablePages: pageNumbers
            ) ?? pageNumbers.first
        }
        .onChange(of: visiblePage) { _, page in
            if let page { container.readingPosition.record(page: page, for: material.id) }
        }
        .background(ColorTokens.surface)
        .navigationTitle(material.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingEdit = true
                } label: {
                    Label(L10n.materialEditAction.string, systemImage: "pencil")
                }
                .accessibilityLabel(L10n.materialEditAction.string)
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingBookmarkSheet = true
                } label: {
                    // Filled once the material is in a collection, hollow before — and hollow is
                    // also the unloaded state, because a filled bookmark on a guess is a lie.
                    Image(systemName: isBookmarked == true ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(L10n.materialBookmark.string)
                .accessibilityValue(isBookmarked == true ? Text(L10n.bookmarkExists.string) : Text(""))
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingActions = true
                } label: {
                    Label(L10n.materialGenerate.string, systemImage: "sparkles")
                }
                .accessibilityLabel(L10n.materialGenerate.string)
            }
        }
        .sheet(isPresented: $showingEdit) {
            MaterialEditView(material: material, store: container.materials) { saved in
                material = saved
            }
        }
        .sheet(isPresented: $showingActions) {
            MaterialActionsSheet(container: container, material: material)
        }
        .sheet(isPresented: $showingBookmarkSheet, onDismiss: { Task { await refreshBookmark() } }) {
            // F10's I17, raised from the reader: a material the student is reading is exactly the
            // thing they want to file. The picker is the same sheet the library offers.
            BookmarkSaveSheet(
                store: container.bookmarks,
                kind: .material,
                referenceId: material.id,
                itemTitle: material.title
            )
        }
        .task { await refreshBookmark() }
    }

    /// Asks the store whether this material is in any collection.
    ///
    /// Re-read on dismiss as well as on appear: the sheet is where the answer changes, and the
    /// button should reflect the save the student just made without leaving the reader.
    private func refreshBookmark() async {
        let collections = (try? await container.bookmarks.all()) ?? []
        isBookmarked = collections.contains(referenceId: material.id, kind: .material)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            HStack(spacing: Spacing.s3) {
                Image(systemName: material.source.symbolName)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Spacing.s10, height: Spacing.s10)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(material.title)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(material.source.title) · \(L10n.materialViewerCharacters.string(material.characterCount))")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }

            if !material.tags.isEmpty {
                Text(material.tags.map { "#\($0)" }.joined(separator: "  "))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .accessibilityElement(children: .combine)
            }

            Label(L10n.materialViewerLocalOnly.string, systemImage: "iphone")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityElement(children: .combine)
        }
    }

    // MARK: Reader

    private var reader: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            Text(L10n.materialViewerText.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)

            ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    if let page = segment.page {
                        Text(L10n.materialViewerPage.string(page))
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .textCase(.uppercase)
                    }

                    Text(segment.body)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        // Selectable, because quoting a passage into an essay is the most common
                        // thing anyone does with a page of notes.
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // F02-c: the page number is the scroll target's identity, so `scrollPosition(id:)`
                // resumes/records a PAGE rather than a pixel offset. An unpaged segment is not a
                // resume target (`PageMarker.parse` gives `page: nil` for an unpaged import).
                .id(segment.page)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .scrollTargetLayout()
        .padding(Spacing.s4)
        .sfElevation(.card)
    }
}

// MARK: - Previews

#Preview("C10 material viewer") {
    NavigationStack {
        MaterialDetailView(
            container: .previewing(),
            material: Material(
                title: "Lecture 4: Normalisation",
                courseId: "cs201",
                source: .pdf,
                text: "Normalisation removes redundancy.\n[page 2]\nSecond normal form removes partial dependencies.",
                pageCount: 2,
                tags: ["databases"]
            )
        )
    }
}
