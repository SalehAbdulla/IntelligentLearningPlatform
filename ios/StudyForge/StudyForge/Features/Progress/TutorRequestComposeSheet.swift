//
//  TutorRequestComposeSheet.swift
//  StudyForge
//
//  F07 — the two sheets behind "Ask tutor" and "Book a session", raised from a subject's detail
//  screen.
//
//  ONE SHEET, TWO FORMS
//  --------------------
//  The two differ by one control and one rule: a question needs words, a booking needs a future
//  date and treats its words as optional. Building them as one sheet keeps the field, the counter,
//  the error banner and the save action identical in both, so a fix to any of those lands in both
//  places at once.
//
//  ACCESSIBILITY
//  -------------
//  The editor is labelled with its field name, the placeholder is decorative (VoiceOver would
//  otherwise read it as the field's value), the date control keeps its visible label as its
//  accessible name, and the character count is its own statement rather than colour-only feedback.
//

import SwiftUI

struct TutorRequestComposeSheet: View {

    @State private var viewModel: TutorRequestComposeViewModel
    @Environment(\.dismiss) private var dismiss

    /// Called after the write succeeded, so the subject screen can show its confirmation and
    /// refresh the list. Called before dismissal, so the screen behind is already correct.
    private let onSaved: () -> Void

    init(
        store: any TutorRequestStore,
        subject: String,
        kind: TutorRequestKind,
        onSaved: @escaping () -> Void = {}
    ) {
        self.onSaved = onSaved
        _viewModel = State(initialValue: TutorRequestComposeViewModel(
            store: store,
            subject: subject,
            kind: kind
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    if let error = viewModel.error {
                        SFErrorBanner(error: error, onRecover: { Task { await save() } })
                    }

                    messageField

                    if let validation = viewModel.validationMessage, viewModel.shouldShowValidation {
                        Text(validation)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.error)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if viewModel.kind == .session {
                        dateField
                    }

                    Text(viewModel.deviceNote)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    SFPrimaryButton(
                        title: viewModel.saveTitle,
                        isLoading: viewModel.isSaving,
                        isEnabled: viewModel.canSave,
                        action: { Task { await save() } },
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
                    Button(L10n.commonCancel.string) { dismiss() }
                }
            }
            .interactiveDismissDisabled(viewModel.isSaving)
        }
    }

    // MARK: Message

    /// The multiline field. The placeholder is drawn only while the editor is empty and is hidden
    /// from VoiceOver, because the field's own label already names it.
    private var messageField: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.fieldLabel)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            ZStack(alignment: .topLeading) {
                if viewModel.message.isEmpty {
                    Text(viewModel.fieldPlaceholder)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .padding(Spacing.s3)
                        .accessibilityHidden(true)
                }

                TextEditor(text: $viewModel.message)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: Spacing.s12 * 3)
                    .padding(Spacing.s2)
                    .accessibilityLabel(viewModel.fieldLabel)
            }
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))

            // The count is a statement, not decoration — and it turns warning-coloured only when
            // the sentence below it also says what is wrong, so colour is never the only signal.
            Text(viewModel.characterCountText)
                .font(.sfCaption)
                .foregroundStyle(
                    viewModel.isOverLimit ? ColorTokens.warningText : ColorTokens.textSecondary
                )
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Date

    /// The session date and time. The lower bound is the view model's clock, so a past minute is
    /// not offerable — the same value validation refuses, not a second opinion.
    private var dateField: some View {
        DatePicker(
            viewModel.dateLabel,
            selection: $viewModel.preferredDate,
            in: viewModel.earliestSelectableDate...,
            displayedComponents: [.date, .hourAndMinute]
        )
        .font(.sfCallout)
        .tint(ColorTokens.primary)
    }

    // MARK: Saving

    private func save() async {
        await viewModel.save()
        if viewModel.didSave {
            onSaved()
            dismiss()
        }
    }
}

// MARK: - Previews

#Preview("Ask tutor") {
    TutorRequestComposeSheet(
        store: InMemoryTutorRequestStore(),
        subject: "Database Systems",
        kind: .question
    )
}

#Preview("Book a session") {
    TutorRequestComposeSheet(
        store: InMemoryTutorRequestStore(),
        subject: "Database Systems",
        kind: .session
    )
}
