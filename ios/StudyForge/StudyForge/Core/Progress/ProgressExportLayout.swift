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
//  No fonts, no colours, no copy. The page geometry below is the approved layout (A4 portrait, 48 pt
//  margins); the words all arrive from `ProgressExportLabels`, which the caller localises. This file
//  therefore adds no catalogue key of its own.
//

import Foundation

/// One drawable line of the report. The renderer decides how to draw each case; it does not decide
/// what is in it, so the order of the report is testable without a device.
enum ProgressExportLine: Equatable, Sendable {
    /// A section caption, drawn in the emphasis weight.
    case heading(String)
    /// A label/value pair, drawn left/right on one line.
    case row(ProgressExportRow)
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
    static func lines(
        document: ProgressExportDocument,
        snapshot: ProgressSnapshot?,
        subjectsHeading: String? = nil
    ) -> [ProgressExportLine] {
        var lines: [ProgressExportLine] = document.rows
            .filter { $0.id != "period" }
            .map { .row($0) }

        guard let snapshot, !snapshot.subjects.isEmpty else { return lines }

        if let subjectsHeading, !subjectsHeading.isEmpty {
            lines.append(.heading(subjectsHeading))
        }
        for subject in snapshot.subjects {
            lines.append(.row(ProgressExportRow(
                id: "subject-\(subject.subject)",
                label: subject.subject,
                value: "\(subject.completedSessions)/\(subject.totalSessions) · \(subject.minutesStudied)"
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
        guard !lines.isEmpty else { return [[]] }

        let capacity = layout.rowsPerPage
        var pages: [[ProgressExportLine]] = []
        var current: [ProgressExportLine] = []

        for line in lines {
            current.append(line)
            guard current.count >= capacity else { continue }

            // Carry a trailing heading onto the next page rather than ending this one with it. At a
            // capacity of one there is nowhere to carry it to, so it stays and the next page starts
            // clean — a one-line page is degenerate but not wrong.
            var carried: ProgressExportLine?
            if capacity > 1, case .heading = current[current.count - 1] {
                carried = current.removeLast()
            }
            if !current.isEmpty { pages.append(current) }
            current = carried.map { [$0] } ?? []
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
}
