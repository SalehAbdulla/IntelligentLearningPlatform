//
//  ProgressExportBuilder.swift
//  StudyForge
//
//  F07 G13 — turn a snapshot into the printed report, and render it to text.
//
//  TWO HONESTY RULES
//  -----------------
//  1  The range is CLAMPED to the days the snapshot actually holds. `history` is a twelve-week
//     window; asking for a year must not silently total six weeks' worth of minutes and present it as
//     a year. The clamp is reported in the document itself (the period row shows the clamped dates).
//  2  The range applies to ACTIVITY rows (minutes, active days). Mastery, streak, cards and quizzes
//     are CURRENT figures and say so — a report that mixed a 30-day window with an all-time number
//     without marking it would be misleading in the direction that flatters the student.
//
//  Dates are formatted by hand (year-month-day, zero-padded) rather than by a locale-bound formatter,
//  so the same input yields the same bytes on every machine — that is what makes "byte-identical"
//  assertable.
//

import Foundation

enum ProgressExportBuilder {

    static func build(
        snapshot: ProgressSnapshot,
        range: ProgressExportRange,
        options: ProgressExportOptions = ProgressExportOptions(),
        labels: ProgressExportLabels,
        calendar: Calendar = .current,
        now: Date,
        generatedAt: Date? = nil
    ) -> ProgressExportDocument {
        let (requestedStart, requestedEnd) = range.interval(calendar: calendar, now: now)

        // Clamp to the snapshot's own window, and never invert it.
        let firstDay = snapshot.history.first?.day ?? requestedStart
        let lastDay = snapshot.history.last?.day ?? requestedEnd
        let start = max(requestedStart, firstDay)
        let end = min(requestedEnd, lastDay)

        let inRange = end < start ? [] : snapshot.history.filter { $0.day >= start && $0.day <= end }
        let minutes = inRange.reduce(0) { $0 + $1.minutes }
        let activeDays = inRange.filter { $0.items > 0 }.count

        // `scope: .period` — these three are the only rows computed over the chosen window. Everything
        // appended below is a CURRENT figure and says so in the report (§3A of the delivery review).
        var rows: [ProgressExportRow] = [
            ProgressExportRow(
                id: "period",
                label: labels.period,
                value: "\(day(start, calendar: calendar)) – \(day(end, calendar: calendar))",
                scope: .period
            ),
            ProgressExportRow(id: "minutes", label: labels.minutes, value: "\(minutes)", scope: .period),
            ProgressExportRow(id: "activeDays", label: labels.activeDays, value: "\(activeDays)", scope: .period)
        ]

        if options.includeStudyPlan {
            rows.append(
                ProgressExportRow(
                    id: "sessions",
                    label: labels.sessionsCompleted,
                    value: "\(snapshot.sessionsCompleted)"
                )
            )
        }
        rows.append(ProgressExportRow(id: "mastery", label: labels.mastery, value: "\(snapshot.masteryPercent)%"))
        rows.append(ProgressExportRow(id: "streak", label: labels.streak, value: "\(snapshot.streakDays)"))
        if options.includeQuizzes {
            rows.append(ProgressExportRow(id: "quizzes", label: labels.quizzes, value: "\(snapshot.quizzesTaken)"))
        }
        if options.includeCards {
            rows.append(
                ProgressExportRow(
                    id: "cards",
                    label: labels.cards,
                    value: "\(snapshot.cardsMastered)/\(snapshot.cardsTotal)"
                )
            )
        }

        return ProgressExportDocument(
            title: labels.title,
            periodStart: start,
            periodEnd: end,
            generatedAt: generatedAt ?? now,
            rows: rows
        )
    }

    /// The plain-text rendering. One line per row, no trailing newline, `label: value`.
    static func render(_ document: ProgressExportDocument, calendar: Calendar = .current) -> String {
        let period = "\(day(document.periodStart, calendar: calendar)) – \(day(document.periodEnd, calendar: calendar))"
        let body = document.rows.map { "\($0.label): \($0.value)" }.joined(separator: "\n")
        return "\(document.title)\n\(period)\n\n\(body)"
    }

    /// `2026-11-01`, built from components so no locale can change it.
    static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 0
        let month = parts.month ?? 0
        let day = parts.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}
