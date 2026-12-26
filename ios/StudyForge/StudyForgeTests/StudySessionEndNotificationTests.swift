//
//  StudySessionEndNotificationTests.swift
//  StudyForgeTests
//
//  F06 (stage 6) — the two notifications a STARTED session owns: "1 minute left" at `end - 60s`
//  and "Time is up" at `end`.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  `StudySessionReminderSyncTests` covers the 30-minute reminder family and is an EXISTING file;
//  `check-lane.sh` admits a NEW file under `StudyForgeTests/` ("new (yours)") but treats an edit to
//  an existing suite as someone else's. The new family therefore gets its own suite.
//
//  WHAT IS SHARED WITH THAT SUITE, AND WHY IT MATTERS
//  --------------------------------------------------
//  Everything: same decorator, same reconciliation, same scheduler seam. That is the design — a
//  started session must LOSE its reminder and GAIN these two in one pass, so a finish, skip,
//  reschedule or automatic Done needs no cancellation code of its own. The tests below assert both
//  directions of that (finishing removes them; the two families never cancel each other).
//
//  House rules honoured: in-memory doubles only, a PINNED clock, stable identifiers, no randomness,
//  no timing-dependent assertions.
//

import Foundation
import Testing
@testable import StudyForge

struct StudySessionEndNotificationTests {

    /// The pinned clock: 2023-11-14T22:13:20Z. Every instant below is relative to it.
    private let fixedNow = Date(timeIntervalSince1970: 1_700_000_000)

    // MARK: Test doubles (test-local; production seams stay untouched)

    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    /// Counts prompts so "F06 never asks for permission" is an assertion, not a hope.
    private final class CountingAuthorizer: NotificationAuthorizer, @unchecked Sendable {
        private let lock = NSLock()
        private var status: NotificationAuthorization
        private var prompts = 0

        init(status: NotificationAuthorization) { self.status = status }

        var promptCount: Int { lock.withLock { prompts } }

        func currentStatus() async -> NotificationAuthorization {
            lock.withLock { status }
        }

        func requestAuthorization() async -> NotificationAuthorization {
            lock.withLock { prompts += 1; return status }
        }
    }

    // MARK: Fixture

    private struct Fixture {
        let clock: TestClock
        let inner: InMemoryStudyPlanStore
        let notifications: InMemoryNotificationStore
        let authorizer: CountingAuthorizer
        let scheduler: InMemoryStudyReminderScheduler
        let store: ReminderSyncingStudyPlanStore
    }

    private func makeFixture(
        status: NotificationAuthorization = .granted,
        preferences: NotificationPreferences = .default
    ) async -> Fixture {
        let clock = TestClock(fixedNow)
        let inner = InMemoryStudyPlanStore()
        let notifications = InMemoryNotificationStore()
        if preferences != .default {
            try? await notifications.savePreferences(preferences)
        }
        let authorizer = CountingAuthorizer(status: status)
        let scheduler = InMemoryStudyReminderScheduler(now: { clock.now })
        let store = ReminderSyncingStudyPlanStore(
            inner: inner,
            notifications: notifications,
            authorizer: authorizer,
            reminderScheduler: scheduler,
            now: { clock.now }
        )
        return Fixture(
            clock: clock, inner: inner, notifications: notifications,
            authorizer: authorizer, scheduler: scheduler, store: store
        )
    }

    /// A session the student STARTED, whose end lands exactly `endsAfter` seconds from the clock.
    ///
    /// `minutes` fixes the length, so `scheduledAt` is derived backwards from the intended end — the
    /// end is what these notifications are about, and deriving it the other way would make every
    /// expectation restate the arithmetic in `StudySession.end` instead of the intended moment.
    private func inProgress(
        id: String,
        endsAfter: TimeInterval,
        subject: String = "Databases",
        minutes: Int = 45
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: fixedNow.addingTimeInterval(endsAfter - TimeInterval(minutes) * 60),
            status: .pending,
            startedAt: fixedNow.addingTimeInterval(endsAfter - TimeInterval(minutes) * 60)
        )
    }

    /// Pending and never started — the family the 30-minute reminder owns.
    private func notStarted(id: String, in seconds: TimeInterval, minutes: Int = 45) -> StudySession {
        StudySession(
            id: id,
            subject: "Algorithms",
            estimatedMinutes: minutes,
            scheduledAt: fixedNow.addingTimeInterval(seconds)
        )
    }

    private func plan(_ sessions: [StudySession], id: String = "plan-1") -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            createdAt: fixedNow,
            updatedAt: fixedNow
        )
    }

    private func pendingIDs(_ fixture: Fixture) async throws -> [String] {
        try await fixture.scheduler.pendingIdentifiers()
    }

    private func lastMinuteID(_ sessionID: String) -> String {
        ReminderSyncingStudyPlanStore.sessionEndPrefix + sessionID
    }

    private func timeUpID(_ sessionID: String) -> String {
        ReminderSyncingStudyPlanStore.timeUpPrefix + sessionID
    }

    // MARK: The two requests themselves

    @Test("A started session with 30 minutes left schedules both, at end − 60s and at end")
    func bothRequestsForASessionWithTimeLeft() async throws {
        let f = await makeFixture()
        let session = inProgress(id: "s1", endsAfter: 30 * 60)
        try await f.store.add(plan([session]))

        let requests = f.scheduler.pendingRequests
        #expect(requests.map(\.id) == [lastMinuteID("s1"), timeUpID("s1")])
        #expect(requests.first?.fireAt == session.end.addingTimeInterval(-60))
        #expect(requests.last?.fireAt == session.end)
        #expect(requests.first?.title == "Databases")
        #expect(requests.first?.body.isEmpty == false)
        #expect(requests.first?.body != requests.last?.body)
    }

    @Test("A session whose final minute has already passed schedules Time is up alone")
    func timeUpOnlyWhenTheFinalMinuteIsGone() async throws {
        let f = await makeFixture()
        let session = inProgress(id: "s1", endsAfter: 30)
        try await f.store.add(plan([session]))

        let ids = try await pendingIDs(f)
        #expect(ids == [timeUpID("s1")])
        #expect(f.scheduler.pendingRequests.first?.fireAt == session.end)
    }

    @Test("A session that is already over schedules nothing")
    func nothingForAFinishedWindow() async throws {
        let f = await makeFixture()
        try await f.store.add(plan([inProgress(id: "s1", endsAfter: -15 * 60)]))

        let ids = try await pendingIDs(f)
        #expect(ids.isEmpty)
    }

    @Test("A pending session that was never started belongs to the reminder family only")
    func notStartedSessionsAreNotInThisFamily() async throws {
        let f = await makeFixture()
        let session = notStarted(id: "s1", in: 2 * 60 * 60)
        try await f.store.add(plan([session]))

        let ids = try await pendingIDs(f)
        #expect(ids == [ReminderSyncingStudyPlanStore.idPrefix + "s1"], "the 30-minute reminder, unchanged")
        #expect(!ids.contains(lastMinuteID("s1")))
        #expect(!ids.contains(timeUpID("s1")))
    }

    @Test("Completed, skipped, missed and automatically recorded sessions schedule nothing here")
    func finishedSessionsAreNotInThisFamily() async throws {
        let f = await makeFixture()
        let completed = StudySession(
            id: "done", subject: "Databases", estimatedMinutes: 45,
            scheduledAt: fixedNow.addingTimeInterval(-10 * 60), status: .completed,
            startedAt: fixedNow.addingTimeInterval(-40 * 60), completedAt: fixedNow
        )
        let skipped = StudySession(
            id: "skip", subject: "Databases", estimatedMinutes: 45,
            scheduledAt: fixedNow.addingTimeInterval(20 * 60), status: .skipped
        )
        // Missed: never started, and its end is behind us — derived, never stored.
        let missed = StudySession(
            id: "miss", subject: "Databases", estimatedMinutes: 45,
            scheduledAt: fixedNow.addingTimeInterval(-60 * 60)
        )
        // The automatic Done (stage 5): finished by the clock, not by a tap. Same status, and the
        // flag must not resurrect the family either.
        let recorded = StudySession(
            id: "auto", subject: "Databases", estimatedMinutes: 45,
            scheduledAt: fixedNow.addingTimeInterval(-50 * 60), status: .completed,
            startedAt: fixedNow.addingTimeInterval(-95 * 60), completedAt: fixedNow,
            recordedAutomatically: true
        )

        try await f.store.add(plan([completed, skipped, missed, recorded]))

        let ids = try await pendingIDs(f)
        #expect(ids.isEmpty, "none of the four is in progress, so no family applies")
    }

    @Test("Quiet hours do not suppress the session-end notifications")
    func quietHoursDoNotSuppressThisFamily() async throws {
        // The quiet window is built around the fire hour of "1 minute left", so the assertion does
        // not depend on the machine's time zone or the hour the suite happens to run at.
        let end = fixedNow.addingTimeInterval(30 * 60)
        let lastMinute = end.addingTimeInterval(-60)
        let quietHour = Calendar.current.component(.hour, from: lastMinute)

        var prefs = NotificationPreferences.default
        prefs.quietHoursEnabled = true
        prefs.quietStartHour = quietHour
        prefs.quietEndHour = (quietHour + 1) % 24
        #expect(prefs.isQuiet(hour: quietHour), "the window really is active for that hour")

        let f = await makeFixture(preferences: prefs)
        // A started session whose "1 minute left" fires in the quiet hour …
        let running = inProgress(id: "s1", endsAfter: 30 * 60)
        // … and an old-family session whose 30-minute reminder fires at the very SAME instant, so
        // the two families are judged on one clock moment: the reminder is held, these are delivered.
        let reminder = notStarted(id: "old1", in: 59 * 60)
        #expect(
            reminder.scheduledAt.addingTimeInterval(-ReminderSyncingStudyPlanStore.reminderLead)
                == lastMinute,
            "the contrast is exact, not approximate"
        )

        try await f.store.add(plan([running, reminder]))

        let ids = try await pendingIDs(f)
        #expect(ids.contains(lastMinuteID("s1")), "the student is studying — this one must arrive")
        #expect(ids.contains(timeUpID("s1")))
        #expect(
            !ids.contains(ReminderSyncingStudyPlanStore.idPrefix + "old1"),
            "quiet hours still hold the 30-minute reminder"
        )
    }

    // MARK: Permission (read only — F14 owns the prompt)

    @Test("Denied or not-determined permission schedules nothing and asks nothing")
    func unauthorisedSchedulesNothingAndNeverPrompts() async throws {
        for status in [NotificationAuthorization.denied, .notDetermined] {
            let f = await makeFixture(status: status)
            try await f.store.add(plan([inProgress(id: "s1", endsAfter: 30 * 60)]))

            let ids = try await pendingIDs(f)
            #expect(ids.isEmpty, "no permission ⇒ no pending request, family included")
            #expect(f.authorizer.promptCount == 0, "F06 must never request permission")
        }
    }

    // MARK: Lifecycle — derived, so removal needs no extra code

    @Test("Finishing the session removes both requests")
    func finishingRemovesBoth() async throws {
        let f = await makeFixture()
        let running = inProgress(id: "s1", endsAfter: 30 * 60)
        try await f.store.add(plan([running]))
        let before = try await pendingIDs(f)
        #expect(before.count == 2)

        let finished = StudySession(
            id: "s1", subject: running.subject, estimatedMinutes: running.estimatedMinutes,
            scheduledAt: running.scheduledAt, status: .completed,
            startedAt: running.startedAt, completedAt: fixedNow
        )
        try await f.store.add(plan([finished]))

        let after = try await pendingIDs(f)
        #expect(after.isEmpty, "one reconciliation cancels what it no longer derives")
    }

    @Test("The two families never cancel each other, and neither touches F14's ids")
    func familiesCoexistWithoutCancellingEachOther() async throws {
        let f = await makeFixture()
        let fireAt = fixedNow.addingTimeInterval(600)
        // Stale ids from both families, plus an F14 request that is none of F06's business.
        for id in ["reminder-ghost", "sessionend-ghost", "sessiontimeup-ghost", "quizDue-weekly"] {
            try await f.scheduler.schedule(StudyReminderRequest(id: id, title: "t", body: "b", fireAt: fireAt))
        }

        try await f.store.add(plan([
            inProgress(id: "s1", endsAfter: 30 * 60),
            notStarted(id: "s2", in: 3 * 60 * 60),
        ]))

        let ids = try await pendingIDs(f)
        #expect(ids == [
            "quizDue-weekly",
            ReminderSyncingStudyPlanStore.idPrefix + "s2",
            lastMinuteID("s1"),
            timeUpID("s1"),
        ])
        #expect(!ids.contains("reminder-ghost"), "the old family still cleans its own ghosts")
        #expect(!ids.contains("sessionend-ghost"), "so does the new one")
        #expect(!ids.contains("sessiontimeup-ghost"))
        #expect(ids.contains("quizDue-weekly"), "an id outside F06's prefixes is never cancelled")
    }

    @Test("Two reconciles leave the same two requests: stable ids, no duplicates")
    func idsAreStableAcrossReconciles() async throws {
        let f = await makeFixture()
        try await f.store.add(plan([inProgress(id: "s1", endsAfter: 30 * 60)]))
        let first = try await pendingIDs(f)

        _ = try await f.store.all()        // a screen load: one more reconciliation
        _ = try await f.store.all()        // and another

        let later = try await pendingIDs(f)
        #expect(later == first)
        #expect(first.count == 2)
        #expect(f.scheduler.pendingRequests.count == 2, "same identifier replaces: never two per moment")
    }

    @Test("Turning study reminders off silences this family too")
    func studyRemindersOffSilencesTheFamily() async throws {
        var prefs = NotificationPreferences.default
        prefs.studyReminders = false
        let f = await makeFixture(preferences: prefs)

        try await f.store.add(plan([inProgress(id: "s1", endsAfter: 30 * 60)]))

        let ids = try await pendingIDs(f)
        #expect(ids.isEmpty)
    }

    @Test("The pure derivation reports the same bounded set the reconcile schedules")
    func pureDerivationMatchesWhatIsScheduled() async throws {
        let prefs = NotificationPreferences.default
        let running = inProgress(id: "s1", endsAfter: 30 * 60)
        let derived = ReminderSyncingStudyPlanStore.sessionEndRequests(
            for: plan([running]),
            preferences: prefs,
            now: fixedNow
        )
        #expect(derived.map(\.id) == [lastMinuteID("s1"), timeUpID("s1")])
        #expect(derived.map(\.fireAt) == [running.end.addingTimeInterval(-60), running.end])

        // The bound: three concurrent in-progress sessions would be six requests, so the family is
        // capped at four — two sessions — earliest first.
        let many = (1...3).map { inProgress(id: "m\($0)", endsAfter: TimeInterval($0) * 60) }
        let capped = ReminderSyncingStudyPlanStore.sessionEndRequests(
            for: plan(many),
            preferences: prefs,
            now: fixedNow
        )
        #expect(capped.count == ReminderSyncingStudyPlanStore.sessionEndLimit)
        #expect(capped.count < 6)
    }
}
