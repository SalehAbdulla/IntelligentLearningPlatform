//
//  ProgressDashboardView.swift
//  StudyForge
//
//  G10 + G11, `69_Progress_Dashboard_{M3}` and `70_Progress_WeaknessRadar_{M3}` (docs/03 §G, P0).
//  The stat row, weekly bars, subject list, goal bar, topic radar and weakness cards.
//

import SwiftUI

// Accessibility: each stat tile, weekly bar and weakness row is a single element, and the goal, subject
// and topic rows combine their label with the value or the bar, so the dashboard reads as statements.

struct ProgressDashboardView: View {

    @State private var viewModel: ProgressDashboardViewModel

    /// Which half of the screen is showing. Held here, not in the view model: it is presentation
    /// state with no bearing on what the numbers are, so poking the model with it would only make
    /// the model bigger.
    @State private var section: ProgressSection = .plan

    /// Held for the "Open study plan" link, which pushes the real `StudyPlanView`.
    ///
    /// The view model already owns this store for loading, but a `View` cannot reach into its
    /// model's dependencies — and creating a second store here would mean two sources of truth.
    private let studyPlans: any StudyPlanStore

    /// The same store the view model reads, held here as well because the record card needs it: the
    /// card counts the plan's sessions beside the calendar's items, and it is not part of the
    /// snapshot.
    ///
    /// Named apart from the init parameter on purpose: F07's version of this view already declares a
    /// `studyPlans` property, and two declarations of one name would collide the day the branches
    /// meet. The parameter keeps its natural name; only the stored copy is called what it is — the
    /// plan store the RECORD card reads.
    private let recordPlanStore: any StudyPlanStore

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        // Optional so every existing caller keeps compiling; a caller that has the store passes it
        // and the "Your contributions" panel fills in. Without it the panel shows its empty state
        // rather than inventing rows.
        summaries: (any SummaryStore)? = nil
    ) {
        self.studyPlans = studyPlans
        self.recordPlanStore = studyPlans
        _viewModel = State(initialValue: ProgressDashboardViewModel(
            materials: materials,
            decks: decks,
            quizzes: quizzes,
            studyPlans: studyPlans,
            profile: profile,
            summaries: summaries
        ))
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let error = viewModel.error {
                SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                    .padding(Layout.screenMargin)
            } else if let snapshot = viewModel.snapshot, snapshot.hasData {
                dashboard(snapshot)
            } else {
                // The plan card shows even with nothing else: with no plan it carries the
                // "Not available" state and the route to build one.
                //
                // Scrolled like `dashboard(_:)`: at the largest Dynamic Type sizes the copy plus the
                // card is taller than the screen, and this branch has nowhere else to put the rest.
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.s6) {
                        emptyState
                        if let snapshot = viewModel.snapshot {
                            planCard(snapshot).padding(.horizontal, Layout.screenMargin)
                        }
                    }
                }
            }
        }
        .background(ColorTokens.surface)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        // Loaded separately: the list is independent of the metrics, so a summary store that cannot
        // be read leaves the numbers above intact.
        .task { await viewModel.loadContributions() }
    }

    // MARK: Contributions

    /// "Your contributions" — every artefact the student made, by month then course.
    ///
    /// The rows come from stores, never from a stored list: a deck renamed or a summary deleted
    /// changes this panel on the next load rather than leaving a row nobody can open.
    private var contributionsPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.contributionsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if viewModel.hasContributions {
                ForEach(viewModel.contributionMonths) { month in
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text(viewModel.monthTitle(month.month))
                            .font(.sfSubhead)
                            .foregroundStyle(ColorTokens.textSecondary)

                        ForEach(month.courses) { course in
                            VStack(alignment: .leading, spacing: Spacing.s1) {
                                Text(course.course)
                                    .font(.sfFootnote)
                                    .foregroundStyle(ColorTokens.textTertiary)

                                ForEach(course.items) { item in
                                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                                        Text(item.title)
                                            .font(.sfCallout)
                                            .foregroundStyle(ColorTokens.textPrimary)
                                            .multilineTextAlignment(.leading)

                                        Spacer(minLength: Spacing.s2)

                                        Text(viewModel.contributionDateText(item))
                                            .font(.sfFootnote)
                                            .foregroundStyle(ColorTokens.textSecondary)
                                            .monospacedDigit()
                                    }
                                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                                    .accessibilityElement(children: .combine)
                                }
                            }
                        }
                    }
                }
            } else {
                Text(viewModel.contributionsEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // What the quizzes and decks say about the student, per topic and per deck. Both lists
            // have their own empty state: a screen that simply omits a heading looks like a bug.
            Divider()
                .accessibilityHidden(true)

            Text(viewModel.quizTopicsTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if viewModel.quizTopicRows.isEmpty {
                Text(viewModel.contributionsEmptyTitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                ForEach(viewModel.quizTopicRows) { row in
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text("\(row.quizTitle) · \(row.topic)")
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .multilineTextAlignment(.leading)

                        Text(row.line)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }

            Text(viewModel.deckForgottenTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            if viewModel.deckForgottenRows.isEmpty {
                Text(viewModel.contributionsEmptyTitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                ForEach(viewModel.deckForgottenRows) { row in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
                        Text(row.title)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: Spacing.s2)

                        Text(row.line)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Dashboard

    private func dashboard(_ snapshot: ProgressSnapshot) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                sectionPicker

                switch section {
                case .plan:
                    planCard(snapshot)
                    statRow(snapshot)
                    ProgressStarsCard()

                    // F06 — what the calendar recorded, beside the study statistics.
                    CalendarRecordCard(planStore: recordPlanStore)

                    weeklyActivity(snapshot)

                    if snapshot.goalFraction != nil {
                        goalBar(snapshot)
                    }

                    topics(snapshot)
                    weakTopics(snapshot)
                    subjects(snapshot)

                    // What the student actually MADE, by month and course, derived from the artefacts
                    // they already have. Placed after the subject rows because it answers the next
                    // question a student asks of them: "which pieces of work were those?".
                    contributionsPanel

                    // The two report screens, at the foot of the Plan tab. Both are driven by the
                    // snapshot this screen already built, so neither can describe different data.
                    reports(snapshot)

                case .studyTools:
                    studyTools
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// A card or section heading with its icon. The glyph is decorative: the heading text is
    /// what VoiceOver announces, and combining the two stops it reading the icon separately.
    private func heading(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Spacing.s2) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(title)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Stat row

    private func statRow(_ snapshot: ProgressSnapshot) -> some View {
        HStack(spacing: Spacing.s3) {
            stat(
                value: viewModel.masteryValue(snapshot.masteryPercent),
                label: viewModel.masteryLabel,
                caption: viewModel.cardsValue(snapshot.cardsMastered, snapshot.cardsTotal),
                systemImage: "chart.line.uptrend.xyaxis"
            )
            stat(
                value: viewModel.streakValue(snapshot.streakDays),
                label: viewModel.streakLabel,
                caption: nil,
                systemImage: "flame.fill"
            )
            stat(
                value: viewModel.studyTime(snapshot.minutesThisWeek),
                label: viewModel.hoursLabel,
                caption: nil,
                systemImage: "clock.fill"
            )
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func stat(value: String, label: String, caption: String?, systemImage: String) -> some View {
        VStack(spacing: Spacing.s1) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(value)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.primary)
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
            if let caption {
                Text(caption)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
        }
        .padding(.vertical, Spacing.s4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    // MARK: Weekly activity

    private func weeklyActivity(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.weeklyHeading, systemImage: "chart.bar.xaxis")

            HStack(alignment: .bottom, spacing: Spacing.s2) {
                ForEach(snapshot.weeklyActivity) { day in
                    bar(day, peak: snapshot.peakDayMinutes)
                }
            }
            .frame(height: Spacing.s12 * 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func bar(_ day: DailyActivity, peak: Int) -> some View {
        // A day with activity but under an hour would round to a zero-height bar, which reads as
        // "you did nothing", so any activity at all gets a visible minimum.
        let fraction = min(1, Double(day.minutes) / Double(peak))
        let hasActivity = day.items > 0

        return VStack(spacing: Spacing.s1) {
            Spacer(minLength: 0)

            RoundedRectangle(cornerRadius: Radius.s)
                .fill(hasActivity ? ColorTokens.primary : ColorTokens.outline)
                .frame(height: hasActivity ? max(Spacing.s2, (Spacing.s12 * 2) * fraction) : Spacing.s1)

            Text(day.day.formatted(.dateTime.weekday(.narrow)))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.day.formatted(.dateTime.weekday(.wide))), \(day.minutes) minutes")
    }

    // MARK: Goal

    private func goalBar(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack {
                heading(viewModel.goalHeading, systemImage: "target")
                Spacer(minLength: Spacing.s2)
                Text(viewModel.goalCaption(snapshot))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }

            SFProgressBar(
                value: snapshot.goalFraction ?? 0,
                label: viewModel.goalHeading
            )

            // Encouragement, not instruction: the goal is the student's own, so the line below the
            // bar says where they are against it and nothing more. Both lines are their own Text
            // elements, so VoiceOver reads them after the heading and the caption.
            if let message = viewModel.goalMessage(snapshot) {
                Text(message)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // A plan that schedules less than the goal is worth mentioning once, in secondary text
            // with no button and no warning colour: the plan is not wrong, and the goal is not ours
            // to change.
            if let planNote = viewModel.goalPlanNote(snapshot) {
                Text(planNote)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Topics (the radar)

    private func topics(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.radarTitle, systemImage: "hexagon")

            if snapshot.topics.count < 3 {
                // A radar needs at least three axes to be a shape, so below that the list alone is
                // the honest presentation rather than a degenerate triangle.
                Text(viewModel.radarEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                SFRadarChart(axes: snapshot.topics.map {
                    SFRadarChart.Axis(label: $0.topic, value: $0.mastery)
                })
                .frame(height: Spacing.s12 * 5)

                VStack(alignment: .leading, spacing: Spacing.s2) {
                    ForEach(snapshot.topics) { topic in
                        HStack {
                            Text(topic.topic)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textPrimary)
                            Spacer(minLength: Spacing.s2)
                            Text(viewModel.masteryValue(topic.percent))
                                .font(.sfBodyEmph)
                                .foregroundStyle(topic.isWeak ? ColorTokens.warningText : ColorTokens.successText)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    // MARK: Weak topics

    private func weakTopics(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.weakTopicsHeading, systemImage: "exclamationmark.triangle")

            if snapshot.weakTopics.isEmpty {
                Text(viewModel.noWeakTopicsTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                ForEach(snapshot.weakTopics) { topic in
                    weakTopicRow(topic)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weakTopicRow(_ topic: TopicMastery) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.warningText)
                .accessibilityHidden(true)

            Text(topic.topic)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            Text(viewModel.masteryValue(topic.percent))
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.warningText)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.warning.opacity(0.10), in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    // MARK: Subjects

    private func subjects(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.subjectsHeading, systemImage: "book")

            if snapshot.subjects.isEmpty {
                Text(viewModel.noSubjectsTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
            } else {
                ForEach(snapshot.subjects) { subject in
                    subjectLink(subject)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A subject row, tappable: it pushes the subject's own detail screen.
    ///
    /// The row itself is unchanged — this only adds the chevron and the 44 pt target. The detail
    /// screen reads the SAME `SubjectProgress` value, so the two cannot disagree about the numbers
    /// the student just tapped.
    private func subjectLink(_ subject: SubjectProgress) -> some View {
        NavigationLink {
            ProgressSubjectDetailView(subject: subject, studyPlans: studyPlans)
        } label: {
            HStack(alignment: .center, spacing: Spacing.s2) {
                subjectRow(subject)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// One subject row: its bar and percentage, or the board's "No sessions yet".
    ///
    /// The DECISION is not made here. `subjectPercentText` and `subjectBreakdown` return `nil` for a
    /// subject the planner never scheduled, and the row prints the note instead — so "0% is a real
    /// answer, no sessions is not" can be asserted in a test rather than eyeballed on a device.
    @ViewBuilder
    private func subjectRow(_ subject: SubjectProgress) -> some View {
        let row = VStack(alignment: .leading, spacing: Spacing.s1) {
            HStack {
                Text(subject.subject)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                Spacer(minLength: Spacing.s2)
                if let percentText = viewModel.subjectPercentText(subject) {
                    Text(percentText)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }

            if subject.hasSessions {
                SFProgressBar(
                    value: subject.fraction,
                    label: subject.subject,
                    tint: ColorTokens.Subject.color(for: subject.subject)
                )

                // "4 done, 1 skipped, 2 missed, 3 upcoming · 1h 30m studied". The same four buckets,
                // and the same bucketing rule, as the plan ring above — so the row explains the bar
                // instead of leaving the student to guess what the missing share was.
                if let breakdown = viewModel.subjectBreakdown(subject) {
                    Text(breakdown)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                // Board "Progress, empty": no bar and no percentage, because there is nothing to
                // fill and a 0% would read as "planned, not done".
                Text(viewModel.noSessionsTitle)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        if let spoken = viewModel.subjectAccessibilityLabel(subject) {
            // One element, one sentence: "<subject>, no sessions yet".
            row
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(spoken))
        } else {
            // Label and value read together with the bar, not as three separate stops.
            row.accessibilityElement(children: .combine)
        }
    }

    // MARK: Report screens

    /// The two routes at the foot of the Plan tab: the badge grid and the PDF export.
    ///
    /// Both are pushed with the snapshot this screen already loaded, and the export screen also takes
    /// the view model's clock and calendar, so the report prints the same period the ring above it
    /// describes.
    private func reports(_ snapshot: ProgressSnapshot) -> some View {
        VStack(spacing: Spacing.s2) {
            NavigationLink {
                ProgressAchievementsView(
                    states: AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
                )
            } label: {
                reportRow(L10n.progressOpenAchievements.string, systemImage: "rosette")
            }
            .buttonStyle(.plain)

            NavigationLink {
                ProgressExportView(
                    snapshot: snapshot,
                    contributions: viewModel.contributions,
                    calendar: viewModel.calendar,
                    now: viewModel.currentDate
                )
            } label: {
                reportRow(L10n.progressOpenExport.string, systemImage: "doc.text")
            }
            .buttonStyle(.plain)
        }
    }

    /// One navigation row: glyph, name, chevron. The glyph and the chevron are decorative, and the
    /// whole row is the 44 pt target.
    private func reportRow(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: systemImage)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.primary)
                .accessibilityHidden(true)

            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            Image(systemName: "chevron.forward")
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .contentShape(Rectangle())
    }

    // MARK: Plan card (the ring)

    /// The plan-completion card: a ring split by session status, the four counts and the adherence
    /// note — or, when there is no plan to measure, the "Not available" state instead of a 0%.
    ///
    /// The card is ONE element per status row and ONE element for the ring, so a screen reader hears
    /// "32% of plan done, 7 Done, 2 Skipped, 4 Missed, 9 Upcoming" rather than eleven fragments.
    @ViewBuilder
    private func planCard(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            if let completion = snapshot.planCompletion {
                heading(viewModel.planRingCaption, systemImage: "chart.pie")

                HStack(alignment: .center, spacing: Spacing.s4) {
                    PlanRing(
                        completion: completion,
                        percentText: viewModel.planPercentText,
                        accessibilityLabel: viewModel.planAccessibilityLabel
                    )

                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        countRow(viewModel.planDoneCount, label: viewModel.planDoneLabel,
                                 tint: ColorTokens.success)
                        countRow(viewModel.planSkippedCount, label: viewModel.planSkippedLabel,
                                 tint: ColorTokens.textTertiary)
                        countRow(viewModel.planMissedCount, label: viewModel.planMissedLabel,
                                 tint: ColorTokens.warning)
                        countRow(viewModel.planUpcomingCount, label: viewModel.planUpcomingLabel,
                                 tint: ColorTokens.primary)
                    }
                }

                // States what the percentage measures, because "adherence" and "mastery" are
                // different questions and the screen shows both numbers.
                Text(viewModel.adherenceNote)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                planUnavailable
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func countRow(_ count: Int, label: String, tint: Color) -> some View {
        HStack(spacing: Spacing.s2) {
            Circle()
                .fill(tint)
                .frame(width: Spacing.s2, height: Spacing.s2)
                .accessibilityHidden(true)

            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(count.formatted())
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    /// No plan at all: a dashed ring rather than a 0% arc, the state named, and a real route to the
    /// screen that fixes it.
    private var planUnavailable: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            HStack(alignment: .center, spacing: Spacing.s4) {
                ZStack {
                    Circle()
                        .stroke(ColorTokens.outline, lineWidth: Spacing.s3)

                    VStack(spacing: Spacing.s1) {
                        // An em dash, never "0%": there is nothing yet to be a percentage of.
                        Text(viewModel.planPercentText)
                            .font(.sfTitleM)
                            .foregroundStyle(ColorTokens.textTertiary)
                            .lineLimit(1)

                        Text(viewModel.notAvailableTitle)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(Spacing.s2)
                }
                .frame(width: Spacing.s12 * 3, height: Spacing.s12 * 3)
                .accessibilityElement(children: .combine)

                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(viewModel.noPlanDataTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(viewModel.noPlanBody)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            NavigationLink {
                StudyPlanView(store: studyPlans)
            } label: {
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.openStudyPlanTitle)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.primary)

                    Spacer(minLength: Spacing.s2)

                    Image(systemName: "chevron.forward")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
    }

    // MARK: Section switch

    /// Plan / Study tools, as a native segmented `Picker` rather than `SFSegmentedField`.
    ///
    /// That field models "nothing chosen yet" as a `nil` selection and always draws its own caption
    /// line — both correct for a form, both wrong for a tab, which always has exactly one section.
    /// The control is labelled with the two section names so VoiceOver announces what it switches
    /// between; `.segmented` keeps that label off the screen and in the accessibility tree.
    private var sectionPicker: some View {
        Picker("\(viewModel.tabPlanTitle) / \(viewModel.tabStudyToolsTitle)", selection: $section) {
            ForEach(ProgressSection.allCases, id: \.self) { candidate in
                Text(sectionTitle(candidate)).tag(candidate)
            }
        }
        .pickerStyle(.segmented)
    }

    private func sectionTitle(_ section: ProgressSection) -> String {
        switch section {
        case .plan:       viewModel.tabPlanTitle
        case .studyTools: viewModel.tabStudyToolsTitle
        }
    }

    // MARK: Study tools

    /// Quizzes from real data, and the other three tools named and marked unavailable.
    ///
    /// Nothing here is invented: "Taken" is `quizzesTaken` and "Accuracy" is `averageQuizScore`,
    /// both already in the snapshot. The rows that would need data F07 does not hold say
    /// "Not available" instead of showing a zero that would read as a measurement.
    private var studyTools: some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                heading(viewModel.quizzesHeading, systemImage: "checklist")

                HStack(spacing: Spacing.s3) {
                    tile(value: viewModel.studyTakenValue, label: viewModel.studyTakenLabel)
                    tile(value: viewModel.studyAccuracyValue, label: viewModel.studyAccuracyLabel)
                    tile(value: viewModel.studyBestValue, label: viewModel.studyBestLabel)
                }

                // The three most recent sittings, newest first. A caption line rather than a fourth
                // tile: three percentages set in `sfTitleL` would collide in the width of a phone,
                // and the list is an aside to the headline figures above it.
                HStack(spacing: Spacing.s2) {
                    Text(viewModel.studyRecentLabel)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)

                    Text(viewModel.studyRecentValue)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textPrimary)

                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))

            VStack(alignment: .leading, spacing: Spacing.s3) {
                toolRow(viewModel.toolFlashcardsLabel, value: viewModel.flashcardsValue)
                toolRow(viewModel.toolSpacedRepetitionLabel,
                        value: viewModel.spacedRepetitionValue,
                        detail: viewModel.spacedRepetitionBreakdown)
                toolRow(viewModel.toolActiveRecallLabel, value: nil)
                toolRow(viewModel.toolSummariesLabel, value: nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        }
    }

    private func tile(value: String, label: String) -> some View {
        VStack(spacing: Spacing.s1) {
            Text(value)
                .font(.sfTitleL)
                .foregroundStyle(ColorTokens.primary)

            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s4)
        .background(ColorTokens.surface, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    /// One tool row. `value == nil` means "we hold no data for this", which is stated rather than
    /// left blank or filled with a zero.
    ///
    /// THE NO-DATA STATE IS A CAPTION, NOT A FIGURE. It used to print "Not available" at the value's
    /// own size, which at large type wrapped and hyphenated ("Not avail-able") in a trailing slot a
    /// few characters wide — a broken-looking row, and a word that reads as a fault rather than as
    /// "not yet". It is now a smaller secondary caption, kept to ONE line and scaled down rather
    /// than wrapped, so it can never hyphenate. The row's height is unchanged: the label is
    /// `sfCallout` and sets the HStack's height, and a `sfCaption` value is shorter than it — so
    /// these rows line up exactly with the rows that do have a figure.
    ///
    /// `detail` is an optional second line for a row whose headline figure has a breakdown behind
    /// it — today, the spaced-repetition schedule. `nil` leaves the row exactly as it was, so the
    /// rows with no data still read as one clean line.
    private func toolRow(_ label: String, value: String?, detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            HStack(spacing: Spacing.s2) {
                Text(label)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)

                Spacer(minLength: Spacing.s2)

                if let value {
                    Text(value)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                } else {
                    Text(viewModel.notTrackedTitle)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .allowsTightening(true)
                }
            }

            if let detail {
                Text(detail)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Empty

    private var emptyState: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    Text(viewModel.emptyTitle)
                        .font(.sfTitleM)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Text(viewModel.emptyBody)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)

                // A recorded week is progress the study statistics cannot see, so the card is shown
                // here too — the empty state is where a student with no quiz data lands.
                CalendarRecordCard(planStore: recordPlanStore)
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Section

/// The two halves of the progress screen.
///
/// A tab, not a form choice: there is always exactly one, which is why the selection is not optional
/// here and the control is a plain `Picker` rather than `SFSegmentedField`.
private enum ProgressSection: Hashable, CaseIterable {
    case plan
    case studyTools
}

// MARK: - The ring

/// The plan-completion ring: four status arcs sharing one track, drawn with `Circle().trim`.
///
/// Private to F07 on purpose — it is ONE card's graphic, not a design-system component. A shared
/// component would want a second caller to prove the shape is right, and there is only one.
///
/// The arcs are proportional to the plan, so together they always draw a full circle: the ring shows
/// the COMPOSITION of the plan and the number in the middle shows how much of it is done. That is
/// why a 32%-done plan still has a closed ring — the alternative, a single 32% arc, would leave the
/// other 68% of the plan (skipped, missed, upcoming) invisible.
private struct PlanRing: View {

    let completion: PlanCompletion
    let percentText: String
    let accessibilityLabel: String

    /// Never zero: a `PlanCompletion` only exists for a plan holding at least one session.
    private var total: Double { Double(max(1, completion.total)) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(ColorTokens.outline, lineWidth: Spacing.s3)

            arc(count: completion.done, after: 0, tint: ColorTokens.success)
            arc(count: completion.skipped, after: completion.done, tint: ColorTokens.textTertiary)
            arc(count: completion.missed, after: completion.done + completion.skipped,
                tint: ColorTokens.warning)
            arc(count: completion.upcoming,
                after: completion.done + completion.skipped + completion.missed,
                tint: ColorTokens.primary)

            // A text STYLE, so the number follows Dynamic Type. The ring's diameter is fixed, so at
            // the largest accessibility sizes the numeral shrinks to fit rather than clipping; the
            // full sentence is always available to VoiceOver and the four counts are beside it.
            Text(percentText)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(width: Spacing.s12 * 3, height: Spacing.s12 * 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private func arc(count: Int, after start: Int, tint: Color) -> some View {
        Circle()
            .trim(from: Double(start) / total, to: Double(start + count) / total)
            .stroke(tint, style: StrokeStyle(lineWidth: Spacing.s2, lineCap: .butt))
            .rotationEffect(.degrees(-90))
    }
}

// MARK: - Previews

#Preview("G10 Progress: empty") {
    NavigationStack {
        ProgressDashboardView(
            materials: InMemoryMaterialStore(),
            decks: InMemoryDeckStore(),
            quizzes: InMemoryQuizStore(),
            studyPlans: InMemoryStudyPlanStore(),
            profile: MockProfileService(latency: .zero)
        )
    }
}