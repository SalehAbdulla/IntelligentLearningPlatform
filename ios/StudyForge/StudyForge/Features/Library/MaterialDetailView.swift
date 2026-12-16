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
    let material: Material

    @State private var showingActions = false

    /// The text split where the extractor marked a page. An import with no pages comes back as one
    /// segment with `page == nil`, which is exactly what it is.
    private var segments: [(page: Int?, body: String)] { PageMarker.parse(material.text) }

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
        .background(ColorTokens.surface)
        .navigationTitle(material.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingActions = true
                } label: {
                    Label(L10n.materialGenerate.string, systemImage: "sparkles")
                }
                .accessibilityLabel(L10n.materialGenerate.string)
            }
        }
        .sheet(isPresented: $showingActions) {
            MaterialActionsSheet(container: container, material: material)
        }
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
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                title: "Lecture 4 — Normalisation",
                courseId: "cs201",
                source: .pdf,
                text: "Normalisation removes redundancy.\n[page 2]\nSecond normal form removes partial dependencies.",
                pageCount: 2,
                tags: ["databases"]
            )
        )
    }
}
