//
//  StudyPlanAddTimeView.swift
//  StudyForge
//
//  F06 G09 (`703:2`) · F07 → F06 — "give me more time on this subject".
//
//  WHY THIS SHEET EXISTS
//  ---------------------
//  `AddStudyTimeRequest` and `StudyPlanViewModel.beginAddStudyTime` shipped without a screen, which
//  made the capability unreachable and unproven: a reviewer could read the plan grows by 60 minutes and
//  never see it happen. This is the presentation, and it renders the FOUR outcomes the model can
//  produce — a preview that writes nothing, an insufficient-capacity refusal that writes nothing, a
//  validation refusal that never reached the planner, and a confirmed result.
//
//  WHAT IT DOES NOT DO
//  -------------------
//  No planning, no persistence, no copy invention. The minutes offered are the plan's own session
//  length and the control's own step; the numbers shown are the proposal's; the write happens in
//  `confirmAddStudyTime()` and nowhere else.
//

import SwiftUI

struct StudyPlanAddTimeView: View {

    @Bindable var viewModel: StudyPlanViewModel

    /// The plan as it will be when the sheet opens — passed in so the subject menu offers exactly the
    /// plan's own subjects and nothing else.
    let plan: StudyPlan

    @Environment(\.dismiss) private var dismiss

    /// The subject the student is adding time to. Seeded with the first subject so the sheet is usable
    /// in one tap, and never empty (the validator would refuse it).
    @State private var subject: String

    /// Extra minutes, stepped by the duration control's own increment and defaulting to one full
    /// session — the smallest request that is meaningful in this plan's own terms.
    @State private var extraMinutes: Int

    /// - Parameter preselectedSubject: F07 G11's tapped subject, when this sheet was opened from the
    ///   weakness radar's "Add to plan". Matched against the plan's OWN subjects, case- and
    ///   whitespace-insensitively, so the control shows the plan's spelling. A subject the plan does not
    ///   have is ignored rather than preselected, because the validator would refuse it on submit and the
    ///   student would have to correct a choice they never made. `nil` keeps the original behaviour exactly,
    ///   which is why every existing call site is unaffected.
    init(viewModel: StudyPlanViewModel, plan: StudyPlan, preselectedSubject: String? = nil) {
        self.viewModel = viewModel
        self.plan = plan
        _subject = State(initialValue: AddStudyTimePreselection.subject(
            from: preselectedSubject,
            in: plan.input.subjects
        ))
        _extraMinutes = State(initialValue: plan.input.effectiveSessionMinutes)
    }

    /// The plan's own spelling of the requested subject is resolved by
    /// `AddStudyTimePreselection.subject(from:in:)` — in `Core/Planning`, so the rule is executed by
    /// `tools/tests/f06/run.sh` instead of only being parsed here.

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s5) {
                    requestSection
                    outcomeSection
                }
                .padding(Spacing.s4)
            }
            .background(ColorTokens.background)
            .navigationTitle(viewModel.addTimeTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.addTimeCancelTitle) {
                        viewModel.cancelAddStudyTime()
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { actions }
        }
    }

    // MARK: The request

    private var requestSection: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            // SUBJECT — a menu over the plan's own subjects. The validator refuses anything else, so
            // the control cannot offer what the rule would reject.
            Menu {
                ForEach(plan.input.subjects, id: \.self) { name in
                    Button {
                        subject = name
                        viewModel.cancelAddStudyTime()
                    } label: {
                        if subject == name {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                }
            } label: {
                field(symbol: "book.closed", label: viewModel.addTimeSubjectTitle, value: subject)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(viewModel.addTimeSubjectTitle): \(subject)")

            // EXTRA TIME — the SAME stepper range and step as G04 and S05, so the three controls
            // cannot offer different lengths for the same concept.
            Stepper(
                value: $extraMinutes,
                in: SessionDurationRule.minimumMinutes...SessionDurationRule.maximumMinutes,
                step: SessionDurationRule.incrementMinutes
            ) {
                field(
                    symbol: "hourglass",
                    label: viewModel.addTimeMinutesTitle,
                    value: viewModel.addTimeMinutesValue(extraMinutes)
                )
            }
            .tint(ColorTokens.primary)
            .onChange(of: extraMinutes) { _, _ in
                // The previous proposal describes a different request; keeping it on screen would let
                // the student accept a number they have already changed.
                viewModel.cancelAddStudyTime()
            }
            // The no-blocks note is NOT repeated here. It already appears once in `previewPrompt`
            // (the idle outcome directly below), and two copies of the same sentence on one sheet
            // read as two different problems.
        }
    }
}

// MARK: - The four outcomes

extension StudyPlanAddTimeView {

    /// One of the four things the sheet can be showing, read from `addTimePhase` so "applying" cannot
    /// coexist with "failed".
    @ViewBuilder
    private var outcomeSection: some View {
        switch viewModel.addTimePhase {
        case .idle:
            previewPrompt

        case .preview(let proposal):
            // THE ONE THAT ADDS TIME: "30 min → 1 h 30 min" is a statement about the week, which is
            // exactly what makes this different from the re-plan preview next door.
            comparisonCard(proposal)
            addedList(proposal)

        case .insufficientCapacity(let proposal):
            comparisonCard(proposal)
            capacityWarning(proposal)

        case .refused(let validation):
            validationCard(validation)

        case .applying(let proposal):
            comparisonCard(proposal)
            addedList(proposal)
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, Spacing.s2)
        }

        if viewModel.addTimeStaleRejected {
            Text(viewModel.addTimeStaleNote)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var previewPrompt: some View {
        Text(viewModel.addTimeNoBlocksNote)
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// CURRENT → PROPOSED, in minutes. Both halves are facts the proposal computed, and the card needs
    /// no caption of its own: a number either side of an arrow is a before/after, and the accessibility
    /// label spells it out. That keeps this sheet free of two keys nobody has approved.
    private func comparisonCard(_ proposal: AddStudyTimeProposal) -> some View {
        let before = viewModel.addTimeMinutesValue(minutes(of: plan.sessions))
        let after = viewModel.addTimeMinutesValue(minutes(of: proposal.proposedSessions))

        return HStack(spacing: Spacing.s4) {
            metric(value: before)
            Image(systemName: "arrow.right")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
            metric(value: after)
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.addTimeComparisonLabel(before: before, after: after))
    }

    private func metric(value: String) -> some View {
        Text(value)
            .font(.sfTitle3)
            .foregroundStyle(ColorTokens.textPrimary)
            .monospacedDigit()
            .frame(maxWidth: .infinity)
    }

    /// The sessions that would be CREATED — each named, so the student sees what they are buying.
    private func addedList(_ proposal: AddStudyTimeProposal) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(proposal.addedSessions) { session in
                HStack(alignment: .top, spacing: Spacing.s3) {
                    Image(systemName: "plus.circle.fill")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.successText)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(session.subject)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .lineLimit(1)
                        Text(viewModel.addTimeSessionLine(session))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }

                    Spacer(minLength: 0)
                }
                .padding(Spacing.s3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ColorTokens.surfaceVariant.opacity(0.5), in: .rect(cornerRadius: Radius.s))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(session.subject)
                .accessibilityValue(viewModel.addTimeSessionLine(session))
            }
        }
    }
}


// MARK: - Refusals, actions and pieces

extension StudyPlanAddTimeView {

    /// The shortfall, stated as two numbers rather than as an apology.
    private func capacityWarning(_ proposal: AddStudyTimeProposal) -> some View {
        HStack(alignment: .top, spacing: Spacing.s2) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.error)
                .accessibilityHidden(true)

            Text(viewModel.addTimeCapacityNote(proposal))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.error)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.error.opacity(0.08), in: .rect(cornerRadius: Radius.m))
    }

    /// A request the planner never saw — unknown subject, non-positive duration, indivisible remainder.
    private func validationCard(_ validation: AddStudyTimeValidation) -> some View {
        HStack(alignment: .top, spacing: Spacing.s2) {
            Image(systemName: "xmark.circle.fill")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.error)
                .accessibilityHidden(true)

            Text(viewModel.addTimeValidationNote(validation))
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.error)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.error.opacity(0.08), in: .rect(cornerRadius: Radius.m))
    }

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: Spacing.s3) {
            if viewModel.addTimeCanAccept {
                SFPrimaryButton(
                    title: viewModel.addTimeAcceptTitle,
                    isLoading: viewModel.addTimeIsApplying,
                    isEnabled: !viewModel.addTimeIsApplying,
                    action: { Task { await viewModel.confirmAddStudyTime() } },
                    loadingTitle: viewModel.addTimeAcceptTitle
                )
                Button {
                    viewModel.cancelAddStudyTime()
                } label: {
                    Text(viewModel.addTimeCancelTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.addTimeIsApplying)
            } else if viewModel.addTimeProposal == nil {
                // Nothing proposed yet, or the request was refused: the only useful action is to
                // propose it. A disabled Accept would invite a tap that can never work.
                SFPrimaryButton(
                    title: viewModel.addTimeProposeTitle,
                    isEnabled: !viewModel.addTimeIsApplying,
                    action: {
                        viewModel.beginAddStudyTime(
                            AddStudyTimeRequest(subject: subject, extraMinutes: extraMinutes)
                        )
                    }
                )
            } else {
                // insufficientCapacity: no write is possible, so the only honest action is a way OUT.
                // Labelled "Done" rather than "Cancel", because there is nothing left to cancel — the
                // shortfall has already been reported above and the sheet is only being closed.
                SFPrimaryButton(
                    title: viewModel.addTimeAcceptTitle,
                    isEnabled: true,
                    action: {
                        viewModel.cancelAddStudyTime()
                        dismiss()
                    }
                )
            }
        }
        .padding(Spacing.s4)
        .background(ColorTokens.background)
    }

    private func field(symbol: String, label: String, value: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: Spacing.s5)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                Text(value)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
            }

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.up.chevron.down")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(Spacing.s3)
        .frame(minHeight: Layout.minTouchTarget)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    private func minutes(of sessions: [StudySession]) -> Int {
        sessions.reduce(0) { $0 + $1.estimatedMinutes }
    }
}

