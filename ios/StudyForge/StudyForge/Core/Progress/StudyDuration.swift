//
//  StudyDuration.swift
//  StudyForge
//
//  F07 — how the progress screen states a study duration: "0m", "45m", "2h", "1h 30m".
//
//  WHY NOT WHOLE HOURS
//  -------------------
//  The dashboard rounded minutes to whole hours, so a 45-minute session read "1 h" and two of them
//  read "2 h". A duration is a measurement: rounding it to the nearest hour makes short sessions
//  invisible and makes a weekly goal look closer than it is — and the student cannot reconcile the
//  figure with the sessions they actually finished.
//
//  WHY THREE CATALOGUE KEYS AND NOT ONE
//  ------------------------------------
//  "2h" and "1h 30m" are different sentences about a duration, and the unit words are copy — they
//  belong in the catalogue (`progress.durationHours` and friends), not inside a `String(format:)`
//  here. Three keys let a translator word each shape (hours only, minutes only, both) without any
//  grammar being assembled in code.
//
//  WHY `Parts` IS SEPARATE FROM `text`
//  -----------------------------------
//  The split is the arithmetic; the wording is the catalogue. Keeping them apart means the tests
//  can assert the split for every boundary case without depending on the bundle's language.
//

import Foundation

enum StudyDuration {

    /// A duration split into whole hours and the minutes left over.
    struct Parts: Equatable, Sendable {

        let hours: Int
        let minutes: Int

        /// "2h" — an exact number of hours, so there are no minutes to state.
        var isWholeHours: Bool { hours > 0 && minutes == 0 }

        /// "0m" / "45m" — under the first hour, so no hour figure at all.
        var isUnderAnHour: Bool { hours == 0 }

        /// The same duration counted in minutes, for a caller that wants the number.
        var totalMinutes: Int { hours * 60 + minutes }
    }

    /// Splits minutes into hours and minutes.
    ///
    /// A negative figure cannot be studied time, so it reads as zero rather than as a negative
    /// duration — a snapshot cannot produce one, but a subtraction in a future caller might.
    static func parts(fromMinutes minutes: Int) -> Parts {
        let clamped = max(0, minutes)
        return Parts(hours: clamped / 60, minutes: clamped % 60)
    }

    /// "0m", "45m", "2h", "1h 30m" — what the progress screen prints.
    static func text(fromMinutes minutes: Int) -> String {
        text(parts(fromMinutes: minutes))
    }

    /// The same text, from an already-split duration.
    static func text(_ parts: Parts) -> String {
        if parts.isUnderAnHour {
            return L10n.progressDurationMinutes.string(parts.minutes)
        }
        if parts.isWholeHours {
            return L10n.progressDurationHours.string(parts.hours)
        }
        return L10n.progressDurationHoursMinutes.string(parts.hours, parts.minutes)
    }
}
