//
//  ProgressExportPDFRenderer.swift
//  StudyForge
//
//  F07 G13 — draw the approved A4 report and hand it to the share sheet.
//
//  WHY THIS LIVES IN `Features/`, NOT `Core/`
//  ------------------------------------------
//  It imports UIKit. `Core/Progress` is compiled by the Windows harness, which has no UIKit — putting
//  this beside the model would make the model untestable off-device to gain nothing. So the drawing is
//  here and the decisions it depends on (page breaks, reading order, the period line, the file name)
//  are in `ProgressExportLayout`, which IS compiled and executed on Windows.
//
//  WHAT IT ADDS NO WORDS FOR
//  -------------------------
//  Every string drawn comes from `ProgressExportLabels`, which the caller localises. The page
//  indicator is `1 / 3` and the subject rows are `3/8 · 90` — numbers and separators, because inventing
//  a caption would be inventing a catalogue key the owner has not approved.
//

import SwiftUI
import UIKit

enum ProgressExportPDFRenderer {

    /// Render the document to PDF data. No file is written; this is the part that can be exercised
    /// without touching disk.
    static func makeData(
        document: ProgressExportDocument,
        snapshot: ProgressSnapshot?,
        labels: ProgressExportLabels,
        periodHeading: String? = nil,
        currentHeading: String? = nil,
        subjectsHeading: String? = nil,
        layout: ProgressExportPageLayout = .a4Portrait,
        calendar: Calendar = .current
    ) -> Data {
        let body = ProgressExportLayout.lines(
            document: document,
            snapshot: snapshot,
            periodHeading: periodHeading,
            currentHeading: currentHeading,
            subjectsHeading: subjectsHeading
        )
        // Heights are MEASURED, not assumed. A subject called "Advanced Mathematics for Engineers" wraps
        // to three lines; counting it as one row is how a paginated report overflows its footer.
        let heights = body.map { measuredHeight(of: $0, layout: layout) }
        let pages = ProgressExportLayout.paginate(lines: body, heights: heights, layout: layout)

        let bounds = CGRect(x: 0, y: 0, width: layout.width, height: layout.height)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: document.title,
            kCGPDFContextCreator as String: "StudyForge"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)

        return renderer.pdfData { context in
            for (index, pageLines) in pages.enumerated() {
                context.beginPage()
                draw(
                    document: document,
                    lines: pageLines,
                    layout: layout,
                    pageIndex: index,
                    pageCount: pages.count,
                    calendar: calendar
                )
            }
        }
    }

    /// Write the PDF to the temporary directory and return its URL, which is what the share sheet wants.
    static func writeFile(
        document: ProgressExportDocument,
        snapshot: ProgressSnapshot?,
        labels: ProgressExportLabels,
        periodHeading: String? = nil,
        currentHeading: String? = nil,
        subjectsHeading: String? = nil,
        layout: ProgressExportPageLayout = .a4Portrait,
        calendar: Calendar = .current
    ) throws -> URL {
        let data = makeData(
            document: document,
            snapshot: snapshot,
            labels: labels,
            periodHeading: periodHeading,
            currentHeading: currentHeading,
            subjectsHeading: subjectsHeading,
            layout: layout,
            calendar: calendar
        )
        let base = ProgressExportLayout.fileName(
            start: document.periodStart,
            end: document.periodEnd,
            calendar: calendar
        )
        // A UNIQUE file per export. A share sheet may still be reading the previous one; reusing a
        // deterministic name would overwrite a file that is in use and hand the user a truncated PDF.
        let stem = base.hasSuffix(".pdf") ? String(base.dropLast(4)) : base
        let unique = "\(stem)-\(UUID().uuidString.prefix(8)).pdf"
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent(unique)
        try data.write(to: url, options: .atomic)
        // Clean up only what is certainly finished with. One hour is far longer than any share sheet
        // interaction, and age — not name — is the test, so a concurrent export is never deleted.
        pruneFinishedExports(in: directory, olderThan: 3_600)
        return url
    }

    /// Remove `progress-*.pdf` older than `olderThan` seconds. A file that is being shared right now is
    /// seconds old and is therefore never a candidate.
    private static func pruneFinishedExports(in directory: URL, olderThan: TimeInterval) {
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        guard let items = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: keys
        ) else { return }

        let cutoff = Date().addingTimeInterval(-olderThan)
        for item in items
        where item.lastPathComponent.hasPrefix("progress-") && item.pathExtension.lowercased() == "pdf" {
            guard let values = try? item.resourceValues(forKeys: Set(keys)),
                  let modified = values.contentModificationDate,
                  modified < cutoff
            else { continue }
            try? fileManager.removeItem(at: item)
        }
    }
}

// MARK: Measurement

private extension ProgressExportPDFRenderer {

    static var rowFont: UIFont { .systemFont(ofSize: 12) }
    static var headingFont: UIFont { .systemFont(ofSize: 12, weight: .semibold) }

    /// The width of one laid-out line of text.
    static func width(of text: String, font: UIFont) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// The height `text` needs inside `width` when it wraps.
    static func height(of text: String, font: UIFont, width: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        let bounds = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font],
            context: nil
        )
        return bounds.height.rounded(.up)
    }

    /// How much vertical space a line requires. Rows wrap; a heading is one line but is measured anyway
    /// so the two kinds share one code path and one paginator.
    static func measuredHeight(of line: ProgressExportLine, layout: ProgressExportPageLayout) -> Double {
        let contentWidth = CGFloat(layout.width - (layout.margin * 2))
        let floor = CGFloat(layout.rowHeight)

        switch line {
        case .heading(let text):
            return Double(max(floor, height(of: text, font: headingFont, width: contentWidth)))
        case .row(let row):
            let valueWidth = width(of: row.value, font: rowFont)
            let labelWidth = max(48, contentWidth - valueWidth - 16)
            let labelHeight = height(of: row.label, font: rowFont, width: labelWidth)
            let valueHeight = height(of: row.value, font: rowFont, width: valueWidth)
            return Double(max(floor, max(labelHeight, valueHeight)))
        }
    }
}

// MARK: Drawing

private extension ProgressExportPDFRenderer {

    static func draw(
        document: ProgressExportDocument,
        lines: [ProgressExportLine],
        layout: ProgressExportPageLayout,
        pageIndex: Int,
        pageCount: Int,
        calendar: Calendar
    ) {
        let margin = CGFloat(layout.margin)
        let right = CGFloat(layout.width) - margin
        let ink = UIColor.label
        let muted = UIColor.secondaryLabel

        // Labels WRAP rather than truncate. A subject the student actually named ("Advanced Mathematics
        // for Engineers") is information, not an overflow to be clipped; the row grows to hold it and
        // the paginator is given the measured height.
        let wrapping = NSMutableParagraphStyle()
        wrapping.lineBreakMode = .byWordWrapping

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20, weight: .semibold),
            .foregroundColor: ink
        ]
        let periodAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: muted
        ]

        // The period is printed once, here — which is why the body drops its own `period` row.
        (document.title as NSString).draw(
            at: CGPoint(x: margin, y: margin),
            withAttributes: titleAttributes
        )
        let period = ProgressExportLayout.periodText(
            start: document.periodStart,
            end: document.periodEnd,
            calendar: calendar
        )
        (period as NSString).draw(
            at: CGPoint(x: margin, y: margin + 28),
            withAttributes: periodAttributes
        )

        let ruleY = margin + 52
        let rule = UIBezierPath()
        rule.move(to: CGPoint(x: margin, y: ruleY))
        rule.addLine(to: CGPoint(x: right, y: ruleY))
        rule.lineWidth = 0.5
        UIColor.separator.setStroke()
        rule.stroke()

        let rowAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: ink,
            .paragraphStyle: wrapping
        ]
        let headingAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: ink
        ]

        var y = CGFloat(layout.margin + layout.headerHeight)
        for line in lines {
            let lineHeight = CGFloat(measuredHeight(of: line, layout: layout))
            switch line {
            case .heading(let text):
                (text as NSString).draw(
                    in: CGRect(x: margin, y: y, width: right - margin, height: lineHeight),
                    withAttributes: headingAttributes
                )
            case .row(let row):
                let valueSize = (row.value as NSString).size(withAttributes: rowAttributes)
                // The label is confined to the space the value leaves, and may wrap inside it.
                let labelWidth = max(48, right - valueSize.width - 16 - margin)
                (row.label as NSString).draw(
                    in: CGRect(x: margin, y: y, width: labelWidth, height: lineHeight),
                    withAttributes: rowAttributes
                )
                (row.value as NSString).draw(
                    at: CGPoint(x: right - valueSize.width, y: y),
                    withAttributes: rowAttributes
                )
            }
            // Advance by what the line actually occupies, so a wrapped label never overlaps the row
            // beneath it and the last row can never run into the footer: the paginator reserved
            // `footerReserve` for exactly that.
            y += lineHeight
        }

        // Footer: the generation date on the left, the page indicator on the right.
        let footerAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9),
            .foregroundColor: muted
        ]
        let footerY = CGFloat(layout.height - layout.margin) - 12
        let generated = ProgressExportBuilder.day(document.generatedAt, calendar: calendar)
        (generated as NSString).draw(
            at: CGPoint(x: margin, y: footerY),
            withAttributes: footerAttributes
        )
        let indicator = ProgressExportPageLayout.pageIndicator(pageIndex + 1, of: pageCount)
        let indicatorSize = (indicator as NSString).size(withAttributes: footerAttributes)
        (indicator as NSString).draw(
            at: CGPoint(x: right - indicatorSize.width, y: footerY),
            withAttributes: footerAttributes
        )
    }
}
