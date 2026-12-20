//
//  StudySessionDetailView.swift
//  StudyForge
//
//  G08 — `67_StudyPlan_Session_Detail_{M3}` (docs/03 §G, P0). The session detail sheet: subject,
//  duration, schedule and status, with Start now / Mark done / Reschedule / Skip.
//
//  WHY IT READS THE SESSION BY ID
//  ------------------------------
//  An action on the sheet rewrites the plan, and the sheet must show what was stored rather than a
//  stale copy taken when it opened. So it is handed an id and asks the view model for the session,
//  exactly as the collection detail does for its collection.
//
//  WHY "TOPIC" AND "LINKED MATERIAL" ARE NOT SHOWN
//  -----------------------------------------------
//  The design's sheet lists them, but the deterministic scheduler works at SUBJECT level and
//  assigns neither — inventing a topic here would put the sheet ahead of the plan it describes.
//  They arrive with a material-aware planner; the rows below are everything the plan actually
//  knows.
//

import SwiftUI

// Accessibility: the header reads as one element naming the subject, the day and the time, and the
// in-progress chip joins that announcement rather than trailing it as a separate fragment.

struct StudySessionDetailView: View {

    private let viewModel: StudyPlanViewModel
    private let sessionId: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The countdown ring's diameter, scaled by the student's text size so the clock inside it never
    /// has to shrink into a fixed circle at an accessibility size. 104 pt at the default setting.
    @ScaledMetric(relativeTo: .largeTitle) private var countdownRingSize: CGFloat = 104

    init(viewModel: StudyPlanViewModel, sessionId: String) {
        self.viewModel = viewModel
        self.sessionId = sessionId
    }

    private var session: StudySession? { viewModel.session(id: sessionId) }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let session {
                    content(session)
                        .padding(Layout.screenMargin)
                        .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                }
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.sessionDetailTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.commonClose.string) { dismiss() }
                }
            }
        }
    }

    private func content(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(session.subject)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let badge = viewModel.badgeTitle(for: session) {
                    Text(badge)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.primary)
                        .padding(.horizontal, Spacing.s2)
                        .padding(.vertical, Spacing.s1)
                        .background(ColorTokens.primaryContainer, in: .capsule)
                }
            }
            // Subject, day and time in one announcement, so the sheet opens with the session itself
            // rather than three disconnected fragments. The rows below carry the finer detail.
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                viewModel.badgeTitle(for: session)
                    .map { "\(session.subject), \($0), \(scheduleText(session))" }
                    ?? "\(session.subject), \(scheduleText(session))"
            )

            // Boards 15 and 16 — the live ring, only while the session is under way. The function
            // returns nil for every other state, so this never draws an empty ring.
            if session.isInProgress {
                countdown(session)
            }

            VStack(alignment: .leading, spacing: Spacing.s3) {
                ForEach(viewModel.detailRows(for: session)) { row in
                    SFDetailRow(row: row)
                }
            }

            actions(session)
        }
    }

    /// Boards 15 and 16 — the live ring for a session under way.
    ///
    /// WHY `TimelineView` AND NOT A TIMER
    /// ----------------------------------
    /// The figure is a pure function of the session and an instant, so there is nothing to keep in
    /// memory and nothing to fire in the background: the timeline re-evaluates once a second WHILE THE
    /// SHEET IS ON SCREEN and stops when it is not. No `Timer`, nothing to cancel, and no drift —
    /// every tick recomputes from the stored timestamps rather than counting down a local variable.
    ///
    /// Only this block is wrapped, so the rest of the sheet does not redraw every second.
    private func countdown(_ session: StudySession) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            if let countdown = viewModel.countdown(for: session, at: context.date) {
                countdownRing(countdown)
            }
        }
    }

    private func countdownRing(_ countdown: StudyPlanViewModel.SessionCountdown) -> some View {
        VStack(spacing: Spacing.s2) {
            ZStack {
                Circle()
                    .stroke(ColorTokens.outline, lineWidth: 6)

                Circle()
                    .trim(from: 0, to: ringFraction(countdown))
                    .stroke(ringColor(countdown), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    // One small step per second, so the ring follows the clock instead of spinning.
                    // Reduce Motion gets NO animation: a per-second spring is exactly the motion that
                    // setting exists to remove, and `Motion.respecting` would soften rather than
                    // remove it (the same `reduceMotion ? nil : …` rule `GroupChatView` uses).
                    .animation(reduceMotion ? nil : Motion.quick, value: countdown.remainingSeconds)

                Text(countdown.clockText)
                    // A real text style, so the clock scales with Dynamic Type; the ring grows with it
                    // (`@ScaledMetric`), and `minimumScaleFactor` is the last resort before clipping.
                    .font(.sfDisplayL)
                    .monospacedDigit()
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(Spacing.s4)
            }
            .frame(width: countdownRingSize, height: countdownRingSize)

            Text(viewModel.countdownCaption(countdown))
                .font(.sfFootnote)
                .foregroundStyle(captionColor(countdown))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        // ONE element for the whole ring, and it speaks MINUTES — see `countdownAccessibilityLabel`.
        // The caption is deliberately not announced as well: VoiceOver would read the same fact twice.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.countdownAccessibilityLabel(countdown))
    }

    /// The ring's trim: the remaining fraction, EXCEPT at time-up, where a full ring reads as
    /// "closed" and an empty one would read as "nothing left to look at".
    private func ringFraction(_ countdown: StudyPlanViewModel.SessionCountdown) -> Double {
        countdown.phase == .timeUp ? 1 : countdown.fraction
    }

    /// Running = the app's primary; the final minute = amber; time up = red.
    private func ringColor(_ countdown: StudyPlanViewModel.SessionCountdown) -> Color {
        switch countdown.phase {
        case .running: ColorTokens.primary
        case .finalMinute: ColorTokens.warning
        case .timeUp: ColorTokens.error
        }
    }

    /// The caption's colour. Amber uses `warningText`, not `warning`: the fill token fails AA as
    /// text, which is why the design system ships the pair.
    private func captionColor(_ countdown: StudyPlanViewModel.SessionCountdown) -> Color {
        switch countdown.phase {
        case .running: ColorTokens.textSecondary
        case .finalMinute: ColorTokens.warningText
        case .timeUp: ColorTokens.error
        }
    }

    private func actions(_ session: StudySession) -> some View {
        let actions = viewModel.sessionActions(for: session)
        // ONE primary action at a time. A started session used to keep offering "Start now" beside
        // its own "In progress" badge, which invited the student to start something already
        // running; it now offers the only action left — finishing it. A MISSED session has no
        // primary action at all: the window it named has closed, so the honest choices are to move
        // it (Reschedule) or to let it go (Skip), and those are the two secondary actions below.
        return VStack(alignment: .leading, spacing: Spacing.s4) {
            if actions.canFinish {
                SFPrimaryButton(title: viewModel.finishSessionTitle) {
                    Task { await viewModel.finish(session) }
                }
            } else if actions.canStart {
                SFPrimaryButton(title: viewModel.startNowTitle) {
                    Task { await viewModel.start(session) }
                }
            }

            // Mark done and Skip are finish-line actions, so they close the sheet; Reschedule moves
            // the session out from under the student, so it closes too. Start now and Finish session
            // deliberately do NOT close: the sheet stays open so the started/finished time, the
            // elapsed minutes and the actual length are visible on the rows above — which is the
            // whole reason the finish time is recorded.
            HStack(spacing: Spacing.s5) {
                if actions.canMarkDone {
                    actionButton(viewModel.markDoneTitle) {
                        Task { await viewModel.markDone(session) }
                        dismiss()
                    }
                }
                if actions.canReschedule {
                    actionButton(viewModel.rescheduleTitle) {
                        Task { await viewModel.reschedule(session) }
                        dismiss()
                    }
                }
                if actions.canSkip {
                    actionButton(viewModel.skipTitle, isDestructive: true) {
                        Task { await viewModel.skip(session) }
                        dismiss()
                    }
                }
            }
        }
    }

    private func actionButton(
        _ title: String,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.sfBodyEmph)
                .foregroundStyle(isDestructive ? ColorTokens.error : ColorTokens.primary)
                .frame(minHeight: Layout.minTouchTarget)
        }
    }

    /// The session's day and time as one string, for the header's accessibility label.
    private func scheduleText(_ session: StudySession) -> String {
        session.scheduledAt.formatted(date: .abbreviated, time: .shortened)
    }
}

// MARK: - Previews

#Preview("G08 Session detail") {
    let viewModel = StudyPlanViewModel(store: InMemoryStudyPlanStore(seededWith: [
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: [
                StudySession(
                    id: "s1",
                    subject: "Databases — normalisation",
                    estimatedMinutes: 45,
                    scheduledAt: .now
                ),
            ]
        ),
    ]))
    return StudySessionDetailView(viewModel: viewModel, sessionId: "s1")
        .task { await viewModel.load() }
}