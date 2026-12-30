//  ContentStudioView.swift
//  StudyForge
//
//  F011 — Tutor Content Studio UI: select a material, generate a summary /
//  flashcards / quiz, and persist the result as a review draft.
//
//  WHY THIS IS SEPARATE FROM COURSE DETAIL
//  ---------------------------------------
//  Course detail owns J04/J05/J10. Generation is its own flow (J01), so it has
//  its own screen, reached through a tutor-only entry point on course detail.
//
//  WHY THE MATERIAL PICKER IS HERE
//  --------------------------------
//  The tutor chooses which material to generate from. Listing the tutor's
//  library here keeps course detail focused on its own four tabs.

import SwiftUI

struct ContentStudioView: View {

    let container: AppContainer
    let courseId: String

    @State private var viewModel: ContentStudioViewModel
    @State private var materials: [Material] = []
    @State private var selectedMaterial: Material?
    @State private var showingSuccess = false
    @State private var materialLoadError: AppError?

    init(container: AppContainer, courseId: String) {
        self.container = container
        self.courseId = courseId
        _viewModel = State(initialValue: ContentStudioViewModel(
            courseId: courseId,
            material: Material(
                id: "content-studio-placeholder",
                title: "",
                source: .text,
                text: ""
            ),
            store: container.courses,
            ai: container.ai
        ))
    }

    var body: some View {
        Group {
            if viewModel.isGenerating {
                generatingView
            } else if let error = viewModel.generationError {
                errorView(error)
            } else if let error = materialLoadError {
                SFErrorBanner(
                    error: error,
                    onRecover: { Task { await loadMaterials() } },
                    recoverTitle: L10n.commonRetry.string
                )
                .padding(Layout.screenMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else if showingSuccess {
                successView
            } else {
                content
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(L10n.tutorContentStudioTitle.string)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadMaterials() }
    }

    // MARK: Material selection

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                if materials.isEmpty {
                    emptyMaterialsView
                } else {
                    materialPicker
                    generateButtons
                }

                if let item = viewModel.lastGeneratedItem {
                    generatedItemBanner(item)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var emptyMaterialsView: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.tutorContentStudioNoMaterials.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private var materialPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(L10n.tutorContentStudioMaterialLabel.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(materials) { material in
                Button {
                    selectedMaterial = material
                    viewModel = ContentStudioViewModel(
                        courseId: courseId,
                        material: material,
                        store: container.courses,
                        ai: container.ai
                    )
                    showingSuccess = false
                } label: {
                    HStack(spacing: Spacing.s3) {
                        Image(systemName: material.source.symbolName)
                            .foregroundStyle(selectedMaterial?.id == material.id
                                ? ColorTokens.primary : ColorTokens.textTertiary)
                            .accessibilityHidden(true)

                        Text(material.title)
                            .font(.sfBody)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(2)

                        Spacer(minLength: 0)

                        if selectedMaterial?.id == material.id {
                            Image(systemName: "largecircle.fill.circle")
                                .foregroundStyle(ColorTokens.primary)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s4)
                    .frame(minHeight: Layout.minTouchTarget)
                    .background(
                        selectedMaterial?.id == material.id
                            ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                        in: .rect(cornerRadius: Radius.l)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.l)
                            .strokeBorder(
                                selectedMaterial?.id == material.id
                                    ? ColorTokens.primary : ColorTokens.outline,
                                lineWidth: selectedMaterial?.id == material.id ? 1.5 : 1
                            )
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var generateButtons: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            let canGenerate = selectedMaterial != nil && viewModel.canGenerate

            SFPrimaryButton(
                title: L10n.tutorContentStudioGenerateSummary.string,
                isEnabled: canGenerate,
                action: { Task { await generateSummary() } }
            )

            SFPrimaryButton(
                title: L10n.tutorContentStudioGenerateFlashcards.string,
                isEnabled: canGenerate,
                action: { Task { await generateFlashcards() } }
            )

            SFPrimaryButton(
                title: L10n.tutorContentStudioGenerateQuiz.string,
                isEnabled: canGenerate,
                action: { Task { await generateQuiz() } }
            )
        }
    }

    // MARK: States

    @ViewBuilder
    private var generatingView: some View {
        VStack(spacing: Spacing.s3) {
            ProgressView()
            Text(L10n.tutorContentStudioGenerating.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

   @ViewBuilder
private func errorView(_ error: AppError) -> some View {
    SFErrorBanner(
        error: error,
        onRecover: {
            viewModel.clearGenerationError()
        },
        recoverTitle: L10n.commonBack.string
    )
    .padding(Layout.screenMargin)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
}

    @ViewBuilder
    private var successView: some View {
        VStack(spacing: Spacing.s3) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(ColorTokens.successText)
                .font(.system(size: 48))

            Text(L10n.tutorContentStudioSuccess.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Button(L10n.commonClose.string) {
                showingSuccess = false
            }
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func generatedItemBanner(_ item: ReviewItem) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            HStack {
                Image(systemName: item.kind.symbolName)
                    .foregroundStyle(ColorTokens.primary)
                Text(item.kind.rawValue.capitalized)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: Spacing.s2)
                Text("\(Int(item.confidence * 100))%")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            Text(item.materialTitle)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .lineLimit(1)

            Text(item.draft)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Actions

    private func loadMaterials() async {
        do {
            materials = try await container.materials.all().filter {
                $0.courseId == courseId
            }
            materialLoadError = nil
        } catch {
            materials = []
            materialLoadError = AppError.from(error)
        }
    }

    private func generateSummary() async {
        await viewModel.generateSummary()
        showingSuccess = viewModel.generationError == nil && viewModel.lastGeneratedItem != nil
    }

    private func generateFlashcards() async {
        await viewModel.generateFlashcards()
        showingSuccess = viewModel.generationError == nil && viewModel.lastGeneratedItem != nil
    }

    private func generateQuiz() async {
        await viewModel.generateQuiz()
        showingSuccess = viewModel.generationError == nil && viewModel.lastGeneratedItem != nil
    }
}

// MARK: - Previews

#Preview("F011 Content studio") {
    NavigationStack {
        ContentStudioView(container: .previewing(), courseId: Course.sample.id)
    }
}
