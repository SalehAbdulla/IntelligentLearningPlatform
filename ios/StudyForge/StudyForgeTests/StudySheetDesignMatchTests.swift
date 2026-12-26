//
//  StudySheetDesignMatchTests.swift
//  StudyForgeTests
//
//  F06 (stage 1 of the design match) — the three sheet items that put WORDS and TIMES on screen:
//  the "Reminders" list, the missed explanation, and the automatic-Done chip.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  Every existing F06 suite is an existing file, and the house rule here is one concern per file so
//  a review can read a change without hunting through a 900-line suite. The new items are display
//  only; the reminder RULES they read are covered by `StudySessionReminderSyncTests` and
//  `StudySessionEndNotificationTests`, which this file deliberately does not duplicate.
//
//  WHAT IS ACTUALLY BEING PROVEN
//  -----------------------------
//  1. REMINDERS: the sheet lists the moments the reminder rules would schedule for THIS session —
//     derived by calling the store's own two rule functions, so a rule change moves the list with
//     it. The three consequences that matter: a started session has no start reminder, a moment in
//     the past is not listed, and quiet hours suppress the reminder but not the session-end pair.
//  2. MISSED: the sentence names the session and quotes the SAME end time the `Ends` row prints.
//  3. CHIP: the automatic-Done chip says where the finish came from.
//
//  House rules honoured: a PINNED clock (never `Date.now`), in-memory doubles only, stable ids.
//

import Foundation
import Testing
@testable import StudyForge

/// `@MainActor` like every F06 suite in this target: the sheet's model is main-actor isolated, and
/// the tests drive it directly rather than hopping actors.
@MainActor
struct StudySheetDesignMatchTests {

    /// The pinned clock: 2023-11-14T22:13:20Z.
    private let fixedNow = Date(timeIntervalSince1970: 1_700_000_000)

    // MARK: Fixture

    private func plan(_ sessions: [StudySession], id: String = "plan-1") -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions,
            createdAt: fixedNow,
            updatedAt: fixedNow
        )
    }

    /// A session whose start is `startsIn` seconds from the pinned clock.
    private func session(
        id: String = "s1",
        startsIn: TimeInterval,
        minutes: Int = 45,
        status: StudySessionStatus = .pending,
        started: Bool = false,
        completedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: id,
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: fixedNow.addingTimeInterval(startsIn),
            status: status,
            startedAt: started ? fixedNow.addingTimeInterval(startsIn - 60) : nil,
            completedAt: completedAt
        )
    }

    /// The pinned clock as a REFERENCE, so the injected closure captures the clock rather than this
    /// test struct — the same shape the other F06 suites use.
    private final class TestClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    /// The sheet's view model over one plan, with the pinned clock and explicit notification choices.
    ///
    /// `sessions` must not be empty: the caller needs the session back to ask about it.
    private func model(
        _ sessions: [StudySession],
        preferences: NotificationPreferences = .default
    ) async -> (StudyPlanViewModel, StudySession) {
        let clock = TestClock(fixedNow)
        let store = InMemoryStudyPlanStore(seededWith: [plan(sessions)])
        let model = StudyPlanViewModel(
            store: store,
            now: { clock.now },
            reminderPreferences: preferences
        )
        await model.load()
        let session = model.plan?.sessions.first ?? sessions[0]
        return (model, session)
    }

    /// The one formatter the sheet uses for a clock time, repeated here so the test proves the
    /// FORMAT rather than echoing the implementation's own output.
    private func clock(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    // MARK: 1 — the reminders the rules actually schedule

    @Test("A pending session lists one reminder, at the store's own lead time")
    func pendingSessionListsTheStartReminder() async {
        // Starts in two hours, so the 30-minute reminder is well ahead of the clock.
        let (model, target) = await model([session(startsIn: 120 * 60)])

        let rows = model.reminderRows(for: target)
        #expect(rows.map(\.id) == ["reminder-beforeStart"])
        #expect(rows.first?.label == L10n.planRemindersBeforeStart.string)
        #expect(
            rows.first?.value
                == clock(target.scheduledAt.addingTimeInterval(-ReminderSyncingStudyPlanStore.reminderLead)),
            "the row shows the time the banner actually fires, from the store's own lead"
        )
    }

    @Test("A started session lists the two session-end moments, and no start reminder")
    func runningSessionListsTheEndMoments() async {
        // Started a minute ago on a 45-minute session, so both moments are still ahead.
        let (model, target) = await model([session(startsIn: -15 * 60, started: true)])
        #expect(target.isInProgress)

        let rows = model.reminderRows(for: target)
        #expect(rows.map(\.id) == ["reminder-finalMinute", "reminder-timeUp"], "time order")
        #expect(rows.first?.label == L10n.planCountdownFinalMinute.string)
        #expect(rows.last?.label == L10n.planCountdownTimeUp.string)
        #expect(rows.first?.value == clock(target.end.addingTimeInterval(-60)))
        #expect(rows.last?.value == clock(target.end))
        #expect(
            !rows.contains { $0.id == "reminder-beforeStart" },
            "a started session has nothing left to be reminded about"
        )
    }

    @Test("A session whose moments have all passed lists nothing")
    func pastMomentsListNothing() async {
        // Scheduled two hours ago with a 45-minute length: every moment is behind the clock.
        let (model, target) = await model([session(startsIn: -120 * 60)])

        #expect(model.reminderRows(for: target).isEmpty)
    }

    @Test("A completed or skipped session lists nothing, however far ahead its times are")
    func finishedSessionsListNothing() async {
        let (doneModel, done) = await model([
            session(startsIn: 120 * 60, status: .completed, started: true, completedAt: fixedNow),
        ])
        #expect(doneModel.reminderRows(for: done).isEmpty)

        let (skippedModel, skipped) = await model([session(startsIn: 120 * 60, status: .skipped)])
        #expect(skippedModel.reminderRows(for: skipped).isEmpty)
    }

    @Test("Quiet hours suppress the start reminder but never the two session-end moments")
    func quietHoursReachOnlyTheReminder() async {
        // A one-hour quiet window built from the start reminder's own fire hour, so the assertion
        // does not depend on when or where the suite runs.
        let start = fixedNow.addingTimeInterval(120 * 60)
            .addingTimeInterval(-ReminderSyncingStudyPlanStore.reminderLead)
        let quietHour = Calendar.current.component(.hour, from: start)
        var prefs = NotificationPreferences.default
        prefs.quietHoursEnabled = true
        prefs.quietStartHour = quietHour
        prefs.quietEndHour = (quietHour + 1) % 24
        #expect(prefs.isQuiet(hour: quietHour), "the window really is active for that hour")

        let (quietModel, quietTarget) = await model([session(startsIn: 120 * 60)], preferences: prefs)
        #expect(quietModel.reminderRows(for: quietTarget).isEmpty, "quiet hours hold the reminder")

        let (runningModel, running) = await model(
            [session(startsIn: -15 * 60, started: true)],
            preferences: prefs
        )
        #expect(
            runningModel.reminderRows(for: running).map(\.id) == ["reminder-finalMinute", "reminder-timeUp"],
            "the student is studying — these two ignore quiet hours on purpose"
        )
    }

    @Test("Turning study reminders off empties the list")
    func remindersOffListsNothing() async {
        var prefs = NotificationPreferences.default
        prefs.studyReminders = false

        let (pendingModel, pending) = await model([session(startsIn: 120 * 60)], preferences: prefs)
        #expect(pendingModel.reminderRows(for: pending).isEmpty)

        let (runningModel, running) = await model(
            [session(startsIn: -15 * 60, started: true)],
            preferences: prefs
        )
        #expect(runningModel.reminderRows(for: running).isEmpty)
    }

    @Test("The list agrees with the store's own derivation, row for row")
    func listMatchesTheStoresDerivation() async {
        let (model, target) = await model([session(startsIn: -15 * 60, started: true)])
        guard let plan = model.plan else {
            Issue.record("no plan loaded")
            return
        }

        let derived = ReminderSyncingStudyPlanStore.scheduledReminders(
            for: target,
            in: plan,
            preferences: .default,
            now: fixedNow
        )
        let rows = model.reminderRows(for: target)

        #expect(rows.count == derived.count)
        #expect(rows.map(\.value) == derived.map { clock($0.fireAt) }, "same moments, same formatter")
    }

    // MARK: 3 — the missed explanation

    @Test("The missed line names the session and quotes the same end time as the Ends row")
    func missedBodyQuotesTheSessionsOwnEnd() async {
        // Scheduled a day ago and never started: the sheet's own outcome logic calls it missed, and
        // the sentence has to quote THAT session's end.
        let (model, target) = await model([session(startsIn: -24 * 60 * 60)])
        #expect(model.outcome(for: target) == .missed)

        let body = model.missedSessionBody(for: target)
        #expect(body.contains(target.subject))
        #expect(body.contains(clock(target.end)))
        #expect(
            body == L10n.planOutcomeMissedBody.string(target.subject, clock(target.end)),
            "the sentence is the catalogue's, with the session's own values"
        )
        #expect(!body.contains("without being started"), "the old line is gone")

        let endsRow = model.detailRows(for: target).first { $0.id == "ends" }
        #expect(endsRow?.value == clock(target.end), "the row above it prints the same moment")
    }

    // MARK: 4 — the automatic-Done chip

    @Test("The automatic-Done chip says where the finish came from")
    func chipNamesTheActivity() async {
        let clock = TestClock(fixedNow)
        let model = StudyPlanViewModel(store: InMemoryStudyPlanStore(), now: { clock.now })
        #expect(model.recordedAutomaticallyTitle == "Recorded automatically from your activity")
    }
}
