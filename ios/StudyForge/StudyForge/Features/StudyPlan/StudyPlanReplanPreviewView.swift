//
//  StudyPlanReplanPreviewView.swift
//  StudyForge
//
//  F06 G09 (`703:2`) — the re-plan comparison, shown BEFORE anything is written.
//
//  WHAT THE STUDENT IS DOING HERE
//  ------------------------------
//  Propose → review → accept or cancel. The sheet never mutates the plan: `beginReplan()` only computes,
//  and the one write happens in `confirmReplan()` after the proposal has been revalidated against the
//  live plan. Cancelling is therefore free, and a failed write leaves the week exactly as it was.
//
//  WHY THE COMPARISON IS NUMBERS AND ICONS
//  ---------------------------------------
//  The design's card has six pieces of copy the catalogue does not contain: "Sessions that will move",
//  "2 missed, 2 knock-on changes.", "Session", "Before → After", "Accept new plan", "Keep current plan".
//  `Core/Localisation/` and `Resources/` are another lane, so this file cannot add them, and writing
//  English here would ship an untranslated sentence. What it does instead is express the same facts with
//  material the app already has:
//    · the counts and the total minutes are NUMBERS on either side of the design's own `→`;
//    · each changed row is its subject plus its own before/after times — the card's actual content;
//    · the KIND of change is its SF Symbol plus its colour, the same technique the availability grid
//      and the weekday chips already use where the key set has no word;
//    · unchanged and preserved sessions are COUNTS, not rows — forty identical lines would bury the
//      four that matter, which is why the design shows only the ones that move.
//  The exact keys to add are listed in `research/testing/F06-tasbeeh.md` (owner patch).
//
//  WHAT IT DELIBERATELY DOES NOT HAVE
//  ----------------------------------
//  No percentage, no spinner without a verb, no Cancel that writes, and no Accept offered when there is
//  nothing to accept (`unchanged`, `insufficientCapacity`).
//

import SwiftUI

struct StudyPlanReplanPreviewView: View {

    /// The screen's view model — the ONLY owner of the store, so this sheet cannot write twice.
    let viewModel: StudyPlanViewModel

    private var changes: [SessionChange] {
        guard let proposal = viewModel.replanProposal else { return [] }
        return proposal.diff.changes.filter {
            $0.kind == .moved || $0.kind == .added || $0.kind == .removed
        }
    }

    private var preservedCount: Int { viewModel.replanProposal?.diff.preserved.count ?? 0 }

    private var unchangedCount: Int { viewModel.replanProposal?.diff.unchanged.count ?? 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {

                    if let error = viewModel.replanPreviewError {
                        SFErrorBanner(error: error, onRecover: { Task { await viewModel.confirmReplan() } })
                    }

                    comparisonCard

                    if !changes.isEmpty {
                        changeList
                    }

                    actions
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.replanPreviewTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.replanKeepTitle) { viewModel.cancelReplan() }
                        .disabled(viewModel.replanIsApplying)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        // A drag-dismiss during a write would hide the outcome; the model keeps the phase, but the
        // student would lose the reason a save failed.
        .interactiveDismissDisabled(viewModel.replanIsApplying)
    }

    // MARK: Comparison

    /// The card the design draws: the two totals that change, side by side, with the arrow between them.
    private var comparisonCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {

            // Counts: "12 → 12" for an unchanged week, "12 → 9" when the planner could not fit
            // everything. The numbers ARE the finding — no adjective needed.
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                Image(systemName: statusSymbol)
                    .font(.sfCallout)
                    .foregroundStyle(statusColour)
                    .accessibilityHidden(true)

                Text(viewModel.replanCountTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(viewModel.replanCountTitle)
            .accessibilityValue(statusAccessibilityValue)

            // Total time either side of the same arrow, in the app's one duration format.
            HStack(spacing: Spacing.s2) {
                Text(viewModel.replanCurrentMinutesTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)

                Image(systemName: "arrow.right")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)

                Text(viewModel.replanProposedMinutesTitle)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            .accessibilityElement(children: .combine)

            if preservedCount > 0 || unchangedCount > 0 {
                HStack(spacing: Spacing.s4) {
                    if preservedCount > 0 {
                        countBadge(symbol: "checkmark.seal", count: preservedCount, tint: ColorTokens.successText)
                    }
                    if unchangedCount > 0 {
                        countBadge(symbol: "equal.circle", count: unchangedCount, tint: ColorTokens.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .contain)
    }

    /// A count with its own symbol — "✓ 3", "= 9". Colour and glyph carry the meaning the key set cannot
    /// spell, and the number is the fact.
    private func countBadge(symbol: String, count: Int, tint: Color) -> some View {
        HStack(spacing: Spacing.s1) {
            Image(systemName: symbol)
                .font(.sfCaption)
                .accessibilityHidden(true)
            Text("\(count)")
                .font(.sfFootnote)
        }
        .foregroundStyle(tint)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count)")
    }

    // MARK: Rows

    /// The sessions that move, exactly as the design's card lists them: subject, then before → after.
    private var changeList: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(changes) { change in
                changeRow(change)
            }
        }
    }

    private func changeRow(_ change: SessionChange) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            Image(systemName: symbol(for: change.kind))
                .font(.sfCaption)
                .foregroundStyle(colour(for: change.kind))
                .frame(width: Spacing.s5, alignment: .leading)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(change.subject)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                Text(viewModel.replanTimesTitle(for: change))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant.opacity(0.5), in: .rect(cornerRadius: Radius.s))
        // One element per row: the subject and its before/after read as a statement rather than as three
        // fragments.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(change.subject)
        .accessibilityValue(viewModel.replanTimesTitle(for: change))
        .accessibilityAddTraits(.isStaticText)
    }

    /// The glyph for a kind of change. Deliberately distinct at a glance and stable across releases.
    private func symbol(for kind: SessionChange.Kind) -> String {
        switch kind {
        case .added: "plus.circle.fill"
        case .removed: "minus.circle.fill"
        case .moved: "arrow.triangle.swap"
        case .unchanged: "equal.circle"
        case .preserved: "checkmark.seal"
        }
    }

    private func colour(for kind: SessionChange.Kind) -> Color {
        switch kind {
        case .added: ColorTokens.successText
        case .removed: ColorTokens.error
        case .moved: ColorTokens.primary
        case .unchanged, .preserved: ColorTokens.textSecondary
        }
    }

    // MARK: Actions

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: Spacing.s3) {
            if viewModel.replanCanAccept {
                SFPrimaryButton(
                    title: viewModel.replanAcceptTitle,
                    isLoading: viewModel.replanIsApplying,
                    isEnabled: !viewModel.replanIsApplying,
                    action: { Task { await viewModel.confirmReplan() } },
                    loadingTitle: viewModel.replanAcceptTitle
                )
                secondaryAction(title: viewModel.replanKeepTitle) { viewModel.cancelReplan() }
            } else {
                // Nothing to accept: the week would not change, or it cannot be rebuilt. Only a way out
                // is offered — a disabled Accept would invite a tap that can never work.
                SFPrimaryButton(
                    title: viewModel.replanKeepTitle,
                    isEnabled: true,
                    action: { viewModel.cancelReplan() }
                )
            }
        }
    }

    private func secondaryAction(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.replanIsApplying)
    }

    // MARK: Status colour and symbol

    private var statusSymbol: String {
        switch viewModel.replanPreview {
        case .insufficientCapacity: "exclamationmark.triangle.fill"
        case .unchanged: "equal.circle"
        default: "arrow.triangle.swap"
        }
    }

    private var statusColour: Color {
        switch viewModel.replanPreview {
        case .insufficientCapacity: ColorTokens.error
        case .unchanged: ColorTokens.textSecondary
        default: ColorTokens.primary
        }
    }

    /// The status, spoken — using the catalogue's own words where they exist ("Not enough study time")
    /// and staying silent otherwise rather than inventing a sentence.
    private var statusAccessibilityValue: String {
        if case .insufficientCapacity = viewModel.replanPreview {
            return L10n.planAvailabilityInsufficientTitle.string
        }
        return ""
    }
}

// MARK: - Previews

#Preview("G09 Re-plan preview") {
    let store = InMemoryStudyPlanStore(seededWith: [
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Databases", "Networks"], weeklyHours: 4, intensity: .balanced),
            sessions: [
                StudySession(subject: "Databases", estimatedMinutes: 45, scheduledAt: .now),
                StudySession(subject: "Networks", estimatedMinutes: 45, scheduledAt: .now.addingTimeInterval(3600)),
            ]
        ),
    ])
    let viewModel = StudyPlanViewModel(store: store)
    return StudyPlanReplanPreviewView(viewModel: viewModel)
        .task {
            await viewModel.load()
            viewModel.beginReplan()
        }
}
