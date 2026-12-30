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
    @State private var isPlanningDay = false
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
                    // The design's four-segment progress bar, then the step's own line. The hint
                    // replaces the bare count on step 2, because that is the step that needs to
                    // say what to do; every other step keeps "Step x of y".
                    stepBar

                    Text(viewModel.step == .availability ? viewModel.stepHint : viewModel.stepIndicator)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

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
            .sheet(isPresented: $isPlanningDay) {
                StudyBlocksView(blocks: viewModel.blockDraft) { blocks in
                    viewModel.updateBlocks(blocks)
                }
            }
            // The classes the last plan carries, so the conflict card is grounded in real blocks.
            .task { await viewModel.loadBlocks() }
        }
    }

    // MARK: Step bar

    /// Four segments, the current one filled — the design's progress bar.
    ///
    /// Decorative for VoiceOver: the step is already spoken as "Step 2 of 4" in the line beneath,
    /// and a second announcement of the same fact would be noise. Each segment keeps its colour
    /// AND its width, so nothing about the progress rests on hue alone.
    private var stepBar: some View {
        HStack(spacing: Spacing.s1) {
            ForEach(StudyPlanWizardViewModel.Step.allCases, id: \.self) { step in
                Capsule()
                    .fill(step.rawValue <= viewModel.step.rawValue
                          ? ColorTokens.primary
                          : ColorTokens.outline)
                    .frame(height: Spacing.s1)
            }
        }
        .accessibilityHidden(true)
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
            customHoursRow
            summaryCard
            conflictCard
            planDayRow
        }
    }

    /// One day chip in a FIXED square: the label stays centred in both states, and the tick is a
    /// badge drawn inside that square when the day is selected.
    ///
    /// WHY THE FRAME IS FIXED. "Centred when unselected" and "the tick does not shift the layout"
    /// are the same requirement read twice: if the tick were laid out beside the label, its space
    /// would have to be reserved (leaving the label off-centre) or added on selection (reflowing
    /// the row, because `SFChipFlow` is a first-fit flow). A fixed 44 pt square centred on the
    /// label leaves the label centred always, and an overlay tick costs no layout at all.
    ///
    /// WHY NOT `SFChoiceChip`. It renders a title only, it is shared (the profile steps and the
    /// profile editor draw it for enrolled courses), and neither of those carries a glyph — so a
    /// tick added there would change two screens to serve one. Every value below is that
    /// component's own (caption type, container fill, 1/1.5 border, 44 pt target).
    private func dayChip(_ weekday: Int) -> some View {
        let isSelected = viewModel.isDaySelected(weekday)

        return Button {
            viewModel.toggleBlockedDay(weekday)
        } label: {
            Text(AvailabilityWeek.abbreviatedName(for: weekday))
                .font(.sfCaption)
                .lineLimit(1)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .foregroundStyle(
                    isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary
                )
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
                .overlay(alignment: .topTrailing) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.primary)
                            .background(ColorTokens.primaryContainer, in: .circle)
                            .padding(Spacing.s1)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // The chip shows the short form the design draws; VoiceOver gets the whole day name, and
        // the selected state is a trait on the button, so nothing is announced twice.
        .accessibilityLabel(AvailabilityWeek.wideName(for: weekday))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Part of the day

    /// One choice for every selected day, as the design's 2x2 grid: title, its hours, and a tick
    /// on the chosen card.
    private var partOfTheDay: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.availabilityPartHeading)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .textCase(.uppercase)
                .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: Spacing.s3),
                    GridItem(.flexible(), spacing: Spacing.s3),
                ],
                spacing: Spacing.s3
            ) {
                ForEach(AvailabilityPart.allCases, id: \.self) { part in
                    partCard(part)
                }
            }
        }
    }

    /// One cell of the 2x2 grid.
    ///
    /// Colour is never the only signal: the selected card also carries a filled tick and the
    /// `.isSelected` trait, and its border thickens — the same three-signal rule `SFRadioCard` and
    /// `SFChoiceChip` follow. The tick is inside the card's own layout rather than beside the
    /// title, so the grid's two columns stay equal.
    private func partCard(_ part: AvailabilityPart) -> some View {
        let isSelected = viewModel.isPartSelected(part)

        return Button {
            viewModel.select(part)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.s1) {
                    Text(viewModel.partTitle(part))
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 0)

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.sfBody)
                        .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                        .accessibilityHidden(true)
                }

                Text(viewModel.partDetail(part))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .padding(Spacing.s3)
            .background(
                isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                in: .rect(cornerRadius: Radius.m)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(
                        isSelected ? ColorTokens.primary : ColorTokens.outline,
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(viewModel.partTitle(part)), \(viewModel.partDetail(part))")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// The dashed "Custom hours ›" row. Tapping it selects the custom window; the pickers appear
    /// beneath it, in place, so the choice and its two numbers stay together.
    private var customHoursRow: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Button {
                viewModel.selectCustomHours()
            } label: {
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.customHoursTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)

                    Spacer(minLength: Spacing.s2)

                    // Nothing when there is nothing to say: an unselected option whose stale draft
                    // does not fit has no window in force, and printing one would describe a choice
                    // the student has not made.
                    if !viewModel.customHoursDetail.isEmpty {
                        Text(viewModel.customHoursDetail)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                .padding(Spacing.s3)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.m)
                        .strokeBorder(
                            viewModel.isCustomHoursSelected ? ColorTokens.primary : ColorTokens.outline,
                            style: StrokeStyle(lineWidth: 1, dash: [6, 4])
                        )
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                viewModel.customHoursDetail.isEmpty
                    ? viewModel.customHoursTitle
                    : "\(viewModel.customHoursTitle), \(viewModel.customHoursDetail)"
            )
            .accessibilityAddTraits(viewModel.isCustomHoursSelected ? [.isButton, .isSelected] : .isButton)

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

    // MARK: Summary, conflict and the day planner

    /// The summary card: "3 days · Evening · about 12 h a week", then the days and the window.
    ///
    /// Both lines are absent when there is nothing to describe — no day selected, or a custom
    /// window that does not fit (that row says so in words, and Continue is disabled). A card
    /// reading ", 17:00 - 21:00" would be worse than no card at all.
    @ViewBuilder
    private var summaryCard: some View {
        if let summary = viewModel.availabilitySummary {
            VStack(alignment: .leading, spacing: Spacing.s2) {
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
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(ColorTokens.outline, lineWidth: 1)
            }
            // One focus stop: the two lines are one statement about one choice.
            .accessibilityElement(children: .combine)
        }
    }

    /// The red conflict card: how many classes sit inside the chosen window, which ones, and the
    /// way to change them.
    ///
    /// The count and the sentences come from `StudyBlockConflicts` over the student's real class
    /// blocks, so the headline cannot claim one number while the list shows another. The button
    /// opens the Blocks screen — where a class can be moved or deleted — which is the honest
    /// reading of the design's "Move it or keep it anyway".
    @ViewBuilder
    private var conflictCard: some View {
        if let title = viewModel.conflictTitle {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Label {
                    Text(title)
                        .font(.sfBodyEmph)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill")
                }
                .foregroundStyle(ColorTokens.error)

                ForEach(viewModel.conflicts) { conflict in
                    Text(viewModel.conflictLine(conflict))
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button(L10n.planEditAvailability.string) { isPlanningDay = true }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.error.opacity(0.10), in: .rect(cornerRadius: Radius.m))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(ColorTokens.error.opacity(0.35), lineWidth: 1)
            }
            .accessibilityElement(children: .contain)
        }
    }

    /// The design's dashed "Plan your day ›" entry into the Blocks screen.
    private var planDayRow: some View {
        Button {
            isPlanningDay = true
        } label: {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "calendar.day.timeline.left")
                Text(L10n.planBlocksTitle.string)
                    .font(.sfBodyEmph)
                Spacer(minLength: Spacing.s2)
                Image(systemName: "chevron.right")
                    .font(.sfFootnote)
            }
            .foregroundStyle(ColorTokens.primary)
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(ColorTokens.outline, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
                    // The step's heading now names BOTH halves of the step — the project deadline
                    // and the exam dates — so the picker keeps a label of its own instead of
                    // repeating it. `plan.dates.project` is the same "Project due" the date rows use.
                    L10n.planDatesProject.string,
                    selection: $viewModel.deadline,
                    // The picker cannot scroll before today; the view model enforces the same rule
                    // on any path that never touches this control (see `deadlineIsValid`).
                    in: viewModel.deadlineMinimum...,
                    displayedComponents: .date
                )
                .font(.sfBody)

                Text(L10n.planDatesProjectHint.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !viewModel.subjects.isEmpty {
                perSubjectExamDates
            }
        }
    }

    // MARK: Per-course exam dates (F06)

    /// One exam-date row per subject the student entered on step 1.
    ///
    /// Each row is optional because "this course has no exam yet" is a real answer. Forcing a date
    /// onto every subject would make the planner squeeze horizons the student never set.
    private var perSubjectExamDates: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            Text(L10n.planDatesExamHeading.string)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(L10n.planDatesExamHint.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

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
                    // The toggle above already names the subject; this row is its date.
                    L10n.planExamDateLabel.string,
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