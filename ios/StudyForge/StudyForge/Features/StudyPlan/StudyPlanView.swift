//
//  StudyPlanView.swift
//  StudyForge
//
//  G06 — `65_StudyPlan_Calendar_Week_{M3}` (docs/03 §G, P0). The plan's sessions grouped by day,
//  with mark-done / skip / re-plan.
//

import SwiftUI

struct StudyPlanView: View {

    @State private var viewModel: StudyPlanViewModel
    @State private var isCreating = false

    /// The session whose detail sheet is open (G08).
    @State private var selectedSession: StudySession?

    /// Which projection of the plan is on screen (decision D6).
    @State private var mode: PlanMode = .week

    private let store: any StudyPlanStore

    init(store: any StudyPlanStore) {
        self.store = store
        _viewModel = State(initialValue: StudyPlanViewModel(store: store))
    }

    /// The displayed month, formatted — the month segment's title and the screen's own heading.
    ///
    /// It is the same formatter and the same calendar the month screen uses, so the control and the
    /// screen it switches to cannot name different months.
    private var monthTitle: String {
        StudyPlanMonthScreenBuilder.title(
            for: viewModel.displayedMonth,
            calendar: StudyPlanCalendar.make()
        )
    }

    // MARK: Week ⇄ month (decision D6)

    /// Which projection of the same plan is on screen.
    ///
    /// D6 replaces the frame's one-way "Week ›" pill (`841:12`) with a two-way control, so the student
    /// switches in place. Both projections read the ONE `StudyPlanViewModel` this view owns, which is
    /// what preserves `displayedMonth` **and** `selectedDate` across the switch: there is no push, no
    /// pop and no second model to re-seed.
    private enum PlanMode: Hashable {
        case week
        case month
    }

    @ViewBuilder
    private func planContent(_ plan: StudyPlan) -> some View {
        VStack(spacing: 0) {
            modePicker
                .padding(.horizontal, Layout.screenMargin)
                .padding(.top, Spacing.s3)

            switch mode {
            case .week:
                weekView(plan)
            case .month:
                StudyPlanMonthView(viewModel: viewModel, store: store)
            }
        }
    }

    /// The two segments.
    ///
    /// THE TITLES ARE NOT "Week"/"Month". Those words have no keys, and `L10n.swift` is outside M3's
    /// lane on this base, so writing them here would be a hard-coded string in a shipped control. The
    /// week segment uses the existing `plan.weekHeading` ("This week"); the month segment names the
    /// month it switches to, formatted ("October 2026"). Both describe what tapping them shows, which
    /// is the property that matters — and neither is a false claim about another state. The intended
    /// keys are recorded in the handover as `plan.month.segment.week` / `plan.month.segment.month`.
    ///
    /// `.labelsHidden()` hides the *caption*, not the accessibility label: the control is still
    /// announced from `viewModel.title` ("Study plan") with the selected segment.
    private var modePicker: some View {
        Picker(viewModel.title, selection: $mode) {
            Text(viewModel.weekHeading).tag(PlanMode.week)
            Text(monthTitle).tag(PlanMode.month)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if let plan = viewModel.plan {
                planContent(plan)
            } else {
                emptyState
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isCreating = true
                } label: {
                    Label(viewModel.newPlanTitle, systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isCreating) {
            StudyPlanWizardView(store: store) {
                Task { await viewModel.load() }
            }
        }
        .sheet(item: $selectedSession) { session in
            StudySessionDetailView(viewModel: viewModel, sessionId: session.id)
        }
        .task { await viewModel.load() }
    }

    // MARK: Week

    private func weekView(_ plan: StudyPlan) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                HStack {
                    Text(viewModel.weekHeading)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Spacer(minLength: Spacing.s2)
                    Button(viewModel.replanTitle) { Task { await viewModel.replan() } }
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minHeight: Layout.minTouchTarget)
                }

                if plan.sessions.isEmpty {
                    Text(viewModel.noSessionsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    ForEach(viewModel.sessionsByDay, id: \.day) { group in
                        daySection(day: group.day, sessions: group.sessions)
                    }
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func daySection(day: Date, sessions: [StudySession]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            VStack(spacing: Spacing.s2) {
                ForEach(sessions) { session in
                    sessionRow(session)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sessionRow(_ session: StudySession) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            // A per-subject colour block, deterministic so the same subject always looks the same.
            RoundedRectangle(cornerRadius: Radius.s)
                .fill(ColorTokens.Subject.color(for: session.subject))
                .frame(width: Spacing.s1, height: Spacing.s10)

            // The text area opens the detail sheet (G08). It is a Button rather than a tap gesture
            // on the whole row so the quick-action Menu beside it stays independently tappable, and
            // so VoiceOver announces it as the control it is.
            Button { selectedSession = session } label: {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(session.subject)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .strikethrough(session.status == .completed)

                    Text("\(L10n.planMinutes.string(session.estimatedMinutes)) · \(session.scheduledAt.formatted(date: .omitted, time: .shortened))")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    if session.isInProgress {
                        Text(viewModel.inProgressTitle)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.primary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(viewModel.sessionDetailTitle)

            sessionAction(session)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .opacity(session.status == .skipped ? 0.6 : 1)
    }

    @ViewBuilder
    private func sessionAction(_ session: StudySession) -> some View {
        if session.status == .pending {
            Menu {
                Button(viewModel.markDoneTitle) { Task { await viewModel.markDone(session) } }
                Button(viewModel.skipTitle, role: .destructive) { Task { await viewModel.skip(session) } }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .accessibilityLabel(session.subject)
        } else {
            Text(session.status == .completed ? viewModel.markDoneTitle : viewModel.skipTitle)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .frame(minHeight: Layout.minTouchTarget)
        }
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            SFPrimaryButton(title: viewModel.newPlanTitle) { isCreating = true }
                .padding(.top, Spacing.s2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
    }
}

// MARK: - Previews

#Preview("G06 Study plan — empty") {
    NavigationStack {
        StudyPlanView(store: InMemoryStudyPlanStore())
    }
}