//
//  ProgressExportTests.swift
//  StudyForgeTests
//
//  F07 G13 — the export CONTENT, not its page layout.
//
//  PORTED FROM `origin/feat/F07-progress-and-achievements` (4c8233ec) AND ADAPTED to the current
//  snapshot: the report's plan row is "Plan completion" (never "mastery"), and a figure the app
//  cannot measure reads "Not available" instead of 0.
//
//  The load-bearing claims: the range is inclusive at both ends, it is clamped to the days the
//  snapshot actually holds (so a year-long request cannot present 90 days as a year), and two
//  identical builds render byte-identical text — which is what makes the report reproducible.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Progress export (F07 G13)")
struct ProgressExportTests {

    private let now = Date(timeIntervalSince1970: 1_773_000_000)
    private let calendar = Calendar(identifier: .gregorian)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private func labels(note: String? = nil) -> ProgressExportLabels {
        ProgressExportLabels(
            title: "Progress",
            period: "Period",
            minutes: "Minutes",
            activeDays: "Active days",
            planCompletion: "Plan completion",
            planCompletionValue: "%d of %d sessions",
            mastery: "Mastery",
            streak: "Streak",
            quizzes: "Quizzes",
            cards: "Cards",
            unavailable: "Not available",
            adherenceNote: note
        )
    }

    /// The export window: `historyDays` days, oldest first, exactly as `ProgressCalculator.history`
    /// builds them.
    private func history(minutesByOffset: [Int: Int] = [:]) -> [DailyActivity] {
        (0..<ProgressCalculator.historyDays).reversed().map { back in
            let minutes = minutesByOffset[-back] ?? 0
            return DailyActivity(day: day(-back), minutes: minutes, items: minutes > 0 ? 1 : 0)
        }
    }

    private func snapshot(
        minutesByOffset: [Int: Int] = [:],
        quizzes: Int = 0,
        cardsMastered: Int = 0,
        cardsTotal: Int = 40,
        planCompletion: PlanCompletion? = nil
    ) -> ProgressSnapshot {
        ProgressSnapshot(
            masteryPercent: 55,
            streakDays: 4,
            minutesThisWeek: 120,
            weeklyGoalHours: 5,
            weeklyActivity: [],
            history: history(minutesByOffset: minutesByOffset),
            subjects: [],
            topics: [],
            itemsCompleted: 9,
            quizzesTaken: quizzes,
            averageQuizScore: 70,
            cardsMastered: cardsMastered,
            cardsTotal: cardsTotal,
            planCompletion: planCompletion
        )
    }

    private func document(for snapshot: ProgressSnapshot, days: Int = 30, labels: ProgressExportLabels? = nil)
        -> ProgressExportDocument {
        ProgressExportBuilder.build(
            snapshot: snapshot,
            range: .last(days: days),
            labels: labels ?? self.labels(),
            calendar: calendar,
            now: now,
            generatedAt: now
        )
    }

    private func value(_ id: String, in document: ProgressExportDocument) -> String? {
        document.rows.first { $0.id == id }?.value
    }

    @Test("A seven-day range covers seven days, inclusively")
    func sevenDayRangeIsInclusive() {
        let (start, end) = ProgressExportRange.last(days: 7).interval(calendar: calendar, now: now)
        #expect(calendar.dateComponents([.day], from: start, to: end).day == 6)
        #expect(end == calendar.startOfDay(for: now))
    }

    @Test("The 90-day option covers ninety days, starting exactly 89 days before today")
    func ninetyDayRangeIsReal() {
        let (start, end) = ProgressExportRange.last(days: 90).interval(calendar: calendar, now: now)

        #expect(start == day(-89), "the first day of a 90-day window is 89 days back, not 88")
        #expect(end == calendar.startOfDay(for: now))
        #expect(calendar.dateComponents([.day], from: start, to: end).day == 89,
                "89 days between the bounds is 90 days inclusive")

        // And the snapshot must actually hold those days, or the option would be clamped to fewer.
        #expect(ProgressCalculator.historyDays == 90)
        #expect(history().count == 90)
        #expect(history().first?.day == day(-89))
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
        let snapshot = self.snapshot()
        let document = self.document(for: snapshot, days: 365)
        #expect(document.periodStart == snapshot.history.first?.day)
        #expect(document.periodEnd == calendar.startOfDay(for: now))
    }

    @Test("Minutes and active days are counted over the chosen period only")
    func periodFiguresCoverTheRange() {
        // Activity 1, 3 and 40 days ago. A seven-day window must see the first two and not the third.
        let snapshot = self.snapshot(minutesByOffset: [-1: 30, -3: 45, -40: 90])
        let week = document(for: snapshot, days: 7)

        #expect(value("minutes", in: week) == "75")
        #expect(value("activeDays", in: week) == "2")

        let quarter = document(for: snapshot, days: 90)
        #expect(value("minutes", in: quarter) == "165")
        #expect(value("activeDays", in: quarter) == "3")
    }

    @Test("Identical inputs render byte-identical text")
    func renderIsDeterministic() {
        let snapshot = self.snapshot(minutesByOffset: [-2: 20])
        let a = document(for: snapshot)
        let b = document(for: snapshot)
        #expect(a.rows == b.rows)
        #expect(ProgressExportBuilder.render(a, calendar: calendar)
                == ProgressExportBuilder.render(b, calendar: calendar))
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
        #expect(document.rows.contains { $0.id == "planCompletion" })
        #expect(document.rows.contains { $0.id == "mastery" })
    }

    @Test("No plan reports 'Not available', never '0 of 0 sessions'")
    func noPlanSaysNotAvailable() {
        let document = self.document(for: snapshot(planCompletion: nil))
        #expect(value("planCompletion", in: document) == "Not available")
    }

    @Test("A plan states plan completion as sessions done of sessions planned")
    func planCompletionIsStated() {
        let completion = PlanCompletion(done: 7, skipped: 2, missed: 1, upcoming: 11, total: 21, percent: 33)
        let document = self.document(for: snapshot(planCompletion: completion))
        #expect(value("planCompletion", in: document) == "7 of 21 sessions")
    }

    @Test("No quizzes and no cards report 'Not available' rather than 0")
    func missingSectionsSayNotAvailable() {
        let document = self.document(for: snapshot(quizzes: 0, cardsMastered: 0, cardsTotal: 0))
        #expect(value("quizzes", in: document) == "Not available")
        #expect(value("cards", in: document) == "Not available")
        #expect(value("mastery", in: document) == "Not available",
                "no cards and no quizzes means mastery was never measured")
    }

    @Test("Real evidence is reported as measured figures")
    func measuredSectionsArePrinted() {
        let document = self.document(for: snapshot(quizzes: 3, cardsMastered: 12, cardsTotal: 40))
        #expect(value("quizzes", in: document) == "3")
        #expect(value("cards", in: document) == "12/40")
        #expect(value("mastery", in: document) == "55%")
    }

    @Test("The report states that the plan figure is completion, not mastery")
    func adherenceNoteIsPrinted() {
        let noted = labels(note: "Adherence shows plan completion, not mastery.")
        let document = self.document(for: snapshot(), labels: noted)

        #expect(document.note == "Adherence shows plan completion, not mastery.")
        let text = ProgressExportBuilder.render(document, calendar: calendar)
        #expect(text.contains("Plan completion: Not available"))
        #expect(text.contains("Adherence shows plan completion, not mastery."),
                "the report says in words what the plan figure measures")
    }
}

