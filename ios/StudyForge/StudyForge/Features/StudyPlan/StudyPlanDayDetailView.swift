//
//  StudyPlanDayDetailView.swift
//  StudyForge
//
//  G07 — "tap a day → day detail". Phase D of F06-N5.
//
//  A SHEET, NOT A PUSH. Day Detail answers a question about a day the student is already looking at,
//  so answering it in place keeps the month behind it and makes dismissal free — which is also what
//  makes the retained selection safe: the sheet has nothing to restore on the way back, because
//  `selectedDate` lives in the view model and was never moved (B1).
//
//  COPY: every word here already exists — `plan.minutes`, `plan.inProgress`, `plan.status.*`,
//  `plan.examDateLabel` and `common.done`. Nothing new is invented; the pluralised day header
//  ("3 sessions, 1 exam") is recorded as deferred because it needs an `L10n` key plus a
//  `.stringsdict` rule, and both files are outside M3's lane on this base.
//

import SwiftUI
import Foundation

extension StudyPlanViewModel.DayDetail: Identifiable {

    /// The day IS the identity.
    ///
    /// Keyed on anything else — a session list, a counter — the sheet could re-present itself after an
    /// action changed the contents of the same day, or after a month step that changed nothing.
    var id: Date { date }
}

struct StudyPlanDayDetailView: View {

    let viewModel: StudyPlanViewModel
    let detail: StudyPlanViewModel.DayDetail

    @Environment(\.dismiss) private var dismiss

    /// The session whose Session Detail (G08) sheet is open.
    @State private var openedSession: StudySession?

    /// Scaled, so a large Dynamic Type size grows the marker instead of clipping it.
    @ScaledMetric(relativeTo: .caption) private var dotSize: CGFloat = 5

    /// The same default calendar the rest of the feature uses — see `StudyPlanMonthView.calendar`.
    private var calendar: Calendar { StudyPlanCalendar.make() }

    private var screen: StudyPlanDayDetailScreen {
        StudyPlanDayDetailScreenBuilder.screen(
            detail: detail,
            calendar: calendar,
            emptyDayText: viewModel.noSessionsTitle,
            examMarkerText: L10n.planExamDateLabel.string
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s6) {
                    if screen.isEmpty {
                        // E9: "nothing planned" is designed content, not an error and not a blank.
                        Text(screen.accessibilitySummary)
                            .font(.sfCallout)
                            .foregroundStyle(ColorTokens.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        if !screen.sessions.isEmpty { sessionList }
                        if screen.hasExams { examList }
                    }
                }
                .padding(.horizontal, Layout.screenMargin)
                .padding(.bottom, Layout.screenMargin)
                .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, Layout.screenMargin)
        .background(ColorTokens.surface)
        .presentationDragIndicator(.visible)
        .sheet(item: $openedSession) { session in
            StudySessionDetailView(viewModel: viewModel, sessionId: session.id)
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(screen.title)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .accessibilityAddTraits(.isHeader)
                // E5: one focus stop carries the localised weekday, the full date AND the day's
                // summary. The summary is the same value the month cell speaks, so the two surfaces
                // cannot describe one day differently (the reasoning behind C3).
                .accessibilityValue(screen.accessibilitySummary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            Button(L10n.commonDone.string) { dismiss() }
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.primary)
                .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
        }
        .padding(.horizontal, Layout.screenMargin)
    }

    private var sessionList: some View {
        VStack(spacing: Spacing.s2) {
            ForEach(screen.sessions) { session in
                sessionRow(session)
            }
        }
    }

    /// One session. The whole row opens Session Detail (G08) by ID, so the sheet re-reads the live
    /// session instead of rendering a stale copy of it.
    private func sessionRow(_ session: StudyPlanDayDetailSession) -> some View {
        Button {
            if let model = viewModel.session(id: session.id) { openedSession = model }
        } label: {
            HStack(alignment: .top, spacing: Spacing.s3) {
                RoundedRectangle(cornerRadius: Radius.s)
                    .fill(ColorTokens.Subject.color(for: session.subject))
                    .frame(width: Spacing.s1, height: Spacing.s10)

                VStack(alignment: .leading, spacing: Spacing.s1) {
                    Text(session.subject)
                        .font(.sfBodyEmph)
                        .foregroundStyle(ColorTokens.textPrimary)
                        .strikethrough(session.status == .completed)

                    Text(rowDetail(session))
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)

                    if session.isInProgress {
                        Text(viewModel.inProgressTitle)
                            .font(.sfCaption)
                            .foregroundStyle(ColorTokens.primary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(viewModel.statusTitle(session.status))
                    .font(.sfCaption)
                    .foregroundStyle(ColorTokens.textTertiary)
            }
            .padding(Spacing.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
            .opacity(session.status == .skipped ? 0.6 : 1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(viewModel.sessionDetailTitle)
    }

    /// Duration and start time, in the same shape the week list already uses (`StudyPlanView:127`),
    /// so the two screens cannot describe one session differently.
    private func rowDetail(_ session: StudyPlanDayDetailSession) -> String {
        "\(L10n.planMinutes.string(session.estimatedMinutes)) · "
            + session.scheduledAt.formatted(date: .omitted, time: .shortened)
    }

    /// Exams are listed, never tappable: an exam has no detail screen in G07's scope, and a row that
    /// looks like a control but does nothing is worse than a row that reads as information.
    private var examList: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            ForEach(screen.exams) { exam in
                HStack(alignment: .top, spacing: Spacing.s3) {
                    Circle()
                        .fill(ColorTokens.warning)
                        .frame(width: dotSize, height: dotSize)
                        .padding(.top, Spacing.s2)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: Spacing.s1) {
                        Text(exam.subject)
                            .font(.sfBodyEmph)
                            .foregroundStyle(ColorTokens.textPrimary)
                        Text("\(L10n.planExamDateLabel.string) · \(exam.date.formatted(date: .omitted, time: .shortened))")
                            .font(.sfFootnote)
                            .foregroundStyle(ColorTokens.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

