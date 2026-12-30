//
//  FlashcardSourceView.swift
//  StudyForge
//
//  The chip that names a card's source, and the sheet that shows the passage behind the answer.
//

import SwiftUI

struct FlashcardSourceChip: View {

    let source: FlashcardSource
    let onOpen: () -> Void

    var body: some View {
        if let title = source.materialTitle {
            Button(action: onOpen) {
                Label(FlashcardCopy.sourceLabel(title, page: source.passage?.page), systemImage: "quote.opening")
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(.horizontal, Spacing.s3)
                    .padding(.vertical, Spacing.s1)
                    .background(ColorTokens.primaryContainer, in: .capsule)
                    .frame(minHeight: Layout.minTouchTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(FlashcardCopy.sourceHint)
        } else {
            Label(FlashcardCopy.sourceMissing, systemImage: "doc.questionmark")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
    }
}

struct FlashcardSourceSheet: View {

    private static let quoteID = "quote"

    let card: Flashcard
    let source: FlashcardSource

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s6) {
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(card.front)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                            Text(card.back)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }

                        VStack(alignment: .leading, spacing: Spacing.s3) {
                            Label(
                                FlashcardCopy.sourceLabel(source.materialTitle ?? "", page: source.passage?.page),
                                systemImage: "doc.text"
                            )
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.primary)
                            .accessibilityAddTraits(.isHeader)

                            if let passage = source.passage {
                                excerpt(passage)
                            } else {
                                Text(FlashcardCopy.sourceNoPassage)
                                    .font(.sfCallout)
                                    .foregroundStyle(ColorTokens.textSecondary)
                            }
                        }
                        .padding(Spacing.s4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                                .strokeBorder(ColorTokens.outline)
                        )

                        if source.passage != nil {
                            Text(FlashcardCopy.sourceNote)
                                .font(.sfCaption)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(Layout.screenMargin)
                    .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                // Opens on the passage, which large text or a half-height sheet can push off screen.
                .onAppear { proxy.scrollTo(Self.quoteID, anchor: .center) }
            }
            .background(ColorTokens.surface)
            .navigationTitle(FlashcardCopy.sourceTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.commonDone.string) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func excerpt(_ passage: FlashcardSource.Passage) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if !passage.before.isEmpty {
                context(passage.before)
            }
            Text(passage.quote)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .padding(Spacing.s3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.warning.opacity(0.2), in: .rect(cornerRadius: Radius.s))
                .id(Self.quoteID)
            if !passage.after.isEmpty {
                context(passage.after)
            }
        }
        .textSelection(.enabled)
    }

    private func context(_ text: String) -> some View {
        Text(text)
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textSecondary)
    }
}
