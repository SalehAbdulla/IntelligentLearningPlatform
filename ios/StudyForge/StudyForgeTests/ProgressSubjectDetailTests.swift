//
//  ProgressSubjectDetailTests.swift
//  StudyForgeTests
//
//  F07 G10a — the two facts the subject-details screen adds to a subject row, and the export
//  report's twelve-week window.
//
//  WHY A NEW SUITE
//  ---------------
//  `ProgressSnapshot` gained three small fields for these screens: `SubjectProgress.nextSessionAt`,
//  `SubjectProgress.lastCompletedAt` and `ProgressSnapshot.history`. They are computed by
//  `ProgressCalculator`, which is pure — so the two things a detail screen can get wrong (showing a
//  session that is not next, and showing a date for a subject the planner never scheduled) are
//  asserted here instead of being eyeballed on a device.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Subject detail and export window (F07)")
struct ProgressSubjectDetailTests {

    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_773_000_000)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now))!
    }

    private func plan(
        subjects: [String],
        sessions: [StudySession]
    ) -> StudyPlan {
        StudyPlan(
            input: StudyPlanInput(subjects: subjects, weeklyHours: 5, intensity: .balanced),
            sessions: sessions
        )
    }

    @Test("A subject reports its next upcoming session and its most recent completed one")
    func datesComeFromTheRightSessions() {
        let studyPlan = plan(subjects: ["Maths"], sessions: [
            // Completed, oldest and newest.
            StudySession(subject: "Maths", estimatedMinutes: 30,
                         scheduledAt: day(-10), status: .completed),
            StudySession(subject: "Maths", estimatedMinutes: 45,
                         scheduledAt: day(-2), status: .completed),
            // Upcoming: the nearer one is the NEXT session.
            StudySession(subject: "Maths", estimatedMinutes: 30,
                         scheduledAt: day(5), status: .pending),
            StudySession(subject: "Maths", estimatedMinutes: 30,
                         scheduledAt: day(2), status: .pending),
            // Missed (pending, in the past) is neither next nor completed.
            StudySession(subject: "Maths", estimatedMinutes: 30,
                         scheduledAt: day(-1), status: .pending)
        ])

        let subjects = ProgressCalculator.subjectProgress(studyPlan, now: now)
        let maths = subjects.first { $0.subject == "Maths" }

        #expect(maths?.nextSessionAt == day(2), "the soonest session still ahead")
        #expect(maths?.lastCompletedAt == day(-2), "the latest session already done")
        #expect(maths?.missedSessions == 1, "the past pending session is missed, not upcoming")
    }

    @Test("A subject with no sessions reports no dates at all")
    func noSessionsMeansNoDates() {
        // "Databases" is named in the plan and never scheduled — the board's "Progress, empty" row.
        let studyPlan = plan(subjects: ["Databases"], sessions: [])
        let databases = ProgressCalculator.subjectProgress(studyPlan, now: now).first

        #expect(databases?.hasSessions == false)
        #expect(databases?.nextSessionAt == nil)
        #expect(databases?.lastCompletedAt == nil)
        #expect(databases?.percent == 0)
    }

    @Test("No plan means no subject rows, so nothing claims a date or a percentage")
    func noPlanMeansNoSubjects() {
        #expect(ProgressCalculator.subjectProgress(nil, now: now).isEmpty)
    }

    @Test("The export window is ninety contiguous days ending today")
    func historyIsNinetyDays() {
        let input = ProgressInput(
            materials: [Material(title: "Lecture", source: .text, text: "body", createdAt: day(-3))],
            now: now
        )
        let snapshot = ProgressCalculator.snapshot(input)

        #expect(snapshot.history.count == ProgressCalculator.historyDays)
        #expect(snapshot.history.first?.day == day(-(ProgressCalculator.historyDays - 1)))
        #expect(snapshot.history.last?.day == calendar.startOfDay(for: now))

        // Contiguous: every neighbouring pair is exactly one day apart.
        let gaps = zip(snapshot.history, snapshot.history.dropFirst()).map { earlier, later in
            calendar.dateComponents([.day], from: earlier.day, to: later.day).day
        }
        #expect(gaps.allSatisfy { $0 == 1 }, "no gaps, or 'active days in the period' is wrong")

        // The import lands on its own day and nothing else is active.
        #expect(snapshot.history.filter { $0.items > 0 }.count == 1)
    }
}
