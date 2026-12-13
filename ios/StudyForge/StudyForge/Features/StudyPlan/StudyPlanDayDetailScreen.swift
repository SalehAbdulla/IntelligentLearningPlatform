//
//  StudyPlanDayDetailScreen.swift
//  StudyForge
//
//  G07 — Day Detail as VALUES. Phase D of F06-N5 ("tap day → day detail").
//
//  WHY THIS IS SEPARATE FROM THE CELL
//  ----------------------------------
//  A cell is a SUMMARY: at most three dots and a `+N`. A day detail is the ANSWER: every session,
//  every exam, in Phase A's total order (approved decision D2). Keeping them apart is why the cap
//  lives in the cell and never here — the handover's rule, restated where it is enforced.
//
//  NO NEW COPY. Nothing here invents a string: the date is a formatter's output, and the nouns a
//  student reads ("45 min", "Not started", "Scheduled") come from keys that already exist and are
//  applied by the view. The ideal copy for a day header ("3 sessions, 1 exam") needs a plural rule
//  and therefore `L10n` + both `.strings` + the `.stringsdict` — out of lane on this base, recorded
//  as deferred rather than smuggled in as a bare key.
//

import Foundation

/// One session row on the Day Detail screen — facts only, no copy.
struct StudyPlanDayDetailSession: Identifiable, Equatable, Sendable {

    /// The persisted session id, so Session Detail (G08) is opened by identity and never re-derived.
    let id: String

    let subject: String

    /// The persisted start instant — formatted by the view with the screen's own calendar.
    let scheduledAt: Date

    let estimatedMinutes: Int
    let status: StudySessionStatus

    /// Whether the student has started and not finished (G08's "In progress").
    let isInProgress: Bool
}

/// One exam row on the Day Detail screen — facts only, no copy.
struct StudyPlanDayDetailExam: Identifiable, Equatable, Sendable {

    let subject: String
    let date: Date

    /// Stable across renders and unique even for the degenerate two-identical-exams case, because
    /// `CourseExam` carries no id and de-duplicates nothing (`StudyPlanMonthGridBuilder.orderedExams`
    /// records the same fact). Keying on the subject alone would collapse two rows into one.
    var id: String { "\(subject)|\(date.timeIntervalSinceReferenceDate)" }
}

/// The Day Detail screen as one value.
struct StudyPlanDayDetailScreen: Equatable, Sendable {

    /// The day being described, at the start of that day.
    let date: Date

    /// The heading: the full date, formatted (`Tuesday 6 October 2026`), never a hand-written name.
    let title: String

    /// Every session on the day, in Phase A's order (D2).
    let sessions: [StudyPlanDayDetailSession]

    /// Every exam falling on the day, in Phase A's order.
    let exams: [StudyPlanDayDetailExam]

    /// `true` when the day has neither a session nor an exam — E9's designed empty state, not an error.
    let isEmpty: Bool

    /// One sentence for VoiceOver, describing the whole day. Reuses the month cell's composition so
    /// the two surfaces cannot describe the same day differently (the same reasoning as C3).
    let accessibilitySummary: String

    /// The exam section is drawn only when there is an exam; named so the view never decides it.
    var hasExams: Bool { !exams.isEmpty }
}

/// Builds the Day Detail values from Phase B's `StudyPlanViewModel.DayDetail`.
enum StudyPlanDayDetailScreenBuilder {

    /// The screen for one day.
    ///
    /// - Parameters:
    ///   - detail: Phase B's projection — already the whole day, already ordered.
    ///   - calendar: the screen's calendar; `style(for:)` pins Gregorian + the device zone/locale.
    ///   - emptyDayText: existing "No sessions scheduled" copy (`L10n.planNoSessions`).
    ///   - examMarkerText: existing exam label (`L10n.planExamDateLabel`).
    static func screen(
        detail: StudyPlanViewModel.DayDetail,
        calendar: Calendar,
        emptyDayText: String,
        examMarkerText: String
    ) -> StudyPlanDayDetailScreen {
        let resolved = StudyPlanCalendar.normalized(calendar)

        let sessions = detail.sessions.map { session in
            StudyPlanDayDetailSession(
                id: session.id,
                subject: session.subject,
                scheduledAt: session.scheduledAt,
                estimatedMinutes: session.estimatedMinutes,
                status: session.status,
                isInProgress: session.isInProgress
            )
        }

        let exams = detail.exams.map { exam in
            StudyPlanDayDetailExam(subject: exam.subject, date: exam.date)
        }

        return StudyPlanDayDetailScreen(
            date: detail.date,
            title: StudyPlanMonthScreenBuilder.style(for: resolved)
                .weekday(.wide).day().month(.wide).year()
                .format(detail.date),
            sessions: sessions,
            exams: exams,
            isEmpty: detail.isEmpty,
            accessibilitySummary: StudyPlanMonthScreenBuilder.accessibilityValue(
                sessionTimes: sessions.map(\.scheduledAt),
                hasExam: !exams.isEmpty,
                emptyDayText: emptyDayText,
                examMarkerText: examMarkerText,
                calendar: resolved
            )
        )
    }
}
