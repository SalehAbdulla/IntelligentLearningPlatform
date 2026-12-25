//
//  CalendarView.swift
//  StudyForge
//
//  F06 — the month, then classes, exams, assignments, projects and other tasks, each on its own.
//

import SwiftUI

struct CalendarView: View {

    @State private var viewModel: CalendarViewModel
    @State private var isAdding = false

    /// The row whose trash button was tapped. Deleting takes the row off the calendar, so this
    /// stands between the tap and the write until the student confirms.
    @State private var pendingDelete: CalendarEntry?

    init(
        planStore: any StudyPlanStore,
        store: any CalendarItemStore = FileCalendarItemStore()
    ) {
        _viewModel = State(initialValue: CalendarViewModel(store: store, planStore: planStore))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                if let error = viewModel.error {
                    SFErrorBanner(error: error, onRecover: { Task { await viewModel.load() } })
                }
                monthCard
                filters
                ForEach(viewModel.visibleKinds, id: \.self) { kind in
                    section(kind)
                }
            }
            .padding(Layout.screenMargin)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface)
        .navigationTitle(L10n.calendarTitle.string)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isAdding = true
                } label: {
                    Label(L10n.calendarAdd.string, systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isAdding) {
            CalendarAddView(viewModel: viewModel)
        }
        .task { await viewModel.load() }
    }

    // MARK: Month

    private var monthCard: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.s1), count: 7)
        return VStack(spacing: Spacing.s2) {
            HStack {
                monthButton("chevron.left", label: L10n.calendarPreviousMonth.string, offset: -1)
                Text(viewModel.month.formatted(.dateTime.month(.wide).year()))
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                monthButton("chevron.right", label: L10n.calendarNextMonth.string, offset: 1)
            }
            LazyVGrid(columns: columns, spacing: Spacing.s1) {
                ForEach(viewModel.weekdayNames, id: \.self) { name in
                    Text(name)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .accessibilityHidden(true)
                }
                ForEach(Array(viewModel.monthCells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayButton(day)
                    } else {
                        Color.clear.frame(height: Layout.minTouchTarget)
                    }
                }
            }
        }
        .padding(Spacing.s2)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func monthButton(_ symbol: String, label: String, offset: Int) -> some View {
        Button {
            viewModel.showMonth(offset: offset)
        } label: {
            Image(systemName: symbol)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .foregroundStyle(ColorTokens.primary)
        .accessibilityLabel(label)
    }

    private func dayButton(_ day: Date) -> some View {
        let isSelected = viewModel.calendar.isDate(day, inSameDayAs: viewModel.selectedDay)
        let kinds = viewModel.kinds(on: day)
        let number = viewModel.calendar.component(.day, from: day)

        return Button {
            viewModel.selectedDay = day
        } label: {
            VStack(spacing: Spacing.s1) {
                Text(number.formatted())
                    .font(isSelected ? .sfBodyEmph : .sfBody)
                HStack(spacing: 2) {
                    ForEach(kinds, id: \.self) { kind in
                        Circle()
                            .fill(isSelected ? ColorTokens.onError : tint(kind))
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .foregroundStyle(isSelected ? ColorTokens.onError : ColorTokens.textPrimary)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
            .background(
                isSelected ? ColorTokens.primary : Color.clear,
                in: .rect(cornerRadius: Radius.m)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            ([day.formatted(.dateTime.weekday(.wide).day().month(.wide))] + kinds.map { sectionTitle($0) })
                .joined(separator: ", ")
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Filters

    private var filters: some View {
        SFChipFlow {
            SFChoiceChip(title: L10n.calendarFilterAll.string, isSelected: viewModel.filter == nil) {
                viewModel.filter = nil
            }
            ForEach(CalendarItem.Kind.allCases, id: \.self) { kind in
                SFChoiceChip(title: sectionTitle(kind), isSelected: viewModel.filter == kind) {
                    viewModel.filter = kind
                }
            }
        }
    }

    // MARK: Sections

    private func section(_ kind: CalendarItem.Kind) -> some View {
        let entries = viewModel.entries(for: kind)
        return VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s2) {
                Image(systemName: symbol(kind))
                    .foregroundStyle(tint(kind))
                    .accessibilityHidden(true)
                Text(sectionTitle(kind))
                    .font(.sfTitleS)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.s2)
                Text(hint(kind))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            if entries.isEmpty {
                Text(L10n.calendarEmpty.string)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            ForEach(entries) { entry in
                row(entry)
            }
        }
    }

    private func row(_ entry: CalendarEntry) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            HStack(spacing: Spacing.s3) {
                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(entry.title)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .strikethrough(entry.record?.outcome == .done)
                    Text(detail(entry))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                    if entry.isFromPlan {
                        Text(L10n.calendarFromPlan.string)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)

                Spacer(minLength: Spacing.s2)

                statusLabel(entry)
            }

            // Plan dates are read-only: they are edited on the plan, never here.
            if !entry.isFromPlan {
                actions(entry)
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    /// The word at the end of a row: what was recorded, that it has been missed, or how far away it
    /// is. Colour is never the only signal — the word carries the meaning for a screen reader too.
    @ViewBuilder
    private func statusLabel(_ entry: CalendarEntry) -> some View {
        if let record = entry.record {
            Text(record.outcome == .done ? L10n.calendarStatusDone.string : L10n.calendarStatusSkipped.string)
                .font(.sfCaption)
                .foregroundStyle(
                    record.outcome == .done ? ColorTokens.successText : ColorTokens.textSecondary
                )
        } else if entry.isMissed {
            Text(L10n.calendarStatusMissed.string)
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.warningText)
        } else if entry.kind != .classSession {
            Text(viewModel.daysLeftText(until: entry.date))
                .font(.sfCaption)
                .foregroundStyle(ColorTokens.textPrimary)
        }
    }

    /// Done, Skip and Delete before a decision; the outcome and Undo after it. A day that has not
    /// arrived yet cannot be recorded, so those two buttons are disabled rather than hidden — a
    /// control that disappears is harder to understand than one that says why it is unavailable.
    ///
    /// A MISSED row keeps its buttons. The work may have been done and only be reported late, so
    /// the row stays answerable instead of becoming a dead line the student cannot correct.
    private func actions(_ entry: CalendarEntry) -> some View {
        HStack(spacing: Spacing.s2) {
            if entry.record == nil {
                rowButton(
                    L10n.calendarMarkDone.string,
                    symbol: "checkmark.circle.fill",
                    tint: ColorTokens.successText,
                    enabled: viewModel.canRecord(entry)
                ) {
                    Task { await viewModel.markDone(entry) }
                }
                .accessibilityLabel(L10n.calendarMarkDone.string + ", " + entry.title)

                rowButton(
                    L10n.calendarMarkSkip.string,
                    symbol: "arrow.uturn.right.circle",
                    tint: ColorTokens.textSecondary,
                    enabled: viewModel.canRecord(entry)
                ) {
                    Task { await viewModel.markSkipped(entry) }
                }
                .accessibilityLabel(L10n.calendarMarkSkip.string + ", " + entry.title)
            } else {
                rowButton(
                    L10n.calendarUndo.string,
                    symbol: "arrow.uturn.backward",
                    tint: ColorTokens.primary,
                    enabled: true
                ) {
                    Task { await viewModel.undo(entry) }
                }
                .accessibilityLabel(L10n.calendarUndo.string + ", " + entry.title)
            }

            Spacer(minLength: Spacing.s2)

            Button(role: .destructive) {
                pendingDelete = entry
            } label: {
                Image(systemName: "trash")
                    .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ColorTokens.error)
            .accessibilityLabel(L10n.commonDelete.string + ", " + entry.title)
            // Attached to the button rather than to the screen: on iPad a confirmation dialog is a
            // popover, and the button is the view it should point at.
            .confirmationDialog(
                deleteTitle(entry),
                isPresented: isConfirmingDelete(entry),
                titleVisibility: .visible
            ) {
                Button(L10n.commonDelete.string, role: .destructive) {
                    Task { await viewModel.delete(entry) }
                }
                // Named rather than left to the system's implicit cancel, so the word is the app's
                // own and is the one that gets translated.
                Button(L10n.commonCancel.string, role: .cancel) {}
            } message: {
                Text(deleteMessage(entry))
            }
        }
    }

    // MARK: Delete confirmation

    /// Whether THIS row's dialog is the one on screen.
    ///
    /// A binding over `pendingDelete` rather than a flag per row: the entry identifies the row, so
    /// every trash button can own a dialog without one of them being left open.
    private func isConfirmingDelete(_ entry: CalendarEntry) -> Binding<Bool> {
        Binding(
            get: { pendingDelete?.id == entry.id },
            set: { isPresented in
                if !isPresented, pendingDelete?.id == entry.id { pendingDelete = nil }
            }
        )
    }

    /// The heading, naming the row so the student can see which trash was tapped.
    private func deleteTitle(_ entry: CalendarEntry) -> String {
        L10n.calendarDeleteTitle.string(entry.title)
    }

    /// What deleting does. A weekly class takes every lesson with it, and the student is told that
    /// before they agree rather than after.
    private func deleteMessage(_ entry: CalendarEntry) -> String {
        entry.item?.repeatsWeekly == true
            ? L10n.calendarDeleteWeeklyMessage.string
            : L10n.calendarDeleteMessage.string
    }

    private func rowButton(
        _ title: String,
        symbol: String,
        tint: Color,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.sfFootnote)
                .padding(.horizontal, Spacing.s3)
                .frame(minHeight: Layout.minTouchTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
        .opacity(enabled ? 1 : 0.45)
        .disabled(!enabled)
    }

    private func detail(_ entry: CalendarEntry) -> String {
        let when: String
        if entry.kind == .classSession {
            when = entry.date.formatted(date: .omitted, time: .shortened)
        } else if entry.item == nil {
            when = entry.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        } else {
            when = entry.date.formatted(
                .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()
            )
        }
        guard !entry.course.isEmpty, entry.course != entry.title else { return when }
        return L10n.planDatesWhen.string(entry.course, when)
    }

    // MARK: Per kind

    private func sectionTitle(_ kind: CalendarItem.Kind) -> String {
        switch kind {
        case .classSession: L10n.calendarClasses.string
        case .exam: L10n.calendarExams.string
        case .assignment: L10n.calendarAssignments.string
        case .project: L10n.calendarProjects.string
        case .other: L10n.calendarOther.string
        }
    }

    private func hint(_ kind: CalendarItem.Kind) -> String {
        switch kind {
        case .classSession, .other: L10n.calendarHintStart.string
        case .exam: L10n.calendarHintExam.string
        case .assignment: L10n.calendarHintAssignment.string
        case .project: L10n.calendarHintProject.string
        }
    }

    private func symbol(_ kind: CalendarItem.Kind) -> String {
        switch kind {
        case .classSession: "book.fill"
        case .exam: "graduationcap.fill"
        case .assignment: "doc.text.fill"
        case .project: "folder.fill"
        case .other: "checklist"
        }
    }

    private func tint(_ kind: CalendarItem.Kind) -> Color {
        switch kind {
        case .classSession: ColorTokens.primary
        case .exam: ColorTokens.warningText
        case .assignment: ColorTokens.successText
        case .project: ColorTokens.Subject.rose
        case .other: ColorTokens.textSecondary
        }
    }
}

#Preview("F06 Calendar") {
    NavigationStack {
        CalendarView(planStore: InMemoryStudyPlanStore(), store: InMemoryCalendarItemStore())
    }
}
