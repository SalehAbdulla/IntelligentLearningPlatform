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
