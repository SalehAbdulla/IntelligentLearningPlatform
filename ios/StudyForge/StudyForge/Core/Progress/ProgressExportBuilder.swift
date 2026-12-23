//
//  ProgressExportBuilder.swift
//  StudyForge
//
//  F07 G13 — turn a snapshot into the printed report, and render it to text.
//
//  TWO HONESTY RULES
//  -----------------
//  1  The range is CLAMPED to the days the snapshot actually holds. `history` is a 90-day window
//     (`ProgressCalculator.historyDays`); asking for a year must not silently total 90 days' worth
//     of minutes and present it as a year. The clamp is reported in the document itself (the
//     period row shows the clamped dates).
//  2  The range applies to ACTIVITY rows (minutes, active days). Plan completion, mastery, streak,
//     cards and quizzes are CURRENT figures and say so — a report that mixed a 30-day window with an
//     all-time number without marking it would be misleading in the direction that flatters the
//     student.
//
//  NO FIGURE IS INVENTED FOR A MEASUREMENT THAT DOES NOT EXIST. "No quizzes taken", "no cards" and
//  "no plan" each print `labels.unavailable` instead of a `0` the student would read as a result.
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

        // `scope: .period` — these three are the only rows computed over the chosen window.
        // Everything appended below is a CURRENT figure and says so.
        var rows: [ProgressExportRow] = [
            ProgressExportRow(
                id: "period",
                label: labels.period,
                value: "\(day(start, calendar: calendar)) – \(day(end, calendar: calendar))",
                scope: .period
            ),
            // A measured zero is printed as `0`: "you studied nothing in this window" is an answer,
            // unlike a missing figure. Minutes and active days are counted from the same day map the
            // dashboard's bars read, so the two screens cannot disagree.
            ProgressExportRow(id: "minutes", label: labels.minutes, value: "\(minutes)", scope: .period),
            ProgressExportRow(id: "activeDays", label: labels.activeDays, value: "\(activeDays)", scope: .period)
        ]

        if options.includeStudyPlan {
            rows.append(
                ProgressExportRow(
                    id: "planCompletion",
                    label: labels.planCompletion,
                    // `PlanCompletion` is `nil` when there is no plan or it holds no sessions, so an
                    // absent plan reports absence rather than "0 of 0 sessions".
                    value: snapshot.planCompletion.map {
                        String(format: labels.planCompletionValue, $0.done, $0.total)
                    } ?? labels.unavailable
                )
            )
        }

        rows.append(
            ProgressExportRow(
                id: "mastery",
                label: labels.mastery,
                // The BLENDED figure the dashboard's header shows, and only when learning evidence
                // produced it — `hasMasteryEvidence` is the snapshot's own statement of that.
                value: snapshot.hasMasteryEvidence
                    ? "\(snapshot.masteryPercent)%"
                    : labels.unavailable
            )
        )

        rows.append(
            ProgressExportRow(id: "streak", label: labels.streak, value: "\(snapshot.streakDays)")
        )

        if options.includeQuizzes {
            rows.append(
                ProgressExportRow(
                    id: "quizzes",
                    label: labels.quizzes,
                    value: snapshot.quizzesTaken > 0 ? "\(snapshot.quizzesTaken)" : labels.unavailable
                )
            )
        }

        if options.includeCards {
            rows.append(
                ProgressExportRow(
                    id: "cards",
                    label: labels.cards,
                    // The pair is unknown together, so it is reported together — "0/0" would read as a
                    // student with no cards rather than a deck store that has nothing in it.
                    value: snapshot.cardsTotal > 0
                        ? "\(snapshot.cardsMastered)/\(snapshot.cardsTotal)"
                        : labels.unavailable
                )
            )
        }

        return ProgressExportDocument(
            title: labels.title,
            periodStart: start,
            periodEnd: end,
            generatedAt: generatedAt ?? now,
            rows: rows,
            note: labels.adherenceNote
        )
    }

    /// The plain-text rendering. The title, the period, then one line per row, then the note when
    /// there is one. No trailing newline, `label: value`.
    static func render(_ document: ProgressExportDocument, calendar: Calendar = .current) -> String {
        let period = "\(day(document.periodStart, calendar: calendar)) – \(day(document.periodEnd, calendar: calendar))"
        var lines = [document.title, period, ""]
        lines.append(contentsOf: document.rows.map { "\($0.label): \($0.value)" })
        if let note = document.note, !note.isEmpty {
            lines.append("")
            lines.append(note)
        }
        return lines.joined(separator: "\n")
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
