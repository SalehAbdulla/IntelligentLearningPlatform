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
        subjectsHeading: String? = nil,
        layout: ProgressExportPageLayout = .a4Portrait,
        calendar: Calendar = .current
    ) -> Data {
        let body = ProgressExportLayout.lines(
            document: document,
            snapshot: snapshot,
            subjectsHeading: subjectsHeading
        )
        let pages = ProgressExportLayout.paginate(lines: body, layout: layout)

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
        subjectsHeading: String? = nil,
        layout: ProgressExportPageLayout = .a4Portrait,
        calendar: Calendar = .current
    ) throws -> URL {
        let data = makeData(
            document: document,
            snapshot: snapshot,
            labels: labels,
            subjectsHeading: subjectsHeading,
            layout: layout,
            calendar: calendar
        )
        let name = ProgressExportLayout.fileName(
            start: document.periodStart,
            end: document.periodEnd,
            calendar: calendar
        )
        let directory = FileManager.default.temporaryDirectory
        // A share sheet copies the file out; the temporary copy is ours to manage. Without this, every
        // re-render — and the sheet re-renders on each toggle — leaves a PDF behind for the life of the
        // process. The name is deterministic, so pruning the previous exports also guarantees the file
        // the sheet is handed is the one just generated, never a stale twin.
        prunePreviousExports(in: directory)
        let url = directory.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }

    /// Remove `progress-*.pdf` left in the temporary directory by an earlier render.
    private static func prunePreviousExports(in directory: URL) {
        let fileManager = FileManager.default
        guard let items = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        ) else { return }
        for item in items
        where item.lastPathComponent.hasPrefix("progress-") && item.pathExtension.lowercased() == "pdf" {
            try? fileManager.removeItem(at: item)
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

        // Every line is a single line. A subject name or a caption longer than its column is
        // truncated with an ellipsis rather than allowed to run under the right-aligned value —
        // "Advanced Mathematics for Engineers I…" must not swallow the number it sits beside.
        let singleLine = NSMutableParagraphStyle()
        singleLine.lineBreakMode = .byTruncatingTail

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
            .paragraphStyle: singleLine
        ]
        let headingAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: ink
        ]

        var y = CGFloat(layout.margin + layout.headerHeight)
        for line in lines {
            switch line {
            case .heading(let text):
                (text as NSString).draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: headingAttributes
                )
            case .row(let row):
                let valueSize = (row.value as NSString).size(withAttributes: rowAttributes)
                // The label is confined to the space the value leaves. Were it drawn at a fixed x it
                // would run underneath the value on any long subject name, which is the defect this
                // width exists to prevent.
                let labelWidth = max(48, right - valueSize.width - 16 - margin)
                (row.label as NSString).draw(
                    in: CGRect(x: margin, y: y, width: labelWidth, height: CGFloat(layout.rowHeight)),
                    withAttributes: rowAttributes
                )
                (row.value as NSString).draw(
                    at: CGPoint(x: right - valueSize.width, y: y),
                    withAttributes: rowAttributes
                )
            }
            y += CGFloat(layout.rowHeight)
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
