//
//  QuizGenerateView.swift
//  StudyForge
//
//  F05's generation sheet — F02's config, F03's generating, and the "review your questions" step,
//  drawn in place. The view model explains why the source is optional.
//

import SwiftUI

// Accessibility: the segmented controls and toggle carry their labels from their components, the
// generating state and each question preview are single elements, and the source rows hide their
// decorative icons, so a VoiceOver pass reads the config and the review sensibly.

struct QuizGenerateView: View {

    @State private var viewModel: QuizGenerateViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        initialMaterial: Material?,
        materialStore: any MaterialStore,
        quizStore: any QuizStore,
        router: AIRouter,
        learningStyle: LearningStyle = .visual,
        ownerUid: String? = nil
    ) {
        _viewModel = State(initialValue: QuizGenerateViewModel(
            initialMaterial: initialMaterial,
            materialStore: materialStore,
            quizStore: quizStore,
            router: router,
            learningStyle: learningStyle,
            ownerUid: ownerUid
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    switch viewModel.phase {
                    case .choosingSource: sourcePicker
                    case .configuring: config
                    case .generating: generating
                    case .review: review
                    case .saved: saved
                    }

                    if let error = viewModel.error {
                        SFErrorBanner(error: error, onRecover: nil)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
                .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.phase)
                .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.questions.map(\.id))
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                        .disabled(viewModel.isGenerating || viewModel.isSaving)
                }
            }
            .task { await viewModel.loadMaterials() }
        }
    }

    // MARK: Choosing source

    private var sourcePicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.sourcePrompt)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)

            ForEach(viewModel.materials) { material in
                Button { viewModel.choose(material) } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: material.source.symbolName)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: 40, height: 40)
                            .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(material.title)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .lineLimit(2)
                            Text(material.source.title)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }

                        Spacer(minLength: 0)

                        Image(systemName: "chevron.right")
                            .font(.sfFootnote.weight(.semibold))
                            .foregroundStyle(ColorTokens.textTertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(Spacing.s3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .contentShape(.rect)
                }
                .buttonStyle(QuizPressStyle(reduceMotion: reduceMotion))
            }
        }
    }

    // MARK: Configure

    private var config: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            if let material = viewModel.selectedMaterial {
                Label(material.title, systemImage: material.source.symbolName)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .padding(.horizontal, Spacing.s3)
                    .padding(.vertical, Spacing.s2)
                    .background(ColorTokens.primaryContainer, in: Capsule())
            }

            SFSegmentedField(
                label: viewModel.typeLabel,
                selection: $viewModel.questionType,
                options: QuizQuestionType.allCases,
                title: { viewModel.typeTitle($0) }
            )

            SFSegmentedField(
                label: viewModel.countLabel,
                selection: $viewModel.count,
                options: [5, 10, 15, 20],
                title: { "\($0)" }
            )

            // E02's timer toggle and minutes. The minutes control appears only when the toggle is
            // on, so the config stays short for the common untimed case.
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Toggle(viewModel.timerToggleTitle, isOn: $viewModel.timerEnabled)
                    .tint(ColorTokens.primary)

                if viewModel.timerEnabled {
                    SFSegmentedField(
                        label: viewModel.timerLabel,
                        selection: $viewModel.timerMinutes,
                        options: [5, 10, 15, 20],
                        title: { viewModel.minutesTitle($0) }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
            .animation(Motion.respecting(Motion.standard, reduceMotion: reduceMotion), value: viewModel.timerEnabled)

            Label(QuizCopy.grounded, systemImage: "checkmark.shield.fill")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.successText)

            SFPrimaryButton(
                title: viewModel.generateTitle,
                isLoading: viewModel.isGenerating,
                action: { Task { await viewModel.generate() } },
                loadingTitle: viewModel.generatingTitle
            )
        }
    }

    // MARK: Generating

    private var generating: some View {
        VStack(spacing: Spacing.s4) {
            Image(systemName: "sparkles")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: 96, height: 96)
                .background(ColorTokens.primaryContainer, in: .circle)
                .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)

            ProgressView()
                .tint(ColorTokens.primary)

            Text(viewModel.generatingTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.generatingBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Label(QuizCopy.grounded, systemImage: "checkmark.shield.fill")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.successText)
        }
        // The spinner and both lines are one announcement while the router works.
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.s10)
    }

    // MARK: Review before saving

    private var review: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            Text(viewModel.reviewHeading)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                ForEach(Array(viewModel.questions.enumerated()), id: \.element.id) { index, question in
                    HStack(alignment: .top, spacing: Spacing.s3) {
                        Text("\(index + 1)")
                            .font(.sfCaption.weight(.bold))
                            .foregroundStyle(ColorTokens.primary)
                            .frame(width: 26, height: 26)
                            .background(ColorTokens.primaryContainer, in: .circle)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: Spacing.s2) {
                            Text(question.stem)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)

                            if question.options.indices.contains(question.correctOptionIndex) {
                                Label(question.options[question.correctOptionIndex], systemImage: "checkmark.circle.fill")
                                    .font(.sfFootnote)
                                    .foregroundStyle(ColorTokens.successText)
                                    .lineLimit(2)
                            }

                            Label(question.topic, systemImage: "tag.fill")
                                .font(.sfCaption.weight(.semibold))
                                .foregroundStyle(ColorTokens.secondaryText)
                                .padding(.horizontal, Spacing.s2)
                                .padding(.vertical, 2)
                                .background(ColorTokens.secondary.opacity(0.16), in: Capsule())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)

                        Button {
                            viewModel.removeQuestion(id: question.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.error)
                                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(QuizCopy.remove)
                    }
                    .padding(Spacing.s3)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.l, style: .continuous)
                            .strokeBorder(ColorTokens.outline)
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }

            SFTextField(
                label: viewModel.nameLabel,
                text: $viewModel.quizTitle,
                placeholder: viewModel.namePlaceholder,
                submitLabel: .done,
                autocorrectionDisabled: false,
                onSubmit: {}
            )

            SFPrimaryButton(
                title: viewModel.saveTitle,
                isLoading: viewModel.isSaving,
                action: { Task { await viewModel.saveQuiz() } },
                loadingTitle: viewModel.savingTitle
            )
        }
    }

    // MARK: Saved

    private var saved: some View {
        VStack(spacing: Spacing.s4) {
            Image(systemName: "checkmark.circle.fill")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.successText)
                .symbolEffect(.bounce, value: viewModel.savedQuiz != nil)
                .accessibilityHidden(true)

            Text(viewModel.savedTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Text(viewModel.savedBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            SFPrimaryButton(title: L10n.commonDone.string) { dismiss() }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.s10)
    }
}

// MARK: - Previews

#Preview("F02 Generate quiz from material") {
    QuizGenerateView(
        initialMaterial: Material.samples[0],
        materialStore: InMemoryMaterialStore(seededWith: Material.samples),
        quizStore: InMemoryQuizStore(),
        router: AIRouter.standard(governor: AICostGovernor())
    )
}

#Preview("F02 Generate quiz — choose source") {
    QuizGenerateView(
        initialMaterial: nil,
        materialStore: InMemoryMaterialStore(seededWith: Material.samples),
        quizStore: InMemoryQuizStore(),
        router: AIRouter.standard(governor: AICostGovernor())
    )
}
