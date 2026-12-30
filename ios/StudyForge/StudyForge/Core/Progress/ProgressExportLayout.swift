//
//  ProgressExportLayout.swift
//  StudyForge
//
//  F07 G13 — how the approved A4 page is divided, and which line goes on which page.
//
//  WHY THIS IS SEPARATE FROM THE RENDERER
//  --------------------------------------
//  `UIGraphicsPDFRenderer` cannot run off-device, so anything that lived inside it could only ever be
//  claimed. The two decisions that actually go wrong in a paged report — where the page breaks and
//  what the footer says — are arithmetic, so they live here, in Foundation only, and are asserted on
//  Windows. The renderer is then a thin loop that draws lines it is handed.
//
//  WHAT IS DELIBERATELY NOT HERE
//  -----------------------------
//  No fonts, no colours, and no NEW copy. The page geometry below is the approved layout (A4 portrait,
//  48 pt margins). Metric rows take their words from `ProgressExportLabels`, which the caller
//  localises; the two per-artefact blocks (subject rows, contributions) read the keys the owner has
//  already approved, the same way the dashboard does, so this file invents no catalogue key.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec), with one addition: a `note`
//  line, so the report can state in words what its plan percentage measures (see `ProgressExport`).
//

import Foundation

/// One drawable line of the report. The renderer decides how to draw each case; it does not decide
/// what is in it, so the order of the report is testable without a device.
enum ProgressExportLine: Equatable, Sendable {
    /// A section caption, drawn in the emphasis weight.
    case heading(String)
    /// A label/value pair, drawn left/right on one line.
    case row(ProgressExportRow)
    /// A full-width sentence, drawn in the muted weight.
    ///
    /// Added for the one statement the report must not omit: the plan figure is COMPLETION, not
    /// mastery. It is its own case rather than a label/value row so the renderer can size it full
    /// width and wrap it, and so a test can find it without depending on an empty value.
    ///
    /// It carries one more sentence: the empty state of a section that has no rows. A heading with
    /// nothing beneath it reads on paper as a defect, so "nothing saved yet" is printed as a muted
    /// sentence under that heading rather than as a label/value pair with an empty value.
    case note(String)
}

/// The approved page: A4 portrait. Doubles rather than `CGFloat` so the type-checking harness can
/// compile this file on a platform without CoreGraphics.
struct ProgressExportPageLayout: Equatable, Sendable {
    let width: Double
    let height: Double
    let margin: Double
    /// Reserved on every page for the title, the period and the rule beneath them.
    let headerHeight: Double
    /// Reserved at the foot for the generation date and the page indicator.
    let footerReserve: Double
    let rowHeight: Double

    static let a4Portrait = ProgressExportPageLayout(
        width: 595.28,          // 210 mm at 72 dpi
        height: 841.89,         // 297 mm at 72 dpi
        margin: 48,
        headerHeight: 96,
        footerReserve: 36,
        rowHeight: 18
    )

    /// The room a page has for lines once the chrome is removed.
    var contentHeight: Double { max(rowHeight, height - (margin * 2) - headerHeight - footerReserve) }

    /// How many lines fit on one page. Never zero: a page that can hold nothing cannot be paginated.
    var rowsPerPage: Int { max(1, Int(contentHeight / rowHeight)) }

    /// The page count for a body of `lineCount` lines. A report with no lines is still ONE page — the
    /// header and footer must print, because an empty export is a statement, not a blank sheet.
    func pageCount(forLineCount lineCount: Int) -> Int {
        guard lineCount > 0 else { return 1 }
        return Int((Double(lineCount) / Double(rowsPerPage)).rounded(.up))
    }

    /// `1 / 3`. Digits and a separator only — a "Page" prefix would need a catalogue key the owner has
    /// not approved, and the position in the footer already says what the number is.
    static func pageIndicator(_ page: Int, of total: Int) -> String { "\(page) / \(total)" }
}

enum ProgressExportLayout {

    /// Assemble the report body in reading order.
    ///
    /// - The `period` metric row is dropped: the period is printed in the header, and printing it twice
    ///   on one page reads like two different periods.
    /// - Subject rows are included only when the caller supplies a snapshot that has subjects, and they
    ///   carry numbers only (`completed/total · minutes`) so no word is invented for them. When the
    ///   owner adds a heading key, pass it as `subjectsHeading` and nothing else changes.
    /// - Contribution rows are the artefacts `ContributionLog` derives — a saved summary, a deck, a
    ///   quiz attempt — printed under the catalogue's own heading. The THREE states are distinct on
    ///   purpose: `nil` (nobody passed a list) leaves the section out, `[]` (the stores were read and
    ///   are empty) prints the catalogue's empty sentence, and a non-empty list prints one row per
    ///   artefact. "Not read yet" must never be reported as "nothing made".
    /// - `note` is printed LAST, under both blocks, because it qualifies the plan figure above it
    ///   rather than introducing a section.
    ///
    /// `calendar` is taken rather than read inline for the contribution dates: a date is printed in
    /// the report's own byte-stable `2026-11-04` form, so the same report must not change because the
    /// device's calendar did.
    static func lines(
        document: ProgressExportDocument,
        snapshot: ProgressSnapshot?,
        contributions: [Contribution]? = nil,
        periodHeading: String? = nil,
        currentHeading: String? = nil,
        subjectsHeading: String? = nil,
        calendar: Calendar = .current
    ) -> [ProgressExportLine] {
        let body = document.rows.filter { $0.id != "period" }
        let periodRows = body.filter { $0.scope == .period }.map { ProgressExportLine.row($0) }
        let currentRows = body.filter { $0.scope == .current }.map { ProgressExportLine.row($0) }

        var lines: [ProgressExportLine] = []
        if !periodRows.isEmpty {
            if let periodHeading, !periodHeading.isEmpty { lines.append(.heading(periodHeading)) }
            lines.append(contentsOf: periodRows)
        }
        if !currentRows.isEmpty {
            if let currentHeading, !currentHeading.isEmpty { lines.append(.heading(currentHeading)) }
            lines.append(contentsOf: currentRows)
        }

        // Subject rows are CURRENT plan totals — `SubjectProgress` is not filtered by the export range —
        // so they belong with the current figures, never under the period heading. A subject's
        // "1 of 4 sessions · 45 min" describes the plan as it stands, and the code says so rather than
        // implying that those 45 minutes fell inside the chosen window.
        //
        // UNITS ON EVERY NUMBER. The row used to print a bare "1/4 · 45", which is a puzzle on a page
        // read on its own: the report does not carry the screen's legends, so each figure has to say
        // what it counts. Both halves come from the catalogue, so neither word is spelled here.
        if let snapshot, !snapshot.subjects.isEmpty {
            if let subjectsHeading, !subjectsHeading.isEmpty {
                lines.append(.heading(subjectsHeading))
            }
            for subject in snapshot.subjects {
                let sessions = L10n.progressExportPlanCompletionValue.string(
                    subject.completedSessions, subject.totalSessions
                )
                let minutes = L10n.progressExportSubjectMinutes.string(subject.minutesStudied)
                lines.append(.row(ProgressExportRow(
                    id: "subject-\(subject.subject)",
                    label: subject.subject,
                    value: L10n.progressExportSubjectValue.string(sessions, minutes),
                    scope: .current
                )))
            }
        }

        // "Your contributions" — every artefact the student made, from the same `ContributionLog`
        // derivation the screen shows, so the PDF and the screen cannot disagree about what exists.
        //
        // CURRENT in scope, like `cards` and `quizzes`: an artefact is listed as it stands now rather
        // than clipped to the export window, and the row says so. It is built here rather than from
        // `document.rows` for the same reason the subject rows are — the lines are derived per
        // artefact, and the document itself is a fixed list of figures.
        if let contributions {
            lines.append(.heading(L10n.progressContributions.string))
            if contributions.isEmpty {
                // A heading with nothing under it reads on paper as a defect. The catalogue already
                // has the sentence the screen prints for this case, so it is reused rather than
                // reworded: one absence, one sentence.
                lines.append(.note(L10n.progressContributionsEmpty.string))
            } else {
                lines.append(contentsOf: contributionRows(contributions, calendar: calendar))
            }
        }

        if let note = document.note, !note.isEmpty {
            lines.append(.note(note))
        }
        return lines
    }

    /// One row per contribution, under a heading per course.
    ///
    /// ORDERED HERE, not by the caller: courses alphabetically, each course's artefacts newest first,
    /// and the artefact id breaking a same-day tie — so two runs, and two callers passing the same
    /// work in different orders, cannot produce two different pages. The screen can group by month
    /// because it scrolls; a page has no month subheadings, so the course is the only grouping the
    /// report prints and the date travels beside each row instead.
    ///
    /// The value is the artefact's date in the report's byte-stable `2026-11-04` form — the same form
    /// the period line uses — so no locale can change what the paper says.
    private static func contributionRows(
        _ contributions: [Contribution],
        calendar: Calendar
    ) -> [ProgressExportLine] {
        let ordered = contributions.sorted { left, right in
            if left.course != right.course { return left.course < right.course }
            if left.date != right.date { return left.date > right.date }
            return left.id < right.id
        }

        var lines: [ProgressExportLine] = []
        var course: String?
        for item in ordered {
            if item.course != course {
                course = item.course
                lines.append(.heading(item.course))
            }
            lines.append(.row(ProgressExportRow(
                id: "contribution-\(item.id)",
                label: item.title,
                value: ProgressExportBuilder.day(item.date, calendar: calendar),
                scope: .current
            )))
        }
        return lines
    }

    /// Split the body into pages of at most `layout.rowsPerPage` lines, keeping order.
    ///
    /// A `heading` is never left as the last line of a page: if one would fall there it moves to the
    /// next page with the rows it introduces. A caption stranded at the foot of a page is the classic
    /// paged-report defect, and it costs one line of arithmetic to avoid.
    static func paginate(
        lines: [ProgressExportLine],
        layout: ProgressExportPageLayout = .a4Portrait
    ) -> [[ProgressExportLine]] {
        let heights = Array(repeating: layout.rowHeight, count: lines.count)
        return paginate(lines: lines, heights: heights, layout: layout)
    }

    /// Split the body using each line's **measured** height, so a wrapped subject name consumes the
    /// two or three lines it actually occupies instead of being counted as one.
    ///
    /// A `heading` is still never left at the foot of a page: it is carried forward with the rows it
    /// introduces. A line taller than the page is given a page of its own rather than looped forever.
    static func paginate(
        lines: [ProgressExportLine],
        heights: [Double],
        layout: ProgressExportPageLayout = .a4Portrait
    ) -> [[ProgressExportLine]] {
        guard !lines.isEmpty else { return [[]] }

        let bounds = layout.contentHeight
        var pages: [[ProgressExportLine]] = []
        var current: [ProgressExportLine] = []
        var currentHeights: [Double] = []
        var used = 0.0

        for (index, line) in lines.enumerated() {
            let height = heights.indices.contains(index) ? max(1, heights[index]) : layout.rowHeight

            if used + height > bounds, !current.isEmpty {
                var carriedLine: ProgressExportLine?
                var carriedHeight = 0.0
                if case .heading = current[current.count - 1] {
                    carriedLine = current.removeLast()
                    carriedHeight = currentHeights.removeLast()
                }
                if !current.isEmpty { pages.append(current) }
                current = carriedLine.map { [$0] } ?? []
                currentHeights = carriedLine == nil ? [] : [carriedHeight]
                used = carriedLine == nil ? 0 : carriedHeight
            }

            current.append(line)
            currentHeights.append(height)
            used += height
        }
        if !current.isEmpty { pages.append(current) }
        return pages.isEmpty ? [[]] : pages
    }

    /// `2026-11-01 – 2026-11-30`, built from components so no locale can change the bytes.
    static func periodText(start: Date, end: Date, calendar: Calendar = .current) -> String {
        "\(ProgressExportBuilder.day(start, calendar: calendar)) – \(ProgressExportBuilder.day(end, calendar: calendar))"
    }

    /// A deterministic file name, so two exports of the same window cannot silently overwrite a third
    /// and so the share sheet has something meaningful to show.
    static func fileName(start: Date, end: Date, calendar: Calendar = .current) -> String {
        "progress-\(ProgressExportBuilder.day(start, calendar: calendar))-to-\(ProgressExportBuilder.day(end, calendar: calendar)).pdf"
    }

    /// The height a line may ACTUALLY occupy on one page.
    ///
    /// Pagination already gives a line taller than the page a page of its own, but that only decides
    /// *which* page it lands on — it says nothing about whether the ink fits. Drawing such a line at its
    /// measured height prints straight through the footer and off the paper. This clamps the drawable
    /// rect, and `fitScale` decides how much the text must shrink to sit inside it.
    static func drawableHeight(_ measured: Double, in layout: ProgressExportPageLayout) -> Double {
        min(max(1, measured), layout.contentHeight)
    }

    /// True when a line cannot be drawn at its measured height on a single page.
    static func isClipped(_ measured: Double, in layout: ProgressExportPageLayout) -> Bool {
        measured > layout.contentHeight
    }

    /// The factor the text size must be multiplied by so the line FITS the page.
    ///
    /// `1` for anything that already fits; otherwise the exact ratio of the page's content height to the
    /// measured height. There is deliberately **no floor**, because a floor is what turns "fits" back into
    /// "clips": a floor of 0.5 would leave a 500 pt line 250 pt tall on a 120 pt page. Content therefore
    /// always fits after scaling, and the cost of an extreme line is *legibility* — which
    /// `isReadable(fitScale:)` reports, so the caller can record it instead of silently shipping 3 pt text.
    static func fitScale(forMeasured height: Double, in layout: ProgressExportPageLayout) -> Double {
        guard height > layout.contentHeight, height > 0 else { return 1 }
        return max(0.01, layout.contentHeight / height)
    }

    /// The smallest scale that keeps body text legible (about 6 pt from a 12 pt base).
    static let readableFloor = 0.5

    /// False when fitting a line required shrinking its text below `readableFloor`. The line still fits —
    /// this is a legibility warning for the caller and for this record, not a clipping condition.
    static func isReadable(fitScale scale: Double) -> Bool { scale >= readableFloor }
}

