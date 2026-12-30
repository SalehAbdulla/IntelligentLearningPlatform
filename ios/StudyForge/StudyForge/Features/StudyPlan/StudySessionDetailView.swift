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

    /// Flips once when the celebration appears, so the haptic fires for that moment and not for a
    /// redraw. Reset with the view, which is what the sheet does on every open.
    @State private var celebrated = false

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
        // Whatever closes the sheet — "Back to my plan", the Close button, or Mark done's own
        // dismissal — ends the celebration. Reopening a finished session must not replay it.
        .onDisappear { viewModel.dismissCelebration() }
        // Opening a session is a chance to record it: if its window has passed and the student's own
        // activity covered it, the sheet should already show Done when it appears. One pass, no timer.
        .task { await viewModel.reconcileActivity() }
    }

    @ViewBuilder
    private func content(_ session: StudySession) -> some View {
        // Board 17 takes the whole sheet: a celebration with one way out is the point of it.
        if case .celebration(let creditedText, let minutesText)? = viewModel.outcome(for: session) {
            celebration(creditedText: creditedText, minutesText: minutesText)
        } else {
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

                    // Provenance, not a celebration: this finish came from study activity inside the
                    // session's window, and the student deserves to know the app decided it. The view
                    // model decides WHETHER it still applies (a finish, not a stale flag).
                    if viewModel.showsRecordedAutomatically(for: session) {
                        Text(viewModel.recordedAutomaticallyTitle)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .padding(.horizontal, Spacing.s2)
                            .padding(.vertical, Spacing.s1)
                            .background(ColorTokens.surfaceVariant, in: .capsule)
                    }
                }
                // Subject, day and time in one announcement, so the sheet opens with the session
                // itself rather than three disconnected fragments. The rows below carry the detail.
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    [
                        session.subject,
                        viewModel.badgeTitle(for: session),
                        viewModel.showsRecordedAutomatically(for: session)
                            ? viewModel.recordedAutomaticallyTitle
                            : nil,
                        scheduleText(session),
                    ]
                    .compactMap { $0 }
                    .joined(separator: ", ")
                )

                // Board 18 — the missed explanation, directly under the header where the student is
                // already looking, and carrying that state's only two decisions.
                if viewModel.outcome(for: session) == .missed {
                    missed(session)
                }

                // Boards 15 and 16 — the live ring, only while the session is under way. The function
                // returns nil for every other state, so this never draws an empty ring.
                if session.isInProgress {
                    countdown(session)

                    // Board 15's provenance note: the ring is a convenience, not the record. Shown
                    // only here, because telling a student who has not started that we watch their
                    // activity would describe a session that is not happening.
                    Text(viewModel.sessionActivityNote)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(Spacing.s3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
                }

                VStack(alignment: .leading, spacing: Spacing.s3) {
                    ForEach(viewModel.detailRows(for: session)) { row in
                        SFDetailRow(row: row)
                    }
                }

                // Board 15 — the reminders this session actually gets, from the SAME rules the
                // reconciler applies. Empty (and therefore not drawn at all) for a finished or
                // skipped session, or when every moment has passed: the sheet never promises a
                // banner that will not arrive.
                let reminders = viewModel.reminderRows(for: session)
                if !reminders.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.s3) {
                        Text(viewModel.remindersHeading)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .accessibilityAddTraits(.isHeader)

                        ForEach(reminders) { row in
                            SFDetailRow(row: row)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                actions(session)
            }
        }
    }

    // MARK: Board 17 — finished

    /// The celebration a finish earns, drawn in the sheet the student finished in.
    ///
    /// Confetti is DECORATION and is announced to nobody: the glyph and the falling pieces are
    /// hidden from accessibility, and the things that carry meaning — the title, what the finish
    /// added to Progress and (when there is one) the measured minutes — are ordinary text at real
    /// Dynamic Type sizes.
    private func celebration(creditedText: String, minutesText: String?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s6) {
            ZStack {
                if reduceMotion {
                    // Reduce Motion: no falling pieces. The same confetti, held still, so the moment
                    // still looks like the board rather than like a missing animation.
                    StillConfetti()
                } else {
                    FallingConfetti()
                }

                Image(systemName: "checkmark.circle.fill")
                    .font(.sfDisplayL)
                    .foregroundStyle(ColorTokens.successText)
                    .padding(.top, Spacing.s6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 190)
            .clipped()
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s2) {
                Text(viewModel.completeTitle)
                    .font(.sfTitleL)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)

                // ALWAYS first, and always present: whatever else is or is not measured, the finish
                // added a figure to Progress — the minutes actually studied, capped at what the plan
                // granted, or the plan's own length when nothing was measured. One sentence, so it
                // reads as a statement rather than as a labelled figure that could be mistaken for a
                // measurement.
                Text(viewModel.addedToProgressText(creditedText))
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                // No measurement, no line: a session marked done without a start has no length to
                // report, and printing the estimate would pass a plan off as a fact. The figure is a
                // label with the duration as its VALUE — the same `SFDetailRow` shape the sheet's
                // detail rows use, so the celebration reads as part of the sheet rather than as a
                // sentence invented for it.
                if let minutesText {
                    SFDetailRow(row: DetailRow(
                        id: "studied",
                        label: viewModel.timeStudiedLabel,
                        value: minutesText
                    ))
                }
            }

            SFPrimaryButton(title: viewModel.backToPlanTitle) {
                viewModel.dismissCelebration()
                dismiss()
            }
        }
        // One haptic, once, through the app's one feedback call — the same `.sensoryFeedback` form
        // `SummaryResultView` uses. The trigger flips on appear, so it fires for this celebration and
        // not for a redraw.
        .sensoryFeedback(.success, trigger: celebrated) { _, fired in fired }
        .onAppear { celebrated = true }
    }

    // MARK: Board 18 — missed

    /// What a missed session says, and the only two decisions it offers: move it to tomorrow (the
    /// existing Reschedule flow), or let it go (the existing Skip).
    private func missed(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            // A missed time, said with a clock. Decorative: the title carries the meaning.
            Image(systemName: "clock.badge.exclamationmark")
                .font(.sfDisplayL)
                .foregroundStyle(ColorTokens.warningText)
                .accessibilityHidden(true)

            Text(viewModel.missedSessionTitle)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(viewModel.missedSessionBody(for: session))
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: Spacing.s3) {
                SFPrimaryButton(title: viewModel.tryAgainTitle) {
                    // `tryAgain`, not `reschedule`: the session moves to the next occurrence of its own
                    // slot, so a session missed days ago lands in the FUTURE instead of three days ago.
                    Task { await viewModel.tryAgain(session) }
                    dismiss()
                }
                actionButton(viewModel.skipThisSessionTitle, isDestructive: true) {
                    Task { await viewModel.skip(session) }
                    dismiss()
                }
            }
            .padding(.top, Spacing.s2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        // A container, not one statement: the title, the line and the two buttons stay separately
        // reachable.
        .accessibilityElement(children: .contain)
    }

    /// Boards 15 and 16 — the live ring for a session under way, and the final-minute card that
    /// sits under it.
    ///
    /// WHY `TimelineView` AND NOT A TIMER
    /// ----------------------------------
    /// The figure is a pure function of the session and an instant, so there is nothing to keep in
    /// memory and nothing to fire in the background: the timeline re-evaluates once a second WHILE THE
    /// SHEET IS ON SCREEN and stops when it is not. No `Timer`, nothing to cancel, and no drift —
    /// every tick recomputes from the stored timestamps rather than counting down a local variable.
    ///
    /// The card is inside THIS timeline for the same reason the ring is: it appears and disappears
    /// with the phase, and the phase changes while the sheet is open. One tick drives both, so the
    /// ring can say "1 minute left" and the card can arrive in the same frame rather than a second
    /// apart.
    ///
    /// Only this block is wrapped, so the rest of the sheet does not redraw every second.
    private func countdown(_ session: StudySession) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .center, spacing: Spacing.s4) {
                if let countdown = viewModel.countdown(for: session, at: context.date) {
                    countdownRing(countdown)
                }

                if viewModel.showsFinalMinuteNotice(for: session, at: context.date) {
                    finalMinuteNotice(session)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// What happens if the student does NOTHING, said in the last minute — while there is still time
    /// to act on it. The window closes, the app looks for study activity inside it, and a session
    /// with none stays open rather than being decided for the student.
    ///
    /// "Keep going" is deliberately secondary and deliberately inert: it closes the sheet and
    /// nothing else. Finish session and the Reschedule / Skip buttons below are untouched — this
    /// card adds no new way to change the session, which is why the button does not call the view
    /// model.
    private func finalMinuteNotice(_ session: StudySession) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(viewModel.finalMinuteTitle)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(viewModel.finalMinuteBody(for: session))
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            actionButton(viewModel.keepGoingTitle) { dismiss() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        // A container, not one statement: the heading, the explanation and the button stay
        // separately reachable, the same shape board 18's missed card uses.
        .accessibilityElement(children: .contain)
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
        let outcome = viewModel.outcome(for: session)
        // ONE primary action at a time. A started session used to keep offering "Start now" beside
        // its own "In progress" badge, which invited the student to start something already
        // running; it now offers the only action left — finishing it. A MISSED session has no
        // primary action at all: the window it named has closed, so the honest choices are to move
        // it (Reschedule) or to let it go (Skip).
        //
        // While the session runs, "Finish session" is the ONE finish on offer: the view model turns
        // `canMarkDone` off for a started session, so the pair of look-alike finishes is gone and
        // the record keeps the length the student actually studied.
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

            // Skip and Reschedule move the session out from under the student, so they close the
            // sheet. Mark done deliberately does NOT: the finish raises board 17, and the
            // celebration is what closes the sheet. Start now and Finish session stay open for a
            // related reason — the started/finished time, the elapsed minutes and the actual length
            // have to be visible on the rows above, which is the whole reason the time is recorded.
            //
            // A missed session is the exception: board 18's card above already carries its two
            // decisions ("Try again", "Skip this session"), and the same pair here would be the same
            // choice twice. The RULE is unchanged — `sessionActions` still allows exactly those two.
            if outcome != .missed {
                HStack(spacing: Spacing.s3) {
                    if actions.canMarkDone {
                        actionButton(viewModel.markDoneTitle) {
                            Task { await viewModel.markDone(session) }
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
    }

    /// A SECONDARY action: an outlined button rather than a line of coloured text.
    ///
    /// The shape is the design system's own secondary action — the one `DesignSystemGallery` draws
    /// as "Secondary action": the primary colour as the label, a 1.5 pt border in that same colour,
    /// and the rounded `Radius.m` corner the filled buttons above use. The destructive variant swaps
    /// both for `error`. A bordered control is what makes Reschedule and Skip read as buttons a
    /// student can press while `Finish session` stays the single FILLED call to action, so the two
    /// ranks are still distinguishable by shape as well as by colour.
    private func actionButton(
        _ title: String,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        let tint = isDestructive ? ColorTokens.error : ColorTokens.primary
        return Button(action: action) {
            Text(title)
                .font(.sfBodyEmph)
                .multilineTextAlignment(.center)
                // Wraps at large type instead of clipping: the same rule `SFPrimaryButton` follows.
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(tint)
                .padding(.horizontal, Spacing.s3)
                .padding(.vertical, Spacing.s3)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.m)
                        .strokeBorder(tint, lineWidth: 1.5)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The session's day and time as one string, for the header's accessibility label.
    private func scheduleText(_ session: StudySession) -> String {
        session.scheduledAt.formatted(date: .abbreviated, time: .shortened)
    }
}

// MARK: - Confetti

/// Board 17's falling confetti — a few dozen pieces, ONE pass of about three seconds, then still.
///
/// WHY NO LIBRARY AND NO LOOP
/// --------------------------
/// The celebration decorates a sheet the student is about to close, so it needs neither a dependency
/// nor a forever-running animation: one pass, deterministic per index (no `randomElement()`, so two
/// runs of the sheet look the same and nothing depends on the system RNG), and it is done — nothing
/// to cancel, nothing left re-rendering.
///
/// Reduce Motion never reaches this view: the sheet draws `StillConfetti` instead.
private struct FallingConfetti: View {

    @State private var fallen = false

    private static let count = 28

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<Self.count, id: \.self) { index in
                    piece(index: index, height: geometry.size.height)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { fallen = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func piece(index: Int, height: CGFloat) -> some View {
        // The spread is arithmetic, not random: an index times a prime, folded into the strip.
        let spread = Double((index * 37) % Self.count) / Double(Self.count)   // 0…1
        let drift = CGFloat((index % 5) - 2) * 18
        let delay = Double((index * 13) % 7) * 0.07

        return Capsule()
            .fill(colour(for: index))
            .frame(width: 6, height: 10)
            .offset(
                x: (spread - 0.5) * 300 + (fallen ? drift : 0),
                y: fallen ? height + 24 : -24
            )
            .rotationEffect(.degrees(fallen ? Double((index * 53) % 360) : 0))
            .animation(.easeIn(duration: 2.6).delay(delay), value: fallen)
    }

    private func colour(for index: Int) -> Color {
        switch index % 4 {
        case 0: ColorTokens.primary
        case 1: ColorTokens.success
        case 2: ColorTokens.warning
        default: ColorTokens.textTertiary
        }
    }
}

/// The same confetti, held still — what Reduce Motion shows instead of the fall.
///
/// A fixed scatter rather than the falling pieces frozen mid-air: a still frame has to look designed,
/// and the first frame of a fall is just a line of dots at the top.
private struct StillConfetti: View {

    private static let offsets: [(CGFloat, CGFloat)] = [
        (-104, -34), (-66, -58), (-20, -72), (34, -64), (78, -40),
        (-112, 18), (-58, 44), (8, 52), (62, 40), (108, 12),
    ]

    var body: some View {
        ZStack {
            ForEach(0..<Self.offsets.count, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 3) ? ColorTokens.warning : ColorTokens.primary)
                    .frame(width: 7, height: 7)
                    .offset(x: Self.offsets[index].0, y: Self.offsets[index].1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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