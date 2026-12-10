//
//  StudyPlanMonthViewModelTests.swift
//  StudyForgeTests
//
//  Tests for F06's G07 Phase B: the month state the view model owns (displayed month, selected
//  day), the navigation between months, and the day-detail projection Phase C will draw.
//
//  WHAT THIS FILE IS AND IS NOT
//  ---------------------------
//  Phase A proved the grid ARITHMETIC in `StudyPlanMonthGridTests` (57 tests). Those tests are not
//  repeated here: this suite asks the different question Phase B introduces — does the view model
//  hand the arithmetic the right inputs, in the right month, from the right clock, and does it still
//  do so after every existing session action? A month cell's dot count is Phase A's answer; which
//  month is on screen and which day the student picked is this file's.
//
//  WHY EVERY TEST PASSES ITS OWN CALENDAR AND CLOCK
//  ------------------------------------------------
//  CI runs on a runner that is not in Bahrain, in a process whose `Calendar.current` is the image's
//  region. The view model takes both the clock and the calendar as injected dependencies for exactly
//  this reason, so every expectation below is computed against an explicit zone and a pinned instant
//  rather than against the machine — the house rule: never assert on `Date.now` (CONTRIBUTING §7).
//
//  THE WINDOWS TIME-ZONE TABLE, HANDLED ONCE
//  -----------------------------------------
//  Phase A found (1 Dec 2026) that on Windows `TimeZone(identifier:)` returns `nil` for EVERY
//  identifier until `TimeZone.knownTimeZoneIdentifiers` has been touched once. `makeCalendar(_:)`
//  below touches it first, so a name resolves on this platform instead of silently degrading to UTC —
//  which is what made every "London" DST test pass for the wrong reason in Phase A's harness.
//
//  WHAT IS STILL NOT PROVEN HERE
//  -----------------------------
//  Nothing in this file renders a view, so it says nothing about layout, RTL mirroring, VoiceOver or
//  Dynamic Type — those belong to Phase C/D and stay `Not Run`. The non-Gregorian branch of
//  `StudyPlanCalendar.normalized` is likewise UNVERIFIED rather than merely unrun: `Calendar(
//  identifier: .islamic)` traps inside swift-corelibs-foundation on Windows before it returns.
//

import Foundation
import Observation
import Testing
@testable import StudyForge

@Suite("Study plan month view model (F06 · G07)")
@MainActor
struct StudyPlanMonthViewModelTests {

    // MARK: - Fixtures

    /// A Gregorian, Monday-first calendar in a fixed zone.
    ///
    /// Bahrain is the default — that is where the course, the students and the design's "9:41" are.
    /// London is used separately because it observes DST and Bahrain does not, and a DST bug cannot
    /// be found in a zone that never has one.
    ///
    /// WHY THERE IS NO `?? UTC` FALLBACK. A silent fallback would turn a "London" test into a GMT
    /// test, which is a zone with no DST, and let the assertion pass for the wrong reason — the exact
    /// defect Phase A corrected. The failure is recorded instead of swallowed.
    private func makeCalendar(_ zone: String = "Asia/Bahrain") -> Calendar {
        // Touching the table is what makes `TimeZone(identifier:)` work on Windows at all; see the
        // file header. Harmless and idempotent everywhere else.
        _ = TimeZone.knownTimeZoneIdentifiers
        guard let timeZone = TimeZone(identifier: zone) else {
            Issue.record("time zone \(zone) did not resolve on this platform")
            return StudyPlanCalendar.make(timeZone: TimeZone(secondsFromGMT: 0)!)
        }
        return StudyPlanCalendar.make(timeZone: timeZone)
    }

    /// A fixed-offset calendar, for the zone-boundary test: no identifier to resolve, nothing to go
    /// wrong on any platform.
    private func utcCalendar() -> Calendar {
        StudyPlanCalendar.make(timeZone: TimeZone(secondsFromGMT: 0)!)
    }

    /// One instant, in a calendar's own zone.
    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        hour: Int = 0,
        in calendar: Calendar
    ) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    private func session(
        id: String,
        subject: String = "Maths",
        on day: Date,
        hour: Int = 17,
        status: StudySessionStatus = .pending,
        in calendar: Calendar
    ) -> StudySession {
        let at = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        return StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: 45,
            scheduledAt: at,
            status: status
        )
    }

    private func plan(
        sessions: [StudySession],
        exams: [CourseExam] = [],
        subjects: [String] = ["Maths"]
    ) -> StudyPlan {
        StudyPlan(
            id: "p1",
            input: StudyPlanInput(
                subjects: subjects,
                weeklyHours: 8,
                examDates: exams,
                intensity: .balanced
            ),
            sessions: sessions
        )
    }

    /// The cell for one day, or `nil` when the grid does not draw it.
    private func cell(on day: Date, in grid: StudyPlanMonthGrid?) -> StudyPlanMonthCell? {
        grid?.cells.first { $0.date == day }
    }

    /// Persistence always fails — proves the month state stays honest when nothing loaded.
    private struct FailingPlanStore: StudyPlanStore {
        func all() async throws -> [StudyPlan] { throw StudyPlanError.storageFailed }
        func plan(id: String) async throws -> StudyPlan? { throw StudyPlanError.storageFailed }
        func add(_ plan: StudyPlan) async throws { throw StudyPlanError.storageFailed }
        func delete(id: String) async throws { throw StudyPlanError.storageFailed }
    }

    /// A clock a test can move, so "the date changed while the app was open" can be exercised without
    /// waiting for midnight. `@unchecked Sendable` because it is only ever touched from the
    /// `@MainActor` test body; a `let`-captured box would not otherwise be `Sendable`.
    private final class AdjustableClock: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    /// A counter a change handler can bump from any context.
    private final class Counter: @unchecked Sendable {
        var value = 0
    }

    /// Wraps the in-memory store and holds every call open until `open()` — the only way to observe
    /// the `.loading` state, because `InMemoryStudyPlanStore` answers on the next suspension point.
    private final class SuspendingPlanStore: StudyPlanStore, @unchecked Sendable {

        private let inner: InMemoryStudyPlanStore
        private let lock = NSLock()
        private var waiting: [CheckedContinuation<Void, Never>] = []
        private var isOpen = false

        init(inner: InMemoryStudyPlanStore) { self.inner = inner }

        /// Releases every caller, and lets later callers through immediately.
        func open() {
            lock.lock()
            isOpen = true
            let pending = waiting
            waiting = []
            lock.unlock()
            for continuation in pending { continuation.resume() }
        }

        private func passTheGate() async {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                lock.lock()
                if isOpen {
                    lock.unlock()
                    continuation.resume()
                } else {
                    waiting.append(continuation)
                    lock.unlock()
                }
            }
        }

        func all() async throws -> [StudyPlan] {
            await passTheGate()
            return try await inner.all()
        }

        func plan(id: String) async throws -> StudyPlan? {
            await passTheGate()
            return try await inner.plan(id: id)
        }

        func add(_ plan: StudyPlan) async throws {
            await passTheGate()
            try await inner.add(plan)
        }

        func delete(id: String) async throws {
            await passTheGate()
            try await inner.delete(id: id)
        }
    }

    /// Counts writes, so "navigation and projection persist nothing" can be measured rather than
    /// asserted from reading the source.
    private final class CountingPlanStore: StudyPlanStore, @unchecked Sendable {

        private let inner: InMemoryStudyPlanStore
        private let lock = NSLock()
        private var additions = 0

        init(inner: InMemoryStudyPlanStore) { self.inner = inner }

        /// How many times `add` was called — the only write the protocol offers.
        var writes: Int {
            lock.lock()
            defer { lock.unlock() }
            return additions
        }

        func all() async throws -> [StudyPlan] { try await inner.all() }
        func plan(id: String) async throws -> StudyPlan? { try await inner.plan(id: id) }

        func add(_ plan: StudyPlan) async throws {
            // SCOPE THE LOCK, THEN LEAVE IT BEFORE THE `await` (correction, 2 Dec 2026).
            // `NSLock.lock()`/`unlock()` are `@available(*, noasync)`: calling them in the body of an
            // async function is a compile error on Darwin, and this method was the one site where the
            // pair sat directly in an async body — it broke the whole test target's build on CI.
            // `withLock` is the async-safe scoped form the project already uses (`AIRouterTests`,
            // `GeminiCloudProviderTests`, `StudySessionReminderSyncTests`), and it keeps the count and
            // the thread safety identical: one increment per write, under the same lock.
            // The lock is NEVER held across `await inner.add(plan)`.
            lock.withLock { additions += 1 }
            try await inner.add(plan)
        }

        func delete(id: String) async throws { try await inner.delete(id: id) }
    }

    /// A named plan with an explicit `updatedAt`, so `all()`'s "most recently updated first" order —
    /// the rule `load()` depends on — can be exercised deliberately.
    private func storedPlan(
        _ id: String,
        updatedAt: Date,
        sessions: [StudySession],
        exams: [CourseExam] = [],
        subjects: [String] = ["Maths"]
    ) -> StudyPlan {
        StudyPlan(
            id: id,
            input: StudyPlanInput(
                subjects: subjects,
                weeklyHours: 8,
                examDates: exams,
                intensity: .balanced
            ),
            sessions: sessions,
            createdAt: updatedAt,
            updatedAt: updatedAt
        )
    }

    // MARK: - B1: calendar state

    @Test("The first month on screen comes from the injected clock, not the machine clock")
    func initialMonthComesFromTheInjectedClock() {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        #expect(viewModel.displayedMonth == date(2026, 10, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 10)
        #expect(viewModel.displayedYear == 2026)
        #expect(viewModel.selectedDate == nil, "a cell is selected only after a tap")
    }

    @Test("The displayed month is a month start, never a mid-month instant")
    func displayedMonthIsAlwaysAMonthStart() async {
        let calendar = makeCalendar()
        // 23:30 on the last day of October: the trap for anything that keeps the clock's own day.
        let clock = date(2026, 10, 31, hour: 23, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.displayedMonth == date(2026, 10, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 10)
    }

    // MARK: - B3: navigation

    @Test("Previous month steps back exactly one calendar month")
    func previousMonthStepsBackOneMonth() {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        viewModel.showPreviousMonth()

        #expect(viewModel.displayedMonth == date(2026, 9, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 9)
    }

    @Test("Next month steps forward exactly one calendar month")
    func nextMonthStepsForwardOneMonth() {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        viewModel.showNextMonth()

        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 11)
    }

    @Test("December steps forward into January of the next year")
    func decemberStepsForwardIntoJanuary() {
        let calendar = makeCalendar()
        let clock = date(2026, 12, 20, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        viewModel.showNextMonth()

        #expect(viewModel.displayedMonth == date(2027, 1, 1, in: calendar), "the year rolls over")
        #expect(viewModel.displayedMonthNumber == 1)
        #expect(viewModel.displayedYear == 2027)
    }

    @Test("January steps back into December of the previous year")
    func januaryStepsBackIntoDecember() {
        let calendar = makeCalendar()
        let clock = date(2027, 1, 20, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        viewModel.showPreviousMonth()

        #expect(viewModel.displayedMonth == date(2026, 12, 1, in: calendar), "the year rolls back")
        #expect(viewModel.displayedMonthNumber == 12)
        #expect(viewModel.displayedYear == 2026)
    }

    @Test("A leap February draws 29 days, an ordinary one 28")
    func februaryLengthFollowsTheLeapYear() async {
        let calendar = makeCalendar()

        let leapClock = date(2028, 2, 10, in: calendar)
        let leapModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { leapClock },
            calendar: calendar
        )
        await leapModel.load()
        #expect(leapModel.monthGrid?.monthCells.count == 29, "2028 is a leap year")
        #expect(leapModel.monthGrid?.dayCount == 35, "Feb 2028 starts on a Tuesday → 1 leading + 29 + padding")

        let ordinaryClock = date(2027, 2, 10, in: calendar)
        let ordinaryModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { ordinaryClock },
            calendar: calendar
        )
        await ordinaryModel.load()
        #expect(ordinaryModel.monthGrid?.monthCells.count == 28, "2027 is not a leap year")
        #expect(ordinaryModel.monthGrid?.dayCount == 28, "Feb 2027 starts on a Monday → exactly four weeks")
    }

    // MARK: - B3: selecting a date

    @Test("Selecting a trailing day opens the month that day belongs to")
    func adjacentMonthSelectionMovesTheDisplayedMonth() {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )
        #expect(viewModel.displayedMonthNumber == 10)

        // 1 November is drawn as a trailing cell of October's grid; tapping it must open November.
        viewModel.selectDate(date(2026, 11, 1, in: calendar))

        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 11)
        #expect(viewModel.selectedDate == date(2026, 11, 1, in: calendar))

        // And the same in the other direction: 28 September from November back to September.
        viewModel.selectDate(date(2026, 9, 28, in: calendar))

        #expect(viewModel.displayedMonth == date(2026, 9, 1, in: calendar))
        #expect(viewModel.selectedDate == date(2026, 9, 28, in: calendar))
    }

    @Test("Selecting a day keeps only the day, not the time it was tapped at")
    func selectionNormalisesToTheStartOfTheDay() {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )

        viewModel.selectDate(date(2026, 10, 21, hour: 23, in: calendar))

        #expect(viewModel.selectedDate == date(2026, 10, 21, in: calendar))
    }

    @Test("The grid marks today from the injected clock and the selection from the tap")
    func gridMarksTodayAndTheSelectedCell() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let today = date(2026, 10, 15, in: calendar)
        let other = date(2026, 10, 21, in: calendar)

        #expect(cell(on: today, in: viewModel.monthGrid)?.isToday == true)
        #expect(cell(on: today, in: viewModel.monthGrid)?.isSelected == false, "nothing is picked yet")

        viewModel.selectDate(other)

        #expect(cell(on: other, in: viewModel.monthGrid)?.isSelected == true)
        #expect(cell(on: today, in: viewModel.monthGrid)?.isToday == true, "today does not stop being today")
    }

    // MARK: - B2/B4: projection from the loaded plan

    @Test("A day projects its sessions and its exams from the loaded plan")
    func dayDetailProjectsSessionsAndExams() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(
                    sessions: [session(id: "s1", on: day, hour: 17, in: calendar)],
                    exams: [CourseExam(subject: "Maths", date: day)]
                )
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()
        viewModel.selectDate(day)

        let detail = try #require(viewModel.selectedDayDetail)

        #expect(detail.date == day)
        #expect(detail.sessionCount == 1)
        #expect(detail.examCount == 1)
        #expect(detail.content == .both)
        #expect(detail.sessions.first?.subject == "Maths")
        #expect(detail.exams.first?.subject == "Maths")
        #expect(viewModel.canOpenDayDetail == true)
    }

    @Test("A day with many sessions and exams keeps all of them, in the builder's order")
    func multipleSessionsAndExamsOnOneDay() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(
                    sessions: [
                        session(id: "s3", subject: "Physics", on: day, hour: 19, in: calendar),
                        session(id: "s1", subject: "Maths", on: day, hour: 9, in: calendar),
                        session(id: "s2", subject: "Maths", on: day, hour: 17, in: calendar),
                    ],
                    exams: [
                        CourseExam(subject: "Physics", date: day),
                        CourseExam(subject: "Maths", date: day),
                    ],
                    subjects: ["Maths", "Physics"]
                )
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let detail = try #require(viewModel.dayDetail(for: day))

        #expect(detail.sessionCount == 3, "the day screen lists everything, not the three dots")
        #expect(detail.examCount == 2)
        #expect(detail.sessionIDs == ["s1", "s2", "s3"], "ordered by start time, ids preserved")
        #expect(detail.exams.map(\.subject) == ["Maths", "Physics"], "ordered by subject")

        // The cell still summarises rather than lists: three dots max, one marker however many exams.
        #expect(cell(on: day, in: viewModel.monthGrid)?.sessionCount == 3)
        #expect(cell(on: day, in: viewModel.monthGrid)?.examCount == 2)
        #expect(cell(on: day, in: viewModel.monthGrid)?.hasExam == true)
        #expect(cell(on: day, in: viewModel.monthGrid)?.dotCount == 3)
    }

    @Test("An empty day is a real state, not a missing one")
    func emptyDayIsNeitherRatherThanMissing() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let busy = date(2026, 10, 15, in: calendar)
        let empty = date(2026, 10, 22, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: busy, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let detail = try #require(viewModel.dayDetail(for: empty))

        #expect(detail.sessionCount == 0)
        #expect(detail.examCount == 0)
        #expect(detail.content == .neither)
        #expect(detail.isEmpty == true, "an ordinary day, never an error")
        #expect(cell(on: empty, in: viewModel.monthGrid)?.content == .neither)
    }

    @Test("An exam-only day is its own state")
    func examOnlyDayIsItsOwnState() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let examDay = date(2026, 10, 20, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [], exams: [CourseExam(subject: "Maths", date: examDay)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let detail = try #require(viewModel.dayDetail(for: examDay))

        #expect(detail.sessionCount == 0)
        #expect(detail.examCount == 1)
        #expect(detail.content == .examsOnly)
        #expect(detail.isEmpty == false)
    }

    @Test("Day detail and its month cell always agree on the day's content")
    func dayDetailContentMatchesItsGridCell() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let both = date(2026, 10, 5, in: calendar)
        let sessionsOnly = date(2026, 10, 6, in: calendar)
        let examsOnly = date(2026, 10, 7, in: calendar)
        let neither = date(2026, 10, 8, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(
                    sessions: [
                        session(id: "s1", on: both, in: calendar),
                        session(id: "s2", subject: "Physics", on: sessionsOnly, in: calendar),
                    ],
                    exams: [
                        CourseExam(subject: "Maths", date: both),
                        CourseExam(subject: "Physics", date: examsOnly),
                    ],
                    subjects: ["Maths", "Physics"]
                )
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // C3: month cell and day detail now call the SAME classifier, so this asserts the two call
        // sites agree rather than policing two copies of the rule — see `StudyPlanDayContent.classify`.
        for day in [both, sessionsOnly, examsOnly, neither] {
            let detail = viewModel.dayDetail(for: day)
            let gridCell = cell(on: day, in: viewModel.monthGrid)
            #expect(detail?.content == gridCell?.content, "a day disagrees with its own cell")
        }

        #expect(viewModel.dayDetail(for: both)?.content == .both)
        #expect(viewModel.dayDetail(for: sessionsOnly)?.content == .sessionsOnly)
        #expect(viewModel.dayDetail(for: examsOnly)?.content == .examsOnly)
        #expect(viewModel.dayDetail(for: neither)?.content == .neither)
    }

    @Test("Session identifiers are the plan's own, never regenerated")
    func sessionIdentifiersAreThePlanIdentifiers() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [
                    session(id: "keep-me-1", on: day, hour: 9, in: calendar),
                    session(id: "keep-me-2", on: day, hour: 17, in: calendar),
                ])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let ids = viewModel.dayDetail(for: day)?.sessionIDs

        #expect(ids == ["keep-me-1", "keep-me-2"])
        #expect(ids == viewModel.plan?.sessions.map(\.id), "nothing was copied or re-identified")
    }

    // MARK: - B6: the states the week view already has

    @Test("With no plan there is nothing to draw and no day to open")
    func noPlanMeansNoGridAndNoDayDetail() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.isEmpty == true, "the existing empty state is untouched")
        #expect(viewModel.monthGrid == nil, "no plan → no grid to draw")
        #expect(viewModel.isDisplayedMonthDrawable == false)
        #expect(viewModel.dayDetail(for: date(2026, 10, 15, in: calendar)) == nil)
        #expect(viewModel.selectedDayDetail == nil)

        // Selecting a day while nothing is loaded is still safe: the month moves, detail stays nil.
        viewModel.selectDate(date(2026, 10, 15, in: calendar))
        #expect(viewModel.selectedDate == date(2026, 10, 15, in: calendar))
        #expect(viewModel.canOpenDayDetail == false)
    }

    @Test("A failed load keeps the existing error and draws no month")
    func failedLoadLeavesNothingToDraw() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: FailingPlanStore(),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.error != nil, "the existing banner still has its error")
        #expect(viewModel.monthGrid == nil)
        #expect(viewModel.isDisplayedMonthDrawable == false)
        #expect(viewModel.dayDetail(for: date(2026, 10, 15, in: calendar)) == nil)
    }

    // MARK: - B5: reactive after the existing session actions

    @Test("Marking a session done shows in the day detail without another load")
    func markDoneShowsInTheDayDetail() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.dayDetail(for: day)?.sessions.first?.status == .pending)

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.markDone(target)

        #expect(viewModel.dayDetail(for: day)?.sessions.first?.status == .completed)
        #expect(viewModel.dayDetail(for: day)?.sessionCount == 1, "completing does not remove it")
    }

    @Test("Skipping a session shows in the day detail without another load")
    func skippingShowsInTheDayDetail() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.skip(target)

        #expect(viewModel.dayDetail(for: day)?.sessions.first?.status == .skipped)
    }

    @Test("Rescheduling moves the day's session to the next day in the projection")
    func rescheduleMovesTheDayDetailToTheNextDay() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let nextDay = date(2026, 10, 16, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.dayDetail(for: day)?.sessionCount == 1)

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.reschedule(target)

        #expect(viewModel.dayDetail(for: day)?.sessionCount == 0, "the old day is empty again")
        #expect(viewModel.dayDetail(for: nextDay)?.sessionCount == 1, "the session is on the next day")
        #expect(cell(on: day, in: viewModel.monthGrid)?.sessionCount == 0)
        #expect(cell(on: nextDay, in: viewModel.monthGrid)?.sessionCount == 1)
    }

    @Test("Re-planning keeps the projection faithful to the plan it now holds")
    func replanKeepsTheProjectionFaithfulToThePlan() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        await viewModel.replan()

        let regenerated = try #require(viewModel.plan)
        let grid = try #require(viewModel.monthGrid)

        #expect(regenerated.sessions.count > 1, "the week was regenerated from the same input")

        // The projection cannot silently drop or double-count a session: the dots across the month
        // must add up to exactly the plan's sessions that fall on the month's days.
        let monthDays = Set(grid.cells.map(\.date))
        let expected = regenerated.sessions
            .filter { monthDays.contains(calendar.startOfDay(for: $0.scheduledAt)) }
            .count
        let counted = grid.cells.reduce(0) { $0 + $1.sessionCount }
        #expect(counted == expected)
    }

    // MARK: - B1: state preservation

    @Test("The displayed month and the selection survive a reload and a month step")
    func selectionAndMonthSurviveAReload() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        viewModel.selectDate(date(2026, 10, 21, in: calendar))
        viewModel.showNextMonth()

        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(viewModel.selectedDate == date(2026, 10, 21, in: calendar), "a month step keeps the day")

        await viewModel.load()

        // Re-loading the plan must not throw the student back to today's month: the calendar state
        // belongs to the view model, so a refresh of the data is not a reset of the screen.
        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(viewModel.selectedDate == date(2026, 10, 21, in: calendar))
    }

    @Test("The projection follows the injected time zone, not the machine's")
    func dayDetailFollowsTheInjectedTimeZone() async {
        let bahrain = makeCalendar("Asia/Bahrain")   // UTC+3, no DST
        let utc = utcCalendar()

        // 21:30 UTC on 10 October is 00:30 on 11 October in Bahrain — one instant, two calendar days.
        let lateEvening = date(2026, 10, 10, hour: 21, in: utc).addingTimeInterval(30 * 60)
        let shared = InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [
                StudySession(
                    id: "s1",
                    subject: "Maths",
                    estimatedMinutes: 45,
                    scheduledAt: lateEvening
                )
            ])
        ])

        let utcClock = date(2026, 10, 10, hour: 12, in: utc)
        let utcModel = StudyPlanViewModel(store: shared, now: { utcClock }, calendar: utc)
        await utcModel.load()

        let bahrainClock = date(2026, 10, 10, hour: 12, in: bahrain)
        let bahrainModel = StudyPlanViewModel(store: shared, now: { bahrainClock }, calendar: bahrain)
        await bahrainModel.load()

        #expect(utcModel.dayDetail(for: date(2026, 10, 10, in: utc))?.sessionCount == 1)
        #expect(bahrainModel.dayDetail(for: date(2026, 10, 10, in: bahrain))?.sessionCount == 0)
        #expect(bahrainModel.dayDetail(for: date(2026, 10, 11, in: bahrain))?.sessionCount == 1)
    }

    // MARK: - B3/B6: clock changes and the week view

    @Test("A month containing a clock change still lists every date exactly once")
    func dstBoundariesKeepEveryDateExactlyOnce() async throws {
        // London, in the two months a year its clocks move: 29 March 2026 (23-hour day) and
        // 25 October 2026 (25-hour day). A grid that advanced by 86 400 seconds instead of by one
        // calendar day would repeat or skip a date in exactly these months.
        for (year, month) in [(2026, 3), (2026, 10)] {
            let calendar = makeCalendar("Europe/London")
            let clock = date(year, month, 15, hour: 12, in: calendar)
            let viewModel = StudyPlanViewModel(
                store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
                now: { clock },
                calendar: calendar
            )
            await viewModel.load()

            let grid = try #require(viewModel.monthGrid)
            let dates = grid.cells.map(\.date)

            #expect(dates.count % 7 == 0, "\(year)-\(month): whole weeks only")
            #expect(Set(dates).count == dates.count, "\(year)-\(month): no date appears twice")

            for index in 1..<dates.count {
                let next = calendar.date(byAdding: .day, value: 1, to: dates[index - 1])
                #expect(next == dates[index], "\(year)-\(month): a day is missing before index \(index)")
            }

            // The month itself is complete and in order, 1…N with no gaps.
            let numbers = grid.monthCells.map { calendar.component(.day, from: $0.date) }
            #expect(numbers == Array(1...numbers.count), "\(year)-\(month): the month's own days are 1…N")
        }
    }

    @Test("Month navigation leaves the week list exactly as it was")
    func weekViewIsUnaffectedByMonthNavigation() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let firstDay = date(2026, 10, 15, in: calendar)
        let secondDay = date(2026, 10, 16, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [
                    session(id: "s1", on: firstDay, hour: 17, in: calendar),
                    session(id: "s2", subject: "Physics", on: secondDay, hour: 9, in: calendar),
                ], subjects: ["Maths", "Physics"])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // The week view is working, shipped code (B6). The month must not re-cut it.
        let daysBefore = viewModel.sessionsByDay.map(\.day)
        let idsBefore = viewModel.sessionsByDay.flatMap { $0.sessions.map(\.id) }
        #expect(daysBefore.count == 2)

        viewModel.showNextMonth()
        viewModel.showPreviousMonth()
        viewModel.selectDate(date(2026, 11, 3, in: calendar))

        #expect(viewModel.sessionsByDay.map(\.day) == daysBefore, "the week's days are unchanged")
        #expect(viewModel.sessionsByDay.flatMap { $0.sessions.map(\.id) } == idsBefore, "and its order")
    }

    // MARK: - Review B-R01 / approved decision C1: today highlighted

    @Test("Today is highlighted while nothing is selected")
    func todayIsMarkedWhileNothingIsSelected() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let today = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // THE APPROVED PRODUCT DECISION (C1): today is highlighted, nothing is selected, and Day
        // Detail is neither open nor openable until the student taps. Pinned so that changing it is a
        // visible decision rather than an accident.
        #expect(viewModel.selectedDate == nil, "nothing is selected on the first frame")
        #expect(cell(on: today, in: viewModel.monthGrid)?.isToday == true, "today is still highlighted")
        #expect(cell(on: today, in: viewModel.monthGrid)?.isSelected == false, "highlighted is not selected")
        #expect(viewModel.selectedDayDetail == nil)
        #expect(viewModel.canOpenDayDetail == false, "no content to open until the student taps")
        #expect(viewModel.isSelectionInDisplayedMonth == false)
    }

    // MARK: - Review B-R02: the today indicator and the clock

    @Test("The today indicator is recomputed when the injected clock moves past midnight")
    func todayIndicatorFollowsTheInjectedClockWhenItAdvances() async {
        let calendar = makeCalendar()
        let clock = AdjustableClock(date(2026, 10, 15, hour: 23, in: calendar))
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock.now },
            calendar: calendar
        )
        await viewModel.load()

        let before = date(2026, 10, 15, in: calendar)
        let after = date(2026, 10, 16, in: calendar)
        #expect(cell(on: before, in: viewModel.monthGrid)?.isToday == true)

        clock.now = date(2026, 10, 16, hour: 0, in: calendar).addingTimeInterval(30 * 60)

        // RECOMPUTATION, not automatic redraw. The projection is correct when read; nothing here
        // claims the screen refreshed at 00:00 — see the report and the `monthGrid` doc comment.
        #expect(cell(on: after, in: viewModel.monthGrid)?.isToday == true)
        #expect(cell(on: before, in: viewModel.monthGrid)?.isToday == false)
        #expect(viewModel.displayedMonth == date(2026, 10, 1, in: calendar), "the cursor is untouched")
    }

    @Test("A new month at midnight does not move the month the student is looking at")
    func monthCursorDoesNotFollowMidnight() async {
        let calendar = makeCalendar()
        let clock = AdjustableClock(date(2026, 10, 31, hour: 23, in: calendar))
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock.now },
            calendar: calendar
        )
        await viewModel.load()

        clock.now = date(2026, 11, 1, hour: 0, in: calendar).addingTimeInterval(30 * 60)

        // The displayed month belongs to the student, not to the wall clock: crossing into November
        // must not yank the screen away from October. `isToday` for 1 Nov is only visible once the
        // student navigates there, which is the approved state-preservation rule (B1).
        #expect(viewModel.displayedMonth == date(2026, 10, 1, in: calendar))
        #expect(viewModel.displayedMonthNumber == 10)
        viewModel.showNextMonth()
        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(cell(on: date(2026, 11, 1, in: calendar), in: viewModel.monthGrid)?.isToday == true)
    }

    // MARK: - Review B-R03: a retained selection versus a navigation event

    @Test("A selection kept across a month step is data, not an instruction to open Day Detail")
    func selectionSurvivesMonthNavigationAndIsFlaggedOffScreen() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 12, 15, hour: 12, in: calendar)
        let selected = date(2026, 12, 5, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: selected, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        viewModel.selectDate(selected)
        #expect(viewModel.isSelectionInDisplayedMonth == true)

        viewModel.showNextMonth()

        // Everything about the MODEL is still true and still available…
        #expect(viewModel.displayedMonth == date(2027, 1, 1, in: calendar))
        #expect(viewModel.selectedDate == selected, "the student's day is not thrown away")
        let detail = try #require(viewModel.selectedDayDetail)
        #expect(detail.date == selected)
        #expect(detail.sessionCount == 1)
        #expect(viewModel.canOpenDayDetail == true, "content exists for the retained day")

        // …and the one fact that says "not on this screen" is what Phase C must consult.
        #expect(viewModel.isSelectionInDisplayedMonth == false)
    }

    @Test("Returning to the month and tapping an adjacent day restores and moves the selection")
    func returningToTheMonthAndTappingAnAdjacentDay() async {
        let calendar = makeCalendar()
        let clock = date(2026, 12, 15, hour: 12, in: calendar)
        let december = date(2026, 12, 5, in: calendar)
        let january = date(2027, 1, 3, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        viewModel.selectDate(december)
        viewModel.showNextMonth()
        viewModel.showPreviousMonth()

        #expect(viewModel.displayedMonth == date(2026, 12, 1, in: calendar))
        #expect(viewModel.selectedDate == december, "coming back shows the day that was picked")
        #expect(viewModel.isSelectionInDisplayedMonth == true)

        // The trailing 3 Jan cell: tap it and the month follows, per D5.
        viewModel.selectDate(january)

        #expect(viewModel.displayedMonth == date(2027, 1, 1, in: calendar))
        #expect(viewModel.selectedDate == january)
        #expect(viewModel.isSelectionInDisplayedMonth == true)
    }

    // MARK: - Review B-R04: the checks the first pass was missing

    @Test("Drawability is the grid's own answer, across twelve months")
    func drawabilityMatchesTheGrid() async {
        let calendar = makeCalendar()
        let clock = date(2026, 1, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // R1: the predicate IS the contract (`monthGrid != nil`), not a mirrored days-in-month rule,
        // so there is nothing here that can drift. The loop is a regression guard on that identity.
        for _ in 0..<12 {
            #expect(viewModel.isDisplayedMonthDrawable == (viewModel.monthGrid != nil))
            viewModel.showNextMonth()
        }

        // And with no plan at all it is false without a grid ever being built.
        let empty = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(),
            now: { clock },
            calendar: calendar
        )
        await empty.load()
        #expect(empty.isDisplayedMonthDrawable == false)
        #expect(empty.monthGrid == nil)
    }

    @Test("Starting a session shows in the day detail with its started marker")
    func startingASessionShowsInTheDayDetail() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.start(target)

        let begun = try #require(viewModel.dayDetail(for: day)?.sessions.first)
        #expect(begun.isInProgress, "started but not finished is its own state")
        #expect(begun.startedAt != nil)
        #expect(begun.status == .pending, "starting is not completing")
        #expect(viewModel.dayDetail(for: day)?.sessionCount == 1)
    }

    @Test("Loading picks the most recently updated plan, and the projection follows it")
    func replacingTheActivePlanUpdatesTheProjection() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let oldDay = date(2026, 10, 15, in: calendar)
        let newDay = date(2026, 10, 20, in: calendar)
        let examDay = date(2026, 10, 22, in: calendar)

        let older = storedPlan(
            "p-old",
            updatedAt: date(2026, 10, 10, in: calendar),
            sessions: [session(id: "old", on: oldDay, in: calendar)]
        )
        let newer = storedPlan(
            "p-new",
            updatedAt: date(2026, 10, 12, in: calendar),
            sessions: [session(id: "new", on: newDay, in: calendar)],
            exams: [CourseExam(subject: "Maths", date: examDay)]
        )

        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [older, newer]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        #expect(viewModel.plan?.id == "p-new", "`all()` orders by updatedAt descending")
        #expect(cell(on: oldDay, in: viewModel.monthGrid)?.sessionCount == 0, "the old plan's dot is gone")
        #expect(cell(on: newDay, in: viewModel.monthGrid)?.sessionCount == 1)
        #expect(cell(on: examDay, in: viewModel.monthGrid)?.examCount == 1, "the new plan's deadline shows")
    }

    @Test("An exam marker follows the plan when the same plan is saved again")
    func examMarkersFollowAnUpdatedPlan() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let firstExamDay = date(2026, 10, 20, in: calendar)
        let movedExamDay = date(2026, 10, 22, in: calendar)

        let store = InMemoryStudyPlanStore(seededWith: [
            storedPlan(
                "p1",
                updatedAt: date(2026, 10, 10, in: calendar),
                sessions: [],
                exams: [CourseExam(subject: "Maths", date: firstExamDay)]
            )
        ])
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        #expect(cell(on: firstExamDay, in: viewModel.monthGrid)?.examCount == 1)

        try await store.add(storedPlan(
            "p1",
            updatedAt: date(2026, 10, 11, in: calendar),
            sessions: [],
            exams: [CourseExam(subject: "Maths", date: movedExamDay)]
        ))
        await viewModel.load()

        #expect(cell(on: firstExamDay, in: viewModel.monthGrid)?.examCount == 0)
        #expect(cell(on: movedExamDay, in: viewModel.monthGrid)?.examCount == 1)
    }

    @Test("The selected day's detail follows the plan when the plan is replaced")
    func selectedDayDetailFollowsAPlanReplacement() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let store = InMemoryStudyPlanStore(seededWith: [
            storedPlan(
                "p1",
                updatedAt: date(2026, 10, 10, in: calendar),
                sessions: [session(id: "s1", on: day, hour: 9, in: calendar)]
            )
        ])
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        viewModel.selectDate(day)
        #expect(viewModel.selectedDayDetail?.sessionCount == 1)

        try await store.add(storedPlan(
            "p1",
            updatedAt: date(2026, 10, 11, in: calendar),
            sessions: [
                session(id: "s1", on: day, hour: 9, in: calendar),
                session(id: "s2", subject: "Physics", on: day, hour: 17, in: calendar),
            ],
            subjects: ["Maths", "Physics"]
        ))
        await viewModel.load()

        // The selection is untouched and the CONTENT is re-derived: a stale copy of the day would
        // still be showing one session here.
        #expect(viewModel.selectedDate == day)
        #expect(viewModel.selectedDayDetail?.sessionCount == 2)
        #expect(viewModel.selectedDayDetail?.sessionIDs == ["s1", "s2"])
    }

    @Test("Re-loading after the stored plan changes replaces the grid the student sees")
    func reloadingWithADifferentPlanUpdatesTheGrid() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let store = InMemoryStudyPlanStore(seededWith: [
            storedPlan("p1", updatedAt: date(2026, 10, 10, in: calendar), sessions: [])
        ])
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        #expect(cell(on: day, in: viewModel.monthGrid)?.sessionCount == 0)

        try await store.add(storedPlan(
            "p1",
            updatedAt: date(2026, 10, 12, in: calendar),
            sessions: [session(id: "late", on: day, in: calendar)]
        ))
        await viewModel.load()

        #expect(cell(on: day, in: viewModel.monthGrid)?.sessionCount == 1)
    }

    @Test("The loading state is visible while the store is still answering")
    func loadingStateIsVisibleWhileTheStoreSuspends() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let store = SuspendingPlanStore(
            inner: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])])
        )
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)

        let loading = Task { await viewModel.load() }
        await Task.yield()

        // `.loading` is a real, observable state and not a formality: the store has not answered yet.
        #expect(viewModel.isLoading == true)
        #expect(viewModel.monthGrid == nil, "a month is not drawn from a plan that has not arrived")

        store.open()
        await loading.value

        #expect(viewModel.isLoading == false)
        #expect(viewModel.plan != nil)
        #expect(viewModel.monthGrid != nil)
    }

    @Test("Removing the plan while the screen is open falls back to the empty state")
    func loadedToEmptyClearsTheProjection() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let store = InMemoryStudyPlanStore(seededWith: [
            storedPlan("p1", updatedAt: date(2026, 10, 10, in: calendar),
                       sessions: [session(id: "s1", on: day, in: calendar)])
        ])
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        #expect(viewModel.monthGrid != nil)

        try await store.delete(id: "p1")
        await viewModel.load()

        #expect(viewModel.isEmpty == true)
        #expect(viewModel.monthGrid == nil)
        #expect(viewModel.isDisplayedMonthDrawable == false)
        #expect(viewModel.dayDetail(for: day) == nil)
    }

    @Test("A store failure after a successful load keeps the error and drops the grid")
    func loadedToFailedKeepsTheErrorAndDropsTheGrid() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let store = InMemoryStudyPlanStore(seededWith: [
            storedPlan("p1", updatedAt: date(2026, 10, 10, in: calendar),
                       sessions: [session(id: "s1", on: day, in: calendar)])
        ])
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        #expect(viewModel.monthGrid != nil)

        await store.forceFailure(.storageFailed)
        await viewModel.load()

        #expect(viewModel.error != nil)
        #expect(viewModel.plan == nil, "a failed load does not keep showing the old plan")
        #expect(viewModel.monthGrid == nil)
        #expect(viewModel.isDisplayedMonthDrawable == false)
        #expect(viewModel.dayDetail(for: day) == nil)
    }

    @Test("Navigating and selecting write nothing to the store")
    func navigationAndSelectionWriteNothingToTheStore() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let store = CountingPlanStore(inner: InMemoryStudyPlanStore(seededWith: [
            plan(sessions: [session(id: "s1", on: day, in: calendar)])
        ]))
        let viewModel = StudyPlanViewModel(store: store, now: { clock }, calendar: calendar)
        await viewModel.load()
        let baseline = store.writes

        viewModel.showNextMonth()
        viewModel.showPreviousMonth()
        viewModel.selectDate(day)
        viewModel.selectDate(date(2026, 11, 3, in: calendar))
        _ = viewModel.monthGrid
        _ = viewModel.selectedDayDetail

        #expect(store.writes == baseline, "a projection is not a write")

        // …and the counter is not simply blind: a real action does increment it.
        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.markDone(target)
        #expect(store.writes == baseline + 1, "marking done is the write the month view never makes")
    }

    @Test("The month projection is registered with the observation system")
    func projectionIsObservedThroughTheViewModelsState() async {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [plan(sessions: [])]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // AN OBSERVATION TEST, NOT A RENDERING TEST. It proves that reading the projection registers a
        // dependency on the stored state `displayedMonth`, so SwiftUI's `@Observable` machinery will
        // invalidate a view that reads it. It says nothing about how any view draws — that is Phase C
        // and needs a simulator.
        let changes = Counter()
        withObservationTracking {
            _ = viewModel.monthGrid
        } onChange: {
            changes.value += 1
        }

        #expect(changes.value == 0, "nothing has changed yet")
        viewModel.showNextMonth()
        #expect(changes.value == 1, "the projection depends on the displayed month")
    }

    @Test("Completing a session still reaches the progress feed, and the month does not disturb it")
    func progressFeedIsUnaffectedByMonthNavigation() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [
                    session(id: "s1", on: day, hour: 9, in: calendar),
                    session(id: "s2", on: day, hour: 17, in: calendar),
                ])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // F06 → F07: `ProgressCalculator` reads completed sessions off the plan it is handed.
        #expect(ProgressCalculator.subjectProgress(viewModel.plan).first?.completedSessions == 0)

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.markDone(target)

        let afterCompletion = ProgressCalculator.subjectProgress(viewModel.plan)
        #expect(afterCompletion.first?.completedSessions == 1)
        #expect(afterCompletion.first?.totalSessions == 2)
        #expect(afterCompletion.first?.minutesStudied == 45, "the completed session's own duration")

        // The month view is a projection: navigating and selecting must not move the progress feed.
        viewModel.showNextMonth()
        viewModel.selectDate(date(2026, 11, 3, in: calendar))
        #expect(ProgressCalculator.subjectProgress(viewModel.plan) == afterCompletion)
    }

    // MARK: - Approved decisions C1–C4 (1 December 2026)

    @Test("The shared classifier answers all four states, and only those")
    func classificationIsSharedByEveryCountCombination() {
        // C3: one implementation, used by the month cell AND the day detail. Exhaustive over the
        // booleans, including counts that cannot occur (a negative cannot become a fifth state).
        #expect(StudyPlanDayContent.classify(sessionCount: 0, examCount: 0) == .neither)
        #expect(StudyPlanDayContent.classify(sessionCount: 3, examCount: 0) == .sessionsOnly)
        #expect(StudyPlanDayContent.classify(sessionCount: 0, examCount: 2) == .examsOnly)
        #expect(StudyPlanDayContent.classify(sessionCount: 1, examCount: 1) == .both)
        #expect(StudyPlanDayContent.classify(sessionCount: -1, examCount: -1) == .neither)
        #expect(StudyPlanDayContent.classify(sessionCount: Int.max, examCount: Int.min) == .sessionsOnly)
    }

    @Test("Starting a session stamps the injected clock exactly")
    func startingASessionStampsTheInjectedClock() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.start(target)

        // C4: the marker and the plan's write share ONE snapshot of the injected clock.
        let begun = try #require(viewModel.plan?.sessions.first)
        #expect(begun.startedAt == clock, "the started marker is the injected instant, not the device clock")
        #expect(viewModel.plan?.updatedAt == clock, "and the write carries the same instant")
    }

    @Test("Completing a session stamps the injected clock exactly")
    func completingASessionStampsTheInjectedClock() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.markDone(target)

        #expect(viewModel.plan?.sessions.first?.status == .completed)
        #expect(viewModel.plan?.updatedAt == clock)
    }

    @Test("Skipping a session stamps the injected clock exactly")
    func skippingASessionStampsTheInjectedClock() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        await viewModel.skip(target)

        #expect(viewModel.plan?.sessions.first?.status == .skipped)
        #expect(viewModel.plan?.updatedAt == clock)
    }

    @Test("Rescheduling stamps the injected clock and keeps the one-day shift")
    func reschedulingStampsTheInjectedClock() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let day = date(2026, 10, 15, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: day, hour: 17, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: target.scheduledAt))
        await viewModel.reschedule(target)

        let moved = try #require(viewModel.plan?.sessions.first)
        #expect(viewModel.plan?.updatedAt == clock, "the write is stamped from the injected clock")
        #expect(moved.scheduledAt == tomorrow, "but the shift stays one calendar day on the session's own time")
        #expect(moved.status == .pending)
    }

    @Test("A status change keeps every historical timestamp and identifier")
    func statusChangesPreserveStoredTimestamps() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let created = date(2026, 10, 1, hour: 9, in: calendar)
        let day = date(2026, 10, 15, in: calendar)

        let seeded = storedPlan(
            "p1",
            updatedAt: created,
            sessions: [session(id: "keep-me", on: day, hour: 17, in: calendar)]
        )
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [seeded]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        let target = try #require(viewModel.plan?.sessions.first)
        let originalSchedule = target.scheduledAt
        await viewModel.markDone(target)

        let after = try #require(viewModel.plan?.sessions.first)
        // C4 changes only WHERE the write timestamp comes from. Nothing about the stored plan is
        // rewritten: no migration, no re-dating, no new identifiers.
        #expect(after.id == "keep-me")
        #expect(after.scheduledAt == originalSchedule, "the session has not been moved")
        #expect(after.estimatedMinutes == 45)
        #expect(viewModel.plan?.createdAt == created, "the plan's creation date is history")
        #expect(viewModel.plan?.updatedAt == clock, "only the write timestamp moved")
        #expect(after.startedAt == nil, "completing does not invent a started marker")
    }

    @Test("An empty day is a valid Day Detail destination while a plan is loaded")
    func emptyDayIsAValidDestinationWhileAPlanIsLoaded() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let busy = date(2026, 10, 15, in: calendar)
        let empty = date(2026, 10, 22, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [session(id: "s1", on: busy, in: calendar)])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        viewModel.selectDate(empty)

        // C2: "nothing planned" is content, so the tap is a valid destination — the screen shows an
        // empty day, not an error, and the view is allowed to open it.
        let detail = try #require(viewModel.selectedDayDetail)
        #expect(detail.isEmpty == true)
        #expect(detail.sessionCount == 0)
        #expect(viewModel.canOpenDayDetail == true, "an empty day still has a screen to open")
    }

    @Test("Tapping an adjacent-month day opens THAT day, not the old month's")
    func tappingAnAdjacentDayOpensThatDaysDetail() async throws {
        let calendar = makeCalendar()
        let clock = date(2026, 10, 15, hour: 12, in: calendar)
        let octoberDay = date(2026, 10, 15, in: calendar)
        let novemberDay = date(2026, 11, 1, in: calendar)
        let viewModel = StudyPlanViewModel(
            store: InMemoryStudyPlanStore(seededWith: [
                plan(sessions: [
                    session(id: "oct", on: octoberDay, hour: 9, in: calendar),
                    session(id: "nov", on: novemberDay, hour: 10, in: calendar),
                ])
            ]),
            now: { clock },
            calendar: calendar
        )
        await viewModel.load()

        // Pick October first, so a stale selection exists to be confused with.
        viewModel.selectDate(octoberDay)
        #expect(viewModel.selectedDayDetail?.sessionIDs == ["oct"])

        // Now tap the trailing 1 Nov cell. Direct Navigation (C2): one tap moves month, selection and
        // the day detail together, and never leaves the October content reachable as "the current day".
        viewModel.selectDate(novemberDay)

        #expect(viewModel.displayedMonth == date(2026, 11, 1, in: calendar))
        #expect(viewModel.selectedDate == novemberDay)
        #expect(viewModel.selectedDayDetail?.sessionIDs == ["nov"], "the tapped day, not the previous one")
        #expect(viewModel.isSelectionInDisplayedMonth == true)
    }
}
