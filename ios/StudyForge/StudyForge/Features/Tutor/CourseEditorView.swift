//
//  CourseEditorView.swift
//  StudyForge
//
//  J03 — `101_Tutor_Course_Create_Edit_{M2}` (docs/03 §J, P0). Create AND edit share this screen.
//
//  REBUILT (step 1, 19 Dec 2026). The old layout was a bare ScrollView of text fields and two
//  labelled DatePickers whose leading labels pushed each row wider than the screen (the fields
//  ran to the trailing edge and the labels clipped at the leading edge); validation was drawn on
//  first appearance; Save sat in the scroll and was clipped; there was no Cancel, no sheet
//  detent, no dirty check.
//
//  Now: grouped cards at 16 pt margins (Details / Term / Cover colour / Joining), field-level
//  errors ONLY after the field was edited or Save was attempted, a toolbar Cancel + Save, a
//  pinned bottom Save via `.safeAreaInset` (rides the keyboard, never clipped), the sheet's
//  large detent + drag indicator, and a discard confirmation when there are unsaved edits.
//

import SwiftUI

struct CourseEditorView: View {

    let container: AppContainer

    @State private var viewModel: CourseEditorViewModel

    @Environment(\.dismiss) private var dismiss

    /// Per-field "has the user interacted yet" flags: a validation line appears only once the
    /// field was edited, or once Save was attempted (which fails). Never on first appearance.
    @State private var nameEdited = false
    @State private var codeEdited = false
    @State private var didAttemptSave = false

    /// Unsaved edits → dismissing asks for confirmation.
    @State private var isDirty = false
    @State private var isConfirmingDiscard = false

    @FocusState private var focusedField: Field?
    private enum Field: Hashable { case name, code }

    /// - Parameter previewValidation: preview-only. Starts with the name field already "edited"
    ///   so a preview can render the inline error state the user sees after typing. The app never
    ///   passes `true`.
    init(container: AppContainer, course: Course?, previewValidation: Bool = false) {
        self.container = container
        _viewModel = State(initialValue: CourseEditorViewModel(
            uid: container.session?.id ?? "",
            store: container.courses,
            existing: course,
            // A new course opens its shared public subject group (F09) — the editor hands the
            // view model the group store and the tutor's own name so the group names them.
            groups: container.groups,
            tutorName: container.session?.displayName ?? ""
        ))
        _nameEdited = State(initialValue: previewValidation)
    }

    /// The view model returns ONE message naming the missing field; this splits it so the line
    /// sits under that field (the view model already owns the wording — no text is invented).
    private var nameError: String? {
        CourseEditorValidation.fieldError(viewModel.validationMessage,
                                          matches: L10n.tutorNameRequired.string,
                                          edited: nameEdited, attemptedSave: didAttemptSave)
    }
    private var codeError: String? {
        CourseEditorValidation.fieldError(viewModel.validationMessage,
                                          matches: L10n.tutorCodeRequired.string,
                                          edited: codeEdited, attemptedSave: didAttemptSave)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error)
                }
                detailsCard
                termCard
                colourCard
                joiningCard
            }
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Spacing.s4)
            .padding(.bottom, Spacing.s6)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomSaveBar }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isDirty)
        .onChange(of: viewModel.name) { _, _ in nameEdited = true; isDirty = true }
        .onChange(of: viewModel.code) { _, _ in codeEdited = true; isDirty = true }
        .onChange(of: viewModel.colourIndex) { _, _ in isDirty = true }
        .onChange(of: viewModel.enrolmentMode) { _, _ in isDirty = true }
        .onChange(of: viewModel.termStart) { _, _ in isDirty = true }
        .onChange(of: viewModel.termEnd) { _, _ in isDirty = true }
        .confirmationDialog(
            L10n.tutorDiscardTitle.string,
            isPresented: $isConfirmingDiscard,
            titleVisibility: .visible
        ) {
            Button(L10n.tutorDiscardConfirm.string, role: .destructive) { dismiss() }
            Button(L10n.commonKeepEditing.string, role: .cancel) {}
        } message: {
            Text(L10n.tutorDiscardBody.string)
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(L10n.commonCancel.string) { attemptDismiss() }
                .accessibilityLabel(L10n.commonCancel.string)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: save) {
                if viewModel.isSaving {
                    ProgressView()
                } else {
                    Text(viewModel.saveTitle).fontWeight(.semibold)
                }
            }
            .disabled(!viewModel.canSave || viewModel.isSaving)
            .accessibilityLabel(viewModel.saveTitle)
        }
    }

    /// The pinned bottom Save: full width, 52 pt, accent gradient — a safe-area inset rides the
    /// keyboard and the home indicator, and it cannot be scrolled off (the old in-scroll button
    /// was clipped at the bottom).
    private var bottomSaveBar: some View {
        VStack(spacing: 0) {
            Rectangle().fill(ColorTokens.hairline).frame(height: 1)
            Button(action: save) {
                Group {
                    if viewModel.isSaving {
                        HStack(spacing: Spacing.s2) {
                            ProgressView().tint(.white)
                            Text(viewModel.savingTitle)
                        }
                    } else {
                        Text(viewModel.saveTitle)
                    }
                }
                .font(.sfTitleS)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(.sfPress)
            .disabled(!viewModel.canSave || viewModel.isSaving)
            .opacity(viewModel.canSave ? 1 : 0.45)
            .background(Gradients.accentFill, in: .rect(cornerRadius: Radius.m, style: .continuous))
            .accessibilityLabel(viewModel.saveTitle)
            .padding(.horizontal, Layout.screenMargin)
            .padding(.vertical, Spacing.s2)
        }
        .background(ColorTokens.surface)
    }

    private func attemptDismiss() {
        if isDirty { isConfirmingDiscard = true } else { dismiss() }
    }

    // MARK: Groups

    /// A grouped card: the title-case section header above the card surface with a hairline.
    @ViewBuilder
    private func card<Content: View>(_ heading: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            SFSectionHeader(title: heading)
            VStack(alignment: .leading, spacing: 0) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l, style: .continuous))
                .sfHairline(radius: Radius.l)
        }
    }

    private var detailsCard: some View {
        card(L10n.tutorSectionDetails.string) {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                SFTextField(
                    label: viewModel.nameLabel,
                    text: $viewModel.name,
                    placeholder: viewModel.namePlaceholder,
                    error: (nameEdited || didAttemptSave) ? nameError : nil
                )
                .focused($focusedField, equals: .name)

                SFTextField(
                    label: viewModel.codeLabel,
                    text: $viewModel.code,
                    placeholder: viewModel.codePlaceholder,
                    error: (codeEdited || didAttemptSave) ? codeError : nil,
                    autocapitalization: .characters
                )
                .focused($focusedField, equals: .code)
            }
            .padding(Spacing.s4)
        }
    }

    /// Start / end: a plain label + compact date picker per row. `labelsHidden()` means the
    /// system label no longer pushes the row wider than the screen (the old DatePicker with a
    /// leading title was what clipped).
    private var termCard: some View {
        card(L10n.tutorSectionTerm.string) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.s3) {
                    Text(viewModel.termStartLabel)
                        .font(.sfBody).foregroundStyle(ColorTokens.textPrimary)
                    Spacer(minLength: Spacing.s2)
                    DatePicker("", selection: $viewModel.termStart, displayedComponents: .date)
                        .labelsHidden().tint(ColorTokens.primary)
                        .accessibilityLabel(viewModel.termStartLabel)
                }
                .padding(Spacing.s4)

                Rectangle().fill(ColorTokens.hairline).frame(height: 1)
                    .padding(.leading, Spacing.s4)

                HStack(spacing: Spacing.s3) {
                    Text(viewModel.termEndLabel)
                        .font(.sfBody).foregroundStyle(ColorTokens.textPrimary)
                    Spacer(minLength: Spacing.s2)
                    DatePicker("", selection: $viewModel.termEnd, displayedComponents: .date)
                        .labelsHidden().tint(ColorTokens.primary)
                        .accessibilityLabel(viewModel.termEndLabel)
                }
                .padding(Spacing.s4)
            }
        }
    }

    /// Eight swatches, 44 pt targets; the selected one gets a ring + checkmark (not colour alone).
    private var colourCard: some View {
        card(viewModel.coverColourTitle) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.s2), count: 4),
                      spacing: Spacing.s3) {
                ForEach(0..<CourseColour.count, id: \.self) { index in
                    swatch(index)
                }
            }
            .padding(Spacing.s4)
        }
    }

    private func swatch(_ index: Int) -> some View {
        let isSelected = viewModel.colourIndex == index
        let name = CourseColour.name(at: index)
        return Button {
            viewModel.colourIndex = index
        } label: {
            ZStack {
                Circle()
                    .fill(CourseColour.colour(at: index))
                    .frame(width: 32, height: 32)
                if isSelected {
                    Circle().strokeBorder(ColorTokens.textPrimary, lineWidth: 2)
                        .frame(width: 38, height: 38)
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ColorTokens.textPrimary)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// The three enrolment modes as ONE grouped card of rows (radio + accent stroke when chosen).
    private var joiningCard: some View {
        card(viewModel.enrolmentLabel) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(viewModel.modes.enumerated()), id: \.element) { index, mode in
                    if index > 0 {
                        Rectangle().fill(ColorTokens.hairline).frame(height: 1)
                            .padding(.leading, 56)
                    }
                    modeRow(mode)
                }
            }
        }
    }

    private func modeRow(_ mode: EnrolmentMode) -> some View {
        let isSelected = viewModel.enrolmentMode == mode
        return Button {
            viewModel.enrolmentMode = mode
        } label: {
            HStack(spacing: Spacing.s3) {
                Image(systemName: mode.symbolName)
                    .font(.sfFootnote.weight(.semibold))
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(isSelected ? ColorTokens.primaryContainer : ColorTokens.surface, in: .rect(cornerRadius: Radius.s, style: .continuous))
                    .accessibilityHidden(true)
                Text(viewModel.modeName(mode))
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: Spacing.s2)
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.s4)
            .frame(minHeight: 52)
            .contentShape(.rect)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                        .strokeBorder(ColorTokens.primary, lineWidth: 1.5)
                        .padding(Spacing.s1)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Actions

    private func save() {
        didAttemptSave = true
        guard viewModel.canSave else { return }
        Task {
            if await viewModel.save() { dismiss() }
        }
    }
}

// MARK: - Field-level validation (pure)

/// When a field's inline validation message is shown.
///
/// The view model's `validationMessage` is a *computed* fact — it is already non-nil for an
/// empty form. Drawing it on first appearance is what the old editor did, and a red line under a
/// pristine form is a reprimand nobody earned. This is the rule the view follows and the test
/// pins: a field shows its message only once that field was edited, or once Save was attempted
/// (which fails). No message before interaction.
enum CourseEditorValidation {

    static func fieldError(_ message: String?, matches expected: String,
                           edited: Bool, attemptedSave: Bool) -> String? {
        guard let message, message == expected else { return nil }
        return (edited || attemptedSave) ? message : nil
    }
}

// MARK: - Previews

#Preview("J03 New course") {
    NavigationStack {
        CourseEditorView(container: .previewing(), course: nil)
    }
}

#Preview("J03 Edit course") {
    NavigationStack {
        CourseEditorView(container: .previewing(), course: Course.sample)
    }
}

#Preview("J03 Validation error (after editing the name)") {
    NavigationStack {
        CourseEditorView(container: .previewing(), course: nil, previewValidation: true)
    }
}

#Preview("J03 New course: AX3") {
    NavigationStack {
        CourseEditorView(container: .previewing(), course: nil)
    }
    .dynamicTypeSize(.accessibility3)
}

#Preview("J03 New course: iPhone SE") {
    NavigationStack {
        CourseEditorView(container: .previewing(), course: nil)
    }
    .previewDevice("iPhone SE (3rd generation)")
}
