//
//  MaterialEditView.swift
//  StudyForge
//
//  The edit sheet behind the "Edit" action — rename a material, retag it, or refile it under a
//  different course. Presented from the reader's toolbar and from the library row's menu, so
//  editing is reachable from wherever the material is in front of the student.
//
//  WHY A SHEET AND NOT INLINE EDITING
//  ----------------------------------
//  Renaming in place reads as "this is always editable", which invites an accidental edit of a
//  document's title while scrolling. A sheet is the app's established shape for a bounded change
//  (`BookmarkSaveSheet`, `MaterialFilterSheet`): Cancel leaves, Save commits, and there is exactly
//  one place responsible for the write.
//

import SwiftUI

struct MaterialEditView: View {

    @State private var viewModel: MaterialEditViewModel
    @Environment(\.dismiss) private var dismiss

    /// Called with the material as saved, so the caller can show the new title without a re-read.
    private let onSaved: (Material) -> Void

    init(
        material: Material,
        store: any MaterialStore,
        onSaved: @escaping (Material) -> Void
    ) {
        _viewModel = State(initialValue: MaterialEditViewModel(material: material, store: store))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {

                    if let error = viewModel.error {
                        SFErrorBanner(error: error, onRecover: { save() })
                    }

                    SFTextField(
                        label: viewModel.titleLabel,
                        text: $viewModel.title,
                        placeholder: viewModel.titlePlaceholder,
                        error: viewModel.titleError,
                        submitLabel: .next,
                        onSubmit: {}
                    )

                    SFTextField(
                        label: viewModel.tagsLabel,
                        text: $viewModel.tagsText,
                        placeholder: L10n.materialEditTagsPlaceholder.string,
                        hint: viewModel.tagsHint,
                        submitLabel: .next,
                        // Tags are typed as words, so capitalisation is a nuisance rather than a
                        // help here.
                        autocorrectionDisabled: true,
                        onSubmit: {}
                    )

                    SFTextField(
                        label: viewModel.courseLabel,
                        text: $viewModel.courseId,
                        placeholder: viewModel.coursePlaceholder,
                        hint: viewModel.courseHint,
                        submitLabel: .done,
                        autocorrectionDisabled: true,
                        onSubmit: { save() }
                    )

                    SFPrimaryButton(
                        title: viewModel.saveTitle,
                        isLoading: viewModel.isSaving,
                        isEnabled: viewModel.canSave,
                        action: { save() },
                        loadingTitle: viewModel.savingTitle
                    )
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.cancelTitle) { dismiss() }
                        .disabled(viewModel.isSaving)
                }
            }
        }
    }

    private func save() {
        Task {
            if let saved = await viewModel.save() {
                onSaved(saved)
                dismiss()
            }
        }
    }
}

// MARK: - Previews

#Preview("Edit material") {
    MaterialEditView(
        material: Material(
            title: "Lecture 4: Normalisation",
            courseId: "cs201",
            source: .pdf,
            text: "Body",
            tags: ["databases", "normalisation"]
        ),
        store: InMemoryMaterialStore(seededWith: Material.samples),
        onSaved: { _ in }
    )
}
