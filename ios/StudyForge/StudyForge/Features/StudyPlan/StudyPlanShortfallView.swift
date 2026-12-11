//
//  StudyPlanShortfallView.swift
//  StudyForge
//
//  F06-C — "your availability cannot hold the time you asked for", and the three answers.
//
//  WHY A SHEET AND NOT AN ALERT
//  ----------------------------
//  An alert carries a title, a sentence and buttons, but this decision needs THREE NUMBERS
//  (requested, schedulable, missing) and the student cannot make it without them. A sheet gives the
//  numbers a layout, keeps the wizard behind it untouched — so cancelling costs nothing — and is the
//  same surface `StudySessionDetailView` already uses for a decision that belongs to a screen.
//
//  WHY THE BUTTONS ARE NOT A CONFIRMATION DIALOG
//  --------------------------------------------
//  "Adjust availability" is not destructive, and "Accept partial plan" changes WHAT the plan is
//  rather than merely whether it is saved. In a three-verb dialog the destructive-looking one takes
//  the default focus. Here the primary action is the safe one (go and edit), the partial plan is a
//  secondary action that is explicitly gated, and Cancel sits in the toolbar where Cancel belongs.
//
//  COPY: every string is passed in by the view model, which resolves it from `L10n`. This view adds
//  no literals, so it cannot introduce an untranslated word.
//

import SwiftUI

struct StudyPlanShortfallView: View {

    let title: String
    let bodyText: String

    /// "Requested: 480 min" — the whole line, because `plan.requestedDuration` already contains its
    /// own label (`"Requested: %@"`); splitting it into a `DetailRow` would print the label twice.
    let requestedTitle: String

    /// "Schedulable: 300 min".
    let schedulableTitle: String

    /// The shortfall itself, as a bare duration ("180 min") — the number this screen exists to
    /// state, and the reason it carries **no label of its own**.
    ///
    /// WHY NOT A LABELLED ROW. "Missing study time" has no `L10n` key, and the localisation
    /// catalogue belongs to another lane. The first version borrowed
    /// `plan.availabilityInsufficient.title` as the row's label, which printed
    /// "Not enough study time · 180 min" — a *sentence used as a label*, and misleading: it reads as
    /// a condition rather than as a quantity. A wrong label is worse than no label, so the number
    /// is presented as a figure under the screen's own title (which already says "Not enough study
    /// time") and beside the two labelled rows that justify it. VoiceOver still gets an accurate
    /// pair: the label is the condition, the value is the amount.
    let missingAmount: String

    /// The warning title, reused as the shortfall figure's ACCESSIBILITY LABEL. Reuse is correct
    /// here because the id is a *name for the condition*, not a quantity label.
    let amountLabel: String

    /// Shown only when nothing at all fitted: a different finding from "some of it did not".
    let noSessionsTitle: String?
    let showsNoSessions: Bool

    let acceptTitle: String
    let adjustTitle: String
    let cancelTitle: String

    /// Whether accepting may WRITE (decision J-4). When false the action is still visible — so the
    /// flow is complete and reviewable — but disabled, because the policy is not confirmed.
    let canAcceptPartial: Bool
    let isSaving: Bool

    let onAccept: () -> Void
    let onAdjust: () -> Void
    let onCancel: () -> Void


    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {

                    Text(title)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(bodyText)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: Spacing.s4) {
                        shortfallAmount

                        VStack(alignment: .leading, spacing: Spacing.s2) {
                            figure(requestedTitle)
                            figure(schedulableTitle)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s4)
                    .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                    .accessibilityElement(children: .contain)

                    if showsNoSessions, let noSessionsTitle {
                        Text(noSessionsTitle)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(spacing: Spacing.s3) {
                        if canAcceptPartial {
                            SFPrimaryButton(
                                title: acceptTitle,
                                isLoading: isSaving,
                                isEnabled: true,
                                action: onAccept,
                                loadingTitle: acceptTitle
                            )
                            secondaryAction(title: adjustTitle, action: onAdjust)
                        } else {
                            // J-4 IS UNAPPROVED, SO ACCEPTING CANNOT WRITE.
                            //
                            // The sheet must therefore not present that action as the main one: a
                            // bright primary button that refuses to work is exactly the "action that
                            // silently does nothing" this screen must never contain. The action that
                            // always works — going back and editing — takes the primary slot, and the
                            // unavailable one stays visible (reviewers need to see the flow) but
                            // disabled, so it announces itself as dimmed rather than inviting a tap.
                            SFPrimaryButton(
                                title: adjustTitle,
                                isEnabled: true,
                                action: onAdjust
                            )
                            secondaryAction(title: acceptTitle, action: onAccept, isEnabled: false)
                        }
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle, action: onCancel)
                        .disabled(isSaving)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// The shortfall as a FIGURE, not a sentence: large, marked, and placed where a reader expects
    /// the headline number. Its meaning comes from the screen's title above it and the two labelled
    /// rows below it — no borrowed key is asked to be a label it is not.
    private var shortfallAmount: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.error)
                .accessibilityHidden(true)

            Text(missingAmount)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        // Label = the condition, value = the quantity. Both localised, neither pretending to be
        // the other.
        .accessibilityLabel(amountLabel)
        .accessibilityValue(missingAmount)
    }

    /// One supporting figure. Weight and colour are not the only signal — the value carries its own
    /// label ("Requested: …"), so it reads correctly in greyscale and to VoiceOver.
    private func figure(_ text: String) -> some View {
        Text(text)
            .font(.sfCallout)
            .foregroundStyle(ColorTokens.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// A secondary, text-style action.
    ///
    /// `isEnabled` exists for one case only: a policy-gated action that must stay **visible** (so a
    /// reviewer can see the flow exists) while being visibly unavailable rather than silently inert.
    /// It keeps the 44 pt target either way, so the row's layout does not jump when the policy flips.
    private func secondaryAction(
        title: String,
        action: @escaping () -> Void,
        isEnabled: Bool = true
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(isEnabled ? ColorTokens.primary : ColorTokens.textTertiary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

// MARK: - Previews

#Preview("Shortfall — partial plan available") {
    StudyPlanShortfallView(
        title: "Not enough study time",
        bodyText: "Your availability doesn't fit every session. Edit it, or continue with a partial plan.",
        requestedTitle: "Requested: 480 min",
        schedulableTitle: "Schedulable: 300 min",
        missingAmount: "180 min",
        amountLabel: "Not enough study time",
        noSessionsTitle: nil,
        showsNoSessions: false,
        acceptTitle: "Accept partial plan",
        adjustTitle: "Edit availability",
        cancelTitle: "Cancel",
        canAcceptPartial: true,
        isSaving: false,
        onAccept: {},
        onAdjust: {},
        onCancel: {}
    )
}

#Preview("Shortfall — nothing fits, policy pending") {
    StudyPlanShortfallView(
        title: "Not enough study time",
        bodyText: "Your availability doesn't fit every session. Edit it, or continue with a partial plan.",
        requestedTitle: "Requested: 480 min",
        schedulableTitle: "Schedulable: 0 min",
        missingAmount: "480 min",
        amountLabel: "Not enough study time",
        noSessionsTitle: "No sessions could be scheduled in the time you selected",
        showsNoSessions: true,
        acceptTitle: "Accept partial plan",
        adjustTitle: "Edit availability",
        cancelTitle: "Cancel",
        canAcceptPartial: false,
        isSaving: false,
        onAccept: {},
        onAdjust: {},
        onCancel: {}
    )
}

