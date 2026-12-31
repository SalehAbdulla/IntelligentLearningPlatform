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

    /// Which month groups in "My work" the student has CLOSED.
    ///
    /// Held here, not in the view model: it is presentation state with no bearing on what the numbers
    /// are. Stored as the CLOSED set so every month starts expanded without seeding state from data
    /// that has not loaded yet.
    @State private var collapsedMonths: Set<Date> = []

    /// The tool grid drops to a single column at the accessibility sizes, where two across no longer
    /// fit a label, a figure and a bar side by side.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
        summaries: (any SummaryStore)? = nil,
        // Optional for the same reason, and read only by the Study tools card's Study companion
        // row. A caller without it gets "None yet" rather than a made-up question count.
        coach: (any CoachStore)? = nil
    ) {
        self.studyPlans = studyPlans
        self.recordPlanStore = studyPlans
        _viewModel = State(initialValue: ProgressDashboardViewModel(
            materials: materials,
            decks: decks,
            quizzes: quizzes,
            studyPlans: studyPlans,
            profile: profile,
            summaries: summaries,
            coach: coach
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
        // And a third, for the Study tools card's counted rows — same rule again: a store that will
        // not open costs one row its number, not the screen its metrics.
        .task { await viewModel.loadToolCounts() }
    }

    // MARK: My work

    /// "My work" — every artefact the student made, by month then course, in COLLAPSIBLE groups,
    /// behind three counted cards that double as a filter.
    ///
    /// The rows come from stores, never from a stored list: a deck renamed or a summary deleted
    /// changes this panel on the next load rather than leaving a row nobody can open.
    ///
    /// WHY THE CARDS FILTER. The list grew with every summary, deck and quiz, and a student looking
    /// for the deck they made last week had to read past everything else. Each card counts one kind
    /// and taps down to it; tapping it again puts the whole list back. The counts come from the same
    /// derivation the rows do, so a card cannot promise a row the list does not hold.
    ///
    /// WHY THE MONTHS COLLAPSE. A student with a term's worth of work had one unbroken scroll of
    /// every summary, deck and quiz they had ever made, and the two lists underneath — quiz results
    /// and deck lapses — were pushed past the end of the screen. Each month is a disclosure group.
    /// They start EXPANDED, because a list the student has to open to see is worse than one they can
    /// close, and the month they were last working in is the one at the top.
    private var myWorkPanel: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(viewModel.contributionsTitle)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityAddTraits(.isHeader)

                Text(viewModel.workSubtitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if viewModel.hasContributions {
                // The three counts ARE the filter: they are counted from the same derivation as the
                // rows below, so a card can never promise work the list does not hold.
                workCountCards

                if viewModel.showsContributionFilterEmpty {
                    Text(viewModel.contributionFilterEmptyTitle)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    workMonths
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
                .accessibilityAddTraits(.isHeader)

            if viewModel.quizTopicRows.isEmpty {
                // "No quiz attempts yet", not the panel's generic "nothing saved": the heading above
                // names quiz RESULTS, so the reason it is empty has to name quizzes.
                Text(viewModel.quizTopicsEmptyTitle)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
            } else {
                ForEach(viewModel.quizTopicRows) { row in
                    VStack(alignment: .leading, spacing: Spacing.s2) {
                        Text("\(row.quizTitle) · \(row.topic)")
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textPrimary)
                            .multilineTextAlignment(.leading)

                        Text(row.line)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .monospacedDigit()

                        // Green for what was right, red for what was not. The bar and the sentence
                        // count the same responses, and the bar is decorative: the sentence beside
                        // it already states both numbers, so VoiceOver is not told twice.
                        if row.total > 0 {
                            ToolSplitBar(
                                firstCount: row.correct,
                                secondCount: row.total - row.correct,
                                firstTint: ColorTokens.success,
                                secondTint: ColorTokens.error
                            )
                        }
                    }
                    .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }

            Text(viewModel.deckForgottenTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityAddTraits(.isHeader)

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

                        // Red only when the deck actually LOST a card: a clean deck's zero is an
                        // answer, not a warning, so it stays in the secondary ink.
                        Text(row.line)
                            .font(.sfFootnote)
                            .foregroundStyle(row.isForgotten ? ColorTokens.error : ColorTokens.textSecondary)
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

    /// The three tinted counts, each of which is also the filter.
    ///
    /// A grid rather than a fixed row: at the accessibility text sizes three labels beside three
    /// figures stop fitting one line, and on iPad the wider screen should use the width it has.
    private var workCountCards: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 96), spacing: Spacing.s2)],
            alignment: .leading,
            spacing: Spacing.s2
        ) {
            ForEach(Contribution.Kind.allCases, id: \.self) { kind in
                workCountCard(kind)
            }
        }
    }

    /// One count card. The selected state is a CHECK and a border, never colour alone: the tint says
    /// which kind the card is, so a student who cannot separate the hues still sees which filter is on.
    private func workCountCard(_ kind: Contribution.Kind) -> some View {
        let isSelected = viewModel.contributionFilter == kind

        return Button {
            viewModel.toggleContributionFilter(kind)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                HStack(spacing: Spacing.s1) {
                    SFTintedIconChip(symbolName: kind.systemImage, tint: kind.tint)

                    Spacer(minLength: 0)

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.sfFootnote)
                        .foregroundStyle(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                        .accessibilityHidden(true)
                }

                Text(viewModel.contributionCount(kind).formatted())
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .monospacedDigit()

                Text(viewModel.contributionTypeName(kind))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s3)
            .background(kind.tint.opacity(0.14), in: .rect(cornerRadius: Radius.m))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(isSelected ? ColorTokens.primary : Color.clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.contributionTypeName(kind))
        .accessibilityValue(viewModel.contributionCount(kind).formatted())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The months, each holding its courses and rows — the list the cards filter.
    private var workMonths: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ForEach(viewModel.visibleContributionMonths) { month in
                DisclosureGroup(isExpanded: monthExpansion(month.id)) {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        ForEach(month.courses) { course in
                            VStack(alignment: .leading, spacing: Spacing.s1) {
                                // Unfiled work wears no course heading: "No course" is the ABSENCE
                                // of a fact, so those rows sit straight under the month and the
                                // list shows only the month for them. The export report still
                                // prints the bucket — a printed list needs a row label.
                                if course.course != ContributionLog.noCourse {
                                    Text(course.course)
                                        .font(.sfFootnote)
                                        .foregroundStyle(ColorTokens.textTertiary)
                                }

                                ForEach(course.items) { item in
                                    workRow(item)
                                }
                            }
                        }
                    }
                    .padding(.top, Spacing.s2)
                } label: {
                    Text(viewModel.monthTitle(month.month))
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textPrimary)
                }
                .tint(ColorTokens.primary)
            }
        }
    }

    /// One artefact: its kind's mark, its title, and "<type> · <date>".
    ///
    /// The whole row is ONE VoiceOver element, so the kind, the title and the date are read as one
    /// statement rather than as three unrelated fragments.
    private func workRow(_ item: Contribution) -> some View {
        HStack(alignment: .center, spacing: Spacing.s3) {
            SFTintedIconChip(symbolName: item.kind.systemImage, tint: item.kind.tint)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(item.title)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .multilineTextAlignment(.leading)

                Text(viewModel.contributionMetaText(item))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .monospacedDigit()
            }

            Spacer(minLength: 0)
        }
        .frame(minHeight: Layout.minTouchTarget, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Whether a month's group in "My work" is open.
    ///
    /// A binding over the CLOSED set, so a month is expanded until the student says otherwise — the
    /// alternative seeds state from data that has not loaded when the view is first built, and would
    /// show every month collapsed for a student who has just made their first summary.
    private func monthExpansion(_ month: Date) -> Binding<Bool> {
        Binding(
            get: { !collapsedMonths.contains(month) },
            set: { isOpen in
                if isOpen {
                    collapsedMonths.remove(month)
                } else {
                    collapsedMonths.insert(month)
                }
            }
        )
    }

    // MARK: Dashboard

    private func dashboard(_ snapshot: ProgressSnapshot) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                // The three things that stay: where the plan stands, the three headline figures, and
                // the goal the student set. Everything else is one tap away in the grid below.
                planCard(snapshot)
                statRow(snapshot)

                if snapshot.goalFraction != nil {
                    goalBar(snapshot)
                }

                sectionGrid(snapshot)

                // The report is not a section: it is the artefact the student leaves with, so it
                // stays on the dashboard rather than joining the grid.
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

    // MARK: Report row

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

    // MARK: The section grid

    /// The six places the rest of this screen went, as one 2-column grid of icon buttons.
    ///
    /// WHY THE LONG SCREEN BECAME A GRID
    /// --------------------------------
    /// The Plan tab stacked eleven sections under one another — a radar, a weakness list, subject
    /// rows, the whole contribution log, the badge grid and the report — behind a segmented picker
    /// that offered only two of them. A student checking their streak scrolled past a topic map to
    /// find it. The card, the three stats and the goal are what the screen is FOR and they stay; each
    /// of the six below is a question worth a screen, and each screen REUSES the section it names.
    ///
    /// The glyph-over-label tile is the shape the Home screen's quick actions already use, so the
    /// dashboard adds no new control to the app.
    private func sectionGrid(_ snapshot: ProgressSnapshot) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: Spacing.s3),
                GridItem(.flexible(), spacing: Spacing.s3),
            ],
            spacing: Spacing.s3
        ) {
            ForEach(ProgressSection.allCases) { section in
                NavigationLink {
                    destination(for: section, snapshot: snapshot)
                } label: {
                    sectionTile(section)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// One grid button. The whole tile is the 44 pt target and ONE element reading "Subjects".
    ///
    /// The mark is the same `SFTintedIconChip` the Study-tools cards use, so a tool's card and the
    /// button that opens the screen it lives on wear one colour rather than two.
    private func sectionTile(_ section: ProgressSection) -> some View {
        VStack(spacing: Spacing.s2) {
            SFTintedIconChip(symbolName: section.systemImage, tint: section.tint)

            Text(section.title)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.s3)
        .frame(minHeight: Layout.minTouchTarget)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    /// What each grid button opens — every destination built from the sections that already existed.
    ///
    /// The snapshot is the one this screen loaded, so a pushed screen cannot describe a different
    /// period from the card the student just tapped away from.
    @ViewBuilder
    private func destination(for section: ProgressSection, snapshot: ProgressSnapshot) -> some View {
        switch section {
        case .activity:
            sectionScreen(section) {
                weeklyActivity(snapshot)

                // F06 — what the calendar recorded. It belongs with the week's activity: both answer
                // "what did I actually do?", one from the plan and one from the calendar.
                CalendarRecordCard(planStore: recordPlanStore)

                topics(snapshot)
                weakTopics(snapshot)
            }

        case .subjects:
            sectionScreen(section) { subjects(snapshot) }

        case .studyTools:
            sectionScreen(section) { studyTools(snapshot) }

        case .myWork:
            sectionScreen(section) { myWorkPanel }

        case .achievements:
            // The badge grid is a screen in its own right and reads only the snapshot.
            ProgressAchievementsView(
                states: AchievementEvaluator.evaluate(AchievementCatalogue.approved, snapshot: snapshot)
            )

        case .stars:
            // The stars card links on to the coupons screen itself, so this destination is the card.
            sectionScreen(section) { ProgressStarsCard() }
        }
    }

    /// A section promoted to a screen: the same content, with the scroll view, margin and title a
    /// destination needs. The caller passes the section itself, so nothing inside it is copied.
    private func sectionScreen<Content: View>(
        _ section: ProgressSection,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                content()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(section.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Study tools

    /// The Study-tools screen: one card showing the week as a line, then a grid with one card per tool.
    ///
    /// WHY THE ROWS BECAME CARDS. Six rows of `Label ————— value` in one panel made every tool weigh the
    /// same and left no room for the thing each one is actually about: how much of the deck is mastered,
    /// how much is due today, what came back and what did not. A card gives each tool its own mark, its
    /// own figure and its own bar, and the grid puts all seven on one screen — two across on a phone,
    /// still two across on an iPad because the page is capped at `Layout.maxContentWidth`.
    ///
    /// NOTHING HERE IS CALCULATED. Every figure is a string the view model already composed from the
    /// snapshot; the only arithmetic is the bar fractions, which is presentation (the same thing the
    /// Activity screen's bars do). A zero reads "None yet" rather than a printed 0, and the quiz card
    /// states "No quizzes yet" once instead of four empty tiles.
    private func studyTools(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            activityCard(snapshot)

            LazyVGrid(
                columns: toolColumns,
                alignment: .leading,
                spacing: Spacing.s3
            ) {
                flashcardsCard(snapshot)
                spacedRepetitionCard(snapshot)
                activeRecallCard(snapshot)
                quizzesCard
                summariesCard
                companionCard
            }

            // Full width, and outside the grid: it is the library the other six are built from, so it
            // gets its own row rather than sharing one with a tool.
            materialsCard(snapshot)
        }
    }

    /// Two across, dropping to one at the accessibility text sizes where two columns stop fitting.
    /// The same rule the achievements grid follows.
    private var toolColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(
            repeating: GridItem(.flexible(), spacing: Spacing.s3, alignment: .top),
            count: count
        )
    }

    // MARK: Study tools — the cards

    /// "This week's activity": a line of minutes per day, or one sentence when the week is empty.
    ///
    /// The same `weeklyActivity` the Activity screen draws as bars — see `ProgressActivityChart` for why
    /// the same week appears twice.
    private func activityCard(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.activityChartTitle, systemImage: "chart.xyaxis.line")

            if viewModel.hasWeeklyActivity(snapshot) {
                ProgressActivityChart(
                    days: snapshot.weeklyActivity,
                    accessibilitySummary: viewModel.weeklyActivityAccessibilityLabel(snapshot)
                )
            } else {
                // A plot with no data under it reads as a failed load; the state gets words instead.
                Text(viewModel.noWeeklyActivityTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    /// One tool card: a coloured chip and the tool's name, a headline figure, one line saying what the
    /// figure counts, then whatever the tool can show as a bar or as tiles.
    ///
    /// The whole card is ONE VoiceOver element — "Flashcards, 7 of 12 mastered, Cards you know well" —
    /// because the chip is decorative and the bar only repeats the two numbers above it.
    private func toolCard<Content: View>(
        title: String,
        symbolName: String,
        tint: Color,
        value: String?,
        note: String?,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                SFTintedIconChip(symbolName: symbolName, tint: tint)

                Text(title)
                    .font(.sfSubhead)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }

            if let value {
                Text(value)
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            if let note {
                Text(note)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            content()
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .accessibilityElement(children: .combine)
    }

    /// Purple, mastered of total, with the bar underneath.
    private func flashcardsCard(_ snapshot: ProgressSnapshot) -> some View {
        toolCard(
            title: viewModel.toolFlashcardsLabel,
            symbolName: "rectangle.on.rectangle",
            tint: ColorTokens.Tool.flashcards,
            value: viewModel.flashcardsValue ?? viewModel.noneYetTitle,
            note: viewModel.toolFlashcardsNote
        ) {
            if snapshot.cardsTotal > 0 {
                SFProgressBar(
                    value: Double(snapshot.cardsMastered) / Double(max(1, snapshot.cardsTotal)),
                    label: viewModel.toolFlashcardsLabel,
                    tint: ColorTokens.Tool.flashcards
                )
            }
        }
    }

    /// Orange, what is due, with overdue against today split across the bar.
    private func spacedRepetitionCard(_ snapshot: ProgressSnapshot) -> some View {
        toolCard(
            title: viewModel.toolSpacedRepetitionLabel,
            symbolName: "clock.arrow.circlepath",
            tint: ColorTokens.Tool.spacedRepetition,
            value: viewModel.spacedRepetitionValue ?? viewModel.noneYetTitle,
            note: viewModel.spacedRepetitionBreakdown
        ) {
            if snapshot.cardsOverdue + snapshot.cardsDueToday > 0 {
                ToolSplitBar(
                    firstCount: snapshot.cardsOverdue,
                    secondCount: snapshot.cardsDueToday,
                    firstTint: ColorTokens.Tool.forgotten,
                    secondTint: ColorTokens.Tool.spacedRepetition
                )
            }
        }
    }

    /// Green against red: what came back, and what did not.
    private func activeRecallCard(_ snapshot: ProgressSnapshot) -> some View {
        toolCard(
            title: viewModel.toolActiveRecallLabel,
            symbolName: "arrow.triangle.2.circlepath",
            tint: ColorTokens.Tool.activeRecall,
            value: viewModel.activeRecallValue ?? viewModel.noneYetTitle,
            note: viewModel.activeRecallDetail
        ) {
            if snapshot.cardsRecalled + snapshot.cardLapses > 0 {
                ToolSplitBar(
                    firstCount: snapshot.cardsRecalled,
                    secondCount: snapshot.cardLapses,
                    firstTint: ColorTokens.Tool.activeRecall,
                    secondTint: ColorTokens.Tool.forgotten
                )
            }
        }
    }

    /// Coral. The three score tiles are kept — they are the whole content of this card when there is
    /// something to score, and "No quizzes yet" when there is not.
    ///
    /// TWO ACROSS, NOT THREE. This card now shares its row with another card, so three `sfTitleL`
    /// figures abreast would each get about 40 pt. The pair goes on one row and the third tile has the
    /// row to itself; at the accessibility sizes all three stack. Written as plain stacks rather than a
    /// nested lazy grid, so a cell inside a lazy grid keeps a height that is known before layout.
    private var quizzesCard: some View {
        toolCard(
            title: viewModel.quizzesHeading,
            symbolName: "checklist",
            tint: ColorTokens.Tool.quizzes,
            value: nil,
            note: nil
        ) {
            if viewModel.hasQuizAttempts {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    quizTiles

                    // The three most recent sittings, newest first — a caption line rather than a
                    // fourth tile, because three percentages in `sfTitleL` collide on a phone.
                    HStack(spacing: Spacing.s2) {
                        Text(viewModel.studyRecentLabel)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)

                        Text(viewModel.studyRecentValue)
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textPrimary)

                        Spacer(minLength: 0)
                    }
                }
            } else {
                Text(viewModel.quizzesEmptyTitle)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var quizTiles: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: Spacing.s2) {
                quizTakenTile
                quizAccuracyTile
                quizBestTile
            }
        } else {
            VStack(spacing: Spacing.s2) {
                HStack(spacing: Spacing.s2) {
                    quizTakenTile
                    quizAccuracyTile
                }

                quizBestTile
            }
        }
    }

    private var quizTakenTile: some View {
        tile(value: viewModel.studyTakenValue, label: viewModel.studyTakenLabel)
    }

    private var quizAccuracyTile: some View {
        tile(value: viewModel.studyAccuracyValue, label: viewModel.studyAccuracyLabel)
    }

    private var quizBestTile: some View {
        tile(value: viewModel.studyBestValue, label: viewModel.studyBestLabel)
    }

    /// Blue. A store count, so the note says what is being counted.
    private var summariesCard: some View {
        toolCard(
            title: viewModel.toolAISummariesLabel,
            symbolName: "doc.text",
            tint: ColorTokens.Tool.summaries,
            value: viewModel.summariesSavedValue ?? viewModel.noneYetTitle,
            note: viewModel.toolSummariesNote
        ) { EmptyView() }
    }

    /// Pink.
    private var companionCard: some View {
        toolCard(
            title: viewModel.toolCompanionLabel,
            symbolName: "bubble.left.and.text.bubble.right",
            tint: ColorTokens.Tool.companion,
            value: viewModel.companionQuestionsValue ?? viewModel.noneYetTitle,
            note: viewModel.toolCompanionNote
        ) { EmptyView() }
    }

    /// Green, and the full width beneath the grid: it is the library the six tools above are made from,
    /// so it gets its own row rather than sharing one with a tool.
    private func materialsCard(_ snapshot: ProgressSnapshot) -> some View {
        toolCard(
            title: viewModel.toolMaterialsLabel,
            symbolName: "folder",
            tint: ColorTokens.Tool.materials,
            value: viewModel.materialsHeldValue ?? viewModel.noneYetTitle,
            note: viewModel.toolMaterialsNote
        ) { EmptyView() }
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

/// The six destinations the dashboard's grid offers, in reading order.
///
/// A `CaseIterable` enum rather than six hard-coded tiles: the grid, each tile's glyph and its label
/// then come from ONE list, so a section cannot appear in the grid carrying another section's icon,
/// and the order is the declaration order rather than six separate placements.
///
/// It replaces the Plan / Study tools segmented picker, which offered two of the six and left the
/// other four stacked under them.
private enum ProgressSection: String, CaseIterable, Identifiable {
    case activity
    case subjects
    case studyTools
    case myWork
    case achievements
    case stars

    var id: String { rawValue }

    var title: String {
        switch self {
        case .activity:     L10n.progressGridActivity.string
        case .subjects:     L10n.progressGridSubjects.string
        // The one label the section already owned: "Study tools" names both the button and the
        // screen it opens, so it is reused rather than duplicated under a second key.
        case .studyTools:   L10n.progressTabStudyTools.string
        case .myWork:       L10n.progressGridMyWork.string
        case .achievements: L10n.progressOpenAchievements.string
        case .stars:        L10n.progressGridStars.string
        }
    }

    /// Decorative only: every tile is announced by its label, and the glyph is hidden from VoiceOver.
    var systemImage: String {
        switch self {
        case .activity:     "chart.bar.xaxis"
        case .subjects:     "book"
        case .studyTools:   "checklist"
        case .myWork:       "folder"
        case .achievements: "rosette"
        case .stars:        "star.fill"
        }
    }

    /// The chip behind the glyph. One hue per section, taken from the tool palette so a button and the
    /// card it leads to agree: Study tools wears the quiz coral here and its quiz card wears it too.
    /// Every one of these is a FILL that carries `onAccent`, never a text colour.
    var tint: Color {
        switch self {
        case .activity:     ColorTokens.Tool.summaries
        case .subjects:     ColorTokens.Tool.spacedRepetition
        case .studyTools:   ColorTokens.Tool.quizzes
        case .myWork:       ColorTokens.Tool.flashcards
        case .achievements: ColorTokens.Tool.materials
        case .stars:        ColorTokens.Tool.companion
        }
    }
}

// MARK: - Contribution kinds

/// The mark each kind of work wears in "My work".
///
/// The card's chip and the row's chip are the same symbol and the same `ColorTokens.Tool` hue, so
/// one kind cannot look like two different things on one screen — and a summary row matches the
/// Summaries card that filters for it.
///
/// A view-layer extension rather than a model one: an SF Symbol name and a SwiftUI `Color` are
/// presentation, and `Contribution` is model code that must not learn about either.
private extension Contribution.Kind {

    /// Decorative — the title beside it carries the meaning.
    var systemImage: String {
        switch self {
        case .summary:     "doc.text"
        case .deck:        "rectangle.on.rectangle"
        case .quizAttempt: "checklist"
        }
    }

    /// The chip's fill, from the palette the Study-tools cards already use: blue for summaries,
    /// purple for decks, coral for quiz attempts.
    var tint: Color {
        switch self {
        case .summary:     ColorTokens.Tool.summaries
        case .deck:        ColorTokens.Tool.flashcards
        case .quizAttempt: ColorTokens.Tool.quizzes
        }
    }
}

// MARK: - The split bar

/// A thin two-segment bar: two counts of one thing, drawn against each other.
///
/// Used by the Spaced-repetition card (overdue against due today) and the Active-recall card (recalled
/// against forgotten). A single `SFProgressBar` can only fill one share, and stacking two of them would
/// read as two facts rather than as the split of one workload.
///
/// DECORATIVE. The two numbers are already printed above it by the card, so the bar says nothing a
/// screen reader has not heard, and it is hidden rather than given a second copy of the sentence.
///
/// The segment widths are a proportion of the two counts, guarded so an empty pair cannot divide by
/// zero: with nothing to show, the second colour simply fills the bar and the card is showing two
/// zeroes above it anyway.
private struct ToolSplitBar: View {

    let firstCount: Int
    let secondCount: Int
    let firstTint: Color
    let secondTint: Color

    private var firstFraction: Double {
        let total = firstCount + secondCount
        guard total > 0 else { return 0 }
        return Double(firstCount) / Double(total)
    }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                Rectangle()
                    .fill(firstTint)
                    .frame(width: proxy.size.width * firstFraction)

                Rectangle()
                    .fill(secondTint)
            }
        }
        .frame(height: Spacing.s2)
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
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
            profile: MockProfileService(latency: .zero),
            coach: InMemoryCoachStore()
        )
    }
}