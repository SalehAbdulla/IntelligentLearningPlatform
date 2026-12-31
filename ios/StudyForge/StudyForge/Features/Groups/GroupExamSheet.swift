//
//  GroupExamSheet.swift
//  StudyForge
//
//  F09 — the group's exam editor, as ONE view.
//
//  WHY IT IS ITS OWN TYPE
//  ---------------------
//  The board opens this editor from TWO controls: the pencil on the countdown card when an exam is set,
//  and the "Set date" button on the card when none is. Both go through `beginEditingExam(_:)` and both
//  must land on the same words — and this sheet is the one that used to ask "When are your exams?" as
//  BOTH its navigation title and its field label, because a single borrowed catalogue key served both
//  jobs while the field was really asking for a NAME.
//
//  One view, and the copy read in exactly one place, is what makes a third entry point impossible to
//  give its own wording: there is only one sheet for it to point at.
//

import SwiftUI

/// The owner-visible exam editor: the exam or subject's NAME, and its date.
///
/// Every word arrives as a parameter rather than being looked up here, the same way `GroupConfirmations`
/// is built: it keeps the catalogue reads in the view model (one source of copy per feature) and keeps
/// this view's body small enough for the compiler to solve in one go.
struct GroupExamSheet: View {

    /// The navigation title — "Exam countdown", the same words the card's overline uses.
    let title: String
    /// The field's label — "Exam or subject name". NOT the sheet's title: the sheet names the feature,
    /// the field names what is being typed.
    let nameLabel: String
    /// The example shown in the empty field.
    let namePlaceholder: String
    /// The date row's label — "Exam date".
    let dateLabel: String
    let doneTitle: String
    let deleteTitle: String
    let cancelTitle: String
    /// Whether the delete control is offered at all. A delete for something that does not exist is a
    /// control that cannot do anything, so the card only offers it once an exam is set.
    let showsDelete: Bool

    @Binding var name: String
    @Binding var date: Date

    let onSave: () -> Void
    let onDelete: () -> Void
    let onCancel: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    SFTextField(
                        label: nameLabel,
                        text: $name,
                        placeholder: namePlaceholder,
                        submitLabel: .done,
                        autocorrectionDisabled: false,
                        // The keyboard's Done does nothing, exactly as before this view existed: the
                        // visible button is the way to save.
                        onSubmit: {}
                    )

                    DatePicker(dateLabel, selection: $date, displayedComponents: .date)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .tint(ColorTokens.primary)

                    SFPrimaryButton(title: doneTitle, action: onSave)

                    if showsDelete {
                        Button(role: .destructive, action: onDelete) {
                            Text(deleteTitle)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.error)
                                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background { ColorTokens.surface.ignoresSafeArea() }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle, action: onCancel)
                }
            }
        }
    }
}
