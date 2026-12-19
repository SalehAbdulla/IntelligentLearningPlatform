//
//  StudyPlanWizardView.swift
//  StudyForge
//
//  F06's four-step wizard — subjects, availability, deadline, intensity — presented as a sheet. The
//  view model explains why the collected input is a plain value type.
//

import SwiftUI

struct StudyPlanWizardView: View {

    @State private var viewModel: StudyPlanWizardViewModel
    @Environment(\.dismiss) private var dismiss

    /// Called once a plan has been generated, so the week view behind it can reload.
    let onGenerated: () -> Void

    init(store: any StudyPlanStore, onGenerated: @escaping () -> Void) {
        _viewModel = State(initialValue: StudyPlanWizardViewModel(store: store))
        self.onGenerated = onGenerated
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    Text(viewModel.stepIndicator)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    switch viewModel.step {
                    case .subjects: subjectsStep
                    case .availability: availabilityStep
                    case .deadline: deadlineStep
                    case .intensity: intensityStep
                    }

                    if let error = viewModel.error {
                        SFErrorBanner(error: error, onRecover: nil)
                    }

                    navigationButtons
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonCancel.string) { dismiss() }
                        .disabled(viewModel.isSaving)
                }
            }
        }
    }

    // MARK: Subjects

    private var subjectsStep: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(viewModel.subjectsHeading)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            SFTextField(
                label: viewModel.subjectPlaceholder,
                text: $viewModel.subjectText,
                placeholder: viewModel.subjectPlaceholder,
                submitLabel: .done,
                autocorrectionDisabled: false,
                onSubmit: { viewModel.addSubject() }
            )

            SFPrimaryButton(
                title: viewModel.addSubjectTitle,
                isEnabled: !viewModel.subjectText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                action: { viewModel.addSubject() }
            )

            if !viewModel.subjects.isEmpty {
                SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                    ForEach(viewModel.subjects, id: \.self) { subject in
                        subjectChip(subject)
                    }
                }
            }
        }
    }

    private func subjectChip(_ subject: String) -> some View {
        Button { viewModel.removeSubject(subject) } label: {
            HStack(spacing: Spacing.s1) {
                Text(subject)
                Image(systemName: "xmark")
            }
            .font(.sfCaption)
            .foregroundStyle(ColorTokens.onPrimaryContainer)
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .background(ColorTokens.primaryContainer, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(subject), \(L10n.commonDelete.string)")
    }

    // MARK: Availability — "When can you study?"

    private var availabilityStep: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(viewModel.availabilityTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(viewModel.availabilitySubtitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // The days, in the order the week reads here (Saturday first). Each chip is a real
            // Button and carries the `.isSelected` trait, so its state is SPOKEN rather than left
            // to be inferred from the fill — and `SFChoiceChip` also thickens the border when
            // selected, so no state rests on colour alone.
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(AvailabilityWeek.displayOrder, id: \.self) { weekday in
                    dayChip(weekday)
                }
            }

            partOfTheDay
            summaryLines
        }
    }

    /// One day chip: the day's short name, with a tick when it is selected.
    ///
    /// WHY THIS CHIP IS DRAWN HERE RATHER THAN BY `SFChoiceChip`
    /// --------------------------------------------------------
    /// The design puts a tick on a selected day, and `SFChoiceChip` renders a title only. That
    /// component is shared — the profile steps and the profile editor draw it for enrolled
    /// courses — and neither of those chips carries a glyph, so a tick added to the component
    /// would change two screens to serve one. Every value below is the component's own (caption
    /// type, s2/s3 padding, capsule, container fill, 1/1.5 border, 44 pt target), so this chip
    /// still looks like every other chip. When a second screen needs a leading glyph,
    /// `leadingSymbol` moves into `SFChoiceChip` and this body collapses back to the one-line
    /// call it replaces.
    ///
    /// THE TICK'S SLOT IS RESERVED IN BOTH STATES. A chip that grew when tapped would reflow the
    /// row — `SFChipFlow` is a first-fit flow and would faithfully shove the other six days
    /// sideways — so the glyph is laid out always and hidden with `.opacity(0)` when not selected.
    ///
    /// The spoken label stays the whole day name and the `.isSelected` trait still comes from the
    /// button itself: the tick is decoration, and nothing about the state rests on seeing it.
    private func dayChip(_ weekday: Int) -> some View {
        let isSelected = viewModel.isDaySelected(weekday)

        return Button {
            viewModel.toggleBlockedDay(weekday)
        } label: {
            HStack(spacing: Spacing.s1) {
                Image(systemName: "checkmark")
                    .font(.sfCaption)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)

                Text(AvailabilityWeek.abbreviatedName(for: weekday))
                    .font(.sfCaption)
                    .lineLimit(1)
            }
            .foregroundStyle(
                isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary
            )
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .background(
                isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .capsule
            )
            .overlay {
                Capsule()
                    .strokeBorder(
                        isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
            .frame(minHeight: Layout.minTouchTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // The chip shows the short form the design draws; VoiceOver gets the whole day name. The
        // selected state is a trait on the button, so nothing is announced twice.
        .accessibilityLabel(AvailabilityWeek.wideName(for: weekday))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Part of the day

    private var partOfTheDay: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.availabilityPartHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            // ONE choice for every selected day: four parts, plus the custom window. `SFRadioCard`
            // is a Button with a 44 pt minimum height, a heavier border when selected and the
            // `.isSelected` trait, and its detail line says which hours the option means.
            ForEach(AvailabilityPart.allCases, id: \.self) { part in
                SFRadioCard(
                    title: viewModel.partTitle(part),
                    detail: viewModel.partDetail(part),
                    isSelected: viewModel.isPartSelected(part)
                ) {
                    viewModel.select(part)
                }
            }

            SFRadioCard(
                title: viewModel.customHoursTitle,
                detail: viewModel.customHoursDetail,
                isSelected: viewModel.isCustomHoursSelected
            ) {
                viewModel.selectCustomHours()
            }

            if viewModel.isCustomHoursSelected {
                customWindowControls
            }
        }
    }

    /// The custom start and length, shown only while "Custom hours" is the chosen option.
    ///
    /// Two menu pickers rather than a wheel: each row keeps the 44 pt target, and each control
    /// carries its own spoken label so the pair is not two anonymous numbers.
    private var customWindowControls: some View {
        VStack(spacing: Spacing.s2) {
            pickerRow(title: viewModel.customStartTitle) {
                Picker(viewModel.customStartTitle, selection: $viewModel.customStartHour) {
                    ForEach(AvailabilityWindow.startHours, id: \.self) { hour in
                        Text(AvailabilityWindow.clockText(hour: hour)).tag(hour)
                    }
                }
            }

            pickerRow(title: viewModel.customDurationTitle) {
                Picker(viewModel.customDurationTitle, selection: $viewModel.customHourCount) {
                    ForEach(AvailabilityWindow.durationOptions, id: \.self) { hours in
                        Text(String(hours)).tag(hours)
                    }
                }
            }
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.m)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        }
    }

    private func pickerRow<Control: View>(
        title: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: Spacing.s3) {
            Text(title)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            control()
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityLabel(title)
        }
        .frame(minHeight: Layout.minTouchTarget)
    }

    // MARK: Summary

    /// The two lines the design puts under the choices.
    ///
    /// Both are absent when there is nothing to describe — no day selected, or a custom window that
    /// does not fit (the custom card says so in words, and Continue is disabled). A line reading
    /// ", 17:00 - 21:00" would be worse than no line at all.
    @ViewBuilder
    private var summaryLines: some View {
        if let summary = viewModel.availabilitySummary {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(summary)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let window = viewModel.availabilityWindowSummary {
                    Text(window)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // One focus stop: the two lines are one statement about one choice.
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Deadline

    private var deadlineStep: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            Text(viewModel.deadlineHeading)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Toggle(viewModel.noDeadlineTitle, isOn: Binding(
                get: { !viewModel.hasDeadline },
                set: { viewModel.hasDeadline = !$0 }
            ))
            .font(.sfBody)
            .tint(ColorTokens.primary)

            if viewModel.hasDeadline {
                DatePicker(
                    viewModel.deadlineHeading,
                    selection: $viewModel.deadline,
                    // The picker cannot scroll before today; the view model enforces the same rule
                    // on any path that never touches this control (see `deadlineIsValid`).
                    in: viewModel.deadlineMinimum...,
                    displayedComponents: .date
                )
                .font(.sfBody)
            }

            if !viewModel.subjects.isEmpty {
                perSubjectExamDates
            }
        }
    }

    // MARK: Per-course exam dates (F06)

    /// One exam-date row per subject the student entered on step 1.
    ///
    /// The copy is entirely reused: `plan.subjectsHeading` asks "What are you studying?", and every
    /// control is labelled with the subject itself, so this adds no localisation key. That is not
    /// laziness — `Core/Localisation/` sits in M1's OWNED_DIRS, so editing `L10n.swift` would put
    /// this commit outside M3's lane. If the team wants the word "exam" spelled out per row, M1
    /// adds a key and this becomes a one-line swap.
    ///
    /// Each row is optional because "this course has no exam yet" is a real answer. Forcing a date
    /// onto every subject would make the planner squeeze horizons the student never set.
    private var perSubjectExamDates: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(viewModel.subjectsHeading)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(viewModel.subjects, id: \.self) { subject in
                examDateRow(subject)
            }
        }
    }

    private func examDateRow(_ subject: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Toggle(subject, isOn: Binding(
                get: { viewModel.examDates[subject] != nil },
                set: { viewModel.setExamDate(enabled: $0, for: subject) }
            ))
            .font(.sfBody)
            .tint(ColorTokens.primary)

            if let date = viewModel.examDates[subject] {
                DatePicker(
                    subject,
                    selection: Binding(
                        get: { date },
                        set: { viewModel.setExamDate($0, for: subject) }
                    ),
                    displayedComponents: .date
                )
                .font(.sfBody)
            }
        }
    }

    // MARK: Intensity

    private var intensityStep: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            Text(viewModel.intensityHeading)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            SFSegmentedField(
                label: viewModel.intensityHeading,
                selection: $viewModel.intensity,
                options: StudyIntensity.allCases,
                title: { viewModel.intensityTitle($0) }
            )

            SFPrimaryButton(
                title: viewModel.generateTitle,
                isLoading: viewModel.isSaving,
                action: {
                    Task {
                        await viewModel.generate()
                        if viewModel.savedPlan != nil { onGenerated(); dismiss() }
                    }
                },
                loadingTitle: viewModel.generateTitle
            )
        }
    }

    // MARK: Navigation

    @ViewBuilder
    private var navigationButtons: some View {
        if !viewModel.isLastStep {
            HStack(spacing: Spacing.s3) {
                if viewModel.step != .subjects {
                    Button(viewModel.commonBackTitle) { viewModel.back() }
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }

                SFPrimaryButton(
                    title: viewModel.commonNextTitle,
                    isEnabled: viewModel.canContinue,
                    action: { viewModel.next() }
                )
            }
        }
    }
}

// MARK: - Previews

#Preview("G01 Study plan wizard") {
    StudyPlanWizardView(store: InMemoryStudyPlanStore()) {}
}