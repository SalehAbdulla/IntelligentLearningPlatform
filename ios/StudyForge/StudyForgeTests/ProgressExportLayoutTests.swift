//
//  ProgressExportLayoutTests.swift
//  StudyForgeTests
//
//  F07 G13 - the A4 report's body order, reporting scope, page breaks and file naming.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND ADAPTED: the old
//  `sessions` row is now `planCompletion` (the report says what the figure measures), and the body
//  can carry one `note` line stating that the plan percentage is completion, not mastery.
//
//  WHERE THE ASSERTIONS CAME FROM
//  ------------------------------
//  The page arithmetic is Foundation-only, so it is asserted here and executed on Windows as well as
//  on macOS. The UIKit renderer is NOT covered by any of this: it needs a device, and no iOS or
//  simulator execution is claimed.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Export report layout")
struct ProgressExportLayoutTests {

    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_773_000_000)

    private func labels(note: String? = nil) -> ProgressExportLabels {
        ProgressExportLabels(
            title: "Export report",
            period: "Period",
            minutes: "Minutes studied",
            activeDays: "Active days",
            planCompletion: "Plan completion",
            planCompletionValue: "%d of %d sessions",
            mastery: "Mastery",
            streak: "Day streak",
            quizzes: "Quizzes taken",
            cards: "Cards mastered",
            unavailable: "Not available",
            adherenceNote: note
        )
    }

    private var snapshot: ProgressSnapshot {
        ProgressSnapshot(
            masteryPercent: 55,
            streakDays: 4,
            minutesThisWeek: 120,
            weeklyGoalHours: 5,
            weeklyActivity: [],
            history: [],
            subjects: [
                SubjectProgress(subject: "Maths", completedSessions: 3, totalSessions: 8,
                                minutesStudied: 90, skippedSessions: 0,
                                missedSessions: 0, upcomingSessions: 5),
                SubjectProgress(subject: "Physics", completedSessions: 1, totalSessions: 4,
                                minutesStudied: 30, skippedSessions: 0,
                                missedSessions: 0, upcomingSessions: 3)
            ],
            topics: [],
            itemsCompleted: 9,
            quizzesTaken: 2,
            averageQuizScore: 70,
            cardsMastered: 12,
            cardsTotal: 40,
            planCompletion: PlanCompletion(done: 4, skipped: 0, missed: 0, upcoming: 8, total: 12, percent: 33)
        )
    }

    private func document(note: String? = nil) -> ProgressExportDocument {
        ProgressExportBuilder.build(
            snapshot: snapshot,
            range: .last(days: 30),
            labels: labels(note: note),
            calendar: calendar,
            now: now,
            generatedAt: now
        )
    }

    private func rowIDs(_ lines: [ProgressExportLine]) -> [String] {
        lines.compactMap { line in
            if case .row(let row) = line { return row.id }
            return nil
        }
    }

    private func isHeading(_ line: ProgressExportLine) -> Bool {
        if case .heading = line { return true }
        return false
    }

    private func isNote(_ line: ProgressExportLine) -> Bool {
        if case .note = line { return true }
        return false
    }

    // MARK: Body order

    @Test("The body carries the period-scoped and the current metrics, and the period only once")
    func bodyCarriesTheMetricRows() {
        let document = document()
        let ids = rowIDs(ProgressExportLayout.lines(document: document, snapshot: snapshot))

        #expect(ids.contains("minutes"), "study time must be in the report")
        #expect(ids.contains("activeDays"), "active days must be in the report")
        #expect(ids.contains("planCompletion"), "plan completion must be in the report")
        #expect(!ids.contains("period"), "the period is printed in the header, not repeated as a row")
    }

    @Test("Each subject contributes exactly one line, named after the subject")
    func subjectsAreOneLineEach() {
        let document = document()
        let lines = ProgressExportLayout.lines(document: document, snapshot: snapshot)

        #expect(rowIDs(lines).contains("subject-Maths"))
        #expect(rowIDs(lines).contains("subject-Physics"))
        #expect(lines.count == document.rows.count - 1 + snapshot.subjects.count,
                "metric rows minus the period row, plus one line per subject")
    }

    @Test("A subject row says what every number counts")
    func subjectRowsCarryUnits() {
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, subjectsHeading: "Subjects"
        )
        let maths = lines.compactMap { line -> ProgressExportRow? in
            if case .row(let row) = line, row.id == "subject-Maths" { return row }
            return nil
        }.first

        #expect(
            maths?.value == "3 of 8 sessions · 90 min",
            "sessions and minutes, each named: the report has no screen legend to lean on"
        )
    }

    @Test("A heading is emitted only when the caller supplies one")
    func headingIsOptIn() {
        let document = document()
        let plain = ProgressExportLayout.lines(document: document, snapshot: snapshot)
        let headed = ProgressExportLayout.lines(
            document: document, snapshot: snapshot, subjectsHeading: "Subjects"
        )

        #expect(!plain.contains(where: isHeading))
        #expect(headed.contains(where: isHeading))
    }

    @Test("A snapshot with no subjects adds no subject lines")
    func noSubjectsNoLines() {
        let document = document()
        let withoutSubjects = ProgressExportLayout.lines(document: document, snapshot: nil)

        #expect(!rowIDs(withoutSubjects).contains { $0.hasPrefix("subject-") })
        #expect(withoutSubjects.count == document.rows.count - 1)
    }

    @Test("The adherence note is the last line, and only when the caller supplies one")
    func noteIsPrintedLast() {
        let plain = ProgressExportLayout.lines(document: document(), snapshot: snapshot)
        #expect(!plain.contains(where: isNote), "no note unless the caller asks for one")

        let noted = ProgressExportLayout.lines(
            document: document(note: "Plan completion, not mastery."), snapshot: snapshot
        )
        #expect(noted.last == .note("Plan completion, not mastery."),
                "the qualification sits under the figures it qualifies")
        #expect(noted.count == plain.count + 1)
    }

    // MARK: Contributions

    private func contribution(
        _ id: String,
        course: String,
        title: String,
        on year: Int, _ month: Int, _ day: Int
    ) -> Contribution {
        Contribution(
            id: id,
            kind: .summary,
            title: title,
            course: course,
            date: calendar.date(from: DateComponents(year: year, month: month, day: day))!
        )
    }

    private func contributionIDs(_ lines: [ProgressExportLine]) -> [String] {
        rowIDs(lines).filter { $0.hasPrefix("contribution-") }
    }

    private func row(_ id: String, in lines: [ProgressExportLine]) -> ProgressExportRow? {
        lines.compactMap { line -> ProgressExportRow? in
            if case .row(let row) = line, row.id == id { return row }
            return nil
        }.first
    }

    @Test("Contributions are printed one row each, under a heading per course")
    func contributionsArePrintedUnderTheirCourse() {
        let items = [
            contribution("a", course: "Biology", title: "Cell division", on: 2026, 11, 4),
            contribution("b", course: "Biology", title: "Mitosis", on: 2026, 11, 1),
            contribution("c", course: ContributionLog.noCourse, title: "Photosynthesis", on: 2026, 11, 3)
        ]
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: items, calendar: calendar
        )

        #expect(lines.contains(.heading(L10n.progressContributions.string)),
                "the report names the section with the screen's own words")
        #expect(lines.contains(.heading("Biology")))
        #expect(lines.contains(.heading(ContributionLog.noCourse)),
                "unfiled work is kept under its named bucket, as on the screen")
        #expect(contributionIDs(lines) == ["contribution-a", "contribution-b", "contribution-c"],
                "Biology's two artefacts newest first, then the unfiled one")
    }

    @Test("A contribution row carries its title, its byte-stable date and the current scope")
    func contributionRowContent() {
        let items = [contribution("a", course: "Biology", title: "Cell division", on: 2026, 11, 4)]
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: items, calendar: calendar
        )
        let printed = row("contribution-a", in: lines)

        #expect(printed?.label == "Cell division", "the artefact's own title, not a category")
        #expect(printed?.value == "2026-11-04",
                "the date is printed in the report's byte-stable form, the way the period line is")
        #expect(printed?.scope == ProgressExportScope.current,
                "an artefact stands as it is now; it is not clipped to the export window")
    }

    @Test("An empty list prints the catalogue's empty sentence, not a bare heading")
    func emptyContributionsPrintTheEmptySentence() {
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: [], calendar: calendar
        )

        #expect(lines.contains(.heading(L10n.progressContributions.string)))
        #expect(lines.contains(.note(L10n.progressContributionsEmpty.string)),
                "a heading with nothing under it reads on paper as a defect")
        #expect(contributionIDs(lines).isEmpty)
    }

    @Test("No list at all leaves the section out: unread is not the same as none")
    func omittedContributionsAddNoSection() {
        let omitted = ProgressExportLayout.lines(document: document(), snapshot: snapshot)
        let readAndEmpty = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: [], calendar: calendar
        )

        #expect(!omitted.contains(.heading(L10n.progressContributions.string)))
        #expect(!omitted.contains(.note(L10n.progressContributionsEmpty.string)),
                "\"not read yet\" must never be reported as \"nothing made\"")
        #expect(readAndEmpty.count == omitted.count + 2,
                "the empty state is one heading plus one sentence")
    }

    @Test("The caller's order cannot change the page: the layout orders the rows itself")
    func contributionOrderIsDeterministic() {
        let a = contribution("a", course: "Biology", title: "Cell division", on: 2026, 11, 4)
        let b = contribution("b", course: "Biology", title: "Mitosis", on: 2026, 11, 4)
        let c = contribution("c", course: "Algebra", title: "Matrices", on: 2026, 10, 9)

        let forward = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: [a, b, c], calendar: calendar
        )
        let reversed = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, contributions: [c, b, a], calendar: calendar
        )

        #expect(forward == reversed)
        #expect(contributionIDs(forward) == ["contribution-c", "contribution-a", "contribution-b"],
                "courses alphabetically, then the same-day tie broken by id")
    }

    @Test("The adherence note still closes the report, after the contributions")
    func adherenceNoteFollowsContributions() {
        let items = [contribution("a", course: "Biology", title: "Cell division", on: 2026, 11, 4)]
        let lines = ProgressExportLayout.lines(
            document: document(note: "Plan completion, not mastery."),
            snapshot: snapshot,
            contributions: items,
            calendar: calendar
        )

        #expect(lines.last == .note("Plan completion, not mastery."),
                "the qualification still sits under every figure it qualifies")
    }

    // MARK: Page arithmetic

    @Test("The page is A4 portrait and always holds at least one line")
    func pageIsA4() {
        let layout = ProgressExportPageLayout.a4Portrait

        #expect(abs(layout.width - 595.28) < 0.01, "210 mm at 72 dpi")
        #expect(abs(layout.height - 841.89) < 0.01, "297 mm at 72 dpi")
        #expect(layout.rowsPerPage > 0)
        #expect(layout.contentHeight < layout.height - (layout.margin * 2) + 0.01,
                "the header and the footer are reserved before any line is placed")
    }

    @Test("A report with no lines is still one page, so the header and footer print")
    func emptyReportIsOnePage() {
        #expect(ProgressExportPageLayout.a4Portrait.pageCount(forLineCount: 0) == 1)
        #expect(ProgressExportLayout.paginate(lines: []).count == 1)
    }

    @Test("Exactly a page is one page; one line over is two")
    func pageBoundaries() {
        let layout = ProgressExportPageLayout.a4Portrait
        #expect(layout.pageCount(forLineCount: layout.rowsPerPage) == 1)
        #expect(layout.pageCount(forLineCount: layout.rowsPerPage + 1) == 2)
    }

    @Test("The page indicator is digits and a separator, so no catalogue key is needed")
    func pageIndicatorHasNoWords() {
        #expect(ProgressExportPageLayout.pageIndicator(2, of: 3) == "2 / 3")
    }

    @Test("A heading is never the last line of a page — it leads the next one")
    func headingIsNeverStranded() {
        let small = ProgressExportPageLayout(
            width: 100, height: 200, margin: 10, headerHeight: 40, footerReserve: 20, rowHeight: 10
        )
        #expect(small.rowsPerPage == 12)

        var lines: [ProgressExportLine] = (0..<11).map {
            .row(ProgressExportRow(id: "r\($0)", label: "L", value: "V"))
        }
        lines.append(.heading("Subjects"))
        lines.append(.row(ProgressExportRow(id: "s1", label: "Maths", value: "3/8 · 90")))
        lines.append(.row(ProgressExportRow(id: "s2", label: "Physics", value: "1/4 · 30")))

        let pages = ProgressExportLayout.paginate(lines: lines, layout: small)

        #expect(pages.count == 2)
        #expect(pages[0].count == 11, "the heading is carried forward, not left at the foot")
        #expect(pages[1].first.map(isHeading) == true)
        #expect(pages.flatMap { $0 }.count == lines.count, "no line is lost or duplicated")
    }

    @Test("Content is deterministic: the same inputs render the same period text and file name")
    func contentIsDeterministic() {
        let document = document()
        let first = ProgressExportLayout.periodText(
            start: document.periodStart, end: document.periodEnd, calendar: calendar
        )
        let second = ProgressExportLayout.periodText(
            start: document.periodStart, end: document.periodEnd, calendar: calendar
        )

        #expect(first == second)
        #expect(ProgressExportBuilder.render(document, calendar: calendar)
                == ProgressExportBuilder.render(document, calendar: calendar))
    }

    @Test("The shared file is a .pdf with a deterministic, space-free name")
    func fileNameIsDeterministic() {
        let document = document()
        let name = ProgressExportLayout.fileName(
            start: document.periodStart, end: document.periodEnd, calendar: calendar
        )

        #expect(name.hasSuffix(".pdf"))
        #expect(!name.contains(" "))
        #expect(name.hasPrefix("progress-"))
        #expect(name == ProgressExportLayout.fileName(
            start: document.periodStart, end: document.periodEnd, calendar: calendar
        ))
    }

    // MARK: Reporting scope

    @Test("Period-scoped and current figures are distinguished on every metric")
    func scopeIsStatedOnEveryMetric() {
        let rows = document().rows

        #expect(rows.first { $0.id == "minutes" }?.scope == ProgressExportScope.period)
        #expect(rows.first { $0.id == "activeDays" }?.scope == ProgressExportScope.period)
        #expect(rows.first { $0.id == "mastery" }?.scope == ProgressExportScope.current)
        #expect(rows.first { $0.id == "streak" }?.scope == ProgressExportScope.current)
        #expect(rows.first { $0.id == "planCompletion" }?.scope == ProgressExportScope.current)
    }

    @Test("The body prints the period block before the current block, never interleaved")
    func bodyGroupsByScope() {
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot,
            periodHeading: "In this period", currentHeading: "Current"
        )

        var seenCurrent = false
        var misordered = false
        for line in lines {
            if case .row(let row) = line {
                if row.scope == ProgressExportScope.current { seenCurrent = true }
                if seenCurrent, row.scope == ProgressExportScope.period { misordered = true }
            }
        }

        #expect(!misordered, "a period row must never follow a current row")
        #expect(lines.first.map(isHeading) == true, "the period heading opens the body")
    }

    @Test("Subject totals sit in the current block, never under the period heading")
    func subjectTotalsAreCurrent() {
        let lines = ProgressExportLayout.lines(
            document: document(), snapshot: snapshot, currentHeading: "Current"
        )
        let heading = lines.firstIndex { line in
            if case .heading("Current") = line { return true }
            return false
        }
        let subject = lines.firstIndex { $0 == .row(ProgressExportRow(
            id: "subject-Maths", label: "Maths",
            value: "3 of 8 sessions · 90 min", scope: .current)) }

        #expect(heading != nil)
        #expect(subject != nil)
        #expect((heading ?? .max) < (subject ?? .min), "subjects belong to the current figures")
    }

    // MARK: Variable row heights

    private var narrowPage: ProgressExportPageLayout {
        ProgressExportPageLayout(
            width: 100, height: 200, margin: 10, headerHeight: 40, footerReserve: 20, rowHeight: 10
        )
    }

    @Test("Measured heights decide the page break, not a fixed row count")
    func measuredHeightsDrivePagination() {
        let rows: [ProgressExportLine] = (0..<5).map {
            .row(ProgressExportRow(id: "r\($0)", label: "L", value: "V"))
        }
        let pages = ProgressExportLayout.paginate(
            lines: rows, heights: [30, 30, 30, 30, 30], layout: narrowPage
        )

        #expect(pages.count == 2, "a 120pt page holds four 30pt rows")
        #expect(pages[0].count == 4)
        #expect(pages.flatMap { $0 }.count == 5, "no row is lost")
    }

    @Test("A heading still leads its page when heights vary")
    func headingLeadsWithMeasuredHeights() {
        var lines: [ProgressExportLine] = (0..<4).map {
            .row(ProgressExportRow(id: "h\($0)", label: "L", value: "V"))
        }
        lines.append(.heading("Subjects"))
        lines.append(.row(ProgressExportRow(id: "last", label: "L", value: "V")))

        let pages = ProgressExportLayout.paginate(
            lines: lines, heights: [30, 30, 30, 30, 30, 30], layout: narrowPage
        )

        #expect(pages.count == 2)
        #expect(pages[1].first.map(isHeading) == true)
    }

    @Test("A row taller than the page is given its own page instead of looping")
    func oversizedRowGetsItsOwnPage() {
        let pages = ProgressExportLayout.paginate(
            lines: [.row(ProgressExportRow(id: "x", label: "L", value: "V"))],
            heights: [500],
            layout: narrowPage
        )

        #expect(pages.count == 1)
        #expect(pages[0].count == 1)
    }

    @Test("An oversized line is clamped to what the page can hold, and reports its shrink")
    func oversizedLineIsClamped() {
        let layout = ProgressExportPageLayout.a4Portrait
        let tall = layout.contentHeight + 100

        #expect(ProgressExportLayout.isClipped(tall, in: layout))
        #expect(ProgressExportLayout.drawableHeight(tall, in: layout) == layout.contentHeight)
        #expect(ProgressExportLayout.fitScale(forMeasured: tall, in: layout) < 1)
        #expect(ProgressExportLayout.isReadable(fitScale: 1), "normal text needs no shrink")
    }
}

