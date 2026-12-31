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

    /// What the reminder line says for the date and type on screen.
    ///
    /// Read once, here, because the line's COLOUR and GLYPH are chosen from what it says.
    private var reminderText: String {
        viewModel.reminderText(kind: kind, date: date)
    }

    /// Whether the chosen date leaves no reminder ahead of it.
    ///
    /// The view model answers three different things through one function — the moment of the next
    /// reminder, that reminders are switched off, or that the date is already past. Compared against
    /// the catalogue's own sentence rather than an English literal, so the rule holds in any
    /// language and cannot drift from the wording `reminderText` returns.
    private var reminderHasPassed: Bool {
        reminderText == L10n.planDatesReminderPassed.string
    }

    /// A warning glyph for the one answer the student has to act on, the bell for the two that are
    /// simply information. Shape before colour, the same rule the achievements cards follow.
    private var reminderIcon: String {
        reminderHasPassed ? "exclamationmark.triangle.fill" : "bell.fill"
    }

    /// Amber for the passed deadline, success green for a reminder that will fire.
    ///
    /// `warningText`, never `warning`: the fill token is 3.3:1 against the surface and this is TEXT.
    private var reminderTint: Color {
        reminderHasPassed ? ColorTokens.warningText : ColorTokens.successText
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

                    Label(reminderText, systemImage: reminderIcon)
                        .font(.sfCallout)
                        .foregroundStyle(reminderTint)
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
