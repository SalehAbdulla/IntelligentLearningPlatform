import Foundation

var failures = 0
var checks = 0
func check(_ condition: Bool, _ what: String) {
    checks += 1
    if condition { print("  ok    \(what)") } else { print("  FAIL  \(what)"); failures += 1 }
}
func isHeading(_ line: ProgressExportLine) -> Bool {
    if case .heading = line { return true }
    return false
}
func rowID(_ line: ProgressExportLine) -> String? {
    if case .row(let row) = line { return row.id }
    return nil
}

let calendar = Calendar(identifier: .gregorian)
let now = Date(timeIntervalSince1970: 1_773_000_000)

let subjects = [
    SubjectProgress(subject: "Maths", completedSessions: 3, totalSessions: 8,
                    minutesStudied: 90, nextSessionAt: nil, lastCompletedAt: nil),
    SubjectProgress(subject: "Physics", completedSessions: 1, totalSessions: 4,
                    minutesStudied: 30, nextSessionAt: nil, lastCompletedAt: nil)
]

let snapshot = ProgressSnapshot(
    masteryPercent: 55, streakDays: 4, minutesThisWeek: 120, weeklyGoalHours: 5,
    weeklyActivity: [], history: [], subjects: subjects, topics: [],
    itemsCompleted: 9, quizzesTaken: 2, averageQuizScore: 70,
    cardsMastered: 12, cardsTotal: 40,
    // Required by the combined model: `sessionsCompleted` is a stored figure (so "unread" and
    // "empty" stay distinguishable), and the three optional v3 surfaces default to `nil`, which is
    // right for a fixture that is not asserting them.
    sessionsCompleted: 4
)

let labels = ProgressExportLabels(
    title: "Export report", period: "Period", minutes: "Minutes studied",
    activeDays: "Active days", sessionsCompleted: "Sessions completed",
    mastery: "Mastery", streak: "Day streak", quizzes: "Quizzes taken",
    cards: "Cards mastered",
    // The report prints this where a figure could not be read instead of a zero it does not have.
    unavailable: "Not available"
)

let document = ProgressExportBuilder.build(
    snapshot: snapshot, range: .last(days: 30), labels: labels,
    calendar: calendar, now: now, generatedAt: now
)

print("\n-- body assembly --")
let lines = ProgressExportLayout.lines(document: document, snapshot: snapshot)
check(lines.contains { rowID($0) == "minutes" }, "the minutes row is in the body")
check(lines.contains { rowID($0) == "activeDays" }, "the active-days row is in the body")
check(lines.contains { rowID($0) == "sessions" }, "the completed-sessions row is in the body")
check(!lines.contains { rowID($0) == "period" }, "the period row is not repeated in the body")
check(lines.contains { rowID($0) == "subject-Maths" }, "a subject's progress is a body line")
check(lines.count == document.rows.count - 1 + subjects.count,
      "body = metric rows minus the period row, plus one line per subject (\(lines.count))")

let unheaded = ProgressExportLayout.lines(document: document, snapshot: snapshot, subjectsHeading: "Subjects")
check(unheaded.contains(where: isHeading), "a heading appears only when the caller supplies one")

print("\n-- page geometry --")
let layout = ProgressExportPageLayout.a4Portrait
check(layout.rowsPerPage > 0, "a page always holds at least one line (\(layout.rowsPerPage))")
check(layout.pageCount(forLineCount: 0) == 1, "an empty report is still one page")
check(layout.pageCount(forLineCount: layout.rowsPerPage) == 1, "an exactly-full page is one page")
check(layout.pageCount(forLineCount: layout.rowsPerPage + 1) == 2, "one line over spills to page two")
check(ProgressExportPageLayout.pageIndicator(2, of: 3) == "2 / 3", "the footer indicator is digits only")

print("\n-- pagination --")
let small = ProgressExportPageLayout(
    width: 100, height: 200, margin: 10, headerHeight: 40, footerReserve: 20, rowHeight: 10
)
check(small.rowsPerPage == 12, "the small fixture holds twelve lines (\(small.rowsPerPage))")

var many: [ProgressExportLine] = (0..<11).map {
    .row(ProgressExportRow(id: "r\($0)", label: "L", value: "V"))
}
many.append(.heading("Subjects"))
many.append(.row(ProgressExportRow(id: "s1", label: "Maths", value: "3/8 · 90")))
many.append(.row(ProgressExportRow(id: "s2", label: "Physics", value: "1/4 · 30")))

let pages = ProgressExportLayout.paginate(lines: many, layout: small)
check(pages.count == 2, "fourteen lines over two pages (\(pages.count))")
check(pages[0].count == 11, "the heading is NOT the last line of page one (\(pages[0].count) lines)")
check(pages[1].first.map(isHeading) == true, "the heading leads page two")
check(pages.flatMap { $0 }.count == many.count, "no line is lost or duplicated in pagination")
check(ProgressExportLayout.paginate(lines: [], layout: small).count == 1, "an empty body yields one page")

print("\n-- determinism and naming --")
check(ProgressExportLayout.periodText(start: document.periodStart, end: document.periodEnd, calendar: calendar)
        == ProgressExportLayout.periodText(start: document.periodStart, end: document.periodEnd, calendar: calendar),
      "the period text is stable across calls")
let name = ProgressExportLayout.fileName(start: document.periodStart, end: document.periodEnd, calendar: calendar)
check(name.hasSuffix(".pdf"), "the file name is a .pdf (\(name))")
check(!name.contains(" "), "the file name contains no space")

print("\n-- reporting scope --")
let scoped = document.rows
check(scoped.first { $0.id == "minutes" }?.scope == ProgressExportScope.period, "study time is period-scoped")
check(scoped.first { $0.id == "activeDays" }?.scope == ProgressExportScope.period, "active days are period-scoped")
check(scoped.first { $0.id == "mastery" }?.scope == ProgressExportScope.current, "mastery is CURRENT, not period-scoped")
check(scoped.first { $0.id == "streak" }?.scope == ProgressExportScope.current, "streak is CURRENT, not period-scoped")
check(scoped.first { $0.id == "sessions" }?.scope == ProgressExportScope.current, "completed sessions are CURRENT")

let grouped = ProgressExportLayout.lines(
    document: document, snapshot: snapshot, periodHeading: "P", currentHeading: "C"
)
var seenCurrent = false
var misordered = false
for line in grouped {
    if case .row(let row) = line {
        if row.scope == ProgressExportScope.current { seenCurrent = true }
        if seenCurrent && row.scope == ProgressExportScope.period { misordered = true }
    }
}
check(!misordered, "no period-scoped row appears after a current row")
check(grouped.first.map(isHeading) == true, "the period heading opens the report body")

let withCurrent = ProgressExportLayout.lines(document: document, snapshot: snapshot, currentHeading: "C")
let headingIndex = withCurrent.firstIndex { line in
    if case .heading("C") = line { return true }
    return false
}
let subjectIndex = withCurrent.firstIndex { rowID($0) == "subject-Maths" }
check(headingIndex != nil && subjectIndex != nil && headingIndex! < subjectIndex!,
      "subject totals sit inside the CURRENT block, not the period block")

print("\n-- variable row heights --")
let narrow = ProgressExportPageLayout(
    width: 100, height: 200, margin: 10, headerHeight: 40, footerReserve: 20, rowHeight: 10
)
let fiveRows: [ProgressExportLine] = (0..<5).map {
    .row(ProgressExportRow(id: "r\($0)", label: "L", value: "V"))
}
let tallPages = ProgressExportLayout.paginate(
    lines: fiveRows, heights: [30, 30, 30, 30, 30], layout: narrow
)
check(tallPages.count == 2, "five 30pt rows over a 120pt page need two pages (\(tallPages.count))")
check(tallPages[0].count == 4, "four 30pt rows fill the page exactly (\(tallPages[0].count))")
check(tallPages.flatMap { $0 }.count == 5, "no row is lost when heights vary")

var headingAfterFour: [ProgressExportLine] = (0..<4).map {
    .row(ProgressExportRow(id: "h\($0)", label: "L", value: "V"))
}
headingAfterFour.append(.heading("H"))
headingAfterFour.append(.row(ProgressExportRow(id: "last", label: "L", value: "V")))
let carried = ProgressExportLayout.paginate(
    lines: headingAfterFour, heights: [30, 30, 30, 30, 30, 30], layout: narrow
)
check(carried.count == 2, "the heading does not create a third page (\(carried.count))")
check(carried[1].first.map(isHeading) == true, "with measured heights the heading still leads its page")

let oversized = ProgressExportLayout.paginate(
    lines: [.row(ProgressExportRow(id: "x", label: "L", value: "V"))],
    heights: [500],
    layout: narrow
)
check(oversized.count == 1, "a row taller than the page gets its own page instead of looping")

// ── regression: an oversized row mid-body must not drag its neighbours onto a page they cannot fit
let strict = ProgressExportPageLayout(
    width: 400, height: 260, margin: 40, headerHeight: 40, footerReserve: 20, rowHeight: 20
)   // content height = 120

let tallThenTwo = ProgressExportLayout.paginate(
    lines: [
        .row(ProgressExportRow(id: "tall", label: "Advanced Mathematics for Engineers", value: "1")),
        .row(ProgressExportRow(id: "a", label: "A", value: "2")),
        .row(ProgressExportRow(id: "b", label: "B", value: "3"))
    ],
    heights: [500, 20, 20],
    layout: strict
)
check(tallThenTwo.count == 2, "an oversized row followed by normal rows needs two pages (\(tallThenTwo.count))")
check(tallThenTwo[0].count == 1, "the oversized row is alone on its page (\(tallThenTwo[0].count))")
check(tallThenTwo[1].count == 2, "and the rows after it start a new page (\(tallThenTwo[1].count))")
check(tallThenTwo.flatMap { $0 }.count == 3, "no line is lost when one of them is oversized")

// ── regression: a heading stays with the oversized row it introduces
let headingThenTall = ProgressExportLayout.paginate(
    lines: [
        .heading("Subjects"),
        .row(ProgressExportRow(id: "tall", label: "Advanced Mathematics for Engineers", value: "1")),
        .row(ProgressExportRow(id: "b", label: "B", value: "3"))
    ],
    heights: [20, 500, 20],
    layout: strict
)
check(headingThenTall.count == 2, "a heading plus an oversized row needs two pages (\(headingThenTall.count))")
check(headingThenTall[0].count == 2, "the heading is not stranded away from its row (\(headingThenTall[0].count))")
check(headingThenTall[0].first.map(isHeading) == true, "and it still leads the row it introduces")

// ── regression: a row that EXACTLY fills the page is not pushed to the next one
let exact = ProgressExportLayout.paginate(
    lines: [
        .row(ProgressExportRow(id: "full", label: "L", value: "V")),
        .row(ProgressExportRow(id: "next", label: "L2", value: "V2"))
    ],
    heights: [120, 20],
    layout: strict
)
check(exact.count == 2, "a row filling the page exactly ends that page (\(exact.count))")
check(exact[0].count == 1, "and the next row begins the following page (\(exact[0].count))")

// ── regression: heights shorter than the body must not drop lines
let ragged = ProgressExportLayout.paginate(
    lines: [.heading("H"), .row(ProgressExportRow(id: "a", label: "A", value: "1")), .heading("H2")],
    heights: [20],
    layout: strict
)
check(ragged.flatMap { $0 }.count == 3, "a ragged heights array still paginates every line")

// ── oversized CONTENT (not just oversized placement): the ink must fit the page it is given
check(ProgressExportLayout.drawableHeight(500, in: strict) == strict.contentHeight,
      "a 500pt line is clamped to the page's content height (\(ProgressExportLayout.drawableHeight(500, in: strict)))")
check(ProgressExportLayout.drawableHeight(20, in: strict) == 20, "a line that fits is left alone")
check(ProgressExportLayout.isClipped(500, in: strict), "500pt on a 120pt page reports as clipped")
check(!ProgressExportLayout.isClipped(strict.contentHeight, in: strict),
      "a line exactly as tall as the page is NOT clipped")
check(ProgressExportLayout.fitScale(forMeasured: 500, in: strict) < 1,
      "an oversized line is scaled down (\(ProgressExportLayout.fitScale(forMeasured: 500, in: strict)))")
check(ProgressExportLayout.fitScale(forMeasured: 20, in: strict) == 1, "a fitting line is not scaled")
check(ProgressExportLayout.fitScale(forMeasured: 10_000, in: strict) > 0,
      "an absurd height still yields a positive scale (\(ProgressExportLayout.fitScale(forMeasured: 10_000, in: strict)))")

var overflowing = 0
for height in stride(from: 1.0, through: 900.0, by: 7.0) {
    if ProgressExportLayout.drawableHeight(height, in: strict) > strict.contentHeight { overflowing += 1 }
}
check(overflowing == 0, "no drawable height in 1…900pt exceeds the page (\(overflowing) did)")

// ── the stronger guarantee: after scaling, the TEXT fits — it is not clipped at any size
var stillClipped = 0
for height in stride(from: 1.0, through: 900.0, by: 7.0) {
    let scale = ProgressExportLayout.fitScale(forMeasured: height, in: strict)
    if height * scale > strict.contentHeight + 0.001 { stillClipped += 1 }
}
check(stillClipped == 0, "scaled text fits the page at every height in 1…900pt (\(stillClipped) did not)")

let extreme = ProgressExportLayout.fitScale(forMeasured: 500, in: strict)
check(abs(500 * extreme - strict.contentHeight) < 0.001,
      "a 500pt line scales to exactly the content height (\(500 * extreme) pt)")
check(!ProgressExportLayout.isReadable(fitScale: extreme),
      "and the record knows its text falls below the legible floor (\(extreme))")
check(ProgressExportLayout.isReadable(fitScale: ProgressExportLayout.fitScale(forMeasured: 200, in: strict)),
      "a 200pt line is scaled but stays legible")

print("\nPDF LAYOUT RESULT: \(failures == 0 ? "PASS" : "FAIL") — \(checks) assertions, \(failures) failures")
exit(failures == 0 ? 0 : 1)
