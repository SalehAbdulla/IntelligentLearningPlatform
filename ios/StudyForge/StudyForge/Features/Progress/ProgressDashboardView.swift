//
//  ProgressDashboardView.swift
//  StudyForge
//
//  G10 + G11, `69_Progress_Dashboard_{M3}` and `70_Progress_WeaknessRadar_{M3}` (docs/03 §G, P0).
//  The stat row, weekly bars, subject list, goal bar, topic radar and weakness cards.
//

import SwiftUI
// `NotificationCenter.publisher(for:)` is Combine's, not SwiftUI's. Imported explicitly rather than
// relying on SwiftUI's re-export, which is not part of SwiftUI's documented surface.
import Combine

// Accessibility: each stat tile, weekly bar and weakness row is a single element, and the goal, subject
// and topic rows combine their label with the value or the bar, so the dashboard reads as statements.

struct ProgressDashboardView: View {

    @State private var viewModel: ProgressDashboardViewModel

    /// Used only to re-read on foreground. See the note on `.onChange` below.
    @Environment(\.scenePhase) private var scenePhase

    /// Whether the export sheet (G13) is open.
    ///
    /// G13 WAS UNREACHABLE, and that is a defect rather than a decision (corrected 4 December 2026).
    /// `ProgressExportView` was complete — builder, A4 layout, PDF renderer, share sheet, retry — and
    /// nothing in the app presented it, so the only way to see the report was a SwiftUI preview. Its
    /// header said "not mounted yet … until then the sheet is not reachable", which was honest but left
    /// a finished feature unable to be used or demonstrated. It is now mounted, with labels built in
    /// `exportLabels` from existing catalogue keys; four of them are the intended owner keys and swap in
    /// one line each when that patch lands.
    @State private var isExporting = false

    /// F07's production consumer for "Make quiz" (G11).
    ///
    /// Built from the store this screen already owns, so it needs no container and no second dependency.
    /// Holding it in `@State` is what keeps one resolve per sheet: the presenter's own duplicate rules do the
    /// rest, and they are tested without SwiftUI.
    @State private var makeQuiz: ProgressMakeQuizPresenter

    /// Kept because F05's sheet needs the two stores again, and because the AI router is the ONE dependency
    /// F07 cannot supply for itself — it belongs to the container.
    private let materials: any MaterialStore
    private let quizzes: any QuizStore
    private let ai: AIRouter?

    /// The visible label on a subject's "Add to plan" control. Empty ⇒ the control is not drawn.
    private let addToPlanTitle: String

    /// The visible label on a weak topic's "Make quiz" control. Empty ⇒ the control is not drawn.
    private let makeQuizTitle: String

    /// F06's entry point, supplied by the composition. `nil` ⇒ "Add to plan" resolves but cannot navigate,
    /// which is the state that must be visible rather than hidden: see `ProgressSubjectDetailView`'s gating.
    private let onAddToPlan: ((AddToPlanIntent) -> Void)?

    /// The section heading above the badge grid. Empty ⇒ the grid draws without one.
    private let achievementsTitle: String

    /// Shown when the grid has no rule to draw. Empty ⇒ the glyph alone. Owner key `progress.achievements.empty`.
    private let achievementsEmptyTitle: String

    init(
        materials: any MaterialStore,
        decks: any DeckStore,
        quizzes: any QuizStore,
        studyPlans: any StudyPlanStore,
        profile: any ProfileService,
        // ── F07 G11 / G12 wiring, all defaulted ──────────────────────────
        // Every default keeps this initialiser source-compatible, so `SignedInShellView` and the preview
        // below compile untouched. They are NOT the wiring: a default leaves the two controls off the
        // screen, and passing them is the composition's one-line job (see the F07 handover's owner patch).
        ai: AIRouter? = nil,
        addToPlanTitle: String = "",
        makeQuizTitle: String = "",
        onAddToPlan: ((AddToPlanIntent) -> Void)? = nil,
        achievementsTitle: String = "",
        achievementsEmptyTitle: String = "",
        // G12 durability: the store a badge is written to, and who it belongs to. Both defaulted so
        // every existing call site and preview compiles unchanged; passing them is the composition's
        // job and is what turns "evaluated" into "earned".
        achievementStore: (any AchievementStore)? = nil,
        userID: String? = nil
    ) {
        _viewModel = State(initialValue: ProgressDashboardViewModel(
            materials: materials,
            decks: decks,
            quizzes: quizzes,
            studyPlans: studyPlans,
            profile: profile,
            achievementStore: achievementStore,
            userID: userID
        ))
        _makeQuiz = State(initialValue: ProgressMakeQuizPresenter(materials: materials))
        self.materials = materials
        self.quizzes = quizzes
        self.ai = ai
        self.addToPlanTitle = addToPlanTitle
        self.makeQuizTitle = makeQuizTitle
        self.onAddToPlan = onAddToPlan
        self.achievementsTitle = achievementsTitle
        self.achievementsEmptyTitle = achievementsEmptyTitle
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
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                // G13's entry point. A symbol rather than a word, because the design's Export label has
                // no catalogue key; the accessibility label names the destination, so the control is
                // announced rather than read as an unlabelled glyph.
                Button {
                    isExporting = true
                } label: {
                    Label(viewModel.exportTitle, systemImage: "square.and.arrow.up")
                }
                .accessibilityLabel(viewModel.exportTitle)
            }
        }
        .sheet(isPresented: $isExporting) {
            // Presented only with a loaded snapshot: the document is built from it, so there is no
            // "empty report" state to design around.
            if viewModel.snapshot != nil {
                ProgressExportView(viewModel: viewModel, labels: viewModel.exportLabels)
            }
        }
        // F05's generator, seeded with the material `WeaknessQuizPlanner` chose. Presented as a sheet on the
        // route the presenter holds, so exactly one generator can exist: `ProgressMakeQuizPresenter` opens at
        // most one route and only its `dismiss()` clears it. Without `ai` there is nothing to build the
        // generator from, and the control that opens it is not drawn either — the two are gated together so
        // a drawn button can never fail at the tap.
        .sheet(
            isPresented: Binding(
                get: { makeQuiz.route != nil },
                set: { shown in if !shown { makeQuiz.dismiss() } }
            )
        ) {
            if let route = makeQuiz.route, let ai {
                ProgressMakeQuizSheet(
                    route: route,
                    materialStore: materials,
                    quizStore: quizzes,
                    router: ai
                )
            }
        }
        .task { await viewModel.reload() }
        // The dashboard used to load once and never again, so completing a session in the planner and
        // returning here showed stale numbers. `.task` re-runs on re-entry; this adds the explicit
        // gesture the student expects on a screen full of numbers.
        .refreshable { await viewModel.reload() }
        // `.task` and `.refreshable` are not an event bus. If a session is completed while this screen
        // is still mounted — in a split view, or through a sheet — neither fires, so the numbers on
        // screen stay behind the store. Re-reading when the app returns to the foreground costs one
        // store pass and closes the commonest case. A write made while Progress is *visible* still
        // needs an explicit notification from F06's store; that is recorded as an open gap, not
        // papered over here.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            viewModel.scheduleReload()
        }
        // The write happens in F06; the read happens here. The comparison lives in the view model,
        // because "which store is mine" is the same question the F06 screen asks and the answer has to
        // resolve THROUGH the decorator `AppContainer` installs — comparing against the object this
        // screen holds is false for every production write. One predicate, both screens.
        .onReceive(
            NotificationCenter.default.publisher(for: .studyPlanStoreDidChange)
                .receive(on: RunLoop.main)
        ) { note in
            viewModel.handleStoreChange(note)
        }
    }

    // MARK: Dashboard

    /// Space reserved below the scroll content for the shell's floating tab bar: 68 pt
    /// (`Spacing.s12 + Spacing.s5`), the same clearance budget `PaywallView` and `StudyPlanView` use.
    ///
    /// Without it the LAST Achievements row sat under the glass, because `SignedInShellView` draws
    /// `SFTabBar` as a bottom safe-area inset and the bar floats OVER content rather than shrinking it.
    /// A CLEARANCE BUDGET, not a measurement — `DesignSystem` carries no tab-bar height constant, so
    /// the value is documented at each use and needs visual confirmation on device.
    private static let tabBarClearance = Spacing.s12 + Spacing.s5

    private func dashboard(_ snapshot: ProgressSnapshot) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                statRow(snapshot)
                // Placed with the headline figures, not at the bottom: these three ARE headline
                // figures, and F06's week view is one tap away, so they must agree at a glance.
                sessionAdherence(snapshot)
                weeklyActivity(snapshot)

                // Twelve weeks, not seven days: the bars describe this week, the heatmap describes the
                // habit. The caption says which window the cells cover, so a student does not have to
                // count squares to find out.
                if !snapshot.history.isEmpty {
                    Text(viewModel.heatmapCaption)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                    ProgressStreakHeatmap(history: snapshot.history)
                        .accessibilityElement(children: .contain)
                }

                if snapshot.goalFraction != nil {
                    goalBar(snapshot)
                }

                topics(snapshot)
                weakTopics(snapshot)
                subjects(snapshot)
                // G12 — MOUNTED (4 December 2026). The grid was built, tested and reachable from nowhere;
                // `AchievementCatalogue.approved` now supplies the six approved rules, so there is a real
                // set of badges to draw and no longer a reason to keep the screen orphaned. It draws after
                // the subjects because a badge is the reward for the work those rows describe.
                achievements()
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        // CLEARANCE FOR THE SHELL'S FLOATING TAB BAR, applied to the SCROLL CONTENT so it scrolls with
        // the list instead of padding the frame twice — the same construction `StudyPlanView` uses.
        .contentMargins(.bottom, Self.tabBarClearance, for: .scrollContent)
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
                value: viewModel.masteryValue(for: snapshot),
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
                value: viewModel.hoursValue(viewModel.hours(fromMinutes: snapshot.minutesThisWeek)),
                label: viewModel.hoursLabel,
                caption: nil,
                systemImage: "clock.fill"
            )
        }
    }

    /// F06's sessions, counted by outcome — the same numbers the week view draws, because both sides
    /// call `StudySession.derivedStatus(at:)`. `nil` adherence (an unreadable plan) prints the
    /// catalogue's unavailable label on all three rows rather than three confident zeroes.
    private func sessionAdherence(_ snapshot: ProgressSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            heading(viewModel.sessionsHeading, systemImage: "calendar.badge.checkmark")

            adherenceRow(viewModel.completedTitle, viewModel.completedValue(snapshot.adherence))
            adherenceRow(viewModel.missedTitle, viewModel.missedValue(snapshot.adherence))
            adherenceRow(viewModel.skippedTitle, viewModel.skippedValue(snapshot.adherence))
        }
    }

    private func adherenceRow(_ label: String, _ value: String) -> some View {
        HStack(spacing: Spacing.s2) {
            Text(label)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .accessibilityElement(children: .combine)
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
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s4)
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

    /// Whether F07 can actually open F05's generator.
    ///
    /// Both conditions, together, on purpose. The button needs a label (there is no catalogue key yet, so the
    /// owner supplies one) AND a router to build the generator from. Gating on one alone would draw a control
    /// that fails at the tap, which is precisely the "dead button" this screen was criticised for.
    private var canMakeQuiz: Bool { ai != nil && !makeQuizTitle.isEmpty }

    private func weakTopicRow(_ topic: TopicMastery) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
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
            // The row's own statement stays one element; the control below is deliberately outside it so
            // VoiceOver reaches "Make quiz" as a button rather than as part of a sentence.
            .accessibilityElement(children: .combine)

            if canMakeQuiz {
                // G11 — the tap this whole feature exists for. The topic and its mastery are known HERE,
                // which is why the control lives on this row and not on the subject rows: `TopicMastery`
                // carries the weak topic, and `SubjectProgress` does not.
                Button {
                    requestMakeQuiz(topic: topic.topic, subject: nil, mastery: topic.mastery)
                } label: {
                    Label(makeQuizTitle, systemImage: "checklist")
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .buttonStyle(.bordered)
                .accessibilityHint(Text(verbatim: topic.topic))
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.warning.opacity(0.10), in: .rect(cornerRadius: Radius.m))
    }

    // MARK: G11 actions

    /// Hands the tap to the presenter, which reads the library, resolves and presents.
    private func requestMakeQuiz(topic: String, subject: String?, mastery: Double) {
        Task { await makeQuiz.requestQuiz(topic: topic, subject: subject, mastery: mastery) }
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
                    NavigationLink {
                        ProgressSubjectDetailView(
                            subject: subject,
                            // G11 "Add to plan". The DETAIL screen knows one subject and must not decide
                            // whether it is real, so the resolution runs HERE, where the whole snapshot is in
                            // scope, and only a `.ready` intent reaches F06.
                            onAddToPlan: { label in
                                guard let forward = onAddToPlan else { return }
                                ProgressWeakSpotActions.addToPlan(
                                    subject: label,
                                    knownSubjects: snapshot.subjects.map(\.subject),
                                    forward: forward
                                )
                            },
                            // The subject's own label is the search term: this screen has no weak TOPIC, so
                            // a quiz from here is "a quiz on this subject", not on one of its topics. Said
                            // plainly rather than implied — the topic-level control lives on the radar rows.
                            onMakeQuiz: { detail in
                                requestMakeQuiz(
                                    topic: detail.subject,
                                    subject: detail.subject,
                                    mastery: detail.fraction
                                )
                            },
                            makeQuizTitle: canMakeQuiz ? makeQuizTitle : "",
                            addToPlanTitle: onAddToPlan == nil ? "" : addToPlanTitle
                        )
                    } label: {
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
                    }
                    // A plain style keeps the row looking like a row; the chevron is the only hint that
                    // it opens G10a, which is what the screen inventory asks for.
                    .buttonStyle(.plain)
                    // Label and value read together with the bar, not as three separate stops.
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Achievements (G12)

    /// The badge grid, mounted.
    ///
    /// `viewModel.achievements` is already six rows: `ProgressDashboardViewModel.achievementRules` defaults to
    /// `AchievementCatalogue.approved`, which is the activation recorded on 4 December 2026. The view is drawn
    /// even when it renders no badge — its own empty state is an honest "nothing earned yet" rather than a
    /// blank rectangle — and the heading is gated on the caller's label, which the composition now supplies
    /// from `progress.achievements.title`.
    private func achievements() -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            if !achievementsTitle.isEmpty {
                heading(achievementsTitle, systemImage: "rosette")
            }
            ProgressAchievementsView(states: viewModel.achievements, emptyTitle: achievementsEmptyTitle)

            // A badge that could not be WRITTEN is not presented as durable. The grid above draws the
            // live evaluation, which is true; this line says the save failed, in the catalogue's words.
            if let notice = viewModel.achievementSaveNotice {
                Text(notice)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.emptyTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(viewModel.emptyBody)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        // FILL THE SCREEN, THEN PAINT IT. `body` sets `.background(ColorTokens.surface)` — the app's
        // Navy — on the whole `Group`, but a background only covers the bounds of what it is attached
        // to: this stack was content-height, so everything below the two lines fell through to the
        // window's default, which is black in dark mode. The loading branch above already fills; this
        // is the branch that did not. `alignment: .topLeading` keeps the copy where it was.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Layout.screenMargin)
        .accessibilityElement(children: .combine)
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