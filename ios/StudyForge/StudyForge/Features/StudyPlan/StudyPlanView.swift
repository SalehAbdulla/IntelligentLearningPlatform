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
    @State private var isPlanningDay = false

    /// The session whose detail sheet is open (G08).
    @State private var selectedSession: StudySession?

    private let store: any StudyPlanStore
    private let activity: any StudyActivitySource

    @Environment(\.scenePhase) private var scenePhase

    init(
        store: any StudyPlanStore,
        activity: any StudyActivitySource = NoStudyActivitySource()
    ) {
        self.store = store
        self.activity = activity
        _viewModel = State(initialValue: StudyPlanViewModel(store: store, activity: activity))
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
        .sheet(isPresented: $isPlanningDay) {
            StudyBlocksView(blocks: viewModel.blocks) { blocks in
                Task { await viewModel.updateBlocks(blocks) }
            }
        }
        .task { await viewModel.load() }
        // Coming back to the app is the moment a session may have earned its automatic Done while
        // the student was away: reconcile once, on activation, and only while this screen is up.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.reconcileActivity() }
        }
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

                // The window the sessions live in — the week's own frame, directly under its
                // heading, exactly as the design prints it.
                if let window = viewModel.studyWindowTitle {
                    Text(window)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                planDayRow

                if plan.sessions.isEmpty {
                    Text(viewModel.noSessionsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                }

                // The next seven days, today first: one row per day, and "Free" where the student
                // has nothing planned.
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

                // The capacity card sits at the BOTTOM of the design: it is a verdict on the week
                // the rows above have just shown, so it reads after them rather than before.
                if let capacity = viewModel.capacityReadout {
                    capacityCard(capacity)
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

    /// The dashed "Plan your day ›" entry, matching the wizard's — the Blocks screen is reachable
    /// from both, which is what the design asks for.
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
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            // The design's compact dashed chips, wrapping — `SFChipFlow` breaks the line rather
            // than clipping a long day.
            SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
                ForEach(sessions) { session in
                    sessionChip(session)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "17:00 Algorithms" in a dashed capsule.
    ///
    /// TAP OPENS THE DETAIL SHEET, LONG-PRESS OPENS THE SESSION'S ACTIONS. That pairing is what
    /// keeps the design's compact chip from costing the G08 sheet or the mark-done / skip menu: a
    /// `Menu` with a `primaryAction` behaves exactly that way, and VoiceOver lists the menu's
    /// actions for the chip. A finished or skipped session has no actions left, so its chip is a
    /// plain button to the sheet.
    @ViewBuilder
    private func sessionChip(_ session: StudySession) -> some View {
        let chip = viewModel.sessionChip(for: session)
        let actions = viewModel.sessionActions(for: session)
        let label = "\(clockText(for: session.scheduledAt)) \(session.subject)"
        // The status word joins the chip's announcement: a missed session must not be just
        // "17:00 Algorithms" to a student who cannot see the colour.
        let spokenLabel = "\(label), \(chip.statusText)"

        if session.status == .pending {
            Menu {
                // The SAME rule the sheet's action set uses: a missed session offers Skip, never
                // Mark done — "done" is not a synonym for missed, and the two surfaces must agree.
                if actions.canMarkDone {
                    // `celebrate: false`: clearing a row from the week list must not arm board 17,
                    // which lives in the sheet and is not on screen to show it.
                    Button(viewModel.markDoneTitle) {
                        Task { await viewModel.markDone(session, celebrate: false) }
                    }
                }
                Button(viewModel.skipTitle, role: .destructive) { Task { await viewModel.skip(session) } }
            } label: {
                chipLabel(chip, text: label)
            } primaryAction: {
                selectedSession = session
            }
            .menuOrder(.fixed)
            .accessibilityLabel(spokenLabel)
            .accessibilityHint(viewModel.sessionDetailTitle)
        } else {
            Button {
                selectedSession = session
            } label: {
                chipLabel(chip, text: label)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spokenLabel)
            .accessibilityHint(viewModel.sessionDetailTitle)
            .opacity(chip.isDimmed ? 0.6 : 1)
        }
    }

    private func chipLabel(_ chip: StudyPlanViewModel.SessionChip, text: String) -> some View {
        HStack(spacing: Spacing.s1) {
            Text(text)
                .font(.sfCaption)
                .lineLimit(1)
                .strikethrough(chip.isStruckThrough)

            if chip.showsPlayGlyph {
                Image(systemName: "play.circle.fill")
                    .font(.sfCaption)
            }
        }
        // A missed chip takes the amber TEXT token (AA-safe); every other state keeps today's colour.
        .foregroundStyle(chip.isMissed ? ColorTokens.warningText : ColorTokens.textPrimary)
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s2)
        .frame(minHeight: Layout.minTouchTarget)
        .overlay {
            Capsule()
                .strokeBorder(ColorTokens.outline, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
        }
        .contentShape(.rect)
    }

    /// "17:00" — the 24-hour form the design prints, read through the same calendar the planner
    /// used, so a chip cannot show a different hour from the one the session was placed at.
    private func clockText(for date: Date) -> String {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return StudyBlock.clockText(minute: (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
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