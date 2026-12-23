//
//  ProgressSubjectDetailView.swift
//  StudyForge
//
//  F07 G10a — one subject's slice of the plan (Figma 1142:2).
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND NOW REACHABLE by tapping a
//  subject row on the Plan tab, then rebuilt to the 23 December 2026 design: a percentage and
//  "4 of 10 sessions done", a bar split by session status, four labelled tiles, time studied, the
//  next and last sessions, the adherence note, and a route to the study plan.
//
//  WHAT IT SHOWS, AND WHY NOTHING ELSE
//  -----------------------------------
//  The numbers are the ones the snapshot already computes: percent, completed/total, the four status
//  counts, minutes studied, the next session, the last completed one. No new metric is derived here,
//  so the detail screen cannot disagree with the row that was tapped.
//
//  EVERY FIGURE HERE IS ADHERENCE. `SubjectProgress.percent` is sessions done / sessions planned, so
//  the screen says so in words. The mastery badges read quiz topics for exactly this reason, and the
//  note under the tiles is what stops the two being confused.
//
//  STATUS IS NEVER SHOWN BY COLOUR ALONE. The split bar carries no words, so the four tiles beneath
//  it name each bucket with its count — the bar is the picture of the four tiles, not a second,
//  wordless claim.
//
//  NO CLOCK IS READ. `nextSessionAt` and `lastCompletedAt` are computed by `ProgressCalculator` from
//  an injected `now`, so this view renders values instead of asking the device what time it is.
//

import SwiftUI

struct ProgressSubjectDetailView: View {

    let subject: SubjectProgress

    /// Held for the "Open study plan" row, which pushes the same `StudyPlanView` the dashboard's own
    /// plan card opens. The route is the dashboard's, not a second one invented here.
    let studyPlans: any StudyPlanStore

    private let tileColumns = [GridItem(.adaptive(minimum: 140), spacing: Spacing.s3)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                header

                if subject.hasSessions {
                    Text(L10n.progressSubjectDoneOfTotal.string(
                        subject.completedSessions,
                        subject.totalSessions
                    ))
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                    StatusSplitBar(subject: subject)

                    statusTiles

                    factsCard

                    Text(L10n.progressSubjectAdherenceNote.string)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    // Board "Progress, empty": no bar and no percentage, because there is nothing to
                    // fill and a 0% would read as "planned, not done".
                    //
                    // NO FACTS CARD EITHER. It would print "0m" studied for a subject that never had
                    // a session — a measured-looking figure for something that was never measured.
                    Text(L10n.progressNoSessions.string)
                        .font(.sfCallout)
                        .foregroundStyle(ColorTokens.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                openStudyPlanRow

                Spacer(minLength: 0)
            }
            .padding(Spacing.s5)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface.ignoresSafeArea())
        .navigationTitle(subject.subject)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Header

    /// The subject's name and its percentage — or the note, never a zero it did not earn.
    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(subject.subject)
                .font(.sfTitleM)
                .foregroundStyle(ColorTokens.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            if subject.hasSessions {
                Text(L10n.progressMasteryValue.string(subject.percent))
                    .font(.sfTitleM)
                    .foregroundStyle(ColorTokens.primary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Status tiles

    /// Done / Skipped / Missed / Upcoming, each with its count — the legend for the split bar, and the
    /// reason the bar's colours are never read on their own.
    private var statusTiles: some View {
        LazyVGrid(columns: tileColumns, spacing: Spacing.s3) {
            tile(L10n.progressPlanDone.string, subject.doneSessions, ColorTokens.success)
            tile(L10n.progressPlanSkipped.string, subject.skippedSessions, ColorTokens.textTertiary)
            tile(L10n.progressPlanMissed.string, subject.missedSessions, ColorTokens.warning)
            tile(L10n.progressPlanUpcoming.string, subject.upcomingSessions, ColorTokens.primary)
        }
    }

    private func tile(_ label: String, _ count: Int, _ tint: Color) -> some View {
        HStack(spacing: Spacing.s2) {
            Circle()
                .fill(tint)
                .frame(width: Spacing.s2, height: Spacing.s2)
                .accessibilityHidden(true)

            Text(label)
                .font(.sfFootnote)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(count.formatted())
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .padding(Spacing.s3)
        .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.m))
        .accessibilityElement(children: .combine)
    }

    // MARK: Facts

    /// Time studied and the two session dates. A date row is omitted rather than printed empty when
    /// the plan holds no such session.
    private var factsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            row(
                label: L10n.progressSubjectTimeStudied.string,
                value: StudyDuration.text(fromMinutes: subject.minutesStudied)
            )

            if let next = subject.nextSessionAt {
                row(label: L10n.progressSubjectNextSession.string, value: dateText(next))
            }

            if let last = subject.lastCompletedAt {
                row(label: L10n.progressSubjectLastCompleted.string, value: dateText(last))
            }
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func row(label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(label)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textSecondary)

            Spacer(minLength: Spacing.s2)

            Text(value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    /// The dashboard's own route to the plan, so the student can act on what this screen states.
    private var openStudyPlanRow: some View {
        NavigationLink {
            StudyPlanView(store: studyPlans)
        } label: {
            HStack(spacing: Spacing.s2) {
                Text(L10n.progressOpenStudyPlan.string)
                    .font(.sfBodyEmph)
                    .foregroundStyle(ColorTokens.primary)

                Spacer(minLength: Spacing.s2)

                Image(systemName: "chevron.forward")
                    .font(.sfFootnote)
                    .foregroundStyle(ColorTokens.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// A session date, in the reader's own locale and calendar.
    ///
    /// Locale-aware on purpose: this is a date shown to a student, not a byte-stable field of an
    /// exported document, so it uses the system formatter rather than `ProgressExportBuilder.day`.
    private func dateText(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}

// MARK: - The split bar

/// One bar divided into the plan's four session statuses, in proportion, on one track.
///
/// Private to F07 on purpose — it is ONE screen's graphic, not a design-system component, exactly
/// like the plan card's `PlanRing`. It carries no words, which is why the four tiles under it must
/// stay: the bar is the picture of those four labelled counts, never the only statement of them.
private struct StatusSplitBar: View {

    let subject: SubjectProgress

    /// Never zero: the caller only draws this for a subject with sessions.
    private var total: Double { Double(max(1, subject.totalSessions)) }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                segment(subject.doneSessions, ColorTokens.success, in: proxy.size.width)
                segment(subject.skippedSessions, ColorTokens.textTertiary, in: proxy.size.width)
                segment(subject.missedSessions, ColorTokens.warning, in: proxy.size.width)
                segment(subject.upcomingSessions, ColorTokens.primary, in: proxy.size.width)
            }
            .clipShape(Capsule())
        }
        .frame(height: Spacing.s3)
        .accessibilityHidden(true)
    }

    /// A width in proportion to the count. The four counts sum to `totalSessions`, so the four
    /// widths sum to the track — a bucket with no sessions takes no room, and the bar is never
    /// stretched to fill a gap the plan does not have.
    private func segment(_ count: Int, _ tint: Color, in width: CGFloat) -> some View {
        Rectangle()
            .fill(tint)
            .frame(width: width * CGFloat(Double(count) / total))
    }
}

