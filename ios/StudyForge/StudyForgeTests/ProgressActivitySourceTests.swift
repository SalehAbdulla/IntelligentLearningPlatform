//
//  ProgressActivitySourceTests.swift
//  StudyForgeTests
//
//  F07 — WHAT COUNTS AS LEARNING ACTIVITY (P02-B11, corrected 7 Dec 2026).
//
//  Until this correction, importing a material recorded an activity item, so a student could
//  advance the study streak and the "items completed" figure without studying anything. These
//  tests pin the rule from both sides: an import alone is NOT activity, and a completed session
//  IS — because a rule that only proves the negative can be satisfied by breaking the feature.
//

import Foundation
import Testing

@testable import StudyForge

@Suite("F07 activity sources")
struct ProgressActivitySourceTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    private func material(_ daysAgo: Int = 0) -> Material {
        Material(
            title: "Lecture \(daysAgo)",
            source: .text,
            text: "Chapter text",
            createdAt: calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        )
    }

    private func completedSession(_ daysAgo: Int, minutes: Int = 45) -> StudySession {
        StudySession(
            subject: "CS201",
            estimatedMinutes: minutes,
            scheduledAt: calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
            status: .completed
        )
    }

    private func plan(_ sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["CS201"], weeklyHours: 10, intensity: .balanced),
            sessions: sessions
        )
    }

    @Test("Importing a material alone produces no activity at all")
    func importIsNotActivity() {
        let totals = ProgressCalculator.activityDays(
            ProgressInput(materials: [material(0), material(1)], now: now),
            calendar: calendar
        )
        #expect(totals.isEmpty)
    }

    @Test("Importing a material alone leaves the streak at zero")
    func importDoesNotBuildAStreak() {
        let totals = ProgressCalculator.activityDays(
            ProgressInput(materials: [material(0)], now: now),
            calendar: calendar
        )
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 0)
    }

    @Test("Importing a material alone is not study minutes and not a completed item")
    func importAddsNoMinutesAndNoItems() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(materials: [material(0)], now: now)
        )
        #expect(snapshot.minutesThisWeek == 0)
        #expect(snapshot.itemsCompleted == 0)
        #expect(!snapshot.hasData)
    }

    @Test("A completed session IS activity, and it carries the minutes")
    func completedSessionIsActivity() {
        let totals = ProgressCalculator.activityDays(
            ProgressInput(plan: plan([completedSession(0)]), now: now),
            calendar: calendar
        )
        let today = calendar.startOfDay(for: now)
        #expect(totals[today]?.items == 1)
        #expect(totals[today]?.minutes == 45)
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 1)
    }

    @Test("A skipped session is not activity and adds no minutes")
    func skippedIsNotActivity() {
        var skipped = completedSession(0)
        skipped.status = .skipped
        let totals = ProgressCalculator.activityDays(
            ProgressInput(plan: plan([skipped]), now: now),
            calendar: calendar
        )
        #expect(totals.isEmpty)
        #expect(ProgressCalculator.streak(days: totals, calendar: calendar, now: now) == 0)
    }

    @Test("An unmarked deck is not activity, but a reviewed deck is")
    func deckActivityNeedsReviewHistory() {
        let fresh = Deck(title: "Fresh", cards: [
            Flashcard(front: "q", back: "a", provenance: AIProvenance(materialId: "m1", pageNumbers: [1], confidence: .high))
        ])
        let freshTotals = ProgressCalculator.activityDays(
            ProgressInput(decks: [fresh], now: now),
            calendar: calendar
        )
        #expect(freshTotals.isEmpty)

        var reviewedCard = Flashcard(front: "q", back: "a", provenance: AIProvenance(materialId: "m1", pageNumbers: [1], confidence: .high))
        reviewedCard.sr.reps = 1
        let reviewed = Deck(title: "Reviewed", cards: [reviewedCard], updatedAt: now)
        let reviewedTotals = ProgressCalculator.activityDays(
            ProgressInput(decks: [reviewed], now: now),
            calendar: calendar
        )
        #expect(reviewedTotals[calendar.startOfDay(for: now)]?.items == 1)
    }

    @Test("Source health is carried through the calculator, and defaults only mean 'everything loaded'")
    func sourceHealthIsCarried() {
        let healthy = ProgressCalculator.dataQuality(
            for: ProgressInput(now: now)
        )
        #expect(healthy.isComplete)

        let planFailed = ProgressCalculator.dataQuality(
            for: ProgressInput(
                sourceHealth: ProgressSourceHealth(planLoadIncomplete: true),
                now: now
            )
        )
        #expect(!planFailed.isStudyTimeAvailable)
        #expect(planFailed.isMasteryAvailable)
    }
}
