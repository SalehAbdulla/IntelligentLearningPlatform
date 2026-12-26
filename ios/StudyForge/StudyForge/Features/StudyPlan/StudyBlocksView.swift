//
//  StudyBlocksView.swift
//  StudyForge
//
//  F06 — "Plan your day" (Blocks canvas). One day at a time: the day's chips, a section per part
//  of the day with its window on the right, the blocks already in it, and an inline form for a
//  new one.
//
//  WHY THE FORM IS INLINE
//  ----------------------
//  Adding a block is a two-field act on a screen that already shows the day it lands in. A modal
//  would cover the hours the student is trying to reason about, and cancelling would lose the day
//  they had selected. The form opens in place and closes in place.
//
//  WHY THE VALIDATION IS INVISIBLE AT FIRST
//  ----------------------------------------
//  `StudyBlocksViewModel.draftProblem` stays nil until "Add block" has been pressed once, so an
//  empty form is never pre-labelled as wrong. Once it has been pressed, the sentence stays visible
//  while the student fixes the fields — the same rule the wizard's custom-window picker follows.
//

import SwiftUI

struct StudyBlocksView: View {

    @State private var viewModel: StudyBlocksViewModel
    @Environment(\.dismiss) private var dismiss

    init(blocks: [StudyBlock], onChange: @escaping ([StudyBlock]) -> Void) {
        _viewModel = State(initialValue: StudyBlocksViewModel(blocks: blocks, onChange: onChange))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    dayChips

                    if viewModel.isDayEmpty && !viewModel.isAdding {
                        Text(viewModel.emptyTitle)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    sections

                    if viewModel.isAdding {
                        addForm
                    } else {
                        addRow
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.closeTitle) { dismiss() }
                }
            }
            .confirmationDialog(
                viewModel.deleteTitle,
                isPresented: Binding(
                    get: { viewModel.pendingDelete != nil },
                    set: { if !$0 { viewModel.cancelDelete() } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.pendingDelete
            ) { block in
                Button(viewModel.deleteActionTitle, role: .destructive) { viewModel.confirmDelete() }
                Button(viewModel.cancelTitle, role: .cancel) { viewModel.cancelDelete() }
            } message: { block in
                Text(viewModel.deleteMessage(for: block))
            }
        }
    }

    // MARK: Days

    /// Sat..Fri, in the order the week reads here — the same `AvailabilityWeek.displayOrder` and the
    /// same fixed-size chip as the wizard, so the two screens cannot disagree about a day.
    private var dayChips: some View {
        SFChipFlow(spacing: Spacing.s2, lineSpacing: Spacing.s2) {
            ForEach(AvailabilityWeek.displayOrder, id: \.self) { weekday in
                dayChip(weekday)
            }
        }
    }

    private func dayChip(_ weekday: Int) -> some View {
        let isSelected = viewModel.selectedDay == weekday

        return Button {
            viewModel.selectDay(weekday)
        } label: {
            Text(AvailabilityWeek.abbreviatedName(for: weekday))
                .font(.sfCaption)
                .lineLimit(1)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                .foregroundStyle(isSelected ? ColorTokens.onPrimaryContainer : ColorTokens.textPrimary)
                .background(
                    isSelected ? ColorTokens.primaryContainer : ColorTokens.surfaceVariant,
                    in: .capsule
                )
                .overlay {
                    Capsule()
                        .strokeBorder(
                            isSelected ? ColorTokens.primary : ColorTokens.outline,
                            lineWidth: isSelected ? 1.5 : 1
                        )
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AvailabilityWeek.wideName(for: weekday))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Sections

    /// One section per part of the day that has something in it, with the part's window on the
    /// right so the hours are readable without leaving the screen.
    @ViewBuilder
    private var sections: some View {
        ForEach(AvailabilityPart.allCases, id: \.self) { part in
            let partBlocks = viewModel.blocks(in: part)
            if !partBlocks.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(viewModel.partTitle(part))
                            .font(.sfSubhead)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Spacer(minLength: Spacing.s2)
                        Text(viewModel.partWindowText(part))
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .accessibilityElement(children: .combine)

                    ForEach(partBlocks) { block in
                        blockCard(block)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// "10:00-10:30 · Algorithms / Read chapter 3" — the card the design draws, with the delete
    /// affordance on its trailing edge.
    private func blockCard(_ block: StudyBlock) -> some View {
        HStack(alignment: .top, spacing: Spacing.s3) {
            VStack(alignment: .leading, spacing: Spacing.s1) {
                Text(block.rangeText)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)

                Text(block.title)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)

                if !block.task.isEmpty {
                    Text(block.task)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                // The one place the kind is spoken aloud: a class is not study time, and the week
                // screen will never show a session for it.
                if block.kind == .class {
                    Text(viewModel.kindTitle(block.kind))
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                viewModel.requestDelete(block)
            } label: {
                Image(systemName: "trash")
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.error)
                    .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(viewModel.deleteActionTitle): \(viewModel.blockHeading(block))")
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .contain)
    }

    // MARK: Add

    /// The dashed "+ Add block" row the design draws.
    private var addRow: some View {
        Button {
            viewModel.beginAdd()
        } label: {
            HStack(spacing: Spacing.s2) {
                Image(systemName: "plus")
                Text(viewModel.addTitle)
                    .font(.sfBodyEmph)
                Spacer(minLength: 0)
            }
            .foregroundStyle(ColorTokens.primary)
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.m)
                    .strokeBorder(
                        ColorTokens.outline,
                        style: StrokeStyle(lineWidth: 1, dash: [6, 4])
                    )
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// The inline form: from, to, subject, task, kind, then Add and Cancel.
    ///
    /// THE KIND PICKER IS A DEVIATION from the canvas, which has no such control: a class block is
    /// busy time the planner must never fill, and without a way to say "this one is a class" the
    /// conflict card and the scheduler's avoidance would have no input at all. One extra segmented
    /// control, reported as a deviation rather than hidden.
    private var addForm: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            timeRow(title: viewModel.fromTitle, selection: $viewModel.draftStartMinute)
            timeRow(title: viewModel.toTitle, selection: $viewModel.draftEndMinute)

            SFTextField(
                label: viewModel.subjectTitle,
                text: $viewModel.draftTitle,
                placeholder: viewModel.subjectTitle,
                submitLabel: .next,
                autocorrectionDisabled: false,
                onSubmit: {}
            )

            SFTextField(
                label: viewModel.taskTitle,
                text: $viewModel.draftTask,
                placeholder: viewModel.taskTitle,
                submitLabel: .done,
                autocorrectionDisabled: false,
                onSubmit: { viewModel.add() }
            )

            kindPicker

            if let problem = viewModel.problemText {
                Text(problem)
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.error)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: Spacing.s3) {
                Button(viewModel.cancelTitle) { viewModel.cancelAdd() }
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)
                    .frame(minHeight: Layout.minTouchTarget)

                SFPrimaryButton(title: viewModel.addTitle, isEnabled: viewModel.canSubmit) {
                    viewModel.add()
                }
            }
        }
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.l)
                .strokeBorder(ColorTokens.outline, lineWidth: 1)
        }
    }

    private func timeRow(title: String, selection: Binding<Int>) -> some View {
        HStack(spacing: Spacing.s3) {
            Text(title)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)

            Spacer(minLength: Spacing.s2)

            Picker(title, selection: selection) {
                ForEach(StudyBlocksViewModel.timeChoices, id: \.self) { minute in
                    Text(viewModel.timeText(minute)).tag(minute)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel(title)
        }
        .frame(minHeight: Layout.minTouchTarget)
    }

    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text(viewModel.kindTitle)
                .font(.sfSubhead)
                .foregroundStyle(ColorTokens.textSecondary)

            Picker(viewModel.kindTitle, selection: $viewModel.draftKind) {
                ForEach(StudyBlockKind.allCases) { kind in
                    Text(viewModel.kindTitle(kind)).tag(kind)
                }
            }
            .pickerStyle(.segmented)
        }
    }
}

// MARK: - Previews

#Preview("Blocks — one day") {
    StudyBlocksView(
        blocks: [
            StudyBlock(weekday: 6, startMinute: 10 * 60, durationMinutes: 30,
                       title: "Algorithms", task: "Read chapter 3"),
            StudyBlock(weekday: 6, startMinute: 17 * 60, durationMinutes: 120,
                       title: "Networks", kind: .class)
        ]
    ) { _ in }
}
