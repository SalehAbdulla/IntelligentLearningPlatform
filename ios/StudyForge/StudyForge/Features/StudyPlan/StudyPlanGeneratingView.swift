//
//  StudyPlanGeneratingView.swift
//  StudyForge
//
//  F06 G05 (`85:2153`) — the generating state.
//
//  THREE HONESTY RULES
//  -------------------
//  1. **No percentage.** Generation is a pure, synchronous computation (`StudyPlanner.schedule`); there
//     is no measurable progress to report. A fabricated bar that jumps to 100 % teaches the student
//     that the number is decoration. `ProgressView()` with no value spins, and spins truthfully.
//  2. **No artificial delay.** The screen appears only while real work is running; if the plan is
//     ready in 12 ms the student sees the calendar in 12 ms.
//  3. **No Cancel.** Cancelling would have to stop work that has already finished, or throw away a
//     result the store may be writing. `isSaving` already blocks a second tap, so there is nothing to
//     cancel — and offering a button that cannot cancel is the "action that does nothing" this feature
//     refuses elsewhere (see `StudyPlanShortfallView`).
//
//  The screen still owns its failure state: a generation that fails shows the existing error banner and
//  a Retry that runs the same command again, because the student's inputs are all still in the wizard.
//

import SwiftUI

struct StudyPlanGeneratingView: View {

    /// Localised by the caller (`L10n.planGenerate`).
    let title: String
    /// `L10n.commonRetry`.
    let retryTitle: String

    /// The failure to show, or `nil` while work is in flight.
    let error: AppError?
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            if let error {
                SFErrorBanner(error: error, onRecover: onRetry)

                Button(action: onRetry) {
                    Text(retryTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else {
                Spacer(minLength: 0)

                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(title)

                Text(title)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .frame(maxWidth: .infinity)

                Spacer(minLength: 0)
            }
        }
        .padding(Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surface)
    }
}

#Preview("Generating") {
    StudyPlanGeneratingView(title: "Generate plan", retryTitle: "Retry", error: nil, onRetry: {})
}
