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

    private let store: any StudyPlanStore

    init(store: any StudyPlanStore) {
        self.store = store
        _viewModel = State(initialValue: StudyPlanViewModel(store: store))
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
                weekView(plan)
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
        let week = viewModel.weekList
        return ScrollView {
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

                // Both of these describe the week as a whole, so they sit under its heading and
                // above the first day row: the window the sessions live in, then whether that
                // window holds what the student asked for.
                if let window = viewModel.studyWindowTitle {
                    Text(window)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let capacity = viewModel.capacityReadout {
                    capacityCard(capacity)
                }

                if plan.sessions.isEmpty {
                    Text(viewModel.noSessionsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                // The next seven days, today first: one row per day, and "Free" where the student
                // has nothing planned. A day WITH sessions is drawn exactly as it always was.
                ForEach(week.days) { day in
                    if day.isFree {
                        freeDay(day.date)
                    } else {
                        daySection(day: day.date, sessions: day.sessions)
                    }
                }

                // Everything else the plan holds: a session on day eight stays visible, and so does
                // a day carried over from before today.
                ForEach(week.remainingDays) { day in
                    daySection(day: day.date, sessions: day.sessions)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The week's capacity, as one card: green when the chosen availability holds every session
    /// the plan asked for, amber when it does not.
    ///
    /// WHY A CARD AND NOT A LINE
    /// -------------------------
    /// The shortfall state has three facts to carry (what is wrong, what was asked for, what fits),
    /// and a single sentence would have to drop one of them. The card is the same shape
    /// `SFErrorBanner` uses for the same reason: a title, an explanation, and the figures beneath.
    ///
    /// COLOUR IS NOT THE ONLY SIGNAL — the icon, the title and the wording each say "fits" or
    /// "does not" on their own, and the whole card is one VoiceOver element so it is read as one
    /// statement rather than five fragments.
    private func capacityCard(_ readout: StudyPlanViewModel.CapacityReadout) -> some View {
        let tint = readout.fits ? ColorTokens.successText : ColorTokens.warningText

        return VStack(alignment: .leading, spacing: Spacing.s2) {
            Label {
                Text(readout.title)
                    .font(.sfBodyEmph)
            } icon: {
                Image(systemName: readout.fits ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            }
            .foregroundStyle(tint)

            Text(readout.body)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(readout.figures, id: \.self) { figure in
                Text(figure)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(tint.opacity(0.10), in: .rect(cornerRadius: Radius.m))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.m)
                .strokeBorder(tint.opacity(0.35), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    /// A row for a day with nothing planned: the day, then the word the catalogue supplies.
    ///
    /// Same header style as `daySection`, so the seven rows read as one list. `Free` is not a button
    /// and has no action, so it is plain text rather than a chip.
    private func freeDay(_ day: Date) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            Text(viewModel.freeDayTitle)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textTertiary)
                .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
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