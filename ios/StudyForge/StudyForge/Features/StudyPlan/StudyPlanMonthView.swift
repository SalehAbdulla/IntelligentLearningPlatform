//
//  StudyPlanMonthView.swift
//  StudyForge
//
//  G07 — `65d_StudyPlan_Calendar_Month_{M3}` (`841:2`). Phase C of F06-N5.
//
//  THIS VIEW DECIDES NOTHING. It draws `StudyPlanMonthScreen` values, which is why the screen's
//  numbers, titles, accessibility text and four-state classification are provable in
//  `StudyPlanMonthScreenTests` without a render. Everything that could be "fixed up" here — a
//  numeral, a month name, a dot count — would be a second source of truth for an asserted fact.
//
//  NAVIGATION IS FROM THE TAP (approved decision C2). There is no `onAppear` navigation, no
//  observation of `selectedDayDetail` becoming non-`nil`, and no flag that could fire twice: the
//  sheet is set inside the tap handler and nowhere else. Returning from Day Detail therefore cannot
//  re-open it, and switching back to the week cannot leave stale detail on screen.
//

import SwiftUI
import Foundation

struct StudyPlanMonthView: View {

    /// The week view's model, passed in rather than rebuilt: this screen is a second projection of
    /// the same plan, so it must not start its own load or hold its own copy.
    let viewModel: StudyPlanViewModel

    /// The store the wizard writes through. Passed in for the same reason the week view holds it: the
    /// view model keeps its own store private, and this screen's empty state offers the same
    /// "Create plan" action G06 does.
    let store: any StudyPlanStore

    @Environment(\.scenePhase) private var scenePhase

    /// Space reserved below the scroll content for the shell's floating tab bar: 68 pt
    /// (`Spacing.s12 + Spacing.s5`), the same clearance budget `StudyPlanView`, `PaywallView` and the
    /// progress dashboard use. This projection had NONE, so the grid's last week sat under the glass.
    ///
    /// A FILE-LOCAL constant, not a shared `DesignSystem` one: `DesignSystem` is outside this lane,
    /// and four call sites agreeing by name is the smaller problem than an edit there.
    private static let tabBarClearance = Spacing.s12 + Spacing.s5

    /// The month screen is CONTENT, not a destination (decision D6): the week/month switch is one
    /// segmented control in `StudyPlanView`, so neither projection can lose the other's state.

    /// Supplies the midnight / foreground re-read (Phase D). Its `generation` is read in `body`, so a
    /// bump re-evaluates this view and the computed `monthGrid` is re-read against the new clock.
    @State private var refresh = StudyPlanMonthRefreshController()

    /// The day whose detail sheet is open — set ONLY by a tap (C2).
    @State private var openedDay: StudyPlanViewModel.DayDetail?

    @State private var isCreating = false

    /// The design's cell is 44 × 46 pt (`841:24`). Scaled, so Dynamic Type grows the row instead of
    /// clipping the numeral — a fixed height is the usual reason a calendar fails AX3.
    @ScaledMetric(relativeTo: .caption) private var cellHeight: CGFloat = 46

    /// The design's dot is 5 pt (`841:113` legend dot, and every `dot …` ellipse). Scaled for the same
    /// reason.
    @ScaledMetric(relativeTo: .caption) private var dotSize: CGFloat = 5

    /// The design's deadline marker is **6 pt** and gold — `841:115` (`legend dot deadline`, 6 × 6,
    /// `#FDE047` = `ColorTokens.accentGold` in its dark variant, which is the variant `841:2` draws).
    /// It is deliberately one point larger than a session dot so the two are distinguishable by size
    /// as well as by hue.
    @ScaledMetric(relativeTo: .caption) private var deadlineMarkerSize: CGFloat = 6

    /// The calendar the screen formats with.
    ///
    /// It is the SAME default `StudyPlanView` builds its view model with (`StudyPlanCalendar.make()`),
    /// so the month name, the weekday strip and the grid cannot disagree about the zone or the
    /// Gregorian pin. The model layer takes an injected calendar and its tests pin one; a SwiftUI view
    /// has nowhere to inject it from, so it states the default once here rather than guessing.
    private var calendar: Calendar { StudyPlanCalendar.make() }

    var body: some View {
        // Reading the counter is what subscribes this body to the refresh controller. Without it a
        // midnight change would leave "today" on yesterday's cell until something else invalidated
        // the view (Phase B review B-R02).
        let _ = refresh.generation

        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if let monthGrid = viewModel.monthGrid {
                // READ ONCE (Phase B review R1): one grid read per body evaluation, never one for the
                // grid and another for the predicate.
                monthContent(monthGrid)
            } else if viewModel.plan != nil {
                unavailableState
            } else {
                emptyState
            }
        }
        .background(ColorTokens.surface)
        .sheet(item: $openedDay) { detail in
            StudyPlanDayDetailView(viewModel: viewModel, detail: detail)
        }
        .sheet(isPresented: $isCreating) {
            StudyPlanWizardView(store: store) {
                Task { await viewModel.load() }
            }
        }
        // F06-N4 IS NOT THIS. These three hooks re-read a read-only projection; they do not reconcile
        // reminders, ask for permission, or write anything.
        .onAppear { refresh.handle(.sceneActivated) }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            refresh.handle(.sceneActivated)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            refresh.handle(.calendarDayChanged)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            refresh.handle(.timeZoneChanged)
        }
        .task {
            // The week view normally loads before pushing here; a deep link or a cold launch straight
            // onto this screen must not show "no plan" for a plan that exists.
            if viewModel.plan == nil, !viewModel.isLoading {
                await viewModel.load()
            }
        }
    }

    /// The month heading for the navigation bar — the same formatter the screen body uses, so the bar
    /// and the content cannot name different months.
    private var monthTitle: String {
        StudyPlanMonthScreenBuilder.title(for: viewModel.displayedMonth, calendar: calendar)
    }

    // MARK: Month content

    private func monthContent(_ monthGrid: StudyPlanMonthGrid) -> some View {
        let screen = StudyPlanMonthScreenBuilder.screen(
            grid: monthGrid,
            sessions: viewModel.plan?.sessions ?? [],
            exams: viewModel.plan?.input.examDates ?? [],
            calendar: calendar,
            emptyDayText: viewModel.noSessionsTitle,
            // An existing key ("Exam date"), used as the spoken marker word — see the screen model's
            // accessibility note. No new copy is introduced.
            examMarkerText: L10n.planExamDateLabel.string
        )

        return ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                header(screen)

                if screen.weekdaySymbols.count == StudyPlanMonthScreenBuilder.weekdayCount {
                    weekdayStrip(screen.weekdaySymbols)
                }

                grid(screen)

                if screen.hasNoContent {
                    Text(viewModel.noSessionsTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        // CLEARANCE FOR THE SHELL'S FLOATING TAB BAR, on the SCROLL CONTENT so it scrolls with the
        // grid instead of padding the frame twice — the same construction `StudyPlanView` uses.
        .contentMargins(.bottom, Self.tabBarClearance, for: .scrollContent)
    }

    // WEEK ⇄ MONTH IS NOT DRAWN HERE (decision D6, applied 2 Dec 2026).
    //
    // The frame's `841:11` pill / `841:12` "Week ›" label was this screen's way back. D6 replaces it
    // with ONE segmented control owned by `StudyPlanView`, the parent that already holds the single
    // `StudyPlanViewModel`, so both projections are switched without a navigation push and the
    // displayed month and selected day cannot be lost on the way back. Keeping the pill as well would
    // be two controls for one mode. The pill is therefore an intentional deviation from `841:11/12`,
    // recorded in the handover, not an omission.

    /// Title + month stepping — `841:10`.
    ///
    /// THE CHEVRONS ARE LABELLED WITH THEIR DESTINATION, not "Previous"/"Next". Two reasons: the
    /// destination is the more useful thing to hear ("September 2026"), and "Previous month" is new
    /// copy that would need an `L10n` key — out of lane on this base. The formatter supplies it.
    private func header(_ screen: StudyPlanMonthScreen) -> some View {
        HStack(spacing: Spacing.s2) {
            Text(screen.title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: Spacing.s2)

            monthStepButton(
                systemImage: "chevron.left",
                destination: StudyPlanCalendar.previousMonth(from: viewModel.displayedMonth, in: calendar)
            ) {
                viewModel.showPreviousMonth()
            }

            monthStepButton(
                systemImage: "chevron.right",
                destination: StudyPlanCalendar.nextMonth(from: viewModel.displayedMonth, in: calendar)
            ) {
                viewModel.showNextMonth()
            }
        }
    }

    private func monthStepButton(
        systemImage: String,
        destination: Date,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
        }
        .accessibilityLabel(
            StudyPlanMonthScreenBuilder.title(for: destination, calendar: calendar)
        )
    }

    /// Mon … Sun — `841:13`–`841:19` (E7).
    ///
    /// Hidden from VoiceOver on purpose: every cell's own label already begins with the weekday, so
    /// exposing the strip as well would add seven stops that say nothing a cell does not say better.
    private func weekdayStrip(_ symbols: [String]) -> some View {
        LazyVGrid(columns: columns, spacing: Spacing.s1) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .frame(maxWidth: .infinity, minHeight: Spacing.s5)
            }
        }
        .accessibilityHidden(true)
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 0),
            count: StudyPlanMonthScreenBuilder.weekdayCount
        )
    }

    private func grid(_ screen: StudyPlanMonthScreen) -> some View {
        // Flat cells, in week order, so VoiceOver's reading order is Mon→Sun, week by week — the
        // order the screen model already produced. `rows` is used by tests; a view does not need the
        // week grouping and must not re-sort it.
        LazyVGrid(columns: columns, spacing: Spacing.s1) {
            ForEach(screen.cells) { cell in
                dayCell(cell)
            }
        }
    }

    // MARK: One day

    /// A tappable day.
    ///
    /// `children: .ignore` collapses the numeral, the dots and the `+N` into ONE element: a screen
    /// reader must not walk three decorative dots, and what they carry is already in
    /// `accessibilityValue`. The dots are `accessibilityHidden` individually too, so the same
    /// information is never announced twice.
    private func dayCell(_ cell: StudyPlanMonthCellView) -> some View {
        Button {
            open(cell)
        } label: {
            cellLabel(cell)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cell.accessibilityLabel)
        .accessibilityValue(cell.accessibilityValue)
        .accessibilityHint(viewModel.sessionDetailTitle)
        // `Button` already carries `.isButton`; only the selected state is added, and the type is
        // spelled out because an empty OptionSet literal is otherwise ambiguous in a ternary.
        .accessibilityAddTraits(cell.isSelected ? AccessibilityTraits.isSelected : [])
    }

    /// The only place navigation starts (C2).
    ///
    /// `selectDate` also moves the displayed month when the tapped cell is a leading or trailing day
    /// of a neighbouring month (D5), so the sheet and the grid can never disagree about which month
    /// the student is looking at.
    private func open(_ cell: StudyPlanMonthCellView) {
        viewModel.selectDate(cell.date)
        openedDay = viewModel.selectedDayDetail
    }

    private func cellLabel(_ cell: StudyPlanMonthCellView) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(cell.dayNumber)
                .font(cell.isToday ? .sfBodyEmph : .sfCaption)
                .foregroundStyle(cell.isToday ? ColorTokens.onAccent : ColorTokens.textPrimary)
                .frame(minWidth: Spacing.s6, minHeight: Spacing.s6)
                .background {
                    // Today is FILLED; the retained selection is an OUTLINE. Decision C1: today is
                    // highlighted, not selected — so the two must be distinguishable by shape, not by
                    // colour alone.
                    if cell.isToday {
                        Circle().fill(ColorTokens.primary)
                    } else if cell.isSelected {
                        Circle().strokeBorder(ColorTokens.primary, lineWidth: 1.5)
                    }
                }

            dots(cell)
        }
        .frame(maxWidth: .infinity, minHeight: cellHeight, alignment: .top)
        .padding(.vertical, Spacing.s1)
        .background(
            cell.isSelected ? ColorTokens.primaryContainer : Color.clear,
            in: .rect(cornerRadius: Radius.s)
        )
        .overlay(alignment: .topTrailing) {
            if cell.hasExam { examMarker }
        }
        .opacity(cell.isDimmed ? 0.35 : 1)
        .contentShape(.rect)
    }

    /// Session-density dots — the design's SPECIFICATION (`docs/03` G07), not its drawing.
    ///
    /// An empty day still reserves the dot row's height, so rows do not jitter between months with
    /// different densities. `+N` is a numeral with a plus sign, not copy: the number is
    /// locale-formatted and there is no word in it to translate.
    @ViewBuilder
    private func dots(_ cell: StudyPlanMonthCellView) -> some View {
        if cell.dotSubjectIDs.isEmpty {
            Color.clear.frame(height: dotSize)
        } else {
            HStack(spacing: Spacing.s1) {
                ForEach(Array(cell.dotSubjectIDs.enumerated()), id: \.offset) { _, subject in
                    Circle()
                        .fill(ColorTokens.Subject.color(for: subject))
                        .frame(width: dotSize, height: dotSize)
                }
                if cell.overflowCount > 0 {
                    Text("+\(cell.overflowCount.formatted())")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .accessibilityHidden(true)
        }
    }

    /// The deadline marker — `841:115`: 6 pt, gold, one per exam-carrying day.
    ///
    /// CORRECTED 2 Dec 2026: this was a 5 pt `ColorTokens.warning` dot. The frame's legend
    /// (`841:115`/`841:116`) specifies **6 pt** and `#FDE047`, which is `accentGold`'s dark value —
    /// and `841:2` is the dark variant, so `accentGold` is the token that also adapts to light mode.
    /// One shape however many exams the day holds: the count is carried in the spoken value, not by
    /// inventing a second glyph the design never drew.
    private var examMarker: some View {
        Circle()
            .fill(ColorTokens.accentGold)
            .frame(width: deadlineMarkerSize, height: deadlineMarkerSize)
            .padding(.trailing, Spacing.s1)
            .accessibilityHidden(true)
    }

    // MARK: Empty / unavailable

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

    /// A plan exists and the calendar refused the month (B3). It is not `.empty`, so it must not claim
    /// there is no plan.
    ///
    /// NO BORROWED COPY (corrected 2 Dec 2026). This used to render `plan.noSessions` ("No sessions
    /// scheduled"), which is true of a *month with nothing on it* and false of a month that could not
    /// be computed — it told the student their timetable was empty. The correct sentence needs a new
    /// key, and `L10n.swift` is outside M3's lane on this base, so the state now says only what is
    /// certain: which month is on screen. A truthful silence beats a misleading sentence, and the
    /// deferred key is recorded in the handover (`plan.month.unavailable`).
    ///
    /// The state is unreachable with a Gregorian calendar — Phase A returns `nil` only when the
    /// calendar cannot express the month.
    private var unavailableState: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(monthTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.screenMargin)
    }
}

// MARK: - Previews

#Preview("G07 Month — no plan") {
    let store = InMemoryStudyPlanStore()
    return NavigationStack {
        StudyPlanMonthView(viewModel: StudyPlanViewModel(store: store), store: store)
    }
}

