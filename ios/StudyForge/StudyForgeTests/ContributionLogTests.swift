//
//  ContributionLogTests.swift
//  StudyForgeTests
//
//  F07 — the reading order of "Your contributions". The rows themselves come from artefacts other
//  suites already build, so what is pinned here is the grouping: months newest first, courses
//  alphabetically inside a month, items newest first, and "No course" as a real bucket rather than a
//  dropped row.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Contribution log (F07)")
struct ContributionLogTests {

    private func contribution(
        _ id: String,
        _ course: String,
        daysAgo: Int,
        now: Date = Date(timeIntervalSince1970: 1_800_000_000)
    ) -> Contribution {
        Contribution(
            id: id,
            kind: .summary,
            title: "Title \(id)",
            course: course,
            date: now.addingTimeInterval(-Double(daysAgo) * 86_400)
        )
    }

    @Test("Grouped by month, then course, newest first at every level")
    func grouping() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let now = Date(timeIntervalSince1970: 1_800_000_000)   // mid-January 2027

        let items = [
            contribution("a", "Biology", daysAgo: 1, now: now),
            contribution("b", "Algebra", daysAgo: 2, now: now),
            contribution("c", "Biology", daysAgo: 3, now: now),
            contribution("d", "Biology", daysAgo: 40, now: now),   // the month before
        ]

        let grouped = ContributionLog.byMonth(items, calendar: calendar)
        #expect(grouped.count == 2, "two months")

        // The newest month comes first, and inside it the courses are alphabetical…
        let latest = grouped[0]
        #expect(latest.courses.map(\.course) == ["Algebra", "Biology"])
        #expect(latest.month > grouped[1].month)

        // …and the items inside a course are newest first.
        let biology = latest.courses.first { $0.course == "Biology" }
        #expect(biology?.items.map(\.id) == ["a", "c"])
    }

    @Test("Work with no course is kept, under its own named bucket")
    func noCourseIsABucket() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        let unfiled = contribution("x", ContributionLog.noCourse, daysAgo: 1, now: now)
        let grouped = ContributionLog.byMonth([unfiled], calendar: calendar)

        #expect(grouped.first?.courses.first?.course == ContributionLog.noCourse)
        #expect(grouped.first?.courses.first?.items.count == 1, "the row is kept, not dropped")
        #expect(ContributionLog.noCourse == L10n.progressNoCourse.string)
    }
}
