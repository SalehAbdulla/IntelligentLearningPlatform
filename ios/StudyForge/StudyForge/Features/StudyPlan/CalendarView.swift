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
        HStack(spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(entry.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                Text(detail(entry))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                if entry.item == nil {
                    Text(L10n.calendarFromPlan.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)

            Spacer(minLength: Spacing.s2)

            if entry.kind != .classSession {
                Text(viewModel.daysLeftText(until: entry.date))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textPrimary)
            }
            if entry.item != nil {
                Button(role: .destructive) {
                    Task { await viewModel.delete(entry) }
                } label: {
                    Image(systemName: "trash")
                        .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ColorTokens.error)
                .accessibilityLabel(L10n.commonDelete.string + " " + entry.title)
            }
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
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
