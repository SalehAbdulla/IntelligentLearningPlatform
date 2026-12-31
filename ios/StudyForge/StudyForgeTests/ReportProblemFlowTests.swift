//
//  ReportProblemFlowTests.swift
//  StudyForgeTests
//
//  F12: a student's problem report is filed as a queue item the admin can read.
//

import Foundation
import Testing
@testable import StudyForge

@MainActor
struct ReportProblemFlowTests {

    @Test func submissionFilesAProblemReportWithTheStudentsWords() async {
        let submitter = InMemoryProblemReportSubmitter()
        let model = ReportProblemViewModel(reporterUid: "u1", reporterName: "Sara Ali", submitter: submitter)
        model.text = "  The quiz page freezes when I tap Next.  "

        await model.submit()

        let filed = await submitter.all()
        #expect(model.phase == .sent)
        #expect(filed.count == 1)
        #expect(filed.first?.reporterUid == "u1")
        #expect(filed.first?.report.note == "The quiz page freezes when I tap Next.")
        #expect(filed.first?.report.reporterName == "Sara Ali")
        #expect(filed.first?.report.status == .pending)
        #expect(filed.first?.report.contentTitle == ReportProblemCopy.queueTitle)
    }

    @Test func emptyTextCannotBeSubmitted() async {
        let submitter = InMemoryProblemReportSubmitter()
        let model = ReportProblemViewModel(reporterUid: "u1", reporterName: "Sara", submitter: submitter)
        model.text = "   \n  "

        let canSubmit = model.canSubmit
        await model.submit()

        let filed = await submitter.all()
        #expect(canSubmit == false)
        #expect(filed.isEmpty)
        #expect(model.phase == .editing)
    }

    @Test func aSignedOutUserCannotSubmit() async {
        let submitter = InMemoryProblemReportSubmitter()
        let model = ReportProblemViewModel(reporterUid: "", reporterName: "", submitter: submitter)
        model.text = "Something is wrong"

        let canSubmit = model.canSubmit
        await model.submit()

        let filed = await submitter.all()
        #expect(canSubmit == false)
        #expect(filed.isEmpty)
    }

    @Test func textIsCappedAtTheLimit() {
        let model = ReportProblemViewModel(
            reporterUid: "u1", reporterName: "Sara", submitter: InMemoryProblemReportSubmitter()
        )
        model.text = String(repeating: "a", count: ReportProblemViewModel.maxLength + 50)

        model.clampText()

        #expect(model.text.count == ReportProblemViewModel.maxLength)
    }

    @Test func previewIsShortAndNoteKeepsTheWholeText() {
        let model = ReportProblemViewModel(
            reporterUid: "u1", reporterName: "Sara", submitter: InMemoryProblemReportSubmitter()
        )
        let long = String(repeating: "b", count: 300)
        model.text = long

        let report = model.makeReport()

        #expect(report.contentPreview.count == ReportProblemViewModel.previewLength)
        #expect(report.note == long)
    }

    @Test func aFailedSendKeepsTheTextAndAllowsRetry() async {
        let model = ReportProblemViewModel(
            reporterUid: "u1", reporterName: "Sara", submitter: InMemoryProblemReportSubmitter(failing: true)
        )
        model.text = "It crashed"

        await model.submit()

        #expect(model.phase == .failed)
        #expect(model.text == "It crashed")

        model.retry()
        #expect(model.phase == .editing)
        #expect(model.canSubmit)
    }

    @Test func blankReporterNameFallsBackToAReadableName() {
        let model = ReportProblemViewModel(
            reporterUid: "u1", reporterName: "  ", submitter: InMemoryProblemReportSubmitter()
        )
        model.text = "Hello"

        #expect(model.makeReport().reporterName == ReportProblemCopy.anonymousName)
    }
}
