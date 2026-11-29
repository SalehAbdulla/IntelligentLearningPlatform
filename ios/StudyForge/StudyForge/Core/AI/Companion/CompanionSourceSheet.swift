import SwiftUI

struct CompanionSourceSheet: View {

    let citation: Citation
    let materials: any MaterialStore

    @State private var material: Material?
    @State private var isShowingViewer = false
    @Environment(\.dismiss) private var dismiss

    private var confidence: String {
        citation.score >= 0.5 ? CompanionCopy.confidenceHigh : citation.score >= 0.25 ? CompanionCopy.confidenceMedium : CompanionCopy.confidenceLow
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(CompanionCopy.source)
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.textSecondary)
                        .textCase(.uppercase)
                    Text(CompanionCopy.sourceLine(citation.materialTitle, citation.pageLabel ?? CompanionCopy.source))
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(verbatim: CompanionLayout.quoted(citation.snippet))
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .padding(Spacing.s4)
                        .padding(.leading, Spacing.s1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .summaryGlass(strong: true)
                        .overlay(alignment: .leading) {
                            Capsule().fill(ColorTokens.success).frame(width: 4)
                                .padding(.vertical, Spacing.s2)
                                .accessibilityHidden(true)
                        }
                        .textSelection(.enabled)
                    Text(CompanionCopy.relevance(Double(citation.score), confidence))
                        .font(.sfFootnote.weight(.semibold))
                        .foregroundStyle(ColorTokens.successText)
                        .monospacedDigit()
                    SFPrimaryButton(title: CompanionCopy.openInViewer, isEnabled: material != nil) {
                        isShowingViewer = true
                    }
                    if material == nil {
                        Text(CompanionCopy.materialMissing)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .padding(CompanionLayout.margin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(citation.materialTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { dismiss() }
                }
            }
            .task { material = try? await materials.material(id: citation.materialId) }
            .navigationDestination(isPresented: $isShowingViewer) {
                if let material {
                    CompanionMaterialViewer(material: material, citation: citation)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct CompanionMaterialViewer: View {
    let material: Material
    let citation: Citation

    private var sections: [(page: Int?, body: String)] { PageMarker.parse(material.text) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.s4) {
                    ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                        VStack(alignment: .leading, spacing: Spacing.s2) {
                            if let page = section.page {
                                Text(CompanionCopy.pageLabel(page))
                                    .font(.sfCaption.weight(.semibold))
                                    .foregroundStyle(ColorTokens.textSecondary)
                                    .accessibilityAddTraits(.isHeader)
                            }
                            Text(section.body)
                                .font(.sfBody)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .textSelection(.enabled)
                        }
                        .padding(Spacing.s3)
                        .background(
                            section.page == citation.page ? ColorTokens.warning.opacity(0.12) : Color.clear,
                            in: .rect(cornerRadius: Radius.m)
                        )
                        .id(index)
                    }
                }
                .padding(CompanionLayout.margin)
            }
            .onAppear {
                if let target = sections.firstIndex(where: { $0.page == citation.page }) {
                    proxy.scrollTo(target, anchor: .top)
                }
            }
        }
        .navigationTitle(material.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
