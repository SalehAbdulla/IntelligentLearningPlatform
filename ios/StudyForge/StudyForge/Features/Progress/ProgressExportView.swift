//
//  ProgressExportView.swift
//  StudyForge
//
//  F07 G13 — the export sheet (Figma 1159:2).
//
//  NOT MOUNTED YET, for the same reason as the badge grid: four of its labels have no catalogue key,
//  and the PDF page layout is not specified anywhere. What is finished and tested is the CONTENT —
//  `ProgressExportBuilder` produces a deterministic document, and this view shares its text through
//  the system sheet. The PDF renderer is the one piece deliberately absent: inventing a page layout
//  would be inventing a requirement.
//

import SwiftUI

struct ProgressExportView: View {

    let viewModel: ProgressDashboardViewModel

    @State private var days = 30
    @State private var includePlan = true
    @State private var includeQuizzes = true
    @State private var includeCards = true

    /// The rendered A4 report, produced once per change of the sheet's own inputs. `nil` until the
    /// first render lands, and `nil` again if rendering throws — the button simply does not appear
    /// rather than offering a share that cannot complete.
    @State private var pdfURL: URL?

    /// Set when rendering throws. Shown with `SFErrorBanner`, which already renders an `AppError` with
    /// its own title, explanation and recovery label — the screen invents no copy of its own.
    @State private var exportError: AppError?

    /// Filled by the caller once the four keys exist; until then the sheet is not reachable.
    let labels: ProgressExportLabels

    private var document: ProgressExportDocument? {
        var options = ProgressExportOptions()
        options.includeStudyPlan = includePlan
        options.includeQuizzes = includeQuizzes
        options.includeCards = includeCards
        return viewModel.exportDocument(range: .last(days: days), options: options, labels: labels)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s5) {
            Picker("", selection: $days) {
                Text(verbatim: "7").tag(7)
                Text(verbatim: "30").tag(30)
                Text(verbatim: "90").tag(90)
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: Spacing.s3) {
                toggle($includePlan, systemImage: "calendar")
                toggle($includeQuizzes, systemImage: "checkmark.circle")
                toggle($includeCards, systemImage: "rectangle.on.rectangle")
            }

            if let exportError {
                SFErrorBanner(error: exportError, onRecover: { regeneratePDF() })
            }

            if let document, let pdfURL {
                ShareLink(item: pdfURL) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(minWidth: Layout.minTouchTarget, minHeight: Layout.minTouchTarget)
                }
                .accessibilityLabel(Text(verbatim: document.title))
            }

            Spacer(minLength: 0)
        }
        .padding(Spacing.s5)
        .background(ColorTokens.background.ignoresSafeArea())
        // One render per change of the sheet's inputs. `id` is a string of exactly the values the PDF
        // depends on, so toggling a switch re-renders and nothing else does.
        .task(id: exportFingerprint) { regeneratePDF() }
    }

    /// The inputs the rendered report depends on, in one comparable value.
    private var exportFingerprint: String {
        let start = document?.periodStart.timeIntervalSince1970 ?? 0
        let end = document?.periodEnd.timeIntervalSince1970 ?? 0
        return "\(days)|\(includePlan)|\(includeQuizzes)|\(includeCards)|\(start)|\(end)"
    }

    private func regeneratePDF() {
        guard let document else {
            pdfURL = nil
            exportError = nil
            return
        }
        do {
            pdfURL = try ProgressExportPDFRenderer.writeFile(
                document: document,
                snapshot: viewModel.snapshot,
                labels: labels
            )
            exportError = nil
        } catch {
            // No silent `try?`: a report the student asked for and did not get is a failure, and it has a
            // retry. The reference is what support can trace.
            pdfURL = nil
            exportError = .server(reference: "progress-export-failed")
        }
    }

    private func toggle(_ isOn: Binding<Bool>, systemImage: String) -> some View {
        Toggle(isOn: isOn) {
            Image(systemName: systemImage)
                .foregroundStyle(ColorTokens.textSecondary)
        }
        .toggleStyle(.switch)
        .frame(minHeight: Layout.minTouchTarget)
    }
}
