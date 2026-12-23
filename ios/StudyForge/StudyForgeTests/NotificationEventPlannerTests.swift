//
//  NotificationEventPlannerTests.swift
//  StudyForgeTests
//
//  F14-a — a notification for every real event the app actually has: a quiz you have not taken,
//  a group session inside the next 24 hours, and a 7-day streak milestone. One test per event
//  proves it produces the right kind and `NotificationTarget`, and one proves preferences still
//  gate the two muteable kinds.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Notification events (F14-a)")
@MainActor
struct NotificationEventPlannerTests {

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func quiz(id: String, attempted: Bool = false) -> Quiz {
        Quiz(
            id: id,
            title: "Trees quiz",
            questionType: .multipleChoice,
            questions: [],
            attempts: attempted ? [QuizAttempt()] : []
        )
    }

    private func group(id: String, nextSession: Date?) -> StudyGroup {
        StudyGroup(id: id, name: "Algorithms", nextSessionAt: nextSession)
    }

    @Test("An unattempted quiz becomes a quizDue event pointing at the quiz screen")
    func quizDueEvent() {
        let events = NotificationEventPlanner.events(
            quizzes: [quiz(id: "q1")],
            groups: [],
            streakDays: 0,
            preferences: .default,
            now: now
        )

        #expect(events.count == 1)
        #expect(events.first?.kind == .quizDue)
        #expect(events.first?.target == .quiz)
        #expect(events.first?.id == "quizdue-q1")
    }

    @Test("A quiz already attempted is not announced again")
    func attemptedQuizIsSilent() {
        let events = NotificationEventPlanner.events(
            quizzes: [quiz(id: "q1", attempted: true)],
            groups: [],
            streakDays: 0,
            preferences: .default,
            now: now
        )
        #expect(events.isEmpty)
    }

    @Test("A group session in the next 24 hours becomes a groupActivity event on the group screen")
    func groupActivityEvent() {
        let events = NotificationEventPlanner.events(
            quizzes: [],
            groups: [group(id: "g1", nextSession: now.addingTimeInterval(3 * 3600))],
            streakDays: 0,
            preferences: .default,
            now: now
        )

        #expect(events.count == 1)
        #expect(events.first?.kind == .groupActivity)
        #expect(events.first?.target == .group)
        #expect(events.first?.id == "groupactivity-g1")
    }

    @Test("A group session past the 24-hour window is not announced yet")
    func farGroupSessionIsSilent() {
        let events = NotificationEventPlanner.events(
            quizzes: [],
            groups: [group(id: "g1", nextSession: now.addingTimeInterval(48 * 3600))],
            streakDays: 0,
            preferences: .default,
            now: now
        )
        #expect(events.isEmpty)
    }

    @Test("A 7-day streak milestone becomes an achievement event on the progress screen")
    func achievementEvent() {
        let events = NotificationEventPlanner.events(
            quizzes: [],
            groups: [],
            streakDays: 7,
            preferences: .default,
            now: now
        )

        #expect(events.count == 1)
        #expect(events.first?.kind == .achievement)
        #expect(events.first?.target == .progress)
        #expect(events.first?.id == "achievement-streak-7")
    }

    @Test("A non-milestone streak (e.g. 3 days) announces nothing")
    func nonMilestoneStreakIsSilent() {
        let events = NotificationEventPlanner.events(
            quizzes: [], groups: [], streakDays: 3, preferences: .default, now: now
        )
        #expect(events.isEmpty)
    }

    @Test("Turning quizDue off stops the quiz event; turning group activity off stops the group one")
    func preferencesGateMuteableEvents() {
        var preferences = NotificationPreferences.default
        preferences.quizDue = false
        preferences.groupActivity = false

        let events = NotificationEventPlanner.events(
            quizzes: [quiz(id: "q1")],
            groups: [group(id: "g1", nextSession: now.addingTimeInterval(3600))],
            streakDays: 0,
            preferences: preferences,
            now: now
        )
        #expect(events.isEmpty)
    }

    @Test("Achievements are not muteable, so a milestone survives preferences that mute the rest")
    func achievementNotGated() {
        var preferences = NotificationPreferences.default
        preferences.quizDue = false
        preferences.groupActivity = false

        let events = NotificationEventPlanner.events(
            quizzes: [], groups: [], streakDays: 14, preferences: preferences, now: now
        )
        #expect(events.count == 1)
        #expect(events.first?.kind == .achievement)
    }

    @Test("The ids are stable, so a re-sync replaces rather than duplicates")
    func eventsAreIdempotent() async throws {
        let store = InMemoryNotificationStore()
        let planned = NotificationEventPlanner.events(
            quizzes: [quiz(id: "q1")],
            groups: [group(id: "g1", nextSession: now.addingTimeInterval(3600))],
            streakDays: 7,
            preferences: .default,
            now: now
        )
        for event in planned { try await store.add(event) }
        for event in planned { try await store.add(event) }

        let stored = try await store.all()
        #expect(stored.count == 3)
    }
}
