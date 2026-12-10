//
//  ProgressExportTests.swift
//  StudyForgeTests
//
//  F07 G13 — the export CONTENT, not its page layout.
//
//  The load-bearing claims: the range is inclusive at both ends, it is clamped to the days the
//  snapshot actually holds (so a year-long request cannot present six weeks as a year), and two
//  identical builds render byte-identical text — which is what makes the report reproducible.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress export (F07 G13)")
struct ProgressExportTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private let calendar = Calendar.current

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private func labels() -> ProgressExportLabels {
        ProgressExportLabels(
            title: "Progress",
            period: "Period",
            minutes: "Minutes",
            activeDays: "Active days",
            sessionsCompleted: "Sessions completed",
            mastery: "Mastery",
            streak: "Streak",
            quizzes: "Quizzes",
            cards: "Cards",
            unavailable: "Not available"
        )
    }

    private func snapshot() -> ProgressSnapshot {
        ProgressCalculator.snapshot(
            ProgressInput(materials: [Material(id: "m", createdAt: now)], now: now)
        )
    }

    @Test("A seven-day range covers seven days, inclusively")
    func sevenDayRangeIsInclusive() {
        let (start, end) = ProgressExportRange.last(days: 7).interval(calendar: calendar, now: now)
        #expect(calendar.dateComponents([.day], from: start, to: end).day == 6)
        #expect(end == calendar.startOfDay(for: now))
    }

    @Test("A reversed custom range is normalised, not refused")
    func reversedRangeNormalises() {
        let (start, end) = ProgressExportRange.custom(start: day(3), end: day(-3))
            .interval(calendar: calendar, now: now)
        #expect(start == day(-3))
        #expect(end == day(3))
    }

    @Test("The range is clamped to the window the snapshot holds")
    func rangeIsClamped() {
        let s = snapshot()
        let document = ProgressExportBuilder.build(
            snapshot: s,
            range: .last(days: 365),
            labels: labels(),
            calendar: calendar,
            now: now,
            generatedAt: now
        )
        #expect(document.periodStart == s.history.first?.day)
    }

    @Test("Identical inputs render byte-identical text")
    func renderIsDeterministic() {
        let s = snapshot()
        let a = ProgressExportBuilder.build(
            snapshot: s, range: .last(days: 30), labels: labels(),
            calendar: calendar, now: now, generatedAt: now
        )
        let b = ProgressExportBuilder.build(
            snapshot: s, range: .last(days: 30), labels: labels(),
            calendar: calendar, now: now, generatedAt: now
        )
        #expect(a.rows == b.rows)
        #expect(ProgressExportBuilder.render(a, calendar: calendar) == ProgressExportBuilder.render(b, calendar: calendar))
    }

    @Test("A toggled-off section contributes no row")
    func togglesRemoveRows() {
        var options = ProgressExportOptions()
        options.includeQuizzes = false
        options.includeCards = false
        let document = ProgressExportBuilder.build(
            snapshot: snapshot(), range: .last(days: 7), options: options,
            labels: labels(), calendar: calendar, now: now
        )
        #expect(document.rows.contains { $0.id == "quizzes" } == false)
        #expect(document.rows.contains { $0.id == "cards" } == false)
        #expect(document.rows.contains { $0.id == "mastery" })
    }
}
