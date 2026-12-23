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

    /// Kept for the empty state's "Start your first session" link, which opens the plan
    /// (`StudyPlanView`) — the one screen where a session can be started.
    private let studyPlans: any StudyPlanStore

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService
    ) {
        self.studyPlans = studyPlans
        _viewModel = State(initialValue: ProgressDashboardViewModel(
            materials: materials,
            decks: decks,
            quizzes: quizzes,
            studyPlans: studyPlans,
            profile: profile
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
                emptyState
            }
        }
        .background(ColorTokens.surface)
        // The tab bar already names this screen ("Progress") — no large title. The bar is hidden
        // (this root has no toolbar actions), so the stat tiles are the first thing under the
        // fade; the name stays set for VoiceOver and for a pushed screen's back button.
        .sfRootScreenTitleHidden(viewModel.title)
        .task { await viewModel.load() }
        #if DEBUG
        // Seeding or clearing demo data re-runs the dashboard's own load (see DemoDataCenter).
        .onReceive(NotificationCenter.default.publisher(for: .studyForgeDemoDataChanged)) { _ in
            Task { await viewModel.load() }
        }
        #endif
    }

    // MARK: Dashboard

    private func dashboard(_ snapshot: ProgressSnapshot) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                statRow(snapshot)

                // Step 4: the weekly chart is hidden until there is a week to draw. A grid of
                // seven empty bars is a chart claiming the student did nothing, which is a claim
                // rather than a rendering of data.
                if snapshot.weeklyActivity.contains(where: { $0.minutes > 0 }) {
                    weeklyActivity(snapshot)
                }

                // G10's order, as drawn: what you have done this week, then where you stand per
                // subject. The goal bar, the radar (G11) and the weak-topic cards follow, because
                // they answer "what next?" — and a dashboard that opens with next steps buries the
                // half of the screen the frame puts first.
                subjects(snapshot)

                if snapshot.goalFraction != nil {
                    goalRings(snapshot)
                }

                topics(snapshot)
                weakTopics(snapshot)
            }
            // No large title now: the stat tiles are the screen's first element and start
            // `Layout.rootTopInset` below the status-bar fade (was the screen margin, under a
            // nav bar that is hidden).
            .padding(.horizontal, Layout.screenMargin)
            .padding(.top, Layout.rootTopInset)
            .padding(.bottom, Layout.screenMargin)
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

    /// G10's stat row, drawn by the SHARED component so it and B06 cannot drift.
    ///
    /// The three numbers and their three nouns are exactly the three B06 prints; the only thing
    /// this screen adds is the caption under Mastery ("18 of 24"), which `Stat.caption` exists for.
    /// Keeping a private copy here was how the same statistic would eventually end up at two sizes
    /// with two labels — the drift `SFStatRow` was extracted to prevent.
    private func statRow(_ snapshot: ProgressSnapshot) -> some View {
        SFStatRow(stats: [
            .init(
                id: "mastery",
                value: viewModel.masteryValue(snapshot.masteryPercent),
                label: viewModel.masteryLabel,
                caption: viewModel.cardsValue(snapshot.cardsMastered, snapshot.cardsTotal),
                systemImage: "chart.line.uptrend.xyaxis"
            ),
            .init(
                id: "streak",
                value: viewModel.streakValue(snapshot.streakDays),
                label: viewModel.streakLabel,
                systemImage: "flame.fill",
                // The SAME warm ember as the flame in the Home streak strip — one flame, one colour.
                // `accentText` is the text-safe ember (the fill `accent` fails contrast at this size).
                tint: ColorTokens.accentText
            ),
            .init(
                id: "week",
                value: viewModel.hoursValue(viewModel.hours(fromMinutes: snapshot.minutesThisWeek)),
                label: viewModel.hoursLabel,
                systemImage: "clock.fill"
            ),
        ])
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
        .sfElevation(.raised)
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

    /// Step 4: weekly-goal progress as a RING, not a bar. The ring is the same control the Home
    /// hero uses, so "how much of the goal is done" reads the same on both screens.
    private func goalRings(_ snapshot: ProgressSnapshot) -> some View {
        HStack(alignment: .center, spacing: Spacing.s4) {
            SFRing(
                progress: snapshot.goalFraction ?? 0,
                size: 64,
                lineWidth: 7,
                label: viewModel.goalHeading
            )

            VStack(alignment: .leading, spacing: Spacing.s1) {
                heading(viewModel.goalHeading, systemImage: "target")
                Text(viewModel.goalCaption(snapshot))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .sfElevation(.raised)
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
        .sfElevation(.raised)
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
                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        HStack {
                            Text(subject.subject)
                                .font(.sfCallout)
                                .foregroundStyle(ColorTokens.textPrimary)
                            Spacer(minLength: Spacing.s2)
                            Text(viewModel.masteryValue(subject.percent))
                                .font(.sfFootnote)
                                .foregroundStyle(ColorTokens.textSecondary)
                        }
                        SFProgressBar(
                            value: subject.fraction,
                            label: subject.subject,
                            tint: ColorTokens.Subject.color(for: subject.subject)
                        )
                    }
                    // Label and value read together with the bar, not as three separate stops.
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Empty

    /// Step 4: the empty Progress screen is ONE designed card with a primary action, not four
    /// text-only placeholders. "Start your first session" is the action that makes the numbers
    /// appear; it opens the study plan.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(width: Spacing.s12, height: Spacing.s12)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.l, style: .continuous))
                    .accessibilityHidden(true)

                Text(viewModel.emptyTitle)
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.textPrimary)

                Text(viewModel.emptyBody)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            NavigationLink {
                StudyPlanView(store: studyPlans)
            } label: {
                Label(L10n.progressEmptyStart.string, systemImage: "play.fill")
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.onPrimaryContainer)
                    .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                    .padding(.vertical, Spacing.s2)
                    .background(ColorTokens.primaryContainer, in: .rect(cornerRadius: Radius.m, style: .continuous))
            }
            .buttonStyle(.sfPress)
        }
        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
        .padding(Layout.screenMargin)
        .sfElevation(.card, radius: Radius.l)
        .padding(Layout.screenMargin)
        .padding(.top, Layout.rootTopInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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