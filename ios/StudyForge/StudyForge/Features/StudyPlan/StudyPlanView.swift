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
    @State private var showsReplanDone = false
    @State private var tab = PlanTab.week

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

    /// The two halves of the screen: the week the plan laid out, and the calendar of everything else.
    private enum PlanTab {
        case week
        case calendar
    }

    var body: some View {
        VStack(spacing: 0) {
            tabPicker
            switch tab {
            case .week:
                weekTab
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .calendar:
                // Carries its own "+", so the bar never shows two add buttons at once.
                CalendarView(planStore: store)
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if tab == .week {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isCreating = true
                    } label: {
                        Label(viewModel.newPlanTitle, systemImage: "plus")
                    }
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
        // Keyed on the tab so the week is read again after something was ticked on the calendar.
        .task(id: tab) {
            guard tab == .week else { return }
            await viewModel.load()
        }
        // Coming back to the app is the moment a session may have earned its automatic Done while
        // the student was away: reconcile once, on activation, and only while this screen is up.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await viewModel.reconcileActivity() }
        }
    }

    // MARK: Week

    private var tabPicker: some View {
        Picker(viewModel.title, selection: $tab) {
            Text(L10n.planTabWeek.string).tag(PlanTab.week)
            Text(L10n.calendarTitle.string).tag(PlanTab.calendar)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(.horizontal, Layout.screenMargin)
        .padding(.vertical, Spacing.s2)
        .frame(maxWidth: Layout.maxContentWidth)
    }

    @ViewBuilder
    private var weekTab: some View {
        if viewModel.isLoading {
            ProgressView()
        } else if let error = viewModel.error {
            SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                .padding(Layout.screenMargin)
        } else if let plan = viewModel.plan {
            weekView(plan)
        } else {
            emptyState
        }
    }

    private func weekView(_ plan: StudyPlan) -> some View {
        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header

                if let card = viewModel.examCard {
                    examCard(card)
                }

                if let next = viewModel.nextUp {
                    nextCard(next)
                }

                dayChips

                selectedDaySection(plan)

                planDayRow

                // The window the sessions live in — the week's own frame, exactly as the design
                // prints it.
                if let window = viewModel.studyWindowTitle {
                    Text(window)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                upcomingDatesCard

                // The capacity card is a verdict on the week the blocks above have just shown, so it
                // reads after them rather than before.
                if let capacity = viewModel.capacityReadout {
                    capacityCard(capacity)
                }

                // The days the plan keeps OUTSIDE this week. Two headings, because a day kept from
                // last week is reachable but is not "coming up".
                let earlier = viewModel.earlierDays
                if !earlier.isEmpty {
                    dayList(title: viewModel.earlierDaysTitle, days: earlier)
                }

                let later = viewModel.laterDays
                if !later.isEmpty {
                    dayList(title: viewModel.comingUpTitle, days: later)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .alert(L10n.planReplanDoneTitle.string, isPresented: $showsReplanDone) {
            Button(L10n.commonDone.string, role: .cancel) {}
        } message: {
            Text(L10n.planReplanDoneBody.string)
        }
    }

    /// Exams and the project deadline, each with the moment its reminder fires.
    @ViewBuilder
    private var upcomingDatesCard: some View {
        let dates = viewModel.upcomingDates
        if !dates.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                Text(viewModel.upcomingDatesHeading)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                ForEach(dates) { item in
                    HStack(alignment: .top, spacing: Spacing.s3) {
                        Image(systemName: item.isProject ? "folder.fill" : "graduationcap.fill")
                            .foregroundStyle(ColorTokens.primary)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Spacing.s1) {
                            Text(item.title)
                                .font(.sfBodyEmph)
                                .foregroundStyle(ColorTokens.textPrimary)
                            Text(item.whenText)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                            Text(item.reminderText)
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.successText)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(Spacing.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        }
    }

    /// The first block: what the screen is, the hours this week has actually earned, and the one
    /// whole-week action.
    ///
    /// The figure is HOURS, not a session count: the plan was made in hours, and "9h of 12h done"
    /// says how much of the week's own promise is kept.
    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack {
                Text(viewModel.weekHeading)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.s2)
                Button {
                    Task {
                        await viewModel.replan()
                        showsReplanDone = viewModel.lastReplanOutcome == .saved
                    }
                } label: {
                    Label(viewModel.replanTitle, systemImage: "arrow.triangle.2.circlepath")
                        .font(.sfBodyEmph)
                }
                .buttonStyle(.bordered)
                .tint(ColorTokens.primary)
            }

            Text(viewModel.weekHoursText)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            ProgressView(value: viewModel.weekProgressFraction)
                .tint(ColorTokens.successText)

            Text(L10n.planReplanExplain.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .contain)
    }

    /// The soonest exam still ahead, and how much of that subject's work before it is done.
    ///
    /// Amber, not green: the card is a countdown rather than a verdict, and the same `warningText`
    /// the design uses for everything with a deadline.
    private func examCard(_ card: StudyPlanViewModel.ExamCard) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Label {
                Text(card.title)
                    .font(.sfBodyEmph)
            } icon: {
                Image(systemName: "graduationcap.fill")
            }
            .foregroundStyle(ColorTokens.primary)
            .fixedSize(horizontal: false, vertical: true)

            ProgressView(value: card.fraction)
                .tint(ColorTokens.warningText)

            Text(card.progressText)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    /// The session to go to now: its own card, above the week, with the one action that starts it.
    ///
    /// The button STARTS the session and then opens the sheet — the same `start` the detail sheet's
    /// "Start now" calls, so the two surfaces cannot record two different start times.
    private func nextCard(_ next: StudyPlanViewModel.NextUp) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(next.eyebrow)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityLabel(next.eyebrow)

            Text(next.session.subject)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(next.minutesText)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Button {
                Task { await viewModel.start(next.session) }
                selectedSession = next.session
            } label: {
                Label(next.buttonTitle, systemImage: "play.fill")
                    .font(.sfBodyEmph)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(ColorTokens.primary)
            .padding(.top, Spacing.s1)
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l))
    }

    /// The week at a glance: seven chips, Saturday first, with today's already selected.
    ///
    /// Each chip carries the one figure its day can honestly show — a tick and a count when every
    /// session is done, the planned hours otherwise, a dash when there is nothing. Tapping a chip
    /// moves the list below without touching the plan.
    ///
    /// The seven share the width instead of scrolling: a week the student can see at once is the
    /// point of the row, and a chip that has to be dragged into view is a day they may not notice.
    private var dayChips: some View {
        HStack(spacing: Spacing.s1) {
            ForEach(viewModel.dayChips) { chip in
                Button {
                    viewModel.selectDay(chip.date)
                } label: {
                    VStack(spacing: Spacing.s1) {
                        Text(chip.weekdayText)
                            .font(.sfCaption)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(chip.dayText)
                            .font(.sfBodyEmph)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(chip.text)
                            .font(.sfCaption)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(chip.isSelected ? ColorTokens.onError : ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.s3)
                    .background(
                        chip.isSelected ? ColorTokens.primary : ColorTokens.surfaceVariant,
                        in: .rect(cornerRadius: Radius.m)
                    )
                    .overlay {
                        // Today keeps an edge while another day is selected, so "now" stays
                        // visible without a second filled chip claiming to be the selection.
                        if chip.isToday && !chip.isSelected {
                            RoundedRectangle(cornerRadius: Radius.m)
                                .strokeBorder(ColorTokens.primary, lineWidth: 1)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    [chip.weekdayText, chip.dayText, chip.text]
                        .joined(separator: ", ")
                        + (chip.isToday ? ", " + L10n.planDatesToday.string : "")
                )
                .accessibilityAddTraits(chip.isSelected ? .isSelected : [])
            }
        }
    }

    /// The selected day's sessions: the moment, the subject, and what state each one is in.
    ///
    /// TAP OPENS THE SHEET, LONG-PRESS KEEPS THE OLD MENU — the same `Menu` with a `primaryAction`
    /// the session chips have always used, so nothing the student learned about this list changed.
    private func selectedDaySection(_ plan: StudyPlan) -> some View {
        let rows = viewModel.selectedDayRows
        return VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.selectedDay.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if plan.sessions.isEmpty {
                Text(viewModel.noSessionsTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else if rows.isEmpty {
                Text(viewModel.freeDayTitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
            }

            ForEach(rows) { row in
                dayRow(row)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One row under the chips.
    ///
    /// A MISSED row adds its recovery button BESIDE the row rather than inside it: the row is
    /// already a menu (tap = sheet, long-press = Mark done / Skip), and a button cannot live inside
    /// the thing that opens it. The button is the sheet's own "Try again" — the same title and the
    /// same action, so the two surfaces cannot move the session two different ways.
    private func dayRow(_ row: StudyPlanViewModel.DayRow) -> some View {
        let actions = viewModel.sessionActions(for: row.session)

        return HStack(spacing: Spacing.s2) {
            if row.session.status == .pending {
                Menu {
                    // The SAME rule the sheet's action set uses: a missed session offers Skip, never
                    // Mark done — "done" is not a synonym for missed.
                    if actions.canMarkDone {
                        Button(viewModel.markDoneTitle) {
                            // `celebrate: false`: clearing a row from the list must not arm board 17,
                            // which lives in the sheet and is not on screen to show it.
                            Task { await viewModel.markDone(row.session, celebrate: false) }
                        }
                    }
                    Button(viewModel.skipTitle, role: .destructive) {
                        Task { await viewModel.skip(row.session) }
                    }
                } label: {
                    dayRowLabel(row)
                } primaryAction: {
                    selectedSession = row.session
                }
                .menuOrder(.fixed)
            } else {
                Button {
                    selectedSession = row.session
                } label: {
                    dayRowLabel(row)
                }
                .buttonStyle(.plain)
            }

            if row.isMissed {
                // The SHEET's own missed action: `tryAgain` moves the session to its next future
                // slot. `reschedule` only adds a day to the time it already had, so a session missed
                // three days ago would land two days ago and stay missed.
                Button(viewModel.tryAgainTitle) {
                    Task { await viewModel.tryAgain(row.session) }
                }
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .padding(.horizontal, Spacing.s2)
                .frame(minHeight: Layout.minTouchTarget)
                .accessibilityLabel(viewModel.tryAgainTitle + ", " + row.subject)
            }
        }
    }

    private func dayRowLabel(_ row: StudyPlanViewModel.DayRow) -> some View {
        HStack(spacing: Spacing.s3) {
            Text(row.timeText)
                .font(.sfFootnote)
                .monospacedDigit()
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(width: 46, alignment: .leading)

            Text(row.subject)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .strikethrough(row.isStruckThrough)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            Text(row.statusText)
                .font(.sfCaption)
                .foregroundStyle(dayRowTint(row))

            Image(systemName: "chevron.right")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .opacity(row.isDimmed ? 0.6 : 1)
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .contentShape(.rect)
        // One announcement per row: the status word is the meaning, so it is not left to colour.
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.timeText) \(row.subject), \(row.statusText)")
        .accessibilityHint(viewModel.sessionDetailTitle)
    }

    /// The same colours the session chips use for the same words.
    private func dayRowTint(_ row: StudyPlanViewModel.DayRow) -> Color {
        if row.isStruckThrough { return ColorTokens.successText }
        if row.isMissed { return ColorTokens.warningText }
        return ColorTokens.textSecondary
    }

    /// A heading and the plan days under it — the two lists outside this week.
    private func dayList(title: String, days: [StudyWeekList.Day]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)

            ForEach(days) { day in
                daySection(day: day.date, sessions: day.sessions)
            }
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

    private func daySection(day: Date, sessions: [StudySession]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            ForEach(sessions) { session in
                sessionChip(session)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One session as a full-width card: status icon, subject, time and length, status word.
    ///
    /// TAP OPENS THE DETAIL SHEET, LONG-PRESS OPENS THE SESSION'S ACTIONS. A `Menu` with a
    /// `primaryAction` behaves exactly that way, and VoiceOver lists the menu's actions for the
    /// card. A finished or skipped session has no actions left, so its card is a plain button to
    /// the sheet.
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
                sessionRow(session, chip: chip)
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
                sessionRow(session, chip: chip)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spokenLabel)
            .accessibilityHint(viewModel.sessionDetailTitle)
            .opacity(chip.isDimmed ? 0.6 : 1)
        }
    }

    private func sessionRow(_ session: StudySession, chip: StudyPlanViewModel.SessionChip) -> some View {
        let symbol: String
        let tint: Color
        if chip.isStruckThrough {
            symbol = "checkmark.circle.fill"
            tint = ColorTokens.successText
        } else if chip.isMissed {
            symbol = "exclamationmark.circle.fill"
            tint = ColorTokens.warningText
        } else if chip.showsPlayGlyph {
            symbol = "play.circle.fill"
            tint = ColorTokens.primary
        } else if chip.isDimmed {
            symbol = "forward.circle"
            tint = ColorTokens.textSecondary
        } else {
            symbol = "circle"
            tint = ColorTokens.textSecondary
        }

        return HStack(spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfTitleS)
                .foregroundStyle(tint)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(session.subject)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .strikethrough(chip.isStruckThrough)
                Text(L10n.planRowDetail.string(clockText(for: session.scheduledAt), session.estimatedMinutes))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            Spacer(minLength: Spacing.s2)

            Text(chip.statusText)
                .font(.sfCaption)
                .foregroundStyle(tint)

            Image(systemName: "chevron.right")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .contentShape(.rect)
    }

    /// "17:00" — the 24-hour form the design prints.
    ///
    /// Delegated to the view model so the chips, the day rows and the NEXT card all read one
    /// implementation: a session must not print one hour in one place and another elsewhere.
    private func clockText(for date: Date) -> String {
        viewModel.clockText(for: date)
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