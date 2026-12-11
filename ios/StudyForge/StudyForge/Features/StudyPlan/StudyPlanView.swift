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

    /// Whether the "Add session" sheet (S05) is open.
    @State private var isAddingSession = false

    /// Whether the "Add study time" sheet is open.
    ///
    /// A SEPARATE sheet from S05 on purpose: S05 adds ONE session the student designs by hand, while
    /// this one asks F06 for N extra minutes on a subject and lets the planner place them. Two
    /// different questions, two different controls.
    @State private var isAddingTime = false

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
                // S05's entry point. A symbol rather than a word, because "Add session" has no catalogue
                // key; the accessibility label names the object the sheet creates, so the control is
                // announced as "Session" rather than as an unlabelled glyph. The intended key is
                // `plan.addSession.action` in the owner's localisation patch.
                Button {
                    isAddingSession = true
                } label: {
                    Label(viewModel.addSessionTitle, systemImage: "calendar.badge.plus")
                }
                .disabled(viewModel.plan == nil)
                .accessibilityLabel(viewModel.addSessionTitle)
            }
            ToolbarItem(placement: .primaryAction) {
                // "Add study time" — the one control that GROWS the week rather than moving it.
                // Symbol plus accessibility label, for the same reason as S05's entry point: the
                // design has no frame for this action and therefore no catalogue key.
                Button {
                    isAddingTime = true
                } label: {
                    Label(viewModel.addTimeTitle, systemImage: "plus.circle")
                }
                .disabled(viewModel.plan == nil)
                .accessibilityLabel(viewModel.addTimeTitle)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isCreating = true
                } label: {
                    Label(viewModel.newPlanTitle, systemImage: "plus")
                }
                .accessibilityLabel(viewModel.newPlanTitle)
            }
        }
        .sheet(isPresented: $isCreating) {
            StudyPlanWizardView(store: store) {
                Task { await viewModel.load() }
            }
        }
        .sheet(isPresented: $isAddingSession) {
            // Presented only with a plan in hand: the form seeds its defaults from it, so there is no
            // "empty sheet" state to design around.
            if let plan = viewModel.plan {
                StudyPlanAddSessionView(
                    viewModel: viewModel,
                    plan: plan,
                    day: viewModel.selectedDate ?? Date.now
                )
            }
        }
        .sheet(isPresented: $isAddingTime) {
            // Same rule as the add-session sheet: presented only with a plan in hand, because the
            // subject menu and the availability note are both read from it.
            if let plan = viewModel.plan {
                StudyPlanAddTimeView(viewModel: viewModel, plan: plan)
            }
        }
        // G09 — the comparison sheet. Bound to the phase, so dismissing it always routes through
        // `cancelReplan()` and can never leave a proposal in flight.
        .sheet(isPresented: Binding(
            get: { viewModel.isReplanPreviewPresented },
            set: { if !$0 { viewModel.cancelReplan() } }
        )) {
            StudyPlanReplanPreviewView(viewModel: viewModel)
        }
        .sheet(item: $selectedSession) { session in
            StudySessionDetailView(viewModel: viewModel, sessionId: session.id)
        }
        .task { await viewModel.load() }
        // The store announces every durable write. SwiftUI owns the subscription, so the view model
        // never has to install or tear down an observer — there is no token to leak and no `deinit`
        // to reach across an actor boundary for.
        .onReceive(NotificationCenter.default.publisher(for: .studyPlanStoreDidChange)) { notification in
            viewModel.handleStoreChange(notification)
        }
    }

    // MARK: Week (G06)

    private func weekView(_ plan: StudyPlan) -> some View {
        // The plan is read through the view model, never passed as a value into the projection: one
        // source of truth for the sessions, so a stale copy cannot be drawn beside a live list.
        _ = plan
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                weekHeader

                loadNoticeBanner

                // The seven-day strip over time-positioned blocks (`85:2175`). It reads the view model's
                // ONE week value, so the strip, the blocks and the list below cannot disagree about which
                // week is on screen.
                StudyPlanWeekView(
                    week: viewModel.week,
                    emptyDayTitle: viewModel.noSessionsTitle,
                    onSelectDay: { viewModel.selectDate($0) },
                    onOpenSession: { selectedSession = $0 },
                    onPreviousWeek: { viewModel.advanceWeek(by: -1) },
                    onNextWeek: { viewModel.advanceWeek(by: 1) },
                    // G06's drag. The view reports where it let go; the model validates that against the
                    // plan ON DISK and is the only thing that writes. An invalid drop comes back as
                    // `lastMoveIssues` and is shown by `moveRefusal` below — nothing on screen moves.
                    onMoveSession: { block, startMinute in
                        Task {
                            await viewModel.moveSession(
                                id: block.sessionID,
                                toDay: block.scheduledAt,
                                startMinute: startMinute
                            )
                        }
                    }
                )

                // A refused drop NAMES THE TIME it was refused for, and nothing else.
                //
                // No sentence, because no key for one exists yet (the 26-key owner patch, §32.11 of
                // `research/testing/F06-tasbeeh.md`). This is the same construction `StudyPlanAddSessionView`
                // uses for its own refusals: the value the student was acting on, plus the system's error
                // glyph. It is honest — the block visibly did not move, and the strip says which time was
                // asked for — and it is impossible to mistake for copy that was never approved.
                if !viewModel.lastMoveIssues.isEmpty, let minute = viewModel.lastMoveAttemptMinute {
                    HStack(spacing: Spacing.s2) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.error)
                            .accessibilityHidden(true)

                        Text(viewModel.addSessionTimeTitle(minute))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.error)

                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(viewModel.addSessionTimeTitle(minute))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.s2)
                    .background(ColorTokens.error.opacity(0.08), in: .rect(cornerRadius: Radius.s))
                }

                if viewModel.week.hasSessions {
                    sessionList
                } else {
                    Text(viewModel.noSessionsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var weekHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(viewModel.weekHeading)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            if !viewModel.isShowingCurrentWeek {
                // Only offered when it does something: a "This week" button in the current week would be
                // an action with no effect, which this feature refuses elsewhere.
                Button(viewModel.weekHeading) { viewModel.returnToThisWeek() }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)
            }

            // Re-plan opens the G09 COMPARISON; it no longer rewrites the week on the spot. The commit
            // happens only after the student accepts, and `confirmReplan()` revalidates first.
            Button(viewModel.replanTitle) { viewModel.beginReplan() }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget)
        }
    }

    /// The sessions of the selected day, or of the whole week when nothing is selected.
    ///
    /// WHY BOTH A GRID AND A LIST
    /// -------------------------
    /// The grid answers "what does my week look like?" — shape, gaps, clustering. The list answers "what
    /// do I do about this one?" — Mark done, Skip, open the detail sheet. A block small enough to be
    /// legible in a seven-column week is not big enough to carry those actions, so the two are not
    /// redundant: they are the same data at two levels of detail.
    private var sessionList: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            ForEach(visibleDayGroups, id: \.day) { group in
                daySection(day: group.day, sessions: group.sessions)
            }
        }
    }

    /// The day groups the list shows: one day when a date is picked, otherwise the whole week.
    private var visibleDayGroups: [(day: Date, sessions: [StudySession])] {
        let all = viewModel.sessionsByDay
        guard let selected = viewModel.selectedDate else { return all }
        return all.filter { Calendar.current.isDate($0.day, inSameDayAs: selected) }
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

    // MARK: Partial load (FIX-06)

    /// What a partial load must say, and why it is a warning rather than silence.
    ///
    /// The week drawn behind this banner is NOT the student's whole schedule: a plan or a block could
    /// not be read. Showing the readable remainder with no warning would make an incomplete week look
    /// like a light one — and F07 turns these sessions into studied minutes, so a silent gap becomes a
    /// wrong number rather than a missing one.
    ///
    /// It is rendered on the EMPTY state too, deliberately. When the only stored plan is the
    /// unreadable one, `state` is `.empty` and the screen would otherwise say "No plan yet" and offer
    /// to build a new one over a document nobody could read — the destructive round trip these
    /// diagnostics exist to prevent.
    @ViewBuilder
    private var loadNoticeBanner: some View {
        if !viewModel.loadNotice.isEmpty {
            HStack(alignment: .top, spacing: Spacing.s2) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.error)
                    .accessibilityHidden(true)

                // The sentence is authored on `StudyPlanLoadNotice`, not improvised here: one place
                // states the defect, and the view only decides where it goes.
                Text(viewModel.loadNoticeMessage)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s2)
            .background(ColorTokens.error.opacity(0.08), in: .rect(cornerRadius: Radius.s))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(viewModel.loadNoticeMessage)
        }
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            loadNoticeBanner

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