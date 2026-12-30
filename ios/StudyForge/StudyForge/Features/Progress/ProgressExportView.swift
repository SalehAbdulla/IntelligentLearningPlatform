//
//  ProgressExportView.swift
//  StudyForge
//
//  F07 G13 — the export sheet (Figma 1159:2).
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec), now reachable from the Plan
//  tab's "Export report" row.
//
//  THE PDF IS MADE ON THE DEVICE. `ProgressExportPDFRenderer` draws it with `UIGraphicsPDFRenderer`
//  and writes it to the app's temporary directory; nothing is uploaded and no new package is
//  involved. The file lives only as long as a share holds it (`ProgressExportFileStore`).
//
//  WHAT THE STUDENT SEES BEFORE SHARING is the report's own body, built by the same
//  `ProgressExportBuilder` + `ProgressExportLayout` the PDF draws from — so the preview cannot
//  describe a document different from the one handed to the share sheet. That includes the
//  "Your contributions" section, which is laid out from the very list the screen above renders.
//
//  THE CLOCK AND THE CALENDAR ARE INJECTED. `now` and `calendar` arrive from the dashboard, which
//  owns the single clock the whole Progress screen reads, so this file never asks the device what
//  time it is.
//

import SwiftUI

struct ProgressExportView: View {

    let snapshot: ProgressSnapshot

    /// The artefacts the student made, newest first — the report's "Your contributions" section.
    ///
    /// `nil` until the dashboard's contribution load has read the stores, which is a different fact
    /// from "the student has made nothing": the section is left out in the first case and prints its
    /// empty sentence in the second. An empty array here would be a claim about stores nobody opened.
    let contributions: [Contribution]?

    let calendar: Calendar
    let now: Date

    @State private var days = 30
    @State private var includePlan = true
    @State private var includeQuizzes = true
    @State private var includeCards = true

    /// True while the system share sheet is on screen.
    @State private var isSharing = false

    /// The rendered A4 report. `nil` until the first render lands, and `nil` again if rendering
    /// throws — the button then does not appear rather than offering a share that cannot complete.
    ///
    /// The token, not the URL, is what the screen holds: the file stays alive while a share is reading
    /// it and is deleted when this screen lets go, so a cancelled share cannot leak a file.
    @State private var share: ProgressExportFileStore.ShareToken?

    /// Set when rendering throws. Shown with `SFErrorBanner`, which renders an `AppError` with its own
    /// title, explanation and recovery label — the screen invents no copy of its own.
    @State private var exportError: AppError?

    private var options: ProgressExportOptions {
        var options = ProgressExportOptions()
        options.includeStudyPlan = includePlan
        options.includeQuizzes = includeQuizzes
        options.includeCards = includeCards
        return options
    }

    /// The localised labels the builder needs — every one from the catalogue.
    private var labels: ProgressExportLabels {
        ProgressExportLabels(
            title: L10n.progressExportTitle.string,
            period: L10n.progressExportPeriod.string,
            minutes: L10n.progressExportMinutes.string,
            activeDays: L10n.progressExportActiveDays.string,
            planCompletion: L10n.progressExportPlanCompletion.string,
            planCompletionValue: L10n.progressExportPlanCompletionValue.string,
            mastery: L10n.progressMastery.string,
            streak: L10n.progressStreak.string,
            quizzes: L10n.progressQuizzesTaken.string,
            cards: L10n.progressCardsMastered.string,
            unavailable: L10n.progressNotAvailable.string,
            adherenceNote: L10n.progressAdherenceNote.string
        )
    }

    private var document: ProgressExportDocument {
        ProgressExportBuilder.build(
            snapshot: snapshot,
            range: .last(days: days),
            options: options,
            labels: labels,
            calendar: calendar,
            now: now
        )
    }

    /// The body the PDF will draw, minus the period row (printed in the header, not as a figure).
    ///
    /// The contributions go through the same call the renderer makes, so the preview cannot promise a
    /// section the PDF does not print — or print one the preview omits.
    private var preview: [ProgressExportLine] {
        ProgressExportLayout.lines(
            document: document,
            snapshot: snapshot,
            contributions: contributions,
            calendar: calendar
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s5) {
                rangePicker
                toggles
                previewCard

                if let exportError {
                    SFErrorBanner(error: exportError, onRecover: { regenerate() })
                }

                if share != nil {
                    shareButton
                }

                Spacer(minLength: 0)
            }
            .padding(Spacing.s5)
            .frame(maxWidth: Layout.maxContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(ColorTokens.surface.ignoresSafeArea())
        .navigationTitle(L10n.progressExportTitle.string)
        .navigationBarTitleDisplayMode(.inline)
        // One render per change of the sheet's inputs. `id` is exactly the values the PDF depends on,
        // so toggling a switch re-renders and nothing else does.
        .task(id: fingerprint) { regenerate() }
        // THE OWNERSHIP EVENT. `UIActivityViewController` reports completion AND cancellation, so the
        // file is released when the share actually finishes rather than after an arbitrary delay.
        .sheet(isPresented: $isSharing) {
            if let share {
                ProgressExportShareSheet(url: share.url) { _ in
                    isSharing = false
                    // RE-RENDER, NOT RELEASE. `release(grace: 0)` set `share = nil`, and nothing in
                    // `fingerprint` changed while the sheet was open — so `.task(id:)` never ran again
                    // and the "Share as PDF" button disappeared for the rest of the visit.
                    // `regenerate()` starts by releasing the file the sheet was holding, then builds a
                    // fresh one, so the button stays put and the next share works.
                    regenerate()
                }
            }
        }
        // FALLBACK, for the case the sheet never presented (so no completion callback can arrive):
        // the file is released after a bounded delay rather than immediately, and `release` is a
        // no-op once the sheet has already released it.
        .onDisappear { release(grace: 600) }
    }

    // MARK: Controls

    /// 7 / 30 / 90 days, named rather than shown as bare numerals.
    private var rangePicker: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Picker(L10n.progressExportRangeLabel.string, selection: $days) {
                ForEach([7, 30, 90], id: \.self) { value in
                    Text(L10n.progressExportDays.string(value)).tag(value)
                }
            }
            .pickerStyle(.segmented)

            Text(ProgressExportLayout.periodText(
                start: document.periodStart,
                end: document.periodEnd,
                calendar: calendar
            ))
            .font(.sfFootnote)
            .foregroundStyle(ColorTokens.textSecondary)
        }
    }

    private var toggles: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            toggle($includePlan, title: L10n.progressExportIncludePlan.string, systemImage: "calendar")
            toggle($includeQuizzes, title: L10n.progressExportIncludeQuizzes.string, systemImage: "checkmark.circle")
            toggle($includeCards, title: L10n.progressExportIncludeCards.string, systemImage: "rectangle.on.rectangle")
        }
    }

    private func toggle(_ isOn: Binding<Bool>, title: String, systemImage: String) -> some View {
        Toggle(isOn: isOn) {
            Label(title, systemImage: systemImage)
                .font(.sfBody)
                .foregroundStyle(ColorTokens.textPrimary)
        }
        .toggleStyle(.switch)
        .frame(minHeight: Layout.minTouchTarget)
    }

    // MARK: Preview

    /// What will be printed, in reading order — the same lines the renderer paginates.
    private var previewCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s3) {
            ForEach(Array(preview.enumerated()), id: \.offset) { entry in
                switch entry.element {
                case .heading(let text):
                    Text(text)
                        .font(.sfFootnote)
                        .foregroundStyle(ColorTokens.textSecondary)
                case .row(let row):
                    previewRow(row)
                case .note(let text):
                    Text(text)
                        .font(.sfCaption)
                        .foregroundStyle(ColorTokens.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.s4)
        .background(ColorTokens.surfaceVariant, in: .rect(cornerRadius: Radius.l))
    }

    private func previewRow(_ row: ProgressExportRow) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s2) {
            Text(row.label)
                .font(.sfCallout)
                .foregroundStyle(ColorTokens.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: Spacing.s2)

            Text(row.value)
                .font(.sfBodyEmph)
                .foregroundStyle(ColorTokens.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Share

    private var shareButton: some View {
        Button {
            isSharing = true
        } label: {
            Label(L10n.progressExportShare.string, systemImage: "square.and.arrow.up")
                .font(.sfBodyEmph)
                .frame(maxWidth: .infinity, minHeight: Layout.minTouchTarget)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    /// The inputs the rendered report depends on, in one comparable value.
    private var fingerprint: String {
        let document = self.document
        return [
            "\(days)", "\(includePlan)", "\(includeQuizzes)", "\(includeCards)",
            "\(document.periodStart.timeIntervalSince1970)",
            "\(document.periodEnd.timeIntervalSince1970)",
            // The contributions arrive from the dashboard's own load, which may land after this
            // screen is pushed. Their ids are part of the report, so they are part of what a change
            // re-renders; `-` is the "not read yet" state.
            contributions.map { $0.map(\.id).joined(separator: ",") } ?? "-"
        ].joined(separator: "|")
    }

    private func regenerate() {
        // The previous render is finished with the moment a new one is asked for: release it first, so
        // toggling a switch does not leave a file on disk for every intermediate state.
        release()
        do {
            share = try ProgressExportPDFRenderer.writeSharedFile(
                document: document,
                snapshot: snapshot,
                contributions: contributions,
                labels: labels,
                calendar: calendar
            )
            exportError = nil
        } catch {
            // No silent `try?`: a report the student asked for and did not get is a failure, and it has
            // a retry. The reference is what support can trace.
            share = nil
            exportError = .server(reference: "progress-export-failed")
        }
    }

    /// Let go of the current file.
    ///
    /// - `grace: 0` on a re-render: the file it replaced is certainly finished with.
    /// - a positive `grace` on dismissal, because the screen going away is not the same fact as the
    ///   share finishing — a share sheet can outlive the screen that offered it, so an immediate
    ///   delete would hand the receiving app a truncated PDF.
    private func release(grace: TimeInterval = 0) {
        guard let share else { return }
        ProgressExportPDFRenderer.fileStore.endShare(share, grace: grace)
        self.share = nil
    }
}

