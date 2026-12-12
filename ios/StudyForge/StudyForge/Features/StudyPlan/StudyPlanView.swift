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

    /// Which projection of the plan is on screen (decision D6).
    ///
    /// Week and Month are two readings of ONE plan, not two plans: `mode` switches the projection and
    /// never rewrites the document, so the Week view's selection and the Month grid's month always
    /// describe the same sessions.
    @State private var mode: PlanMode = .week

    private let store: any StudyPlanStore
    private let weeklyGoalHours: Int?

    init(store: any StudyPlanStore, weeklyGoalHours: Int? = nil) {
        self.store = store
        self.weeklyGoalHours = weeklyGoalHours
        _viewModel = State(initialValue: StudyPlanViewModel(store: store))
    }

    /// The displayed month, formatted — the month segment's title and the screen's own heading.
    ///
    /// It is the same formatter and the same calendar the month screen uses, so the control and the
    /// screen it switches to cannot name different months.
    /// The plan's own calendar — the same default the view model and the month screen use, stated once
    /// here so the week strip, the segmented control and the month grid cannot be formatted in three
    /// different calendars (`Date.FormatStyle`'s defaults are the DEVICE calendar).
    private var planCalendar: Calendar { StudyPlanCalendar.make() }

    private var monthTitle: String {
        StudyPlanMonthScreenBuilder.title(
            for: viewModel.displayedMonth,
            calendar: planCalendar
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

    /// The floating tab bar's clearance, matching `PaywallView.tabBarClearance`: 68 pt
    /// (`Spacing.s12 + Spacing.s5`). A CLEARANCE BUDGET rather than a measurement — `SFTabBar`'s height
    /// is intrinsic and `DesignSystem` carries no constant for it, so the value is documented at its use.
    private static let tabBarClearance = Spacing.s12 + Spacing.s5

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
            StudyPlanWizardView(store: store, weeklyGoalHours: weeklyGoalHours) {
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

                // The seven-day strip over time-positioned blocks (`85:2175`). It reads the view model's
                // ONE week value, so the strip, the blocks and the list below cannot disagree about which
                // week is on screen.
                StudyPlanWeekView(
                    week: viewModel.week,
                    calendar: planCalendar,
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
        // docs/06 §Layout: "bottom safe-area + 16 pt for tab bars". The shell's floating `SFTabBar` is a
        // `safeAreaInset` (`SignedInShellView`), and 16 pt was not enough: the last card still sat under
        // the glass, the same symptom `PaywallView` fixed. The margin is now a FULL BAR CLEARANCE —
        // 68 pt, `Spacing.s12 + Spacing.s5`, the same budget PaywallView uses — applied to the scroll
        // content so it scrolls with the list instead of padding the frame twice.
        .contentMargins(.bottom, Self.tabBarClearance, for: .scrollContent)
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
        let isMissed = viewModel.isMissed(session)
        if session.status == .pending {
            Menu {
                if isMissed {
                    Button(viewModel.replanTitle) { viewModel.beginReplan(.sessions([session.id])) }
                }
                Button(viewModel.markDoneTitle) { Task { await viewModel.markDone(session) } }
                Button(viewModel.skipTitle, role: .destructive) { Task { await viewModel.skip(session) } }
            } label: {
                if isMissed {
                    Text(L10n.planStatusMissed.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.warningText)
                        .padding(.horizontal, Spacing.s2)
                        .padding(.vertical, Spacing.s1)
                        .background(ColorTokens.surface, in: Capsule())
                        .frame(minHeight: Layout.minTouchTarget)
                } else {
                    Image(systemName: "ellipsis.circle")
                        .font(.sfBody)
                        .foregroundStyle(ColorTokens.primary)
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
            }
            .accessibilityLabel(isMissed ? L10n.planStatusMissed.string : session.subject)
        } else {
            // BOTH LABELS ARE STATES, NOT ACTIONS: a finished session reads "Done" and a skipped
            // one reads "Skipped". `viewModel.skipTitle` ("Skip") is the ACTION in the menu above,
            // so reusing it here described a skipped session as if it were still waiting to be
            // skipped — the same tense error "Mark done" had, in the other branch of the ternary.
            Text(session.status == .completed ? L10n.commonDone.string : L10n.planSkipped.string)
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