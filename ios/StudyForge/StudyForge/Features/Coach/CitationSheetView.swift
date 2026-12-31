//
//  CitationSheetView.swift
//  StudyForge
//
//  H04 — `76_Coach_Citation_SourceSheet_{M2}` (docs/03 §H, P0). The anti-hallucination guarantee,
//  made visible: the passage, where it lives, and how relevant it was.
//

import SwiftUI

// Accessibility: the source header and the passage are each one element, so a student hears
// "Lecture 4, page 14, 71% relevant" and then the passage, not a run of disconnected fragments.

struct CitationSheetView: View {

    let citation: Citation

    @Environment(\.dismiss) private var dismiss

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsScore = false

    private var relevance: Int { Int((citation.score * 100).rounded()) }

    private var relevanceTint: Color {
        switch citation.score {
        case 0.7...: ColorTokens.success
        case 0.4..<0.7: ColorTokens.warning
        default: ColorTokens.textTertiary
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    HStack(alignment: .top, spacing: Spacing.s3) {
                        Image(systemName: "doc.text.fill")
                            .font(.sfTitleS)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: 44, height: 44)
                            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(citation.materialTitle)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)

                            if let page = citation.pageLabel {
                                Label(page, systemImage: "bookmark.fill")
                                    .font(.sfFootnote)
                                    .foregroundStyle(ColorTokens.textSecondary)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(L10n.coachRelevance.string(relevance))
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.textSecondary)
                            .contentTransition(.numericText())

                        GeometryReader { geometry in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(ColorTokens.outline)
                                Capsule()
                                    .fill(relevanceTint)
                                    .frame(width: geometry.size.width * CGFloat(showsScore ? min(max(citation.score, 0), 1) : 0))
                            }
                        }
                        .frame(height: 8)
                        .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Label(L10n.coachPassage.string, systemImage: "quote.opening")
                            .font(.sfSubhead)
                            .foregroundStyle(ColorTokens.onPrimaryContainer)

                        Text(citation.snippet)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s4)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
                    .overlay(alignment: .leading) {
                        UnevenRoundedRectangle(topLeadingRadius: Radius.l, bottomLeadingRadius: Radius.l)
                            .fill(ColorTokens.primary)
                            .frame(width: 4)
                    }
                    .accessibilityElement(children: .combine)
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.coachSourceTitle.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { dismiss() }
                }
            }
            .onAppear {
                withAnimation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.15)) {
                    showsScore = true
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("H04 Citation sheet") {
    CitationSheetView(
        citation: Citation(
            chunk: TextChunk(
                materialId: "m1",
                text: "Normalisation is the process of organising data to minimise redundancy.",
                page: 12,
                ordinal: 3,
                startOffset: 2_100
            ),
            materialTitle: "Lecture 4 — Normalisation",
            score: 0.71
        )
    )
}
