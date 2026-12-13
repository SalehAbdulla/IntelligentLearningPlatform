//
//  StudyPlanAvailabilityGridView.swift
//  StudyForge
//
//  F06-A — the weekly availability grid (`DARK_61` `85:2015`), as a COMPONENT.
//
//  CORRECTED 2 Dec 2026 — THE BAND CELL WAS ONE TARGET FOR THREE HOURS
//  ------------------------------------------------------------------
//  The first version drew one rectangle per band/day and toggled all three hours at once. The
//  requirement is the opposite: three **independently selectable** hourly slots inside each band
//  (D-A1's proposal, and what the merged model stores). A band is now a SECTION HEADER followed by its
//  three hour rows, so every selectable thing on screen is exactly one `TimeSlot`.
//
//  126 CELLS, AND WHERE THAT NUMBER COMES FROM
//  ------------------------------------------
//  6 bands × 3 hour rows × 7 days = **126**, which is `AvailabilityMinutes.totalCellCount`
//  (7 × `WeeklyAvailabilityGrid.slotsPerDay`). The view derives its rows from the same constants, so
//  the count cannot drift from the model's.
//
//  44 POINT TARGETS, AND WHAT HAPPENS ON A NARROW SCREEN
//  ---------------------------------------------------
//  Seven columns never fall below `Layout.minTouchTarget`, and the content reserves
//  `7 × 44 + 6 × 4 + 40 + 8 = 380 pt`. The frame's 390 pt screen leaves 358 pt after its 32 pt margins,
//  so the grid **scrolls horizontally by ~22 pt** rather than shrinking a cell. A calendar cell smaller
//  than a fingertip is not a target, and pretending it fits is how a 44 pt requirement quietly becomes
//  34 pt. Verified by arithmetic and code inspection — not on a device.
//
//  WIRED INTO THE WIZARD (2 Dec 2026). The "not wired yet, on purpose" note that used to sit here
//  recorded a real blocker: J-1 (may Continue proceed with an empty grid?) and J-12 (blocks vs
//  `weeklyHours` authority) were unconfirmed, so inserting the grid would either change behaviour on
//  an unapproved rule or capture a selection the generator ignored. Both halves are now answered
//  without inventing a rule:
//    · the generator CONSUMES the selection — `StudyPlanWizardViewModel.generate()` writes
//      `timeBlocks` into `StudyPlanInput`, and `StudyPlanner` places sessions inside those blocks;
//    · J-1 is isolated in `StudyPlanWizardViewModel.availabilityRequirement`, whose default is the
//      approved legacy behaviour;
//    · J-12 is isolated in `AvailabilityCapacity`, which REPORTS capacity and never overrides
//      `weeklyHours`.
//  What `weeklyHours` means when blocks also exist is therefore still the owner's decision, and no
//  code here presumes an answer.
//
//  COPY: no new strings. Day names are the calendar's symbols, hour labels and VoiceOver times are
//  formatted dates, band labels are numeric ranges, and selection is carried by the `.isSelected` trait.
//  The frame's six band WORDS are deferred `L10n` work.
//

import SwiftUI

struct StudyPlanAvailabilityGridView: View {

    /// What is selected — a VALUE, not a binding, so the grid cannot mutate selection behind the
    /// view model's back. The only selection rule (a blocked day never enters the selection) lives
    /// in `StudyPlanWizardViewModel.toggleTimeSlot`, and a view that cannot write cannot break it.
    let selection: TimeBlockSelection

    /// Weekdays the student has blocked. Their cells stay visible — the student can see the shape
    /// of their week — but cannot be tapped, and say so to VoiceOver as "dimmed".
    var blockedWeekdays: Set<Int> = []

    /// The calendar whose symbols and clock the labels use — injected so a preview or test pins one.
    var calendar: Calendar = Calendar.current

    /// What a tap does. One closure, so "what a tap means" has a single answer per caller.
    let onToggle: (TimeSlot) -> Void

    /// Scaled, so a large Dynamic Type size grows the row instead of clipping the label.
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 44

    /// Width of the hour-label gutter, so the header and every row line up on the same grid.
    ///
    /// SCALED, like the row height. A fixed 40 pt gutter holds "18" at the default size and clips it
    /// at AX3 and above — the label would be cut off exactly for the students who need the larger
    /// type. `@ScaledMetric` grows the gutter with the caption instead, and the grid scrolls a little
    /// further horizontally rather than truncating a time.
    @ScaledMetric(relativeTo: .caption) private var gutter: CGFloat = Spacing.s10

    private var bands: [TimeBlockSelection.Band] { TimeBlockSelection.proposedBands }

    /// Monday-first, like the frame's `M T W T F S S` and like the month strip (E7).
    private var weekdays: [Int] {
        (0..<7).map { offset in ((calendar.firstWeekday - 1 + offset) % 7) + 1 }
    }

    /// Seven columns that never fall below a fingertip.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: Layout.minTouchTarget), spacing: Spacing.s1), count: 7)
    }

    /// The width below which the grid scrolls rather than shrinking the cells.
    ///
    /// EXACT ARITHMETIC (checked 2 Dec 2026): seven cells at the 44 pt minimum, the six gaps between
    /// them, the label gutter, and the gutter-to-grid spacing —
    ///
    ///     7 × 44 + 6 × 4 + 40 + 8 = 380 pt
    ///
    /// At the frame's 390 pt with the 32 pt screen margins, 358 pt is available, so the grid scrolls
    /// horizontally by about 22 pt rather than letting a cell fall under a fingertip. That is the
    /// deliberate trade recorded in the file header: 44 pt wins over fitting without scrolling.
    private var minimumContentWidth: CGFloat {
        CGFloat(7) * Layout.minTouchTarget
            + CGFloat(6) * Spacing.s1
            + gutter
            + Spacing.s2
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            VStack(alignment: .leading, spacing: Spacing.s2) {
                weekdayHeader

                ForEach(bands) { band in
                    bandSection(band)
                }
            }
            .frame(minWidth: minimumContentWidth, alignment: .leading)
        }
    }

    /// The seven day headings, in the calendar's own symbols, over an empty gutter cell.
    private var weekdayHeader: some View {
        HStack(alignment: .center, spacing: Spacing.s2) {
            Color.clear.frame(width: gutter, height: Spacing.s1)

            LazyVGrid(columns: columns, spacing: Spacing.s1) {
                ForEach(weekdays, id: \.self) { weekday in
                    Text(calendar.shortWeekdaySymbols[weekday - 1])
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// A band: a numeric range label, then one row per hour it covers.
    ///
    /// The label is decorative (two numbers and a dash), so it is hidden from VoiceOver — every cell
    /// names its own day and start time, which is what a screen reader needs.
    private func bandSection(_ band: TimeBlockSelection.Band) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text("\(band.startHour.formatted())–\(band.endHour.formatted())")
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .accessibilityHidden(true)

            ForEach(hours(in: band), id: \.self) { hour in
                hourRow(hour)
            }
        }
    }

    /// The hour cells a band covers, ascending — derived from the band, so a moved boundary moves them.
    private func hours(in band: TimeBlockSelection.Band) -> [Int] {
        band.slots(on: calendar.firstWeekday).map { $0.startMinute / WeeklyAvailabilityGrid.slotMinutes }
    }

    private func hourRow(_ hour: Int) -> some View {
        HStack(alignment: .center, spacing: Spacing.s2) {
            Text(hourLabel(hour))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textTertiary)
                .frame(width: gutter, alignment: .leading)
                .accessibilityHidden(true)

            LazyVGrid(columns: columns, spacing: Spacing.s1) {
                ForEach(weekdays, id: \.self) { weekday in
                    dayCell(weekday: weekday, startMinute: hour * WeeklyAvailabilityGrid.slotMinutes)
                }
            }
        }
    }

    /// ONE hourly cell. A tap selects or clears exactly that `TimeSlot` — the unit the model stores —
    /// so hours inside a band are independent of one another.
    ///
    /// A blocked day's cell is **disabled**, not hidden: the student still sees that the day exists
    /// and that it is unavailable, which is the difference between "you blocked this" and "this
    /// screen has a hole in it". Disabling also gives VoiceOver's "dimmed" for free, and keeps the
    /// 44 pt target from silently collapsing.
    private func dayCell(weekday: Int, startMinute: Int) -> some View {
        let slot = TimeSlot(weekday: weekday, startMinute: startMinute)
        let isSelected = selection.contains(slot)
        let isBlocked = blockedWeekdays.contains(weekday)

        return Button {
            onToggle(slot)
        } label: {
            RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                .fill(isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant)
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
                        .strokeBorder(
                            isSelected ? ColorTokens.primary : ColorTokens.outline,
                            lineWidth: isSelected ? 1.5 : 1
                        )
                }
                .frame(maxWidth: .infinity, minHeight: rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isBlocked)
        // Colour is never the only signal: a blocked cell is dimmed, disabled, and announced as
        // such. A selected cell additionally carries the `.isSelected` trait.
        .opacity(isBlocked ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(calendar.weekdaySymbols[weekday - 1]), \(time(from: startMinute))")
        // Selection is a TRAIT, not invented copy: VoiceOver says "selected" in the user's language.
        .accessibilityAddTraits(isSelected ? AccessibilityTraits.isSelected : [])
    }

    /// The gutter label — an hour only, so it fits the 40 pt gutter in every language.
    private func hourLabel(_ hour: Int) -> String {
        let style = Date.FormatStyle(
            locale: calendar.locale ?? .current,
            calendar: calendar,
            timeZone: calendar.timeZone
        )
        return time(from: hour * WeeklyAvailabilityGrid.slotMinutes, style: style.hour())
    }

    /// A localised clock time for a minute-of-day, built from the calendar's own day.
    private func time(
        from minuteOfDay: Int,
        style: Date.FormatStyle? = nil
    ) -> String {
        let resolved = style ?? Date.FormatStyle(
            locale: calendar.locale ?? .current,
            calendar: calendar,
            timeZone: calendar.timeZone
        ).hour().minute()
        let reference = calendar.startOfDay(for: Date())
        let instant = calendar.date(byAdding: .minute, value: minuteOfDay, to: reference) ?? reference
        return instant.formatted(resolved)
    }
}

// MARK: - Previews

#Preview("Availability grid — empty") {
    StudyPlanAvailabilityGridView(selection: TimeBlockSelection()) { _ in }
        .padding(Layout.screenMargin)
        .background(ColorTokens.surface)
}

#Preview("Availability grid — selected, Sunday blocked") {
    StudyPlanAvailabilityGridView(
        selection: TimeBlockSelection(slots: [
            TimeSlot(weekday: 2, startMinute: 18 * 60),
            TimeSlot(weekday: 2, startMinute: 19 * 60),
        ]),
        blockedWeekdays: [1]
    ) { _ in }
    .padding(Layout.screenMargin)
    .background(ColorTokens.surface)
}
