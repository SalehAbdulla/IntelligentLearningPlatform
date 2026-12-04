//
//  ProgressSubjectDetailView.swift
//  StudyForge
//
//  F07 G10a — one subject's slice of the plan (Figma 1142:2).
//
//  WHAT IT SHOWS, AND WHY NOTHING ELSE
//  -----------------------------------
//  The numbers are the ones the snapshot already computes: percent, completed/total, minutes studied,
//  the next session, the last completed one. No new metric is derived here, so the detail screen
//  cannot disagree with the row that was tapped.
//
//  Copy: every label is either DATA (a subject name, a date) or an existing catalogue key. The screen
//  therefore ships without a single new string — see `F07-tasbeeh.md` §5 for the keys it would use if
//  the owner wants sentences.
//

import SwiftUI

struct ProgressSubjectDetailView: View {

    let subject: SubjectProgress

    /// Called when the student asks for more time on this subject.
    ///
    /// The caller resolves the tap against the plan's own subjects
    /// (`AddToPlanPlanner.resolve(subject:knownSubjects:)`) and opens F06's Add Study Time screen with
    /// the subject preselected. This view knows only the ONE subject it is showing, so it must not be
    /// the thing that decides whether that subject is real — that answer needs the whole snapshot.
    var onAddToPlan: (String) -> Void = { _ in }

    /// Called when the student asks for a quiz on this subject's weak material.
    ///
    /// The caller resolves it with `MakeQuizRouter.resolve(topic:subject:mastery:materials:)` and presents
    /// F05's generator through `MakeQuizPresenting` — already seeded with the material F07 chose. This view
    /// holds no material store and does not decide which document seeds the quiz.
    var onMakeQuiz: (SubjectProgress) -> Void = { _ in }

    /// Whether the "Make quiz" control is drawn. **It is not drawn until the owner supplies a key**, for the
    /// same reason as `addToPlanTitle`: there is no catalogue entry for it, and borrowing another screen's
    /// label would name an action this button does not perform.
    var makeQuizTitle: String = ""

    /// The control's visible title. **Empty by default, and the button is then not drawn.**
    ///
    /// There is no catalogue key for "Add to plan" on a subject. `coach.pathAddAll` says "Add all to
    /// plan" and names a different action (F15's study path), and `plan.addSubject` says "Add" for the
    /// wizard's subject chip — borrowing either would put a label on screen that describes something
    /// the button does not do. Rather than invent copy the owner has not approved, the control waits for
    /// one key; the mechanism behind it is finished and tested.
    var addToPlanTitle: String = ""

    private let calendar = Calendar.current

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s6) {
                header

                VStack(alignment: .leading, spacing: Spacing.s3) {
                    row(value: "\(subject.completedSessions)/\(subject.totalSessions)", label: nil)
                    row(value: L10n.planMinutes.string(subject.minutesStudied), label: nil)
                    if let next = subject.nextSessionAt {
                        row(value: dateText(next), label: nil)
                    }
                    if let last = subject.lastCompletedAt {
                        row(value: dateText(last), label: nil)
                    }
                }
                .padding(Spacing.s4)
                .background(ColorTokens.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))

                progressBar

                if !addToPlanTitle.isEmpty {
                    Button {
                        onAddToPlan(subject.subject)
                    } label: {
                        Label(addToPlanTitle, systemImage: "plus.circle")
                            .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityHint(Text(verbatim: subject.subject))
                }

                Spacer(minLength: 0)
            }
            .padding(Spacing.s5)
        }
        .background(ColorTokens.background.ignoresSafeArea())
        .navigationTitle(subject.subject)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(subject.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
            Spacer(minLength: Spacing.s2)
            Text(verbatim: "\(subject.percent)%")
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.primary)
        }
        .accessibilityElement(children: .combine)
    }

    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(ColorTokens.surfaceSunken)
                Capsule()
                    .fill(ColorTokens.primary)
                    .frame(width: max(0, min(1, subject.fraction)) * geometry.size.width)
            }
        }
        .frame(height: 8)
        .accessibilityValue(Text(verbatim: "\(subject.completedSessions)/\(subject.totalSessions)"))
    }

    private func row(value: String, label: String?) -> some View {
        HStack {
            if let label {
                Text(label)
                    .font(.sfBody)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
            Spacer(minLength: Spacing.s2)
            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
    }

    private func dateText(_ date: Date) -> String {
        ProgressExportBuilder.day(date, calendar: calendar)
    }
}
