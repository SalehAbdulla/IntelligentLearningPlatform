//
//  StudyPlanAddSessionView.swift
//  StudyForge
//
//  F06 S05 (`748:2`) — the "Add session" sheet: pick a subject, a day, a start time and a length, see
//  exactly what will be created, then save.
//
//  WHY THE FORM IS A VALUE AND THIS FILE IS THIN
//  --------------------------------------------
//  Every rule lives in `ManualSessionValidator` and every default in `ManualSessionForm`; both are
//  Foundation-only and executed by `tools/tests/f06`. This view draws that state and forwards taps, so
//  there is nothing here that a Mac-only test would be the first to catch.
//
//  THE TWO WRITE GUARDS
//  --------------------
//  1. `isSaving` blocks a second tap while a write is in flight — a double-tap must not append two rows.
//  2. The draft is re-validated INSIDE `StudyPlan.withManualSession` at save time, not trusted from the
//     form's earlier check, because the sheet can sit open while the plan changes underneath it.
//
//  COPY
//  ----
//  The design labels four fields ("Subject", "Date", "Start time", "Duration"), a preview card
//  ("Session preview") and the actions ("Cancel", "Save"). Only "Duration" and "Cancel" exist in the
//  catalogue. So: the subject field is labelled by its own value, the day by `plan.scheduledFor`
//  ("Scheduled"), the start time by a clock symbol and the formatted time it stands for, and the actions
//  use `common.cancel` and `common.done`. No English is invented, and the exact keys to add are listed
//  in `research/testeting`'s owner patch (see `research/testing/F06-tasbeeh.md` §localisation).
//

import SwiftUI

struct StudyPlanAddSessionView: View {

    /// The screen's view model — the one owner of the store.
    let viewModel: StudyPlanViewModel

    /// The plan as it was when the sheet opened. Used only to SEED the defaults; every verdict is taken
    /// against the live plan, so a stale snapshot can never authorise a write.
    private let seededPlan: StudyPlan

    @State private var form: ManualSessionForm
    @State private var isSaving = false
    @State private var failure: AppError?
    @State private var shownValidation: ManualSessionValidation?

    @Environment(\.dismiss) private var dismiss

    private let calendar = Calendar.current
    private let now: Date = .now

    init(viewModel: StudyPlanViewModel, plan: StudyPlan, day: Date) {
        self.viewModel = viewModel
        self.seededPlan = plan
        _form = State(initialValue: ManualSessionForm(plan: plan, day: day, now: .now))
    }

    /// The live plan, or the seeded snapshot if the screen is being torn down.
    private var livePlan: StudyPlan { viewModel.plan ?? seededPlan }

    /// The verdict on the current form — recomputed on every change, so Save's enablement is always the
    /// same answer the write path will give.
    private var liveValidation: ManualSessionValidation {
        form.validation(in: livePlan, now: now, calendar: calendar)
    }

    /// What the sheet SHOWS: a save-time refusal if one just happened, otherwise the live verdict.
    ///
    /// The save-time verdict is kept only until the student changes a field, because editing produces a
    /// fresh live verdict and a stale refusal must not outlive the value that caused it (see `.onChange`).
    private var validation: ManualSessionValidation { shownValidation ?? liveValidation }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {

                    if let failure {
                        SFErrorBanner(error: failure, onRecover: nil)
                    }

                    fields

                    previewCard

                    if !validation.isValid {
                        issueList(validation)
                    }
                }
                .padding(Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(ColorTokens.surface)
            .navigationTitle(viewModel.addSessionTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.addSessionCancelTitle) { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.addSessionSaveTitle) { save() }
                        .disabled(!validation.isValid || isSaving)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isSaving)
        // The screen is announced by its title with the form's own controls in reading order; the two
        // icon-labelled fields carry a spoken value so VoiceOver names what it is showing.
        .onAppear { shownValidation = nil }
        // Any edit supersedes a save-time refusal: the values that caused it no longer exist.
        .onChange(of: form) { _, _ in shownValidation = nil }
    }

    // MARK: Fields

    private var fields: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {

            // SUBJECT — a menu over the plan's own subjects. "You may only add a session for a course
            // you are studying" is enforced by `ManualSessionValidator`; the control simply offers
            // nothing else, so the rule is unreachable from the UI and still checked underneath.
            Menu {
                ForEach(form.subjects, id: \.self) { subject in
                    Button {
                        form.select(subject: subject)
                    } label: {
                        if form.subject == subject {
                            Label(subject, systemImage: "checkmark")
                        } else {
                            Text(subject)
                        }
                    }
                }
            } label: {
                fieldRow(
                    symbol: "book.closed",
                    label: nil,
                    value: form.subject ?? "",
                    showsChevron: true
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(form.subject ?? "")
            .accessibilityAddTraits(.isButton)

            // DAY — bounded by the plan deadline and the subject's exam date, so the picker cannot
            // offer a day the validator would refuse.
            DatePicker(
                viewModel.addSessionDayTitle,
                selection: Binding(
                    get: { form.day },
                    set: { form.day = calendar.startOfDay(for: $0) }
                ),
                in: form.allowedDays(in: livePlan, now: now, calendar: calendar),
                displayedComponents: .date
            )
            .font(.sfBody)
            .tint(ColorTokens.primary)

            // START TIME — a menu of the hours the availability grid can hold. The label is the clock
            // symbol plus the time itself: `plan.startTime` has no key, and a time is its own label.
            Menu {
                ForEach(ManualSessionForm.startMinuteOptions, id: \.self) { minute in
                    Button {
                        form.startMinute = minute
                    } label: {
                        if form.startMinute == minute {
                            Label(viewModel.addSessionTimeTitle(minute), systemImage: "checkmark")
                        } else {
                            Text(viewModel.addSessionTimeTitle(minute))
                        }
                    }
                }
            } label: {
                fieldRow(
                    symbol: "clock",
                    label: nil,
                    value: viewModel.addSessionTimeTitle(form.startMinute),
                    showsChevron: true
                )
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(viewModel.addSessionTimeTitle(form.startMinute))
            .accessibilityAddTraits(.isButton)

            // DURATION — G04's own stepper range and step, so the sheet and the wizard cannot offer
            // different lengths.
            Stepper(
                value: Binding(
                    get: { form.durationMinutes },
                    set: { form.durationMinutes = SessionDurationRule.clamped($0) }
                ),
                in: SessionDurationRule.minimumMinutes...SessionDurationRule.maximumMinutes,
                step: SessionDurationRule.incrementMinutes
            ) {
                fieldRow(
                    symbol: "hourglass",
                    label: viewModel.addSessionDurationTitle,
                    value: viewModel.replanMinutesTitle(form.durationMinutes),
                    showsChevron: false
                )
            }
            .tint(ColorTokens.primary)
            .accessibilityValue(viewModel.replanMinutesTitle(form.durationMinutes))
        }
    }

    /// One field's chrome: symbol, optional caption, value, optional chevron.
    ///
    /// A shared helper rather than four near-identical `HStack`s, so the four fields cannot drift in
    /// height or padding — the defect the design system exists to prevent.
    private func fieldRow(
        symbol: String,
        label: String?,
        value: String,
        showsChevron: Bool
    ) -> some View {
        HStack(spacing: Spacing.s3) {
            Image(systemName: symbol)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.primary)
                .frame(width: Spacing.s5, alignment: .center)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                if let label {
                    Text(label)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                }
                Text(value)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
            }

            Spacer(minLength: Spacing.s2)

            if showsChevron {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(Spacing.s3)
        .frame(minHeight: Layout.minTouchTarget)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
    }

    // MARK: Preview (design: "Session preview", `862:18`)

    /// The card that says EXACTLY what Save will create.
    ///
    /// It is the sheet's most useful control: four separate fields are hard to hold in the head at once,
    /// and a preview line turns "19:00 + 45 min" into a statement the student can check. It disappears
    /// while the form would be refused, because there is nothing to preview yet.
    @ViewBuilder
    private var previewCard: some View {
        if let session = form.previewSession(in: livePlan, now: now, calendar: calendar) {
            HStack(alignment: .top, spacing: Spacing.s3) {
                RoundedRectangle(cornerRadius: Radius.s)
                    .fill(ColorTokens.Subject.color(for: session.subject))
                    .frame(width: Spacing.s1, height: Spacing.s10)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(session.subject)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .lineLimit(1)

                    HStack(spacing: Spacing.s1) {
                        Text(session.scheduledAt, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                        Text("·").accessibilityHidden(true)
                        Text(session.scheduledAt, format: .dateTime.hour().minute())
                        Text("·").accessibilityHidden(true)
                        Text(viewModel.replanMinutesTitle(session.estimatedMinutes))
                    }
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                }

                Spacer(minLength: 0)
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.surfaceVariant.opacity(0.6), in: .rect(cornerRadius: Radius.m))
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Refusals

    /// Every reason Save is unavailable, each as a SYMBOL plus the value that is wrong.
    ///
    /// All of them at once rather than one at a time: a sheet that reveals its objections singly makes
    /// the student re-open the form to discover the next problem. The wording is the VALUE itself
    /// ("Tue 10 Nov", "06:00") because none of the ten reasons has a catalogue key; the icon and colour
    /// carry the kind. The intended keys are listed in the owner's localisation patch.
    private func issueList(_ validation: ManualSessionValidation) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(validation.issues, id: \.self) { issue in
                HStack(spacing: Spacing.s2) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.error)
                        .accessibilityHidden(true)

                    Text(issueValue(issue))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.error)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(issueValue(issue))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s3)
        .background(ColorTokens.error.opacity(0.08), in: .rect(cornerRadius: Radius.m))
    }

    /// The value a refusal is about — the day, the time, the length or the subject, never a sentence.
    private func issueValue(_ issue: ManualSessionIssue) -> String {
        switch issue {
        case .unknownSubject:
            form.subject ?? ""
        case .invalidDuration:
            viewModel.replanMinutesTitle(form.durationMinutes)
        case .invalidStart, .outsideAvailability, .overlapsExisting:
            viewModel.addSessionTimeTitle(form.startMinute)
        case .crossesMidnight:
            // The end the session would run to — which is what makes it cross midnight.
            viewModel.addSessionTimeTitle(form.startMinute + form.durationMinutes)
        case .inThePast, .blockedDay:
            form.day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .afterDeadline:
            (livePlan.input.deadline ?? form.day)
                .formatted(.dateTime.day().month(.abbreviated).year())
        case .afterExam:
            (livePlan.input.examDates.first { $0.subject == form.subject }?.date ?? form.day)
                .formatted(.dateTime.day().month(.abbreviated).year())
        }
    }

    // MARK: Save

    private func save() {
        // Second line of defence against a double tap, alongside the toolbar button's own `disabled`.
        guard !isSaving else { return }

        isSaving = true
        failure = nil

        let draft = form.draft

        Task {
            let commit = await viewModel.addManualSession(draft)
            isSaving = false

            switch commit {
            case .saved:
                dismiss()
            case .rejected(let validation):
                // The plan changed under the sheet: show the fresh reasons and stay open, so the student
                // edits rather than losing what they typed.
                shownValidation = validation
            case .failed(let error):
                failure = error
            }
        }
    }
}

// MARK: - Previews

#Preview("S05 Add session") {
    let plan = StudyPlan(
        id: "p1",
        input: StudyPlanInput(
            subjects: ["Data Structures", "Databases"],
            weeklyHours: 6,
            deadline: Calendar.current.date(byAdding: .day, value: 7, to: .now),
            intensity: .balanced
        ),
        sessions: []
    )
    let viewModel = StudyPlanViewModel(store: InMemoryStudyPlanStore(seededWith: [plan]))
    return StudyPlanAddSessionView(viewModel: viewModel, plan: plan, day: .now)
        .task { await viewModel.load() }
}
