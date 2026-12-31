//
//  MaterialFilterSheet.swift
//  StudyForge
//
//  C09 — the filter sheet, and the row of active-filter chips the library draws under the search
//  field. The chips themselves use `SFChoiceChip` and `SFChipFlow`, the components the design
//  system already names for this row.
//
//  WHY ONLY TYPE AND TAG
//  ---------------------
//  The frame's filter lists course, type, date, tags and has-AI-artefact. Type and tag are the
//  two that can be computed from what the library actually holds (`availableSources`,
//  `availableTags`): a course picker would need the enrolment catalogue and a date range and an
//  "has AI artefact" flag would need joins into the summary/deck/quiz stores, each of which
//  turns a filter that answers in one pass over an in-memory array into something that has to
//  await. Recorded in docs/03 §C as the two remaining facets rather than faked with empty
//  controls.
//

import SwiftUI

struct MaterialFilterSheet: View {

    @Binding var filter: MaterialFilter
    let availableSources: [MaterialSource]
    let availableTags: [String]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    facet(
                        title: L10n.libraryFilterSource.string,
                        options: availableSources.map { ($0.rawValue, $0.title) },
                        selected: filter.source?.rawValue,
                        select: { raw in
                            filter.source = raw.flatMap(MaterialSource.init(rawValue:))
                        }
                    )

                    facet(
                        title: L10n.libraryFilterTag.string,
                        options: availableTags.map { ($0, "#\($0)") },
                        selected: filter.tag,
                        select: { filter.tag = $0 }
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.libraryFilterTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { dismiss() }
                }
            }
        }
    }

    /// One facet's chips. "Any" is the first chip on every row and is the only way to clear one
    /// facet without clearing the other — its title says what choosing it does rather than
    /// leaving an empty space where a choice should be.
    private func facet(
        title: String,
        options: [(value: String, label: String)],
        selected: String?,
        select: @escaping (String?) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(title)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

            SFChipFlow {
                SFChoiceChip(title: L10n.libraryFilterAny.string, isSelected: selected == nil) {
                    select(nil)
                }
                ForEach(options, id: \.value) { option in
                    SFChoiceChip(title: option.label, isSelected: selected == option.value) {
                        select(option.value)
                    }
                }
            }
        }
    }
}

// MARK: - Active-filter row

/// The chips under the library's search field, one per active facet. Tapping a chip clears that
/// facet — the same action as the sheet's "Any", reachable without opening the sheet to undo it.
struct MaterialActiveFilters: View {

    let filter: MaterialFilter
    let onClearSource: () -> Void
    let onClearTag: () -> Void

    var body: some View {
        SFChipFlow {
            if let source = filter.source {
                SFChoiceChip(title: source.title, isSelected: true, action: onClearSource)
                    .accessibilityHint(L10n.libraryFilterClear.string)
            }
            if let tag = filter.tag {
                SFChoiceChip(title: "#\(tag)", isSelected: true, action: onClearTag)
                    .accessibilityHint(L10n.libraryFilterClear.string)
            }
        }
        .padding(.horizontal, Layout.screenMargin)
        .padding(.bottom, Spacing.s2)
    }
}

// MARK: - Previews

#Preview("C09 filter sheet") {
    MaterialFilterSheet(
        filter: .constant(MaterialFilter(source: .pdf, tag: "databases")),
        availableSources: [.pdf, .image, .text],
        availableTags: ["databases", "normalisation", "unix"]
    )
}

#Preview("C09 active filters") {
    MaterialActiveFilters(
        filter: MaterialFilter(source: .pdf, tag: "databases"),
        onClearSource: {},
        onClearTag: {}
    )
    .padding()
    .background(ColorTokens.surface)
}
