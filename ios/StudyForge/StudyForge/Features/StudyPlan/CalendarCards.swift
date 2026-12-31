//
//  CalendarCards.swift
//  StudyForge
//
//  F06 — the calendar's two read-only surfaces away from the calendar screen: the next three items
//  on Home, and the done/skipped/missed record with its history on Progress.
//

import SwiftUI

/// Home's "My calendar" card: the next three items, tapping through to the calendar.
///
/// It reuses `CalendarViewModel`, so the rows it prints are the rows the calendar prints — a class
/// shows its next lesson, a one-off shows its own date, anything already recorded is left out
/// because it is no longer something to do, and an item the student deleted is left out entirely.
struct MyCalendarCard: View {

    private let planStore: any StudyPlanStore
    @State private var viewModel: CalendarViewModel

    init(planStore: any StudyPlanStore, store: any CalendarItemStore = FileCalendarItemStore()) {
        self.planStore = planStore
        _viewModel = State(initialValue: CalendarViewModel(store: store, planStore: planStore))
    }

    var body: some View {
        NavigationLink {
            CalendarView(planStore: planStore)
                .navigationTitle(L10n.calendarTitle.string)
                .navigationBarTitleDisplayMode(.inline)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                HStack(spacing: Spacing.s2) {
                    Text(L10n.calendarHomeTitle.string)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                    Spacer(minLength: Spacing.s2)
                    Image(systemName: "chevron.right")
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .accessibilityHidden(true)
                }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.s4)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .contain)
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        if !viewModel.hasLoaded {
            // Before the store answers, no claim at all — not even "nothing coming up".
            ProgressView()
                .frame(maxWidth: .infinity, alignment: .leading)
        } else if viewModel.nextEntries(limit: 3).isEmpty {
            Text(L10n.calendarHomeEmpty.string)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
        } else {
            VStack(alignment: .leading, spacing: Spacing.s3) {
                ForEach(viewModel.nextEntries(limit: 3)) { entry in
                    row(entry)
                }
            }
        }
    }

    private func row(_ entry: CalendarEntry) -> some View {
        let when = entry.date.formatted(
            .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()
        )

        return VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(entry.title)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)
            Text(when)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // One announcement per row: title and moment together, so the card does not read as two
        // unrelated fragments per item.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.title), \(when)")
    }
}

/// Progress's "Activity record" card: how many sessions and items were done, skipped and missed, and
/// the eight most recent events.
///
/// It stands on its own — the Progress screen shows it in the empty state too, because a recorded
/// week is progress the study statistics cannot see. Both halves are read here: the STUDY PLAN's
/// sessions and the CALENDAR's items, counted by the same three outcomes, so the card describes the
/// student's week rather than only the part of it that was typed onto the calendar. "Missed" is
/// computed from the clock, so it includes the session that slipped by while the app was closed;
/// "Done" outlives a deleted item, because finishing the work did not stop being true when the row
/// was removed.
struct CalendarRecordCard: View {

    private let store: any CalendarItemStore
    private let planStore: any StudyPlanStore
    @State private var summary = CalendarRecordSummary(items: [])

    init(store: any CalendarItemStore = FileCalendarItemStore(), planStore: any StudyPlanStore) {
        self.store = store
        self.planStore = planStore
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            Text(L10n.calendarRecordHeading.string)
                .font(.sfTitleS)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)

            // What the three tallies below actually count — the plan and the calendar together — so a
            // student is never left wondering why a session they never put on the calendar appears
            // here. Its own element rather than combined with the heading, so the heading keeps its
            // "header" trait and VoiceOver can still jump to the card.
            Text(L10n.calendarRecordCaption.string)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: Spacing.s3) {
                tally(summary.done, label: L10n.calendarRecordDone.string, tint: ColorTokens.successText)
                tally(summary.skipped, label: L10n.calendarRecordSkipped.string, tint: ColorTokens.textSecondary)
                tally(summary.missed, label: L10n.calendarRecordMissed.string, tint: ColorTokens.warningText)
            }

            Text(L10n.calendarRecordHistory.string)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)

            if summary.history.isEmpty {
                Text(L10n.calendarRecordEmpty.string)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    ForEach(summary.history) { entry in
                        historyRow(entry)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        // Read again on EVERY appearance, not once for the life of the screen: a session finished on
        // the plan screen must be in the record the next time Progress is opened, and a
        // `NavigationStack` keeps this view alive between visits. `.task` alone would have loaded it
        // once and then shown yesterday's tallies.
        .onAppear { Task { await load() } }
    }

    private func load() async {
        // A failed read leaves the card empty rather than inventing a number; the calendar screen is
        // where a storage failure is reported and recovered from. A failed PLAN read is not a failure
        // of the card either: the calendar half still stands on its own.
        guard let items = try? await store.all() else { return }
        let plans = (try? await planStore.all()) ?? []
        summary = CalendarRecordSummary(items: items, plans: plans)
    }

    private func tally(_ value: Int, label: String, tint: Color) -> some View {
        VStack(spacing: Spacing.s1) {
            Text("\(value)")
                .font(.sfTitleL)
                .foregroundStyle(tint)
            Text(label)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.s3)
        .background(ColorTokens.surface, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value)")
    }

    /// One event: the action, the item, and the day it belonged to. The action is a WORD, not only
    /// an icon — "Undone" and "Deleted" cannot be told apart from "Done" and "Skipped" by shape
    /// alone, and colour is never the only signal.
    private func historyRow(_ entry: CalendarRecordEntry) -> some View {
        let when = entry.event.occurrence.formatted(
            .dateTime.weekday(.abbreviated).day().month(.abbreviated)
        )
        let action = actionText(entry.event.action)

        return HStack(spacing: Spacing.s2) {
            Image(systemName: actionSymbol(entry.event.action))
                .font(.sfFootnote)
                .foregroundStyle(actionTint(entry.event.action))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(entry.title)
                    .font(.sfCallout)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                Text(action)
                    .font(.sfCaption)
                    .foregroundStyle(actionTint(entry.event.action))
            }

            Spacer(minLength: Spacing.s2)

            Text(when)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(action), \(entry.title), \(when)")
    }

    private func actionText(_ action: CalendarEvent.Action) -> String {
        switch action {
        case .done: L10n.calendarStatusDone.string
        case .skipped: L10n.calendarStatusSkipped.string
        case .undone: L10n.calendarHistoryUndone.string
        case .deleted: L10n.calendarHistoryDeleted.string
        }
    }

    private func actionSymbol(_ action: CalendarEvent.Action) -> String {
        switch action {
        case .done: "checkmark.circle.fill"
        case .skipped: "arrow.uturn.right.circle"
        case .undone: "arrow.uturn.backward"
        case .deleted: "trash"
        }
    }

    private func actionTint(_ action: CalendarEvent.Action) -> Color {
        switch action {
        case .done: ColorTokens.successText
        case .skipped: ColorTokens.textSecondary
        case .undone: ColorTokens.primary
        case .deleted: ColorTokens.error
        }
    }
}

// MARK: - Previews

#Preview("My calendar card") {
    NavigationStack {
        ScrollView {
            MyCalendarCard(planStore: InMemoryStudyPlanStore(), store: InMemoryCalendarItemStore())
                .padding(Layout.screenMargin)
        }
        .background(ColorTokens.surface)
    }
}

#Preview("Calendar record card") {
    ScrollView {
        CalendarRecordCard(store: InMemoryCalendarItemStore(), planStore: InMemoryStudyPlanStore())
            .padding(Layout.screenMargin)
    }
    .background(ColorTokens.surface)
}

