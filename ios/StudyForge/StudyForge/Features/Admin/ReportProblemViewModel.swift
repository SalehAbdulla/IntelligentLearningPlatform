//
//  ReportProblemViewModel.swift
//  StudyForge
//
//  F12: the state behind the student's "Report a problem" sheet.
//
//  A problem report is filed as an ordinary `ContentReport` (kind `.comment`, reason `.other`) with the
//  fixed title "Problem report", so it shows up in the admin's moderation queue with the student's words
//  in the note. No new enum case is needed, so nothing that switches over `ReportedContentKind` changes.
//

import Foundation
import Observation

/// Feature-local copy for the report-a-problem flow. Keys live in the `Admin` strings table; the value is
/// the English fallback, so a missing key still shows a readable string.
enum ReportProblemCopy {

    private static func text(_ key: String, _ value: String) -> String {
        NSLocalizedString(key, tableName: "Admin", bundle: .main, value: value, comment: "")
    }

    static var entryTitle: String { text("admin.reportProblem.entryTitle", "Report a problem") }
    static var entrySubtitle: String { text("admin.reportProblem.entrySubtitle", "Tell the admins what went wrong") }
    static var sheetTitle: String { text("admin.reportProblem.sheetTitle", "Report a problem") }
    static var prompt: String { text("admin.reportProblem.prompt", "What went wrong? Describe it in a few sentences.") }
    static var fieldLabel: String { text("admin.reportProblem.fieldLabel", "Problem description") }
    static var submit: String { text("admin.reportProblem.submit", "Send report") }
    static var close: String { text("admin.reportProblem.close", "Close") }
    static var done: String { text("admin.reportProblem.done", "Done") }
    static var sending: String { text("admin.reportProblem.sending", "Sending…") }
    static var sentTitle: String { text("admin.reportProblem.sentTitle", "Thank you") }
    static var sentBody: String { text("admin.reportProblem.sentBody", "Your report was sent to the admins.") }
    static var failedTitle: String { text("admin.reportProblem.failedTitle", "Could not send") }
    static var failedBody: String { text("admin.reportProblem.failedBody", "Your report was not sent. Check your connection and try again.") }
    static var queueTitle: String { text("admin.reportProblem.queueTitle", "Problem report") }
    static var anonymousName: String { text("admin.reportProblem.anonymous", "A student") }

    static func counter(used: Int, limit: Int) -> String {
        "\(used) / \(limit)"
    }
}

@MainActor
@Observable
final class ReportProblemViewModel {

    enum Phase: Equatable {
        case editing
        case sending
        case sent
        case failed
    }

    /// The longest report accepted, so one report cannot be a wall of text.
    static let maxLength = 500

    /// How much of the text the queue card previews. The full text is in the note.
    static let previewLength = 120

    var text: String = ""
    private(set) var phase: Phase = .editing

    private let reporterUid: String
    private let reporterName: String
    private let submitter: any ProblemReportSubmitting

    init(reporterUid: String, reporterName: String, submitter: any ProblemReportSubmitting) {
        self.reporterUid = reporterUid
        self.reporterName = reporterName
        self.submitter = submitter
    }

    /// The text with surrounding blank space removed. This is what is stored.
    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var characterCount: Int { text.count }

    /// True when Send should be enabled: there is something to say, a signed-in user to say it, and no
    /// request already in flight.
    var canSubmit: Bool {
        !trimmedText.isEmpty && !reporterUid.isEmpty && phase != .sending && phase != .sent
    }

    /// Cuts the text back to the limit. Called as the text changes, so a paste cannot exceed it.
    func clampText() {
        if text.count > Self.maxLength {
            text = String(text.prefix(Self.maxLength))
        }
    }

    /// The report that would be filed for the current text. Exposed so a test can read it.
    func makeReport() -> ContentReport {
        let name = reporterName.trimmingCharacters(in: .whitespacesAndNewlines)
        return ContentReport(
            kind: .comment,
            contentTitle: ReportProblemCopy.queueTitle,
            contentPreview: String(trimmedText.prefix(Self.previewLength)),
            reporterName: name.isEmpty ? ReportProblemCopy.anonymousName : name,
            reason: .other,
            note: trimmedText
        )
    }

    /// Files the report. On failure the text is kept so the student can try again.
    func submit() async {
        guard canSubmit else { return }
        phase = .sending
        do {
            try await submitter.submit(makeReport(), reporterUid: reporterUid)
            phase = .sent
        } catch {
            phase = .failed
        }
    }

    /// Back to editing after a failure, keeping what the student wrote.
    func retry() {
        if phase == .failed { phase = .editing }
    }
}
