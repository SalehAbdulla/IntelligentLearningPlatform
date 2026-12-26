//
//  StudyPlanAutoRecordTests.swift
//  StudyForgeTests
//
//  F06 (stage 5a) — the automatic Done: a session whose window has passed is recorded as Done only
//  when there is genuine study activity inside that window, silently, and without ever overriding
//  what the student decided.
//
//  WHY A FILE OF ITS OWN
//  ---------------------
//  Every earlier session suite is an existing file; `check-lane.sh` admits a NEW file under
//  `StudyForgeTests/` ("new (yours)") but flags an edit to an existing suite as OUT OF LANE.
//
//  WHY THE CLOCK AND THE ACTIVITY ARE INJECTED
//  -------------------------------------------
//  The rule is entirely about time — a window, a deadline and an instant inside it — so each case
//  pins the clock and hands over a fixed list of activity timestamps. Nothing reads `Date.now` and
//  nothing touches a real store (house rule, CONTRIBUTING §7).
//

import Foundation
import Testing
@testable import StudyForge

/// A clock the tests can move — the same shape `StudySessionFinishTests` uses.
private final class TestClock {
    var now: Date
    init(_ now: Date) { self.now = now }
    func advance(seconds: Int) { now = now.addingTimeInterval(TimeInterval(seconds)) }
}

/// The seam under test: says "yes" only for a timestamp INSIDE the window it is asked about.
///
/// Deliberately not a mock of any real store: this stage's contract is the window, and keeping the
/// fake time-shaped is what lets the test prove that activity before the start or after the end is
/// ignored.
private struct FakeActivity: StudyActivitySource {
    let timestamps: [Date]

    func latestActivity(in window: DateInterval) async -> Date? {
        timestamps
            .filter { $0 >= window.start && $0 <= window.end }
            .max()
    }
}

/// A source whose answer can change between calls.
///
/// It exists for one case: the model loads when NOTHING had been recorded, another screen saves a
/// newer plan, and only then does activity appear. A reconcile built on the model's stale copy would
/// now record the session and overwrite that newer write — and this fake is what makes that race
/// reproducible.
private final class MutableActivity: StudyActivitySource, @unchecked Sendable {
    var timestamps: [Date]

    init(_ timestamps: [Date] = []) { self.timestamps = timestamps }

    func latestActivity(in window: DateInterval) async -> Date? {
        timestamps
            .filter { $0 >= window.start && $0 <= window.end }
            .max()
    }
}

@Suite("F06 automatic Done")
@MainActor
struct StudyPlanAutoRecordTests {
    /// 2001-09-09 01:46:40 UTC — the session's start, so no expectation can drift.
    private let start = Date(timeIntervalSince1970: 1_000_000_000)
    private let minutes = 45
    private var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }

    private func session(
        scheduledAt: Date? = nil,
        status: StudySessionStatus = .pending,
        startedAt: Date? = nil,
        completedAt: Date? = nil
    ) -> StudySession {
        StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: scheduledAt ?? start,
            status: status,
            startedAt: startedAt,
            completedAt: completedAt
        )
    }

    private func viewModel(
        _ sessions: [StudySession],
        clock: TestClock,
        activity timestamps: [Date] = []
    ) -> StudyPlanViewModel {
        let plan = StudyPlan(
            id: "p1",
            input: StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced),
            sessions: sessions
        )
        return StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan]),
            now: { clock.now },
            activity: FakeActivity(timestamps: timestamps)
        )
    }

    /// One-session convenience, so most cases read as one line.
    private func viewModel(
        _ session: StudySession,
        clock: TestClock,
        activity timestamps: [Date] = []
    ) -> StudyPlanViewModel {
        viewModel([session], clock: clock, activity: timestamps)
    }

    // MARK: The rule

    @Test("Activity inside the window records the session as Done, stamped with the activity time")
    func activityInsideTheWindowRecordsDone() async {
        let studied = start.addingTimeInterval(20 * 60)
        let model = viewModel(session(), clock: TestClock(end.addingTimeInterval(60)), activity: [studied])
        await model.load()

        let recorded = model.session(id: "s1")
        #expect(recorded?.status == .completed)
        #expect(recorded?.recordedAutomatically == true)
        #expect(recorded?.completedAt == studied, "the finish time is WHEN THEY STUDIED, not when the app opened")
    }

    @Test("Activity BEFORE the session does not count: it stays missed")
    func activityBeforeTheStartDoesNotCount() async {
        let before = start.addingTimeInterval(-60)
        let model = viewModel(session(), clock: TestClock(end.addingTimeInterval(60)), activity: [before])
        await model.load()

        let untouched = model.session(id: "s1")
        #expect(untouched?.status == .pending)
        #expect(untouched?.recordedAutomatically == nil)
        #expect(model.outcome(for: session()) == .missed)
    }

    @Test("Activity AFTER the end does not count: it stays missed")
    func activityAfterTheEndDoesNotCount() async {
        let after = end.addingTimeInterval(60)
        let model = viewModel(session(), clock: TestClock(end.addingTimeInterval(120)), activity: [after])
        await model.load()

        #expect(model.session(id: "s1")?.status == .pending)
        #expect(model.outcome(for: session()) == .missed)
    }

    @Test("No activity changes nothing at all")
    func noActivityChangesNothing() async {
        let model = viewModel(session(), clock: TestClock(end.addingTimeInterval(60)))
        await model.load()

        #expect(model.session(id: "s1")?.status == .pending)
        #expect(model.session(id: "s1")?.completedAt == nil)
        #expect(model.outcome(for: session()) == .missed)
    }

    @Test("A session inside its own window is untouched, even with activity in it")
    func aLiveWindowIsUntouched() async {
        // The clock stands a minute before the end: the student still has the window.
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(-60)),
            activity: [start.addingTimeInterval(10 * 60)]
        )
        await model.load()

        #expect(model.session(id: "s1")?.status == .pending)
        #expect(model.outcome(for: session()) == nil, "still upcoming, not missed and not done")
    }

    @Test("A started session with no activity stays in progress — never auto-done, never missed")
    func startedWithoutActivityStaysInProgress() async {
        let started = session(startedAt: start.addingTimeInterval(5 * 60))
        let model = viewModel(started, clock: TestClock(end.addingTimeInterval(60)))
        await model.load()

        let live = model.session(id: "s1")
        #expect(live?.status == .pending)
        #expect(live?.isInProgress == true)
        #expect(live?.recordedAutomatically == nil)
        #expect(model.outcome(for: started) == nil, "a start is never missed")
    }

    @Test("A started session WITH activity is recorded done, keeping its measured length")
    func startedWithActivityIsRecordedDone() async {
        let startedAt = start.addingTimeInterval(5 * 60)
        let studied = start.addingTimeInterval(30 * 60)
        let model = viewModel(
            session(startedAt: startedAt),
            clock: TestClock(startedAt.addingTimeInterval(TimeInterval(minutes * 60) + 60)),
            activity: [studied]
        )
        await model.load()

        let recorded = model.session(id: "s1")
        #expect(recorded?.status == .completed)
        #expect(recorded?.recordedAutomatically == true)
        #expect(recorded?.completedAt == studied)
        #expect(recorded?.actualMinutes == 25, "25 minutes from the start to the last activity")
    }

    @Test("Done and Skipped sessions are never touched")
    func historyIsNeverTouched() async {
        let done = StudySession(
            id: "done",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: start,
            status: .completed,
            completedAt: start.addingTimeInterval(30 * 60)
        )
        let skipped = StudySession(
            id: "skipped",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: start,
            status: .skipped
        )
        let model = viewModel([done, skipped], clock: TestClock(end.addingTimeInterval(60)),
                              activity: [start.addingTimeInterval(10 * 60)])
        await model.load()

        #expect(model.session(id: "done")?.status == .completed)
        #expect(model.session(id: "done")?.recordedAutomatically == nil, "a person's finish keeps no flag")
        #expect(model.session(id: "done")?.completedAt == start.addingTimeInterval(30 * 60))
        #expect(model.session(id: "skipped")?.status == .skipped)
        #expect(model.session(id: "skipped")?.completedAt == nil)
    }

    @Test("Running it twice changes nothing the second time")
    func reconcileIsIdempotent() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()
        let afterFirst = model.plan

        await model.reconcileActivity()

        #expect(model.plan?.updatedAt == afterFirst?.updatedAt, "no second write")
        #expect(model.plan?.sessions.first?.status == .completed)
        #expect(model.plan?.sessions.first?.completedAt == afterFirst?.sessions.first?.completedAt)
    }

    @Test("An automatic finish never arms the celebration")
    func automaticFinishIsSilent() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()

        #expect(model.session(id: "s1")?.status == .completed)
        #expect(model.outcome(for: session()) == nil,
                "no celebration: nobody pressed anything, and the chip carries the provenance instead")
    }

    // MARK: Provenance must not outlive the finish

    @Test("The chip shows right after an automatic record")
    func chipShowsAfterAutomaticRecord() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()

        #expect(model.showsRecordedAutomatically(for: session()))
    }

    @Test("Skipping after an automatic record clears the flag and the chip")
    func skippingClearsProvenance() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()
        #expect(model.showsRecordedAutomatically(for: session()), "recorded first")

        await model.skip(session())

        #expect(model.session(id: "s1")?.status == .skipped)
        #expect(model.session(id: "s1")?.recordedAutomatically == nil)
        #expect(!model.showsRecordedAutomatically(for: session()))
    }

    @Test("Rescheduling after an automatic record clears the flag and returns to pending")
    func reschedulingClearsProvenance() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()

        await model.reschedule(session())

        #expect(model.session(id: "s1")?.status == .pending)
        #expect(model.session(id: "s1")?.completedAt == nil)
        #expect(model.session(id: "s1")?.recordedAutomatically == nil)
        #expect(!model.showsRecordedAutomatically(for: session()))
    }

    @Test("Trying again after an automatic record clears the flag")
    func tryingAgainClearsProvenance() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()

        await model.tryAgain(session())

        #expect(model.session(id: "s1")?.status == .pending)
        #expect(model.session(id: "s1")?.recordedAutomatically == nil)
        #expect(!model.showsRecordedAutomatically(for: session()))
    }

    @Test("A person marking done after an automatic record owns the finish")
    func markDoneClearsProvenance() async {
        let model = viewModel(
            session(),
            clock: TestClock(end.addingTimeInterval(60)),
            activity: [start.addingTimeInterval(20 * 60)]
        )
        await model.load()

        await model.markDone(session())

        #expect(model.session(id: "s1")?.status == .completed)
        #expect(model.session(id: "s1")?.recordedAutomatically == nil, "the person's finish replaced the app's")
        #expect(!model.showsRecordedAutomatically(for: session()))
    }

    @Test("The chip needs a finish: not a manual completion, and never a stale flag on a pending session")
    func chipIsOnlyForFinishedAutomaticRecords() async {
        // A completion by a person carries no provenance at all.
        let manual = session(status: .completed, completedAt: start.addingTimeInterval(30 * 60))
        let manualModel = viewModel(manual, clock: TestClock(start.addingTimeInterval(120 * 60)))
        await manualModel.load()
        #expect(!manualModel.showsRecordedAutomatically(for: manual))

        // A pending session holding a flag it should never have: the flag describes a finish, so with
        // no finish there is no chip. The clock stands before the end, so reconcile leaves it alone.
        let stale = StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: start,
            recordedAutomatically: true
        )
        let staleModel = viewModel(stale, clock: TestClock(start))
        await staleModel.load()

        #expect(staleModel.session(id: "s1")?.status == .pending)
        #expect(!staleModel.showsRecordedAutomatically(for: stale))
    }

    // MARK: The race

    @Test("Reconciling re-reads the store, so another screen's newer write survives")
    func reconcileReReadsTheStore() async {
        let slot = start.addingTimeInterval(-3 * 24 * 60 * 60)
        let input = StudyPlanInput(subjects: ["Databases"], weeklyHours: 8, intensity: .balanced)
        let store = InMemoryStudyPlanStore(seededWith: [
            StudyPlan(id: "p1", input: input, sessions: [session(scheduledAt: slot)]),
        ])
        let activity = MutableActivity()
        let clock = TestClock(start)
        let model = StudyPlanViewModel(store: store, now: { clock.now }, activity: activity)
        await model.load()

        // At load time nothing was recorded, so this model's copy still says "pending".
        #expect(model.session(id: "s1")?.status == .pending)

        // The OTHER screen (Home) skips the session and saves a newer version of the plan.
        let skipped = StudyPlan(
            id: "p1",
            input: input,
            sessions: [
                StudySession(
                    id: "s1",
                    subject: "Databases",
                    estimatedMinutes: minutes,
                    scheduledAt: slot,
                    status: .skipped
                ),
            ],
            createdAt: start,
            updatedAt: start.addingTimeInterval(60)
        )
        try? await store.add(skipped)

        // Activity appears only now: a reconcile built on the STALE copy would record the session Done
        // and overwrite the skip the student just made.
        activity.timestamps = [slot.addingTimeInterval(10 * 60)]
        await model.reconcileActivity()

        let stored = try? await store.all()
        #expect(stored?.first?.sessions.first?.status == .skipped, "the newer write must survive")
        #expect(stored?.first?.sessions.first?.recordedAutomatically == nil)
        #expect(stored?.first?.updatedAt == start.addingTimeInterval(60), "and nothing stale was written")
    }

    // MARK: The file format

    @Test("A file written without the flag still decodes, and the flag round-trips")
    func recordedFlagIsBackwardCompatible() throws {
        // A session exactly as an older build would have written it: no `recordedAutomatically` key,
        // because a nil Optional is omitted by the synthesised encoder.
        let legacy = StudySession(
            id: "s1",
            subject: "Databases",
            estimatedMinutes: minutes,
            scheduledAt: start,
            status: .completed,
            completedAt: start.addingTimeInterval(30 * 60)
        )
        let legacyData = try JSONEncoder().encode(legacy)
        #expect(
            !String(decoding: legacyData, as: UTF8.self).contains("recordedAutomatically"),
            "an unrecorded session writes no key at all"
        )

        let decodedLegacy = try JSONDecoder().decode(StudySession.self, from: legacyData)
        #expect(decodedLegacy.recordedAutomatically == nil, "an old file reads as 'a person did it'")
        #expect(decodedLegacy.status == .completed)

        var recorded = decodedLegacy
        recorded.recordedAutomatically = true
        let roundTripped = try JSONDecoder().decode(StudySession.self, from: JSONEncoder().encode(recorded))
        #expect(roundTripped.recordedAutomatically == true)
        #expect(roundTripped == recorded, "everything else survives the round trip")
    }

    @Test("A session started a day early is judged by its own window, not the slot's")
    func aStartADayEarlyStillHasAValidWindow() async {
        // Starting early is offered by the sheet, so it happens. With the window taken from the SLOT
        // this session's end sits before its start and `DateInterval` traps; taken from the START it
        // is an ordinary 45-minute window, and activity inside it counts.
        let day = 24 * 60 * 60
        let early = start.addingTimeInterval(TimeInterval(-day))
        let startedEarly = session(startedAt: early)
        let studied = early.addingTimeInterval(10 * 60)

        let model = viewModel(
            startedEarly,
            clock: TestClock(startedEarly.end.addingTimeInterval(60)),
            activity: [studied]
        )
        await model.load()

        let recorded = model.session(id: "s1")
        #expect(recorded?.status == .completed, "the activity was inside the session that ran")
        #expect(recorded?.completedAt == studied)
        #expect(recorded?.recordedAutomatically == true)
    }
}
