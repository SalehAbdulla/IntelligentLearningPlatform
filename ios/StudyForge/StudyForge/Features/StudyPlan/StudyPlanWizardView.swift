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
                        // G05's recovery action: Retry reruns the SAME command. Every answer is still in
                        // the wizard, so repeating the generation is the correct operation — and it is
                        // the one the error's own `recoveryAction` ("Try again") promises.
                        SFErrorBanner(
                            error: error,
                            onRecover: { Task { await viewModel.generate() } },
                            recoverTitle: viewModel.retryTitle
                        )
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
            // F06-C. Presented from the wizard, not from the generating step, so cancelling returns
            // the student to the plan they were about to create with every answer still filled in.
            .sheet(isPresented: isShortfallPresented) { shortfallSheet }
        }
    }

    /// `shortfall` is `private(set)` on the view model, so the sheet is bound to its PRESENCE and
    /// dismissal routes back through the view model — which is what clears it. A binding that wrote
    /// the property directly would let the view decide when the question is over.
    private var isShortfallPresented: Binding<Bool> {
        Binding(
            get: { viewModel.shortfall != nil },
            set: { presented in if !presented { viewModel.cancelGeneration() } }
        )
    }

    @ViewBuilder
    private var shortfallSheet: some View {
        if let shortfall = viewModel.shortfall {
            StudyPlanShortfallView(
                title: viewModel.shortfallTitle,
                bodyText: viewModel.shortfallBody,
                requestedTitle: viewModel.requestedRowTitle(shortfall.requestedMinutes),
                schedulableTitle: viewModel.schedulableRowTitle(shortfall.schedulableMinutes),
                missingAmount: viewModel.durationTitle(shortfall.missingMinutes),
                amountLabel: viewModel.shortfallTitle,
                noSessionsTitle: viewModel.noSessionsSchedulableTitle,
                showsNoSessions: shortfall.schedulableMinutes == 0,
                acceptTitle: viewModel.acceptPartialTitle,
                adjustTitle: viewModel.editAvailabilityTitle,
                cancelTitle: viewModel.cancelTitle,
                canAcceptPartial: viewModel.partialPlanPolicy.permitsPersistence,
                isSaving: viewModel.isSaving,
                onAccept: {
                    Task {
                        await viewModel.acceptPartialPlan()
                        // Only leave the wizard once the store accepted the partial plan; a failed
                        // write keeps the sheet open with the reason behind it.
                        if viewModel.savedPlan != nil { onGenerated(); dismiss() }
                    }
                },
                onAdjust: { viewModel.adjustAvailability() },
                onCancel: { viewModel.cancelGeneration() }
            )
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

    // MARK: Availability

    private var availabilityStep: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            // The question is asked ONCE. `SFSegmentedField` draws its own caption, so a heading in
            // the same string printed "How many hours a week?" twice on one screen. The caption
            // stays because it is bound to the control it names; the heading above it is gone.
            // No new key: the surviving string is the existing `plan.availabilityHeading`.
            SFSegmentedField(
                label: viewModel.availabilityHeading,
                selection: $viewModel.weeklyHours,
                options: [4, 8, 12, 16, 20],
                title: { "\($0)" }
            )

            // G02, part one: the days the student cannot study. The hours above say HOW MUCH
            // time exists; these chips say WHERE it may not go. No new copy: weekday names come
            // from the system's own localisation (the same `.formatted(.dateTime.weekday)`
            // facility the progress bars use), and state is carried by icon, colour and strike
            // rather than by words this key set does not have.
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                // Same order as the availability grid — rotate from the locale's first weekday, so
                // Bahrain reads Sat…Fri rather than the Calendar's fixed Sun…Sat numbering.
                ForEach(weekdaysInCalendarOrder, id: \.self) { weekday in
                    weekdayChip(weekday)
                }
            }

            // F06-A — the 7 × 18 hourly grid, under the two controls that already shape the week:
            // the hours say HOW MUCH, the chips say WHERE NOT, and the grid says WHEN.
            availabilityGrid
        }
    }

    /// The availability grid plus the honest capacity readout (F06-B).
    ///
    /// The readout is deliberately two numbers and not a verdict: "Requested: 480 min ·
    /// Schedulable: 300 min" is a fact the student can act on, while "you can't do this" is a
    /// decision. The verdict arrives only when they ask for the plan, in `StudyPlanShortfallView`.
    private var availabilityGrid: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            StudyPlanAvailabilityGridView(
                selection: viewModel.selection,
                blockedWeekdays: viewModel.blockedWeekdaySet,
                onToggle: { viewModel.toggleTimeSlot($0) }
            )

            if let capacity = viewModel.capacity, let summary = viewModel.capacitySummary {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    if capacity.isInsufficient {
                        // An existing key, used as the caption it already is. No new copy.
                        Text(viewModel.shortfallTitle)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.error)
                    }

                    Text(summary)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func weekdayChip(_ weekday: Int) -> some View {
        let isBlocked = viewModel.blockedDays.contains(weekday)
        return Button { viewModel.toggleBlockedDay(weekday) } label: {
            HStack(spacing: Spacing.s1) {
                Text(weekdayLetter(weekday))
                Image(systemName: isBlocked ? "xmark.circle.fill" : "circle")
            }
            .font(.sfCaption)
            .foregroundStyle(isBlocked ? ColorTokens.error : ColorTokens.textSecondary)
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .frame(minHeight: Layout.minTouchTarget)
            .background(
                isBlocked ? ColorTokens.error.opacity(0.10) : ColorTokens.surfaceVariant,
                in: .capsule
            )
            .strikethrough(isBlocked)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(weekdayName(weekday))
        .accessibilityAddTraits(isBlocked ? .isSelected : [])
    }

    /// The seven weekdays in the calendar's own display order, starting at `firstWeekday`.
    ///
    /// `Calendar` weekday numbers are fixed (1 = Sunday … 7 = Saturday), so a raw `1...7` row always
    /// starts on Sunday. The availability grid rotates from `firstWeekday` (Saturday in Bahrain); the
    /// chips must match that, or the same day appears in two columns on one screen.
    private var weekdaysInCalendarOrder: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { ((first - 1 + $0) % 7) + 1 }
    }

    /// The weekday's SHORT symbol in the system language (e.g. "Sat") — the grid's own vocabulary.
    ///
    /// WAS `.weekday(.narrow)`, which renders a single letter ("S M T W T F S"): ambiguous in a row
    /// of seven and inconsistent with the availability grid, which uses `shortWeekdaySymbols`. The
    /// symbol is read from the calendar so both surfaces speak one vocabulary.
    private func weekdayLetter(_ weekday: Int) -> String {
        Calendar.current.shortWeekdaySymbols[weekday - 1]
    }

    /// VoiceOver gets the full day name, also from the OS.
    private func weekdayName(_ weekday: Int) -> String {
        weekdayDate(weekday).formatted(.dateTime.weekday(.wide))
    }

    /// A date inside the current week carrying this weekday, for the name lookups above.
    private func weekdayDate(_ weekday: Int) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        components.weekday = weekday
        return calendar.date(from: components) ?? Date()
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
            // Same 3-line pattern as the availability step: `SFSegmentedField` draws its own
            // caption, so the heading above it printed "How intense should the plan be?" twice.
            SFSegmentedField(
                label: viewModel.intensityHeading,
                selection: $viewModel.intensity,
                options: StudyIntensity.allCases,
                title: { viewModel.intensityTitle($0) }
            )

            // G04 — session length, independent of intensity (`85:2124`).
            //
            // `sessionMinutes` is `nil` until the student touches this control, and `nil` means "the
            // intensity's own length" (30/45/60) — the approved behaviour, and what every existing plan
            // stores. The first step seeds `SessionDurationRule.defaultMinutes`; the label reuses the
            // catalogue's existing `plan.duration`, so no new copy is invented. The range and step come
            // from `SessionDurationRule`, whose numbers are PROPOSED to the owner in one place.
            Stepper(
                value: Binding(
                    get: { viewModel.sessionMinutes ?? (viewModel.intensity ?? .balanced).sessionMinutes },
                    set: { viewModel.sessionMinutes = SessionDurationRule.clamped($0) }
                ),
                in: SessionDurationRule.minimumMinutes...SessionDurationRule.maximumMinutes,
                step: SessionDurationRule.incrementMinutes
            ) {
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.durationFieldTitle)
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Spacer(minLength: Spacing.s2)

                    Text(viewModel.durationTitle(
                        viewModel.sessionMinutes ?? (viewModel.intensity ?? .balanced).sessionMinutes
                    ))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .tint(ColorTokens.primary)
            .accessibilityValue(viewModel.durationTitle(
                viewModel.sessionMinutes ?? (viewModel.intensity ?? .balanced).sessionMinutes
            ))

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
            // G05 — the generating state is PRESENTED, not merely drawn somewhere. `isSaving` is
            // `private(set)` on an `@Observable` model, so setting it re-renders this branch; the overlay
            // covers the step while the planner runs, and a duplicate tap is already blocked by the
            // button's own `isLoading`. The retry closure is the same operation the banner offers, so the
            // recovery path exists in one place rather than two that could drift.
            .overlay {
                if viewModel.isSaving {
                    StudyPlanGeneratingView(
                        title: viewModel.generateTitle,
                        retryTitle: viewModel.retryTitle,
                        error: nil,
                        onRetry: { Task { await viewModel.generate() } }
                    )
                    .transition(.opacity)
                }
            }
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