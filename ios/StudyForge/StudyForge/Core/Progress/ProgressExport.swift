//
//  ProgressExport.swift
//  StudyForge
//
//  F07 G13 — the shape of an export, and nothing about how it is drawn.
//
//  WHY THE DOCUMENT IS A MODEL
//  ---------------------------
//  "Share as PDF" is a rendering concern; what the report SAYS is a data concern. Splitting them
//  means the content can be asserted on Windows — byte-for-byte, twice — while the PDF itself stays
//  a thin view-side renderer. It also means no layout, font or page size is invented here.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec). The envelope is unchanged;
//  the label set is adapted to what the CURRENT snapshot can state (see `ProgressExportLabels`).
//

import Foundation

/// The window an export covers. Inclusive at both ends by construction, so "1–7 November" contains
/// seven days rather than six.
enum ProgressExportRange: Equatable, Sendable {
    case last(days: Int)
    case custom(start: Date, end: Date)

    /// Ordered, inclusive, start-of-day bounds. A reversed custom range is normalised rather than
    /// rejected: it is the same window, and refusing it would make the picker's order a trap.
    func interval(calendar: Calendar, now: Date) -> (start: Date, end: Date) {
        switch self {
        case .last(let days):
            let span = max(1, days)
            let end = calendar.startOfDay(for: now)
            let start = calendar.date(byAdding: .day, value: -(span - 1), to: end) ?? end
            return (start, end)
        case .custom(let first, let second):
            let a = calendar.startOfDay(for: first)
            let b = calendar.startOfDay(for: second)
            return a <= b ? (a, b) : (b, a)
        }
    }
}

/// What to include. Every section defaults to included, so the student never loses a section they
/// asked for by forgetting to toggle it.
struct ProgressExportOptions: Equatable, Sendable {
    var includeStudyPlan = true
    var includeQuizzes = true
    var includeCards = true
}

/// What a row measures: the **selected period**, or the student's **current** standing.
///
/// This distinction is not cosmetic. `ProgressExportBuilder` computes minutes and active days over
/// the chosen window but plan completion, mastery, streak, cards and quizzes as all-time figures; a
/// report that printed them in one undifferentiated list would let a 30-day window look like it also
/// described a year-long streak. The row states which it is, and the layout groups by it.
enum ProgressExportScope: Equatable, Sendable {
    /// Computed over the selected range, and only over it.
    case period
    /// A figure as it stands now; deliberately NOT filtered by the range.
    case current
}

/// One printed line. `label` is already localised by the caller, so the document has no copy of its
/// own and this file needs no catalogue.
struct ProgressExportRow: Identifiable, Equatable, Sendable {
    let id: String
    let label: String
    let value: String

    /// Defaults to `.current` because that is the safer failure: a period-scoped figure mislabelled as
    /// current is a weaker claim than an all-time figure presented as if it belonged to 30 days.
    var scope: ProgressExportScope = .current
}

/// The document model — deterministic by construction: identical inputs produce identical rows and an
/// identical `render()` string, which is what the test asserts.
struct ProgressExportDocument: Equatable, Sendable {
    let title: String
    let periodStart: Date
    let periodEnd: Date
    let generatedAt: Date
    let rows: [ProgressExportRow]

    /// A sentence printed once at the foot of the report, or `nil` for none.
    ///
    /// Used for the one statement this report must never omit: the plan percentage measures
    /// COMPLETION, not mastery. It is a field rather than a row so it cannot be mistaken for a
    /// label/value pair, and optional so a caller with nothing to add prints nothing.
    var note: String? = nil

    var isEmpty: Bool { rows.isEmpty }
}

/// The localised strings the builder needs. Supplied by the caller, which reads `L10n`; the builder
/// itself never touches the catalogue, so a test can pass plain strings.
struct ProgressExportLabels: Equatable, Sendable {
    var title: String
    var period: String
    var minutes: String
    var activeDays: String

    /// The plan figure. Labelled "Plan completion" on purpose: `PlanCompletion.percent` is
    /// done / total sessions, which is ADHERENCE. Calling it mastery would be a false claim, and it
    /// is exactly the confusion the report's `note` line exists to prevent.
    var planCompletion: String
    /// `"%d of %d sessions"` — the counts behind `planCompletion`.
    var planCompletionValue: String

    var mastery: String
    var streak: String
    var quizzes: String
    var cards: String

    /// What a figure reads when its source could not be read — or was never measured.
    ///
    /// The report needs this for the same reason the dashboard does: a `0` in a PDF is a claim, and a
    /// claim the app cannot make about a plan it never loaded. Supplied by the caller like every other
    /// label, so the wording stays in the catalogue rather than in the builder.
    var unavailable: String

    /// The foot-of-report statement, typically "Adherence shows plan completion, not mastery."
    var adherenceNote: String? = nil
}
