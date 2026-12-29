//
//  FlashcardReviewView.swift
//  StudyForge
//
//  E05–E07 — the review session: front, reveal, rate, then a session summary.
//

import SwiftUI

struct FlashcardReviewView: View {

    @State private var viewModel: FlashcardReviewViewModel
    @State private var hasCelebrated = false
    @State private var showsStats = false
    @State private var sourceCard: Flashcard?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var checkSize: CGFloat = 64

    init(deck: Deck, store: any DeckStore, materialStore: any MaterialStore) {
        _viewModel = State(
            initialValue: FlashcardReviewViewModel(deck: deck, store: store, materials: materialStore)
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch viewModel.phase {
                case .reviewing:
                    reviewing
                        .transition(.opacity)
                case .summary:
                    summary
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                case .empty:
                    emptyState
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ColorTokens.surface)
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.phase)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) {
                        dismiss()
                    }
                }
            }
            .sheet(item: $sourceCard) { card in
                if let source = viewModel.sources[card.id] {
                    FlashcardSourceSheet(card: card, source: source)
                }
            }
            .task { await viewModel.loadSources() }
            .sensoryFeedback(.selection, trigger: viewModel.isShowingAnswer)
            .sensoryFeedback(.success, trigger: viewModel.phase) { _, newPhase in
                newPhase == .summary
            }
        }
    }

    // MARK: - Review

    private var reviewing: some View {
        VStack(spacing: Spacing.s6) {

            ProgressView(
                value: Double(viewModel.currentIndex),
                total: Double(max(viewModel.cards.count, 1))
            )
            .tint(ColorTokens.primary)
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.currentIndex)

            Text(viewModel.progress)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .contentTransition(.numericText())
                .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.currentIndex)

            Spacer(minLength: 0)

            if let card = viewModel.currentCard {
                VStack(spacing: Spacing.s3) {
                    cardView(card)

                    // Below the card rather than on its face, so it stays a control of its own:
                    // the face turns in 3D and reads as one element. Its space is kept while the
                    // answer is hidden, so revealing does not move the card.
                    if let source = viewModel.sources[card.id] {
                        FlashcardSourceChip(source: source) { sourceCard = card }
                            .opacity(viewModel.isShowingAnswer ? 1 : 0)
                            .allowsHitTesting(viewModel.isShowingAnswer)
                            .accessibilityHidden(!viewModel.isShowingAnswer)
                            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.isShowingAnswer)
                    }
                }
                .id(card.id)
                .transition(cardTransition)
            }

            Spacer(minLength: 0)

            ZStack {
                if viewModel.isShowingAnswer {
                    ratingButtons
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    Label(viewModel.tapToReveal, systemImage: "hand.tap")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                        .transition(.opacity)
                }
            }
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.isShowingAnswer)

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
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: Layout.maxContentWidth)
        .frame(maxWidth: .infinity)
        .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.currentIndex)
        .animation(Motion.respecting(Motion.quick, reduceMotion: reduceMotion), value: viewModel.error != nil)
        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.reviewedCount)
    }

    private var cardTransition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
    }

    private func cardView(_ card: Flashcard) -> some View {
        let isShowingAnswer = viewModel.isShowingAnswer
        let badge = viewModel.isReversed(card) ? FlashcardCopy.reversed : nil
        return ZStack {
            cardFace(
                text: promptText(card),
                tint: ColorTokens.primary,
                systemImage: "questionmark.circle.fill",
                badge: badge
            )
            .opacity(isShowingAnswer ? 0 : 1)

            cardFace(
                text: answerText(card),
                tint: ColorTokens.success,
                systemImage: "lightbulb.fill",
                badge: badge
            )
            .opacity(isShowingAnswer ? 1 : 0)
            .rotation3DEffect(.degrees(reduceMotion ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        }
        .rotation3DEffect(
            .degrees(isShowingAnswer && !reduceMotion ? 180 : 0),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.5
        )
        .animation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion), value: isShowingAnswer)
        .contentShape(.rect)
        .onTapGesture {
            if !viewModel.isShowingAnswer && !viewModel.isSaving {
                viewModel.reveal()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isShowingAnswer ? spokenAnswer(card) : viewModel.prompt(for: card))
        .accessibilityHint(isShowingAnswer ? "" : viewModel.tapToReveal)
        .accessibilityAddTraits(isShowingAnswer ? [] : .isButton)
    }

    private func promptText(_ card: Flashcard) -> AttributedString {
        if card.cardType == .cloze, let cloze = ClozeText(prompt: card.front) {
            return clozeText(cloze, gap: ClozeText.blank, color: ColorTokens.primary)
        }
        return AttributedString(viewModel.prompt(for: card))
    }

    private func answerText(_ card: Flashcard) -> AttributedString {
        if card.cardType == .cloze, let cloze = ClozeText(prompt: card.front) {
            return clozeText(cloze, gap: card.back, color: ColorTokens.successText)
        }
        return AttributedString(viewModel.answer(for: card))
    }

    private func spokenAnswer(_ card: Flashcard) -> String {
        if card.cardType == .cloze, let cloze = ClozeText(prompt: card.front) {
            return cloze.filled(with: card.back)
        }
        return viewModel.answer(for: card)
    }

    private func clozeText(_ cloze: ClozeText, gap: String, color: Color) -> AttributedString {
        var text = AttributedString(cloze.before)
        var middle = AttributedString(gap)
        middle.foregroundColor = color
        middle.backgroundColor = color.opacity(0.16)
        middle.font = .sfTitleM.weight(.bold)
        text += middle
        text += AttributedString(cloze.after)
        return text
    }

    private func cardFace(text: AttributedString, tint: Color, systemImage: String, badge: String?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack {
                Image(systemName: systemImage)
                    .font(.sfTitleS)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)

                Spacer(minLength: Spacing.s2)

                if let badge {
                    Label(badge, systemImage: "arrow.left.arrow.right")
                        .font(.sfCaption.weight(.semibold))
                        .foregroundStyle(ColorTokens.secondaryText)
                        .padding(.horizontal, Spacing.s2)
                        .padding(.vertical, Spacing.s1)
                        .background(ColorTokens.secondary.opacity(0.16), in: .capsule)
                }
            }

            Text(text)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: Spacing.s12 * 4)
        .padding(Spacing.s4)
        .background {
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .fill(ColorTokens.surfaceVariant)
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [tint.opacity(0.18), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous)
                .strokeBorder(tint.opacity(0.55), lineWidth: 1.5)
        }
        .shadow(color: tint.opacity(0.25), radius: 16, y: 8)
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

    private func ratingTint(_ rating: ReviewRating) -> Color {
        switch rating {
        case .again: ColorTokens.error
        case .hard: ColorTokens.warning
        case .good: ColorTokens.success
        case .easy: ColorTokens.primary
        }
    }

    private func ratingText(_ rating: ReviewRating) -> Color {
        switch rating {
        case .again: ColorTokens.error
        case .hard: ColorTokens.warningText
        case .good: ColorTokens.successText
        case .easy: ColorTokens.primary
        }
    }

    private func ratingButton(_ rating: ReviewRating) -> some View {
        let tint = ratingTint(rating)
        return Button {
            Task {
                await viewModel.rate(rating)
            }
        } label: {
            VStack(spacing: Spacing.s1) {
                Text(viewModel.ratingTitle(rating))
                    .font(.sfCaption.weight(.semibold))
                    .foregroundStyle(ratingText(rating))

                Text(viewModel.intervalLabel(for: rating))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .padding(.vertical, Spacing.s3)
            .background(
                tint.opacity(0.14),
                in: .rect(cornerRadius: Radius.m)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(tint.opacity(0.6), lineWidth: 1)
            }
        }
        .buttonStyle(RatingPressStyle(reduceMotion: reduceMotion))
        .disabled(viewModel.isSaving)
        .accessibilityLabel(viewModel.ratingTitle(rating))
        .accessibilityValue(viewModel.intervalLabel(for: rating))
    }

    // MARK: - Summary

    private var accuracyTint: Color {
        switch viewModel.accuracyPercent {
        case 80...: ColorTokens.success
        case 50..<80: ColorTokens.warning
        default: ColorTokens.error
        }
    }

    private var accuracyText: Color {
        switch viewModel.accuracyPercent {
        case 80...: ColorTokens.successText
        case 50..<80: ColorTokens.warningText
        default: ColorTokens.error
        }
    }

    private var summary: some View {
        ScrollView {
            VStack(spacing: Spacing.s6) {
                ZStack {
                    Circle()
                        .fill(ColorTokens.success.opacity(0.18))
                        .frame(width: checkSize * 1.6, height: checkSize * 1.6)
                        .scaleEffect(hasCelebrated ? 1 : 0.6)

                    Image(systemName: "checkmark")
                        .font(.system(size: checkSize * 0.42, weight: .bold))
                        .foregroundStyle(ColorTokens.onAccent)
                        .frame(width: checkSize, height: checkSize)
                        .background(ColorTokens.success, in: .circle)
                        .scaleEffect(hasCelebrated ? 1 : 0.3)
                        .symbolEffect(.bounce, value: hasCelebrated)
                }
                .padding(.top, Spacing.s12)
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
                    statTile(
                        value: "\(showsStats ? viewModel.reviewedCount : 0)",
                        label: viewModel.reviewedLabel,
                        tint: ColorTokens.primary,
                        valueColor: ColorTokens.primary,
                        order: 0
                    )
                    statTile(
                        value: "\(showsStats ? viewModel.accuracyPercent : 0)%",
                        label: viewModel.accuracyLabel,
                        tint: accuracyTint,
                        valueColor: accuracyText,
                        order: 1
                    )
                    statTile(
                        value: FlashcardCopy.duration(viewModel.sessionDuration),
                        label: FlashcardCopy.sessionTime,
                        tint: ColorTokens.secondary,
                        valueColor: ColorTokens.secondaryText,
                        order: 2
                    )
                }

                if viewModel.hardCount > 0 {
                    Label(FlashcardCopy.hardNote(viewModel.hardCount), systemImage: "arrow.counterclockwise")
                        .font(.sfCallout.weight(.semibold))
                        .foregroundStyle(ColorTokens.warningText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.s4)
                        .background(ColorTokens.warning.opacity(0.14), in: .rect(cornerRadius: Radius.m))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                                .strokeBorder(ColorTokens.warning.opacity(0.5))
                        )
                        .fixedSize(horizontal: false, vertical: true)
                        .opacity(showsStats ? 1 : 0)
                        .offset(y: showsStats || reduceMotion ? 0 : 12)
                }

                VStack(spacing: Spacing.s2) {
                    SFPrimaryButton(title: viewModel.keepGoingTitle) {
                        restartCelebration()
                        viewModel.keepGoing()
                    }

                    Button(viewModel.doneTitle) {
                        dismiss()
                    }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .contentShape(Rectangle())
                }
                .padding(.top, Spacing.s4)
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            withAnimation(Motion.respecting(Motion.emphasis, reduceMotion: reduceMotion)) {
                hasCelebrated = true
            }
            withAnimation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion).delay(reduceMotion ? 0 : 0.2)) {
                showsStats = true
            }
        }
    }

    private func restartCelebration() {
        hasCelebrated = false
        showsStats = false
    }

    private func statTile(value: String, label: String, tint: Color, valueColor: Color, order: Int) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(value)
                .font(.sfTitleM)
                .foregroundStyle(valueColor)
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, Spacing.s3)
        .padding(.horizontal, Spacing.s2)
        .frame(maxWidth: .infinity, minHeight: 72)
        .background(tint.opacity(0.12), in: .rect(cornerRadius: Radius.m))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
                .strokeBorder(tint.opacity(0.45))
        )
        .opacity(showsStats ? 1 : 0)
        .offset(y: showsStats || reduceMotion ? 0 : 16)
        .animation(
            Motion.respecting(Motion.standard, reduceMotion: reduceMotion)
                .delay(reduceMotion ? 0 : Double(order) * 0.08),
            value: showsStats
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: Spacing.s4) {
            Spacer(minLength: 0)

            Image(systemName: "checkmark.seal.fill")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.success)
                .symbolEffect(.bounce, value: hasCelebrated)
                .accessibilityHidden(true)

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
        .onAppear {
            hasCelebrated = true
        }
    }
}

private struct RatingPressStyle: ButtonStyle {

    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.94 : 1))
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(Motion.respecting(Motion.instant, reduceMotion: reduceMotion), value: configuration.isPressed)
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
        store: InMemoryDeckStore(),
        materialStore: InMemoryMaterialStore(seededWith: Material.samples)
    )
}
