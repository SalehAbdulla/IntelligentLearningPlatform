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

    /// Grows with the text size rather than clipping the blocks.
    @ScaledMetric(relativeTo: .body) private var columnHeight: CGFloat = 420

    private var minimumBoardWidth: CGFloat {
        CGFloat(week.days.count) * Layout.minTouchTarget
            + CGFloat(max(0, week.days.count - 1)) * Spacing.s1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            weekNavigation

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Spacing.s1) {
                    ForEach(week.days) { day in
                        dayColumn(day)
                    }
                }
                .frame(minWidth: minimumBoardWidth, alignment: .leading)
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
            .accessibilityLabel(Text(week.weekStart, format: .dateTime.month(.wide).day()))

            Spacer(minLength: Spacing.s2)

            // FORMATTED, not assembled from words: "Oct 5" in any locale.
            Text(week.weekStart, format: .dateTime.month(.abbreviated).day())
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
            .accessibilityLabel(Text(week.weekStart, format: .dateTime.month(.wide).day()))
        }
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
                    Text(emptyDayTitle)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .padding(Spacing.s1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)
                } else {
                    ForEach(day.blocks) { block in
                        blockView(block)
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: columnHeight, alignment: .topLeading)
            .contentShape(.rect)
            .onTapGesture { onSelectDay(day.date) }
        }
        .frame(minWidth: Layout.minTouchTarget)
    }

    /// The date chip. The day number is FORMATTED, so it uses the locale's numerals.
    private func dayChip(_ day: StudyWeekDay) -> some View {
        VStack(spacing: 2) {
            Text(day.date, format: .dateTime.weekday(.narrow))
                .font(.sfCaption)
                .foregroundStyle(day.isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textSecondary)

            Text(day.date, format: .dateTime.day())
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
        .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityAddTraits(day.isSelected ? .isSelected : [])
    }

    /// One session block, placed by its START FRACTION inside the column.
    private func blockView(_ block: StudyWeekBlock) -> some View {
        let top = columnHeight * block.startFraction
        let height = max(Spacing.s10, columnHeight * block.heightFraction)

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

                Text(block.scheduledAt, format: .dateTime.hour().minute())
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
        .frame(height: height)
        .offset(y: top)
        .accessibilityLabel(block.subject)
        .accessibilityValue(Text(block.scheduledAt, format: .dateTime.hour().minute()))
        .accessibilityHint(Text(statusTitle(block.status)))
        // Missed is a DASHED BORDER + a trait, not a sentence we have no key for.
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
}
