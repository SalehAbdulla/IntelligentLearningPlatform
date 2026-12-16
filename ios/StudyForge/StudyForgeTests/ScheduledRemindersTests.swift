//
//  ScheduledRemindersTests.swift
//  StudyForgeTests
//
//  F14 — the "scheduled reminders" screen's logic, driven through the scheduler seam.
//
//  The screen exists because reminders are set silently, so the two states that matter are
//  "something is pending and here it is" and "nothing is pending, and that is a normal Tuesday".
//  Getting either wrong makes the screen lie, which is worse than not having it.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Scheduled reminders")
@MainActor
struct ScheduledRemindersTests {

    private enum TestError: Error { case boom }

    /// Everything fails, so the screen has to say so rather than claim "nothing scheduled".
    private struct FailingScheduler: StudyReminderScheduler {
        func schedule(_ request: StudyReminderRequest) async throws { throw TestError.boom }
        func cancelPending(ids: [String]) async throws { throw TestError.boom }
        func pendingIdentifiers() async throws -> [String] { throw TestError.boom }
        func pendingRequests() async throws -> [StudyReminderRequest] { throw TestError.boom }
    }

    private func reminder(_ id: String, in seconds: TimeInterval) -> StudyReminderRequest {
        StudyReminderRequest(id: id, title: "Session \(id)", body: "Body", fireAt: .now.addingTimeInterval(seconds))
    }

    @Test("Pending reminders are listed soonest first")
    func listsSoonestFirst() async throws {
        let scheduler = InMemoryStudyReminderScheduler()
        // Scheduled out of order on purpose: the screen's order is the student's, not the store's.
        try await scheduler.schedule(reminder("late", in: 2 * 3600))
        try await scheduler.schedule(reminder("soon", in: 20 * 60))

        let model = ScheduledRemindersViewModel(scheduler: scheduler)
        await model.load()

        let listed = try #require(model.state.value)
        #expect(listed.map(\.id) == ["soon", "late"])
    }

    @Test("Nothing pending is an empty state, not an empty list")
    func emptyIsItsOwnState() async {
        let model = ScheduledRemindersViewModel(scheduler: InMemoryStudyReminderScheduler())
        await model.load()

        // `.empty` rather than `.loaded([])`: the screen must be able to explain itself instead of
        // rendering a blank list the student reads as a failure.
        guard case .empty = model.state else {
            Issue.record("expected .empty, got \(model.state)")
            return
        }
    }

    @Test("Cancelling removes the reminder and re-reads the system")
    func cancelReloads() async throws {
        let scheduler = InMemoryStudyReminderScheduler()
        try await scheduler.schedule(reminder("a", in: 20 * 60))
        try await scheduler.schedule(reminder("b", in: 60 * 60))

        let model = ScheduledRemindersViewModel(scheduler: scheduler)
        await model.load()
        await model.cancel(id: "a")

        // The row is gone because the SYSTEM says it is gone, not because the view model deleted it
        // locally — that distinction is the whole reason `cancel` re-reads.
        let listed = try #require(model.state.value)
        #expect(listed.map(\.id) == ["b"])
        let stillPending = try await scheduler.pendingRequests()
        #expect(stillPending.map(\.id) == ["b"])
    }

    @Test("A failing scheduler is reported, not shown as nothing scheduled")
    func failureIsNotEmptiness() async {
        let model = ScheduledRemindersViewModel(scheduler: FailingScheduler())
        await model.load()

        guard case .failed = model.state else {
            Issue.record("expected .failed, got \(model.state)")
            return
        }
    }
}
