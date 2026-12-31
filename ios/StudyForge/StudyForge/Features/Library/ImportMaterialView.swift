//
//  ImportMaterialView.swift
//  StudyForge
//
//  C03 + C05 + C06 + C07 in one sheet — choose a source, extract on the device, then done or
//  failed. The view model says why the four designed screens are one.
//

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

// Accessibility: the two source cards are `SFRadioCard`s (each announces its title, detail and chosen
// state), every field is labelled by `SFTextField`, and the pasted-text area is a labelled text view, so
// the sheet reads as a set of controls rather than a run of labels and boxes.

struct ImportMaterialView: View {

    @State private var viewModel: ImportMaterialViewModel
    @State private var isChoosingPDF = false

    /// The photo the student picked, before it becomes bytes the view model can read.
    @State private var photoItem: PhotosPickerItem?

    /// Raised once something has been imported, so the library behind it can reload.
    let onImported: () -> Void

    /// C06's "Generate now": hands the JUST-imported material to the caller, which opens C11's
    /// action sheet for it. Optional — `nil` leaves the success state with `Done` alone, as it
    /// was before generation existed, so a preview or a caller with no generators is unchanged.
    let onGenerate: ((Material) -> Void)?

    @Environment(\.dismiss) private var dismiss

    init(
        store: any MaterialStore,
        media: any MediaStorageService,
        covers: (any MaterialCoverStore)? = nil,
        courseId: String? = nil,
        courseTitle: String? = nil,
        onImported: @escaping () -> Void,
        onGenerate: ((Material) -> Void)? = nil
    ) {
        _viewModel = State(
            initialValue: ImportMaterialViewModel(
                store: store,
                media: media,
                covers: covers,
                courseId: courseId,
                courseTitle: courseTitle
            )
        )
        self.onImported = onImported
        self.onGenerate = onGenerate
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {

                    if let imported = viewModel.imported {
                        successState(imported)
                    } else {
                        if let courseTitle = viewModel.courseTitle {
                            filingBanner(courseTitle)
                        }

                        sourceChoice

                        switch viewModel.source {
                        case .text:
                            pastedTextFields
                        case .photo:
                            photoChoice
                        case .pdf:
                            pdfChoice
                        case .link:
                            linkFields
                        }

                        if let error = viewModel.error {
                            SFErrorBanner(error: error, onRecover: nil)
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                        .disabled(viewModel.isImporting)
                }
            }
            .fileImporter(
                isPresented: $isChoosingPDF,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { result in
                guard case .success(let urls) = result, let url = urls.first else { return }
                Task { await importPDF(at: url) }
            }
            .alert(
                viewModel.duplicateTitle,
                isPresented: duplicatePrompt,
                presenting: viewModel.duplicate
            ) { _ in
                Button(viewModel.duplicateReplaceTitle) {
                    Task { await viewModel.replaceDuplicate() }
                }
                Button(viewModel.duplicateKeepBothTitle) {
                    Task { await viewModel.keepBoth() }
                }
                Button(L10n.commonCancel.string, role: .cancel) {
                    viewModel.cancelDuplicate()
                }
            } message: { _ in
                Text(viewModel.duplicateMessage)
            }
            .onChange(of: viewModel.didImport) { _, didImport in
                if didImport { finishIfImported() }
            }
        }
    }

    // MARK: Sections

    /// Two cards rather than the design's grid: with two sources a grid is two tiles wide, and the
    /// radio card is the control the design system already has for "pick one, and here is what it
    /// means".
    private var sourceChoice: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            SFRadioCard(
                title: L10n.importSourcePhotoTitle.string,
                detail: L10n.importSourcePhotoDetail.string,
                isSelected: viewModel.source == .photo
            ) {
                viewModel.source = .photo
            }

            SFRadioCard(
                title: viewModel.pasteTextTitle,
                detail: viewModel.pasteTextDetail,
                isSelected: viewModel.source == .text
            ) {
                viewModel.source = .text
            }

            SFRadioCard(
                title: viewModel.choosePdfTitle,
                detail: viewModel.choosePdfDetail,
                isSelected: viewModel.source == .pdf
            ) {
                viewModel.source = .pdf
            }

            // C05. Last of the four because it is the rarest, and because it is the only one that
            // keeps a reference rather than the material itself — a distinction the detail line makes
            // before the student picks it.
            SFRadioCard(
                title: viewModel.pasteLinkTitle,
                detail: viewModel.pasteLinkDetail,
                isSelected: viewModel.source == .link
            ) {
                viewModel.source = .link
            }
        }
    }

    /// C03's link source: paste a URL. Deliberately short — a link, an optional title, tags — because
    /// the page is stored as a reference, not read, so there is nothing else to ask about it.
    private var linkFields: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            SFTextField(
                label: viewModel.linkLabel,
                text: $viewModel.linkText,
                placeholder: viewModel.linkPlaceholder,
                hint: viewModel.linkHint,
                error: viewModel.linkError,
                keyboard: .URL,
                submitLabel: .next
            )

            SFTextField(
                label: viewModel.nameLabel,
                text: $viewModel.title,
                placeholder: viewModel.namePlaceholder,
                error: viewModel.titleError,
                autocapitalization: .sentences,
                autocorrectionDisabled: false
            )

            SFTextField(
                label: viewModel.tagsLabel,
                text: $viewModel.tagsText,
                hint: viewModel.tagsHint,
                submitLabel: .done
            )

            SFPrimaryButton(
                title: viewModel.linkSubmitTitle,
                isLoading: viewModel.isImporting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { Task { await importLink() } },
                loadingTitle: viewModel.submittingTitle
            )
        }
    }

    private var pastedTextFields: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            SFTextField(
                label: viewModel.nameLabel,
                text: $viewModel.title,
                placeholder: viewModel.namePlaceholder,
                error: viewModel.titleError,
                submitLabel: .next,
                autocapitalization: .sentences,
                autocorrectionDisabled: false,
                onSubmit: {}
            )

            pastedTextEditor

            SFTextField(
                label: viewModel.tagsLabel,
                text: $viewModel.tagsText,
                hint: viewModel.tagsHint,
                submitLabel: .done,
                autocorrectionDisabled: true,
                onSubmit: {}
            )

            SFPrimaryButton(
                title: viewModel.submitTitle,
                isLoading: viewModel.isImporting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { Task { await importPastedText() } },
                loadingTitle: viewModel.submittingTitle
            )
        }
    }

    /// A `TextEditor`, because pasted material is many lines — wearing the same field chrome as
    /// `SFTextField`, so it reads as the same kind of control rather than a different one.
    ///
    /// The minimum height is derived from the spacing scale rather than invented: a text area has
    /// to look like one, and four CTA-heights is enough to say so.
    private var pastedTextEditor: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.textLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            TextEditor(text: $viewModel.pastedText)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(minHeight: Spacing.s12 * 4)
                .scrollContentBackground(.hidden)
                .sfFieldBackground(hasError: viewModel.textError != nil)
                .accessibilityLabel(viewModel.textLabel)

            SFFieldFeedback(error: viewModel.textError, hint: viewModel.textHint)
        }
    }

    private var pdfChoice: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            SFTextField(
                label: viewModel.nameLabel,
                text: $viewModel.title,
                placeholder: viewModel.namePlaceholder,
                submitLabel: .done,
                autocapitalization: .sentences,
                autocorrectionDisabled: false,
                onSubmit: {}
            )

            SFTextField(
                label: viewModel.tagsLabel,
                text: $viewModel.tagsText,
                hint: viewModel.tagsHint,
                submitLabel: .done,
                autocorrectionDisabled: true,
                onSubmit: {}
            )

            // The file's own name becomes the title if nothing is typed, so this may be left blank.
            SFPrimaryButton(
                title: viewModel.choosePdfTitle,
                isLoading: viewModel.isImporting,
                isEnabled: viewModel.isSubmitEnabled,
                action: { isChoosingPDF = true },
                loadingTitle: viewModel.submittingTitle
            )
        }
    }

    // MARK: Actions

    private func importPastedText() async {
        await viewModel.importPastedText()
    }

    private func importLink() async {
        await viewModel.importPastedLink()
    }

    private func importPDF(at url: URL) async {
        await viewModel.importPDF(at: url)
    }

    /// Drives the duplicate alert off the view model, and clears the held import when it closes
    /// without a choice.
    private var duplicatePrompt: Binding<Bool> {
        Binding(
            get: { viewModel.isResolvingDuplicate },
            set: { if !$0 { viewModel.cancelDuplicate() } }
        )
    }

    /// Called once an import has actually landed (whether it was written straight away or after the
    /// student answered the duplicate prompt), so the sheet closes and the library reloads either way.
    private func finishIfImported() {
        // The library behind this sheet reloads immediately, but the SHEET stays open: C06 is a
        // real state — what was read, how much of it, and where it went — not a silent dismissal.
        // `Done` on the success card is what closes it.
        guard viewModel.didImport else { return }
        onImported()
    }

    // MARK: Photo, success, and the course banner

    /// The Photos source: a picker plus the one sentence that explains what happens to the image.
    /// The picker IS the control — a thumbnail the student could not change would be decoration.
    private var photoChoice: some View {
        PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
            Label(L10n.importChoosePhoto.string, systemImage: "photo.on.rectangle")
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .padding(Spacing.s4)
        }
        // Elevation lives OUTSIDE the label closure on purpose: `sfElevation` is main-actor
        // isolated and `PhotosPicker`'s label is a nonisolated closure, so calling it inside is a
        // Swift 6 region-isolation error rather than a style choice.
        .sfElevation(.card)
        .buttonStyle(.sfPress)
        .disabled(viewModel.isImporting)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self) else { return }
                await viewModel.importImage(data: data, fileName: "scan.jpg")
            }
        }
    }

    /// Where the material will land, when the sheet was opened from a course (C02's FAB).
    private func filingBanner(_ courseTitle: String) -> some View {
        Label(L10n.importFilingInto.string(courseTitle), systemImage: "folder")
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s3)
            .frame(minHeight: Spacing.s8)
            .background(ColorTokens.primaryContainer, in: .capsule)
            .accessibilityElement(children: .combine)
    }

    /// C06 — what was read, how much of it, where it went.
    private func successState(_ imported: ImportMaterialViewModel.Imported) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Label(L10n.importSuccessTitle.string, systemImage: "checkmark.seal.fill")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.successText)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(imported.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(L10n.importSuccessCharacters.string(imported.characterCount))
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)

                if let size = imported.sizeSummary {
                    Text(size)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                }

                if let course = viewModel.courseTitle {
                    Label(L10n.importFilingInto.string(course), systemImage: "folder")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                // D29: the source file goes to the media host when one is configured, and the
                // material carries a `storagePath` when that succeeded. `nil` reads as "on this
                // device only" — and it was silent before, so an import on a build with no
                // Cloudinary preset looked identical to one that had been backed up. Say so,
                // with the same copy the material viewer uses for the same state.
                if let material = viewModel.importedMaterial, !material.isInCloud {
                    Label(L10n.materialViewerLocalOnly.string, systemImage: "iphone")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .sfElevation(.raised)

            // C06's "Generate now": the shortcut the design leads with. Shown only when a
            // caller supplied a destination — a preview, or a screen with no generators, keeps
            // the success state as `Done` alone rather than a button that leads nowhere.
            if let onGenerate, let material = viewModel.importedMaterial {
                SFPrimaryButton(title: L10n.importSuccessGenerate.string) {
                    dismiss()
                    onGenerate(material)
                }
            }

            SFPrimaryButton(title: L10n.importSuccessDone.string) { dismiss() }
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Previews

#Preview("C03 Import material") {
    ImportMaterialView(store: InMemoryMaterialStore(), media: InMemoryMediaStorageService()) {}
}
