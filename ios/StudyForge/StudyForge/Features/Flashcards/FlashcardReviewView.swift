
//
//  FlashcardReviewView.swift
//  StudyForge
//
//  E05ΓÇôE07 ΓÇö the review session: front, reveal, rate, then a session summary.
//

import SwiftUI

struct FlashcardReviewView: View {

    @State private var viewModel: FlashcardReviewViewModel
    @Environment(\.dismiss) private var dismiss
    /// Dynamic Type size, so the summary's three tiles stack at accessibility sizes rather than
    /// squeezing one line.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(deck: Deck, store: any DeckStore) {
        _viewModel = State(
            initialValue: FlashcardReviewViewModel(deck: deck, store: store)
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.phase {
                case .reviewing:
                    reviewing
                case .summary:
                    summary
                case .empty:
                    emptyState
                }
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Review

    private var reviewing: some View {
        VStack(spacing: Spacing.s6) {

            ProgressView(
                value: Double(viewModel.currentIndex),
                total: Double(viewModel.cards.count)
            )
            .tint(ColorTokens.primary)

            Text(viewModel.progress)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: 0)

            if let card = viewModel.currentCard {
                cardView(card)
            }

            Spacer(minLength: 0)

            if viewModel.isShowingAnswer {
                ratingButtons
            } else {
                Text(viewModel.tapToReveal)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            if viewModel.isSaving {
                ProgressView()
                    .tint(ColorTokens.primary)
                    .accessibilityLabel("Saving review")
            }

            if let error = viewModel.error {
                SFErrorBanner(
                    error: error,
                    onRecover: {
                        Task {
                            await viewModel.retryPendingRating()
                        }
                    },
                    recoverTitle: L10n.commonRetry.string
                )
            }
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
    }

    private func cardView(_ card: Flashcard) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {

            Text(viewModel.isShowingAnswer ? card.back : card.front)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if viewModel.isShowingAnswer,
               let citation = viewModel.citationLabel {
                HStack(spacing: Spacing.s2) {
                    Image(systemName: "quote.opening")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.primary)
                        .accessibilityHidden(true)

                    Text(citation)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.onPrimaryContainer)
                        .padding(.horizontal, Spacing.s2)
                        .padding(.vertical, Spacing.s1)
                        .background(
                            ColorTokens.primaryContainer,
                            in: .capsule
                        )
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.s12 * 4)
        .padding(Spacing.s4)
        .background(
            ColorTokens.surfaceVariant,
            in: .rect(cornerRadius: Radius.xl)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xl)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        }
        .contentShape(.rect)
        .onTapGesture {
            if !viewModel.isShowingAnswer && !viewModel.isSaving {
                viewModel.reveal()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(
            viewModel.isShowingAnswer ? "" : viewModel.tapToReveal
        )
        .accessibilityAddTraits(
            viewModel.isShowingAnswer ? [] : .isButton
        )
    }

    private var ratingButtons: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                Grid(horizontalSpacing: Spacing.s2, verticalSpacing: Spacing.s2) {
                    GridRow {
                        ratingButton(.again)
                        ratingButton(.hard)
                    }
                    GridRow {
                        ratingButton(.good)
                        ratingButton(.easy)
                    }
                }
            } else {
                HStack(spacing: Spacing.s2) {
                    ratingButton(.again)
                    ratingButton(.hard)
                    ratingButton(.good)
                    ratingButton(.easy)
                }
            }
        }
    }

    private func ratingButton(_ rating: ReviewRating) -> some View {
        Button {
            Task {
                await viewModel.rate(rating)
            }
        } label: {
            VStack(spacing: Spacing.s1) {
                Text(viewModel.ratingTitle(rating))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.intervalLabel(for: rating))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .padding(.vertical, Spacing.s3)
            .background(
                ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.m)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(ColorTokens.outline, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isSaving)
        .accessibilityLabel(viewModel.ratingTitle(rating))
        .accessibilityValue(viewModel.intervalLabel(for: rating))
    }

    // MARK: - Summary

    private var summary: some View {
        VStack(spacing: Spacing.s6) {
            Spacer(minLength: 0)

            Image(systemName: "checkmark.circle.fill")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.successText)
                .accessibilityHidden(true)

                Text(viewModel.sessionTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: Spacing.s2))
                    : AnyLayout(HStackLayout(spacing: Spacing.s2))
                layout {
                    statTile(value: "\(viewModel.reviewedCount)", label: viewModel.reviewedLabel)
                    statTile(value: "\(viewModel.accuracyPercent)%", label: viewModel.accuracyLabel)
                    statTile(value: FlashcardCopy.duration(viewModel.sessionDuration), label: FlashcardCopy.sessionTime)
                }

                if viewModel.hardCount > 0 {
                    Label(FlashcardCopy.hardNote(viewModel.hardCount), systemImage: "arrow.counterclockwise")
                        .font(.sfCallout.weight(.semibold))
                        .foregroundStyle(ColorTokens.onPrimaryContainer)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.s4)
                        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                        .fixedSize(horizontal: false, vertical: true)
                }

            VStack(spacing: Spacing.s2) {
                statRow(
                    viewModel.reviewedLabel,
                    "\(viewModel.reviewedCount)"
                )

                statRow(
                    viewModel.ratingTitle(.hard),
                    "\(viewModel.hardCount)"
                )

                statRow(
                    viewModel.accuracyLabel,
                    "\(viewModel.accuracyPercent)%"
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(
                ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.l)
            )

            SFPrimaryButton(title: viewModel.doneTitle) {
                dismiss()
            }

            Button(viewModel.keepGoingTitle) {
                viewModel.keepGoing()
            }
            .font(.sfBodyEmph)
            .foregroundStyle(ColorTokens.primary)
            .frame(minHeight: Layout.minTouchTarget)

            Spacer(minLength: 0)
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
    }

    /// One of the summary's three headline tiles (reviewed · accuracy · session time) — a value
    /// over its label, in the primary container so the summary reads as one result rather than a
    /// table of rows. `statRow` below stays for the per-rating breakdown.
    private func statTile(value: String, label: String) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(value)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .monospacedDigit()

            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.s3)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: Spacing.s4) {
            Spacer(minLength: 0)

            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            SFPrimaryButton(title: L10n.commonDone.string) {
                dismiss()
            }

            Spacer(minLength: 0)
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Previews

#Preview("E05 Review") {
    FlashcardReviewView(
        deck: Deck(
            id: "preview",
            title: "Normalisation",
            cards: [
                Flashcard(
                    front: "What is 3NF?",
                    back: "No transitive dependencies.",
                    provenance: AIProvenance(
                        materialId: "m",
                        pageNumbers: [1],
                        confidence: .high
                    )
                )
            ]
        ),
        store: InMemoryDeckStore()
    )
}
