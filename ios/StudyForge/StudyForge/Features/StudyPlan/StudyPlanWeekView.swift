//
//  StudyPlanWeekView.swift
//  StudyForge
//
//  F06 G06 (`85:2175`) — the weekly calendar: a seven-day strip over time-positioned blocks.
//
//  A RENDERER, NOT A SCREEN. Position, selection, empty days and the missed state are all decided by
//  `StudyWeekProjector`; this file draws the result and reports taps. That split is what lets the
//  layout be asserted on a machine with no SwiftUI, using the same architecture as the month screen
//  so the two projections cannot drift.
//
//  NO LITERAL COPY. Day labels and times come from `Date.FormatStyle`, so they are localised and use
//  the user's own numerals; the only strings passed in are the caller's `L10n` values. The
//  missed-session BANNER needs a key the catalogue does not have yet, so the state is drawn with a
//  dashed border + trait rather than a sentence — a recorded follow-up, never borrowed copy.
//

import SwiftUI

struct StudyPlanWeekView: View {

    let week: StudyWeek

    /// The plan's OWN calendar (Gregorian, Monday-first, device zone) — the one every date below is
    /// formatted in.
    ///
    /// Required rather than defaulted: `Date.FormatStyle`'s defaults read the DEVICE calendar, so a
    /// default anywhere in this chain would let the strip and the month grid name different days for
    /// one instant. The temporary default that made this file's own commit build is gone now that
    /// `StudyPlanView` passes `planCalendar` explicitly.
    let calendar: Calendar

    /// Localised fragments supplied by the caller (`L10n.planNoSessions`, `L10n.planNewPlan`).
    let emptyDayTitle: String

    let onSelectDay: (Date) -> Void
    let onOpenSession: (StudySession) -> Void
    let onPreviousWeek: () -> Void
    let onNextWeek: () -> Void

    /// Reports a drag that ended on `block`, with the ABSOLUTE start minute the student dropped it at.
    ///
    /// A minute, not a `Date` and not a mutated block: the view does not build instants (the projection's
    /// whole reason for being numbers-only), and it does not own the write. The view model validates the
    /// drop against the plan on disk; nothing on screen moves until that write succeeds.
    let onMoveSession: (StudyWeekBlock, Int) -> Void

    /// Points per HOUR on the day axis.
    ///
    /// WAS a flat 420 for the whole window. Eighteen hours in 420 pt is 23.3 pt an hour, so a 45-minute
    /// session was 17.5 pt tall — shorter than the 40 pt floor it was then given, which is why three
    /// evening sessions drew on top of one another. Scaling the axis with the clock makes a block's
    /// height MEAN its duration, and the scaled metric keeps that true at every text size.
    @ScaledMetric(relativeTo: .body) private var hourHeight: CGFloat = 44

    /// The height of the day axis: the projection's own window, at `hourHeight` per hour.
    ///
    /// Read from `StudyWeek.windowStartMinute`/`.windowEndMinute` rather than assumed 06:00–24:00, so a
    /// week that reaches outside the availability grid is drawn on the axis the projection measured.
    private var columnHeight: CGFloat {
        CGFloat(max(0, week.windowEndMinute - week.windowStartMinute)) / 60 * hourHeight
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            weekNavigation

            // SEVEN EQUAL COLUMNS, NOT A SCROLLING BOARD.
            //
            // In a horizontal `ScrollView` the content is proposed a nil width, so every label reported
            // its FULL intrinsic width — the empty-day sentence alone is wide — and the board grew to
            // several hundred points: Mon 7 and Tue 8 scrolled off the start and Sun 13 clipped at the
            // end. The old `minimumBoardWidth` never bound, because 7 × 44 + 6 × 4 = 332 pt is already
            // narrower than the 361 pt an iPhone leaves inside the screen margin. Sharing the width is
            // what makes "the whole week at once" true on every device and text size.
            HStack(alignment: .top, spacing: Spacing.s1) {
                ForEach(week.days) { day in
                    dayColumn(day)
                }
            }
        }
    }

    // MARK: Week navigation

    private var weekNavigation: some View {
        HStack(spacing: Spacing.s2) {
            Button(action: onPreviousWeek) {
                Image(systemName: "chevron.left")
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ColorTokens.primary)
            .accessibilityLabel(Text(weekLabel(stepping: -1)))

            Spacer(minLength: Spacing.s2)

            // FORMATTED, not assembled from words: "Oct 5" in any locale — and in the PLAN's calendar,
            // which `Date.FormatStyle`'s own defaults do not use.
            Text(StudyPlanMonthScreenBuilder.shortDay(for: week.weekStart, calendar: calendar))
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)
                .accessibilityHidden(true)

            Spacer(minLength: Spacing.s2)

            Button(action: onNextWeek) {
                Image(systemName: "chevron.right")
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ColorTokens.primary)
            .accessibilityLabel(Text(weekLabel(stepping: 1)))
        }
    }

    /// The week a chevron goes to, formatted — the DESTINATION, not the week already on screen.
    ///
    /// Both chevrons used to announce `week.weekStart`, so "next week" read back the date you were
    /// already on. The month screen names its destinations (`StudyPlanMonthView.monthStepButton`); this
    /// is the same rule, stepped in the WEEK's own calendar so a region whose week starts on Saturday is
    /// not shifted by a `Calendar.current` step.
    private func weekLabel(stepping weeks: Int) -> String {
        let destination = StudyWeekProjector.weekStart(byAdding: weeks, to: week.weekStart, calendar: calendar)
        return StudyPlanMonthScreenBuilder.shortDay(for: destination, calendar: calendar)
    }

    /// The one formatter this view draws dates with: the plan's calendar and a real locale.
    private var dateStyle: Date.FormatStyle {
        StudyPlanMonthScreenBuilder.style(for: calendar)
    }
}


extension StudyPlanWeekView {

    private func dayColumn(_ day: StudyWeekDay) -> some View {
        VStack(spacing: Spacing.s1) {
            dayChip(day)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                    .fill(ColorTokens.surfaceVariant.opacity(0.35))

                if day.blocks.isEmpty {
                    // A ~48 pt column cannot hold a sentence. Two centred lines that shrink, instead of
                    // one line whose intrinsic width used to widen the whole board.
                    Text(emptyDayTitle)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .multilineTextAlignment(.center)
                        .padding(Spacing.s1)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .accessibilityHidden(true)
                } else {
                    ForEach(day.blocks) { block in
                        blockView(block, in: day)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: columnHeight, alignment: .topLeading)
            .contentShape(.rect)
            .onTapGesture { onSelectDay(day.date) }
            // A TAP GESTURE IS INVISIBLE TO VOICEOVER. This default action reaches the same route — the
            // day's detail sheet (G08), which lists every session with its own controls — and that is how
            // a session drawn at 7 pt stays reachable without aiming at a 7 pt target.
            .accessibilityAction { onSelectDay(day.date) }
        }
        // The seven columns SHARE the width (the board is no longer a scroll view), so a column is
        // never narrower than its share and never wider than its longest label.
        .frame(maxWidth: .infinity)
    }

    /// The date chip. The day number is FORMATTED, so it uses the locale's numerals.
    private func dayChip(_ day: StudyWeekDay) -> some View {
        VStack(spacing: 2) {
            Text(day.date.formatted(dateStyle.weekday(.narrow)))
                .font(.sfCaption)
                .foregroundStyle(day.isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)

            Text(day.date.formatted(dateStyle.day()))
                .font(.sfBodyEmph)
                .foregroundStyle(day.isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary)
        }
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
        .background(
            RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                .fill(day.isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant)
        )
        .overlay {
            // "Today" is a RING, not only a colour: it survives greyscale and Dark Mode.
            RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                .strokeBorder(day.isToday ? ColorTokens.primary : Color.clear, lineWidth: 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day.date.formatted(dateStyle.weekday(.wide).day().month(.wide))))
        .accessibilityAddTraits(day.isSelected ? .isSelected : [])
    }

    /// The blocks before and after `block` in its column, as axis fractions.
    ///
    /// `StudyWeekProjector.project` emits `blocks` ascending by start minute, so this is one scan and not
    /// a sort. Both neighbours are needed: the NEXT one caps the drawn height, and the PAIR bounds the hit
    /// target (`StudyWeekBlockLayout.interaction`), which is what lets a 7 pt block be tapped without
    /// stealing taps from the blocks beside it.
    private func neighbours(of block: StudyWeekBlock, in day: StudyWeekDay) -> (previousEnd: Double?, nextStart: Double?) {
        var previousEnd: Double?
        var nextStart: Double?
        for other in day.blocks where other.sessionID != block.sessionID {
            if other.startMinute + other.estimatedMinutes <= block.startMinute {
                previousEnd = other.startFraction + other.heightFraction
            } else if other.startMinute > block.startMinute, nextStart == nil {
                nextStart = other.startFraction
            }
        }
        return (previousEnd, nextStart)
    }

    /// One session block, placed by its START FRACTION inside the column.
    ///
    /// The geometry is `StudyWeekBlockLayout.layout`'s, not this file's: the rule that keeps a block
    /// from covering the next one is arithmetic, and arithmetic in a `body` is the one thing this
    /// project cannot assert on the machine it is written on.
    private func blockView(_ block: StudyWeekBlock, in day: StudyWeekDay) -> some View {
        let neighbours = neighbours(of: block, in: day)
        let visual = StudyWeekBlockLayout.layout(
            startFraction: block.startFraction,
            heightFraction: block.heightFraction,
            columnHeight: Double(columnHeight),
            minimumHeight: Double(Spacing.s10),
            gap: Double(Spacing.s1),
            nextStartFraction: neighbours.nextStart
        )
        // The tap target: the drawn rect grown to the 44 pt minimum where the neighbours leave room, and
        // never past the midpoint of a gap, so a 7 pt block is tappable without stealing its neighbours'.
        let target = StudyWeekBlockLayout.interaction(
            startFraction: block.startFraction,
            heightFraction: block.heightFraction,
            previousEndFraction: neighbours.previousEnd,
            nextStartFraction: neighbours.nextStart,
            columnHeight: Double(columnHeight),
            minimumTarget: Double(Layout.minTouchTarget)
        )
        let timeText = block.scheduledAt.formatted(dateStyle.hour().minute())

        return Button {
            onOpenSession(StudySession(
                id: block.sessionID,
                subject: block.subject,
                estimatedMinutes: block.estimatedMinutes,
                scheduledAt: block.scheduledAt,
                status: block.status
            ))
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text(block.subject)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)

                // When a block IS missed, the state is a WORD on screen, not only a dashed red edge
                // behind it. Colour and border style cannot be read by a student with a colour-vision
                // deficiency, low vision or a grayscale screenshot, so the state must not depend on
                // them. The state is appended to the time line without changing the block's two-line
                // layout or its height: the line is already `lineLimit(1)`, so a narrow column
                // truncates rather than reflows, and nothing below these lines moves.
                //
                // WHAT THIS DOES NOT CLAIM: `isMissed` is still always `false` in the app today, because
                // no caller passes anything but the default `MissedSessionRule.notInferred` — decision
                // D-09 is unanswered. This is what the state will render as once it is answered; it does
                // not mean sessions are being classified as missed yet.
                Text(block.isMissed ? "\(timeText) · \(stateTitle(block))" : timeText)
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, Spacing.s1)
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                    .fill(ColorTokens.Subject.color(for: block.subject)
                        .opacity(block.status == .completed ? 0.35 : 0.85))
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                    .strokeBorder(
                        block.isMissed ? ColorTokens.error : Color.clear,
                        style: StrokeStyle(lineWidth: 1.5, dash: block.isMissed ? [3, 2] : [])
                    )
            }
            // A session outside the declared 06:00–24:00 grid is drawn at its TRUE time (the projection
            // no longer clamps) and marked here, so "this week reaches outside the hours you declared"
            // is visible rather than silently cropped. Ember is this system's attention colour.
            .overlay(alignment: .leading) {
                if block.isOutsideGrid {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(ColorTokens.accentText)
                        .frame(width: 3)
                        .padding(.vertical, 2)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .frame(height: CGFloat(visual.height))
        .frame(height: CGFloat(target.height), alignment: .top)
        // AFTER the frames, so the whole grown rect is tappable and not only the drawn 7 pt.
        .contentShape(.rect)
        .offset(y: CGFloat(target.top))
        .accessibilityLabel(block.subject)
        // The STATE is part of the value, not only a border: "Missed" is an existing key
        // (`plan.status.missed`), so the dashed edge finally has a word behind it.
        .accessibilityValue(Text("\(timeText) · \(stateTitle(block))"))
        .accessibilityHint(Text(stateTitle(block)))
        .accessibilityAddTraits(block.isMissed ? .isStaticText : [])
        // G06 — DRAG TO RESCHEDULE (`65_StudyPlan_Calendar_Week_{M3}`: "drag handle on blocks").
        //
        // VERTICAL ONLY, and only on a pending session. A drag inside the column changes the START
        // MINUTE; the day stays the column the block already belongs to. Cross-day movement is offered
        // by the add-session sheet and by the re-plan flow, both of which state what they are about to
        // do before they do it — a horizontal drag across seven columns at a 44pt touch target would
        // move a session to a day the student did not mean.
        //
        // The gesture computes a DELTA and hands the view model an ABSOLUTE minute. It never mutates the
        // block and never writes: nothing on screen moves until the model has validated the drop against
        // the plan on disk and that write succeeded, which is why an invalid drop leaves the original
        // block exactly where it was.
        //
        // NOT THE ONLY WAY TO MOVE A SESSION. G08's session detail sheet and S05 both reschedule, and both
        // are reachable without a drag gesture — VoiceOver, Switch Control and a keyboard cannot perform
        // one, so the drag is a shortcut and never the sole path.
        .gesture(block.status == .pending ? dragGesture(for: block) : nil)
    }

    /// Pixels-to-minutes for one drag, snapped to the duration control's own step.
    ///
    /// Snapped to `SessionDurationRule.incrementMinutes` (15), NOT to the grid's 60: a drag does not change
    /// the session's LENGTH, so the only thing that has to land on a legal boundary is its start. Reusing
    /// the duration rule's step keeps "a legal start time" meaning one thing across the wizard, S05 and
    /// this gesture instead of three.
    ///
    /// A zero-minute delta is ignored rather than sent: a tap that jitters past the 8pt threshold is not a
    /// request to rewrite the plan.
    private func dragGesture(for block: StudyWeekBlock) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onEnded { value in
                let windowMinutes = Double(week.windowEndMinute - week.windowStartMinute)
                guard windowMinutes > 0, columnHeight > 0 else { return }

                let rawDelta = Double(value.translation.height) * (windowMinutes / Double(columnHeight))
                let step = Double(SessionDurationRule.incrementMinutes)
                let snappedDelta = (rawDelta / step).rounded() * step
                guard snappedDelta != 0 else { return }

                let target = block.startMinute + Int(snappedDelta)
                // Clamped to a representable minute of the day only. "Is this time allowed?" is the
                // validator's question, not this function's — a clamp here that also enforced
                // availability would be a second rulebook in a view.
                let latest = max(0, 24 * 60 - block.estimatedMinutes)
                onMoveSession(block, min(max(target, 0), latest))
            }
    }

    /// Status words that already exist in the catalogue.
    private func statusTitle(_ status: StudySessionStatus) -> String {
        switch status {
        case .pending: L10n.planStatusPending.string
        case .completed: L10n.planStatusCompleted.string
        case .skipped: L10n.planStatusSkipped.string
        }
    }

    /// The state a block is IN, for a screen reader — "Missed" is a state of its own, not "Pending".
    ///
    /// Only keys that already exist (`plan.status.missed`), which is why the dashed border no longer has
    /// to carry the whole story by itself. The G06 banner sentence (`plan.missed.banner`) still needs a
    /// `.stringsdict` plural and decision D-09 answered, so it stays deferred — see the handover note.
    private func stateTitle(_ block: StudyWeekBlock) -> String {
        block.isMissed ? L10n.planStatusMissed.string : statusTitle(block.status)
    }
}
