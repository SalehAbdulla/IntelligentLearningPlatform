//
//  ProfileSetupLearningStyleView.swift
//  StudyForge
//
//  B02 — `12_ProfileSetup_LearningStyle_{M1}` (docs/03 §B, P0). Step two of the profile
//  wizard: four selectable cards, each with a sample output preview, then Continue.
//
//  The cards are driven by `LearningStyle.allCases`, so the screen cannot offer a style the
//  AI layer does not understand, and the value written is the one the prompt builder reads.
//

import SwiftUI

// Accessibility: each question's heading reads as one element, and the animation goes through
// `Motion.respecting` so Reduce Motion is honoured.

struct ProfileSetupLearningStyleView: View {

    @State private var viewModel: ProfileSetupLearningStyleViewModel

    /// Card selection animates, so it respects Reduce Motion like everything else.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(profile: any ProfileService, onContinue: @escaping (LearningStyle) -> Void) {
        _viewModel = State(
            initialValue: ProfileSetupLearningStyleViewModel(
                profile: profile,
                onSaved: onContinue
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {

                heading

                if let error = viewModel.error {
                    SFErrorBanner(
                        error: error,
                        onRecover: { Task { await viewModel.submit() } }
                    )
                }

                cards
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s4)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        // Continue is PINNED. Disabled until a format is chosen, and the bar says so — the
        // same rule B01's review added. At large Dynamic Type the cards scroll behind it.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: Spacing.s2) {
                if let stillNeeded = viewModel.stillNeeded {
                    Text(stillNeeded)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                SFPrimaryButton(
                    title: L10n.commonContinue.string,
                    isLoading: viewModel.isSubmitting,
                    isEnabled: viewModel.canContinue && !viewModel.isSubmitting,
                    action: { Task { await viewModel.submit() } },
                    loadingTitle: L10n.profileLearningStyleSubmitting.string
                )
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.vertical, Spacing.s3)
            .background(ColorTokens.surface)
        }
    }

    // MARK: Sections

    private var heading: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {

            Text(viewModel.stepLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.primary)
                .textCase(.uppercase)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(L10n.profileLearningStyleTitle.string)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(L10n.profileLearningStyleSubtitle.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ForEach(viewModel.options) { option in
                SFRadioCard(
                    title: option.title,
                    detail: option.preview,
                    isSelected: viewModel.isSelected(option.style),
                    usesCheckmark: true
                ) {
                    viewModel.select(option.style)
                }
            }

            SFFieldFeedback(error: viewModel.selectionError, hint: nil)
        }
        .animation(
            Motion.respecting(Motion.quick, reduceMotion: reduceMotion),
            value: viewModel.selection
        )
    }
}

// MARK: - Previews

#Preview("B02 Profile setup — learning style") {
    ProfileSetupLearningStyleView(profile: MockProfileService(latency: .zero)) { _ in }
}

#Preview("B02 Profile setup — save rejected") {
    // The state worth seeing before a viva: the server refusing the write.
    let profile = MockProfileService(latency: .zero)
    profile.forceFailure(.writeRejected(reference: "profile-write-denied"))

    return ProfileSetupLearningStyleView(profile: profile) { _ in }
}
