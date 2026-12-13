//
//  ProgressUnavailableFigureTests.swift
//  StudyForgeTests
//
//  F07 — "unavailable" is not "zero", and a deleted plan's evidence still counts.
//
//  Two rules are pinned here, both in the model rather than a screen: a figure is `nil` exactly when
//  its source could not be read (so a surviving `0` is a real zero), and evidence archived by F06 for a
//  plan that no longer exists is merged into activity without inventing the minutes it never measured.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("F07 unavailable figures")
struct ProgressUnavailableFigureTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) ?? now
    }

    private func completedSession(_ offset: Int, minutes: Int = 30) -> StudySession {
        StudySession(
            subject: "CS201",
            estimatedMinutes: minutes,
            scheduledAt: day(offset),
            status: .completed
        )
    }

    private func plan(_ sessions: [StudySession]) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: ["CS201"], weeklyHours: 10, intensity: .balanced),
            sessions: sessions
        )
    }

    @Test("An unread plan yields nil figures, never a confident zero")
    func unreadPlanYieldsNil() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true), now: now)
        )
        #expect(snapshot.minutesThisWeek == nil)
        #expect(snapshot.streakDays == nil)
        #expect(snapshot.sessionsCompleted == nil)
        #expect(snapshot.weeklyActivity.isEmpty)
        #expect(snapshot.goalFraction == nil)
    }

    @Test("A student who genuinely did nothing has real zeros")
    func genuineZeroStaysZero() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(plan: plan([]), now: now))
        #expect(snapshot.minutesThisWeek == 0)
        #expect(snapshot.streakDays == 0)
        #expect(snapshot.cardsMastered == 0)
        #expect(snapshot.masteryPercent == 0)
        #expect(snapshot.sessionsCompleted == 0)
    }

    @Test("Unknown and zero are distinguishable values")
    func unknownIsNotZero() {
        let unknown = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true), now: now)
        )
        let zero = ProgressCalculator.snapshot(ProgressInput(plan: plan([]), now: now))
        #expect(unknown.minutesThisWeek == nil)
        #expect(zero.minutesThisWeek == 0)
        #expect(unknown.minutesThisWeek != zero.minutesThisWeek)

        // The two fixtures exist so a preview or an error state cannot borrow the zeros meant for a
        // student who really studied nothing.
        #expect(ProgressSnapshot.unavailable.minutesThisWeek == nil)
        #expect(ProgressSnapshot.empty.minutesThisWeek == 0)
    }

    @Test("An unread archive makes the activity totals unknown, not smaller")
    func unreadArchiveHidesActivity() {
        let quality = ProgressDataQuality(health: ProgressSourceHealth(archiveUnavailable: true))
        #expect(!quality.isActivityAvailable)
        #expect(!quality.isStreakAvailable)
        #expect(!quality.isStudyTimeAvailable)
        // The plan itself was read, so its own figures survive.
        #expect(quality.isAdherenceAvailable)
        #expect(quality.isMasteryAvailable)
        #expect(!quality.isComplete)
    }

    @Test("A quiz failure hides the blend; a deck failure hides the cards")
    func masteryFiguresFollowTheirSources() {
        let quizFailed = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(quizzesUnavailable: true), now: now)
        )
        #expect(quizFailed.masteryPercent == nil)
        #expect(quizFailed.quizzesTaken == nil)
        #expect(quizFailed.averageQuizScore == nil)

        let deckFailed = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(flashcardsUnavailable: true), now: now)
        )
        #expect(deckFailed.cardsMastered == nil)
        #expect(deckFailed.cardsTotal == nil)
        #expect(deckFailed.masteryPercent == nil)   // the blend needs the cards
    }

    @Test("Review and engagement totals follow their own source, not the rest of the snapshot")
    func restoredTotalsFollowTheirSource() {
        // A healthy source that answered with nothing is a REAL zero …
        let empty = ProgressCalculator.snapshot(
            ProgressInput(
                sourceHealth: .complete,
                now: now,
                reviewEvents: [ReviewEvent](),
                engagement: [EngagementActivity]()
            )
        )
        #expect(empty.reviewPerformance == ReviewPerformance())
        #expect(empty.engagement == ProgressEngagement())

        // … an unreadable source is nil even when the caller passed an empty list, because health wins …
        let unreadable = ProgressCalculator.snapshot(
            ProgressInput(
                sourceHealth: ProgressSourceHealth(
                    reviewEventsUnavailable: true, engagementUnavailable: true
                ),
                now: now,
                reviewEvents: [ReviewEvent](),
                engagement: [EngagementActivity]()
            )
        )
        #expect(unreadable.reviewPerformance == nil)
        #expect(unreadable.engagement == nil)

        // … and "no source at all" (`nil`, never `[]`) is unavailable too, not a healthy zero.
        let unwired = ProgressCalculator.snapshot(ProgressInput(now: now))
        #expect(unwired.reviewPerformance == nil)
        #expect(unwired.engagement == nil)
        #expect(unwired.hasData == false)
    }

    @Test("An unreadable plan yields nil adherence, never a zero board")
    func unreadablePlanHasNoAdherence() {
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true), now: now)
        )
        #expect(snapshot.adherence == nil)
        #expect(snapshot.adherence != PlanAdherence(), "unknown is not an empty board")
        #expect(snapshot.sessionsCompleted == nil)
    }

    @Test("A healthy plan with no sessions reports real zero adherence")
    func emptyPlanHasZeroAdherence() {
        let snapshot = ProgressCalculator.snapshot(ProgressInput(plan: plan([]), now: now))
        #expect(snapshot.adherence == PlanAdherence())
        #expect(snapshot.adherence != nil, "read, and empty")
        #expect(snapshot.sessionsCompleted == 0)
        #expect(snapshot.hasData == false)
    }

    private func evidence(_ id: String, minutes: Int?, completed: Int, outcome: StudySessionStatus = .completed) -> ArchivedStudyRecord {
        ArchivedStudyRecord(
            accountID: "acct-1",
            planID: "gone-plan",
            sessionID: id,
            subject: "CS201",
            outcome: outcome,
            scheduledAt: day(completed),
            completedAt: day(completed),
            estimatedMinutes: 60,
            measuredMinutes: minutes
        )
    }

    @Test("Archived evidence keeps a deleted plan's study in the streak")
    func archivedEvidenceCounts() {
        let survivor = plan([completedSession(0)])
        let archived = [evidence("s1", minutes: nil, completed: -1), evidence("s2", minutes: 45, completed: -2)]
        let withArchive = ProgressCalculator.snapshot(
            ProgressInput(plan: survivor, archivedSessions: archived, now: now)
        )
        #expect(withArchive.streakDays == 3)
        #expect(withArchive.itemsCompleted == 3)
        // 30 from the surviving plan + 45 measured. The unmeasured record adds no minutes: the archive
        // deliberately keeps `estimatedMinutes` in a separate field because it is a plan and not a
        // measurement, and F07 must not collapse the two.
        #expect(withArchive.minutesThisWeek == 75)

        let withoutArchive = ProgressCalculator.snapshot(ProgressInput(plan: survivor, now: now))
        #expect(withoutArchive.streakDays == 1)
        #expect(withoutArchive.minutesThisWeek == 30)
    }

    @Test("Archived evidence from another account never reaches the totals")
    func archiveIsAccountIsolated() {
        let survivor = plan([completedSession(0)])
        let mine = evidence("s1", minutes: 45, completed: -1)
        let foreign = ArchivedStudyRecord(
            accountID: "acct-2", planID: "other-plan", sessionID: "x1", subject: "CS201",
            outcome: .completed, scheduledAt: day(-1), completedAt: day(-1),
            estimatedMinutes: 60, measuredMinutes: 60
        )

        // With the account known, the foreign record is excluded outright.
        let isolated = ProgressCalculator.snapshot(
            ProgressInput(
                plan: survivor, archivedSessions: [mine, foreign], expectedAccountID: "acct-1", now: now
            )
        )
        #expect(isolated.itemsCompleted == 2)          // the live session + my archived one
        #expect(isolated.minutesThisWeek == 75)        // 30 + 45, never + 60

        // With the account unknown, a response that MIXES accounts is a contract violation: fail closed
        // rather than merge the half that might be mine.
        let mixed = ProgressCalculator.snapshot(
            ProgressInput(plan: survivor, archivedSessions: [mine, foreign], now: now)
        )
        #expect(mixed.itemsCompleted == 1)
        #expect(mixed.minutesThisWeek == 30)
    }

    @Test("An archived skipped session changes nothing — not activity, not adherence")
    func archivedSkippedContributesNothing() {
        let survivor = plan([completedSession(0)])
        let skipped = evidence("s2", minutes: 60, completed: -1, outcome: .skipped)
        let snapshot = ProgressCalculator.snapshot(
            ProgressInput(plan: survivor, archivedSessions: [skipped], now: now)
        )
        #expect(snapshot.itemsCompleted == 1)            // the live session only
        #expect(snapshot.streakDays == 1)                // the archive does not extend it
        #expect(snapshot.sessionsCompleted == 1)         // adherence is the plan's own count
        // Adherence is derived from the live plan alone, so an archived row is not invented for it.
        #expect(snapshot.subjects.count == 1)
        #expect(snapshot.subjects.first?.completedSessions == 1)
        #expect(snapshot.subjects.first?.totalSessions == 1)
    }

    @Test("The export reports an unavailable figure as unavailable, not as 0")
    func exportSaysUnavailable() {
        let labels = ProgressExportLabels(
            title: "Progress", period: "Period", minutes: "Minutes", activeDays: "Active days",
            sessionsCompleted: "Sessions completed", mastery: "Mastery", streak: "Streak",
            quizzes: "Quizzes", cards: "Cards", unavailable: "Not available"
        )
        let unknown = ProgressCalculator.snapshot(
            ProgressInput(sourceHealth: ProgressSourceHealth(planLoadIncomplete: true), now: now)
        )
        let doc = ProgressExportBuilder.build(
            snapshot: unknown, range: .last(days: 7), labels: labels, calendar: calendar, now: now
        )
        #expect(doc.rows.first { $0.id == "minutes" }?.value == "Not available")
        #expect(doc.rows.first { $0.id == "mastery" }?.value == "Not available")
        #expect(doc.rows.first { $0.id == "cards" }?.value == "Not available")

        let zero = ProgressCalculator.snapshot(ProgressInput(plan: plan([]), now: now))
        let emptyDoc = ProgressExportBuilder.build(
            snapshot: zero, range: .last(days: 7), labels: labels, calendar: calendar, now: now
        )
        #expect(emptyDoc.rows.first { $0.id == "minutes" }?.value == "0")
    }
}
