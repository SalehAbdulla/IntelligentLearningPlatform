//
//  CalendarAddView.swift
//  StudyForge
//
//  F06 — add one item to the calendar and see when its reminder comes.
//

import SwiftUI

struct CalendarAddView: View {

    let viewModel: CalendarViewModel

    @Environment(\.dismiss) private var dismiss

    @State private var kind: CalendarItem.Kind = .assignment
    @State private var title = ""
    @State private var course = ""
    @State private var date: Date
    @State private var isSaving = false

    init(viewModel: CalendarViewModel) {
        self.viewModel = viewModel
        // The same rule the view model states and the tests pin: 17:00 on the selected day, or the
        // next whole hour when 17:00 has gone — a default that is already past would be saved as a
        // Missed item.
        _date = State(initialValue: viewModel.suggestedDate(for: viewModel.selectedDay))
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s4) {
                    Text(L10n.calendarFieldType.string)
                        .font(.sfSubhead)
                        .foregroundStyle(ColorTokens.textSecondary)
                    SFChipFlow {
                        ForEach(CalendarItem.Kind.allCases, id: \.self) { option in
                            SFChoiceChip(title: typeTitle(option), isSelected: kind == option) {
                                kind = option
                            }
                        }
                    }

                    SFTextField(
                        label: L10n.calendarFieldTitle.string,
                        text: $title,
                        autocapitalization: .sentences,
                        autocorrectionDisabled: false
                    )
                    SFTextField(
                        label: L10n.calendarFieldCourse.string,
                        text: $course,
                        submitLabel: .done,
                        autocapitalization: .characters
                    )

                    DatePicker(
                        L10n.calendarFieldDate.string,
                        selection: $date,
                        in: viewModel.today...
                    )
                    .font(.sfBody)

                    if kind == .classSession {
                        Label(L10n.calendarWeekly.string, systemImage: "repeat")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }

                    Label(viewModel.reminderText(kind: kind, date: date), systemImage: "bell.fill")
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.successText)
                        .fixedSize(horizontal: false, vertical: true)

                    SFPrimaryButton(
                        title: L10n.calendarSave.string,
                        isEnabled: !trimmedTitle.isEmpty && !isSaving
                    ) { save() }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(L10n.calendarAdd.string)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                }
            }
        }
    }

    private func save() {
        isSaving = true
        let item = CalendarItem(
            kind: kind,
            title: trimmedTitle,
            course: course.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date
        )
        Task {
            if await viewModel.add(item) {
                dismiss()
            } else {
                isSaving = false
            }
        }
    }

    private func typeTitle(_ kind: CalendarItem.Kind) -> String {
        switch kind {
        case .classSession: L10n.calendarTypeClass.string
        case .exam: L10n.calendarTypeExam.string
        case .assignment: L10n.calendarTypeAssignment.string
        case .project: L10n.calendarTypeProject.string
        case .other: L10n.calendarTypeOther.string
        }
    }
}
