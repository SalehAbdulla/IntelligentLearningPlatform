//
//  StudyPlanWizardViewModelTests.swift
//  StudyForgeTests
//
//  Tests for F06's wizard: collecting the input, and generating a plan from it.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan wizard (F06)")
@MainActor
struct StudyPlanWizardViewModelTests {

    @Test("Adding a subject trims it and de-duplicates")
    func addSubjectTidies() {
        let viewModel = StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())

        viewModel.subjectText = "  Maths  "
        viewModel.addSubject()
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        viewModel.subjectText = "   "
        viewModel.addSubject()

        #expect(viewModel.subjects == ["Maths"])
        #expect(viewModel.subjectText.isEmpty)
    }

    @Test("The wizard cannot continue past the subjects step with none entered")
    func subjectsStepRequiresASubject() {
        let viewModel = StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())
        #expect(viewModel.step == .subjects)
        #expect(viewModel.canContinue == false)

        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        #expect(viewModel.canContinue)
    }

    @Test("The steps advance and go back")
    func stepNavigation() {
        let viewModel = StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())
        viewModel.next()
        #expect(viewModel.step == .availability)
        viewModel.next()
        #expect(viewModel.step == .deadline)
        viewModel.back()
        #expect(viewModel.step == .availability)
    }

    @Test("Generating saves a plan with sessions")
    func generateSavesAPlan() async throws {
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanWizardViewModel(store: store)
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        selectEveryDay(viewModel)

        await viewModel.generate()

        #expect(viewModel.savedPlan != nil)
        #expect(viewModel.savedPlan?.sessions.isEmpty == false)
        #expect(try await store.all().count == 1)
    }

    @Test("Every string comes from the catalogue")
    func copyIsLocalised() {
        let viewModel = StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())

        #expect(viewModel.title == L10n.planTitle.string)
        #expect(viewModel.subjectsHeading == L10n.planSubjectsHeading.string)
        #expect(viewModel.availabilityTitle == L10n.planAvailabilityTitle.string)
        #expect(viewModel.availabilitySubtitle == L10n.planAvailabilitySubtitle.string)
        #expect(viewModel.deadlineHeading == L10n.planDeadlineHeading.string)
        #expect(viewModel.intensityHeading == L10n.planIntensityHeading.string)
        #expect(viewModel.generateTitle == L10n.planGenerate.string)
        #expect(viewModel.stepIndicator == L10n.planStepIndicator.string(1, 4))
    }

    // MARK: Step 2 — when can you study? (F06)

    private func makeWizard() -> StudyPlanWizardViewModel {
        StudyPlanWizardViewModel(store: InMemoryStudyPlanStore())
    }

    /// Step 2 no longer preselects days, so every test that wants a whole week asks for one.
    private func selectEveryDay(_ viewModel: StudyPlanWizardViewModel) {
        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
    }

    @Test("No day is selected — and every day is blocked — before the student touches a chip")
    func defaultSelectionIsEmpty() {
        let viewModel = makeWizard()
        viewModel.step = .availability

        #expect(viewModel.selectedDays.isEmpty, "the step asks the question; it does not answer it")
        #expect(viewModel.blockedDays == Array(1...7))
        #expect(viewModel.availabilityIsValid == false)
        #expect(viewModel.canContinue == false, "Continue waits for at least one day")
        #expect(viewModel.availabilitySummary == nil, "there is nothing to describe yet")
        #expect(viewModel.availabilityWindowSummary == nil)
    }

    @Test("Deselecting a day blocks exactly that day")
    func deselectingADayBlocksIt() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)

        viewModel.toggleBlockedDay(6)
        #expect(viewModel.isDaySelected(6) == false)
        #expect(viewModel.blockedDays == [6])

        viewModel.toggleBlockedDay(6)
        #expect(viewModel.isDaySelected(6))
        #expect(viewModel.blockedDays.isEmpty)
    }

    @Test("blockedDays is the sorted complement of the selected days")
    func blockedDaysIsTheComplement() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)

        viewModel.toggleBlockedDay(5)
        viewModel.toggleBlockedDay(1)
        viewModel.toggleBlockedDay(0)   // out of range: a no-op, not a corrupt list
        viewModel.toggleBlockedDay(8)

        #expect(viewModel.selectedDays == Set([2, 3, 4, 6, 7]))
        #expect(viewModel.blockedDays == [1, 5])
    }

    @Test("Continue needs at least one selected day AND a window that fits the grid")
    func canContinueNeedsADayAndAWindow() {
        let viewModel = makeWizard()
        viewModel.step = .availability
        #expect(viewModel.canContinue == false, "no day is chosen yet")

        selectEveryDay(viewModel)
        #expect(viewModel.canContinue, "seven days and the default evening part")

        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
        #expect(viewModel.availabilityIsValid == false)
        #expect(viewModel.canContinue == false, "no day to study on")

        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
        #expect(viewModel.canContinue, "a day is back")

        viewModel.selectCustomHours()
        viewModel.customStartHour = 22
        viewModel.customHourCount = 6
        #expect(viewModel.chosenWindow == nil, "22:00 plus six hours does not fit")
        #expect(viewModel.canContinue == false, "an invalid window disables Continue")

        viewModel.customHourCount = 2
        #expect(viewModel.canContinue, "22:00 to 24:00 fits")
    }

    @Test("One part applies to every selected day")
    func onePartForEverySelectedDay() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)

        viewModel.select(.morning)
        #expect(viewModel.isPartSelected(.morning))
        #expect(viewModel.isPartSelected(.evening) == false, "one choice, not several")
        #expect(viewModel.timeBlocks.count == 7 * 6)
        let startHours = Set(viewModel.timeBlocks.map { $0.startMinute / 60 })
        #expect(startHours == Set(6..<12), "every hour of the morning, and nothing outside it")
        #expect(Set(viewModel.timeBlocks.map(\.weekday)) == viewModel.selectedDays)

        viewModel.selectCustomHours()
        #expect(viewModel.isCustomHoursSelected)
        #expect(viewModel.isPartSelected(.morning) == false)
    }

    @Test("weeklyHours is the selected days times the part's hours")
    func weeklyHoursFollowsTheSelection() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)

        viewModel.select(.evening)                       // 4 h a day
        #expect(viewModel.weeklyHours == 28)             // 7 × 4

        viewModel.toggleBlockedDay(1)                    // Sunday off
        viewModel.toggleBlockedDay(7)                    // Saturday off
        #expect(viewModel.weeklyHours == 20)             // 5 × 4

        viewModel.select(.late)                          // 3 h a day
        #expect(viewModel.weeklyHours == 15)             // 5 × 3
        #expect(viewModel.weeklyHours <= AvailabilityWindow.maxWeeklyHours)

        viewModel.selectCustomHours()
        viewModel.customStartHour = 9
        viewModel.customHourCount = 2
        #expect(viewModel.weeklyHours == 10)             // 5 × 2, the custom window's hours
    }

    @Test("The summary lines describe the choice, and vanish when there is nothing to describe")
    func summaryLinesDescribeTheChoice() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)
        viewModel.select(.evening)
        viewModel.toggleBlockedDay(5)                    // Thursday off

        let summary = viewModel.availabilitySummary ?? ""
        #expect(summary.contains("6"), "six days")
        #expect(summary.contains(viewModel.partTitle(.evening)))
        #expect(summary.contains("24"), "6 days × 4 h")

        let window = viewModel.availabilityWindowSummary ?? ""
        #expect(window.hasSuffix("17:00 - 21:00"), "the part's own minutes")
        #expect(window.contains(AvailabilityWeek.abbreviatedName(for: 7)), "Saturday comes first")

        viewModel.selectCustomHours()
        viewModel.customStartHour = 22
        viewModel.customHourCount = 6
        #expect(viewModel.availabilitySummary == nil, "no figure for a window that does not fit")
        #expect(viewModel.availabilityWindowSummary == nil)
    }

    @Test("The part heading names the days the choice applies to")
    func headingNamesTheDays() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)

        #expect(viewModel.availabilityPartHeading.contains(AvailabilityWeek.abbreviatedName(for: 7)))
        #expect(viewModel.availabilityPartHeading.contains(AvailabilityWeek.abbreviatedName(for: 1)))

        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
        #expect(viewModel.availabilityPartHeading == L10n.planAvailabilityPartHeadingNoDays.string)
        #expect(viewModel.selectedDaysText.isEmpty)
    }

    @Test("The custom option reports an invalid window instead of trimming it")
    func customOptionReportsInvalidWindow() {
        let viewModel = makeWizard()
        selectEveryDay(viewModel)
        viewModel.selectCustomHours()

        viewModel.customStartHour = 18
        viewModel.customHourCount = 2
        #expect(viewModel.customHoursDetail == "18:00 - 20:00")

        viewModel.customHourCount = 8
        #expect(viewModel.customHoursDetail == L10n.planAvailabilityCustomInvalid.string)
        #expect(viewModel.timeBlocks.isEmpty, "an invalid window contributes no availability")
    }

    @Test("generate() writes the part, its blocks, its start hour and the derived hours")
    func generateRecordsTheChoice() async throws {
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanWizardViewModel(store: store)
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        viewModel.select(.morning)
        selectEveryDay(viewModel)
        viewModel.toggleBlockedDay(5)                    // Thursday off

        await viewModel.generate()

        let saved = try #require(viewModel.savedPlan)
        #expect(saved.input.partStartHour == AvailabilityPart.morning.startHour)
        #expect(saved.input.partHours == AvailabilityPart.morning.hours)
        #expect(saved.input.blockedDays == [5])
        #expect(saved.input.weeklyHours == 6 * 6)
        #expect(saved.input.timeBlocks.allSatisfy { $0.weekday != 5 })
        #expect(saved.input.timeBlocks.allSatisfy { (6 * 60..<12 * 60).contains($0.startMinute) })

        let first = try #require(saved.sessions.first)
        #expect(
            Calendar.current.component(.hour, from: first.scheduledAt) == 6,
            "the plan begins at 06:00, the part the student chose"
        )
    }

    @Test("generate() refuses an invalid custom window")
    func generateRefusesInvalidCustomWindow() async throws {
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanWizardViewModel(store: store)
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        selectEveryDay(viewModel)
        viewModel.selectCustomHours()
        viewModel.customStartHour = 23
        viewModel.customHourCount = 6

        await viewModel.generate()

        #expect(viewModel.savedPlan == nil)
        #expect(try await store.all().isEmpty, "nothing may reach the store")
    }

    @Test("The default plan ends inside the evening window")
    func defaultPlanStaysInsideTheEveningWindow() async throws {
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanWizardViewModel(store: store)
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        selectEveryDay(viewModel)

        await viewModel.generate()

        let saved = try #require(viewModel.savedPlan)
        #expect(saved.input.partHours == AvailabilityPart.evening.hours)

        // 28 h of 45-minute sessions is 37.33 → 37 requested; the evening part holds 4 per day once
        // each session carries its 10-minute break, so the cap decides: 4 × 7 = 28 sessions, and
        // the deepest slot ends at 20:30.
        #expect(saved.sessions.count == 28, "min(37 requested, 4 slots × 7 days)")

        let latestEnd = saved.sessions
            .map { minutesIntoDay($0.scheduledAt) + $0.estimatedMinutes }
            .max() ?? 0
        #expect(latestEnd == 20 * 60 + 30, "the deepest slot the evening part can hold")
        #expect(latestEnd <= AvailabilityPart.evening.endHour * 60, "nothing runs past 21:00")
    }

    /// Minutes from midnight, read through the same local calendar the planner uses.
    private func minutesIntoDay(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

// MARK: Clock injection (F06 correction, 30 November 2026)

/// A clock whose reads can be re-armed, so a test can measure only the reads the command makes.
///
/// WHY IT IS RE-ARMABLE: `StudyPlanWizardViewModel.init` reads the injected clock once to seed its
/// default deadline (`self.deadline = … + 7 days to now()`). A counter started at construction would
/// therefore measure setup as well as the command under test, and a two-instant sequence would be
/// consumed before `generate()` ran at all. `arm(_:)` installs the sequence and resets the counter
/// AFTER construction, which is what makes “exactly one generation-time read” meaningful.
private final class MovingClock {
    private var instants: [Date]
    private let steady: Date
    private(set) var reads = 0

    /// Starts steady: every read returns `instant` until `arm(_:)` is called.
    init(steady instant: Date) {
        self.instants = [instant]
        self.steady = instant
    }

    /// Install the sequence the command under test should see, and reset the counter to zero.
    func arm(_ sequence: [Date]) {
        instants = sequence.isEmpty ? [steady] : sequence
        reads = 0
    }

    /// The first armed instant once, then the last one for ever after — so a second read would
    /// return an instant on the far side of midnight.
    func read() -> Date {
        reads += 1
        guard instants.count > 1 else { return instants.first ?? steady }
        return instants.removeFirst()
    }
}

/// The wizard takes its clock as an injected dependency (`init(store:now:)`). Two call sites used to
/// read `Date.now` directly — the exam-date default and the plan generation — and that is the
/// deviation this suite pins.
///
/// `1 773 000 000` is **2026-03-08T20:00:00Z**, which falls on a different local calendar day
/// depending on the machine's time zone. Every assertion is therefore written against
/// `startOfDay(reference)` in the same `Calendar.current` the view model uses — the *pinned local
/// day* — and never against a hard-coded calendar date, so the suite holds in any zone, on any
/// execution date. A wall-clock read is **expected** to differ from that day, which is what makes
/// the proving cases EXPECTED to fail on the historical code; none of that is proven until executed.
@Suite("Wizard clock injection (F06)")
@MainActor
struct StudyPlanWizardClockTests {

    private let reference = Date(timeIntervalSince1970: 1_773_000_000)

    private var calendar: Calendar { .current }
    private var today: Date { calendar.startOfDay(for: reference) }

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today) ?? today
    }

    private func makeWizard() -> (StudyPlanWizardViewModel, InMemoryStudyPlanStore) {
        let store = InMemoryStudyPlanStore()
        let pinned = reference
        return (StudyPlanWizardViewModel(store: store, now: { pinned }), store)
    }

    /// Everything `generate()` requires, set explicitly through the public API so the fixture never
    /// depends on the view model's current defaults: one subject, days, part of the day, intensity.
    /// Selecting every day leaves `blockedDays` empty, and each case sets
    /// `hasDeadline`/`deadline` itself.
    private func configureGeneration(_ viewModel: StudyPlanWizardViewModel) {
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        // Weekly hours are derived, so choose what they come from: every day, in the evening.
        for weekday in 1...7 { viewModel.toggleBlockedDay(weekday) }
        viewModel.select(.evening)
        viewModel.intensity = .balanced
    }

    /// Session DAYS only — never the generated `id` (a fresh UUID) and never `createdAt`/`updatedAt`
    /// (stamped from the wall clock by `StudyPlan`'s defaults, deliberately out of this change).
    private func sessionDays(_ plan: StudyPlan) -> Set<Date> {
        Set(plan.sessions.map { calendar.startOfDay(for: $0.scheduledAt) })
    }

    // MARK: Exam-date seeding

    /// EXPECTED TO FAIL BEFORE THE CORRECTION: the seed was measured from `Date.now`, so its day was
    /// the machine's today + 7, never the pinned one.
    @Test("Enabling an exam date seeds it seven days after the injected clock")
    func examDateSeedUsesTheInjectedClock() {
        let (viewModel, _) = makeWizard()

        viewModel.setExamDate(enabled: true, for: "Maths")

        let seeded = viewModel.examDates["Maths"]
        #expect(seeded != nil, "enabling must still seed a date")
        if let seeded {
            #expect(
                calendar.startOfDay(for: seeded) == day(7),
                "the seven-day default is measured from the injected clock"
            )
        }
    }

    /// REGRESSION — EXPECTED to pass both before and after: re-enabling must not overwrite the
    /// student's date.
    @Test("Re-enabling keeps the date the student chose")
    func existingExamDateSurvivesReEnable() {
        let (viewModel, _) = makeWizard()
        viewModel.setExamDate(enabled: true, for: "Maths")
        let chosen = day(12)
        viewModel.setExamDate(chosen, for: "Maths")

        viewModel.setExamDate(enabled: true, for: "Maths")

        #expect(viewModel.examDates["Maths"] == chosen)
    }

    /// REGRESSION — EXPECTED to pass both before and after: disabling clears and seeds nothing.
    @Test("Disabling an exam date clears it")
    func disablingClearsTheExamDate() {
        let (viewModel, _) = makeWizard()
        viewModel.setExamDate(enabled: true, for: "Maths")
        #expect(viewModel.examDates["Maths"] != nil, "enabling must produce a date to clear")

        viewModel.setExamDate(enabled: false, for: "Maths")

        #expect(viewModel.examDates["Maths"] == nil, "disabling must clear it, not leave it behind")
    }

    // MARK: Plan generation

    /// EXPECTED TO FAIL BEFORE THE CORRECTION: the schedule was anchored at the machine's today, so
    /// neither assertion held on any day other than the pinned one.
    @Test("generate() anchors the schedule at the injected clock")
    func generateSchedulesFromTheInjectedClock() async throws {
        let (viewModel, _) = makeWizard()
        configureGeneration(viewModel)
        viewModel.hasDeadline = true
        viewModel.deadline = day(3)

        await viewModel.generate()

        let plan = try #require(viewModel.savedPlan)
        let days = sessionDays(plan)
        #expect(!days.isEmpty)
        #expect(days.contains(today), "the first scheduled day is the injected today")
        #expect(
            days.allSatisfy { $0 >= today && $0 < day(3) },
            "no session before today, and none on or after the plan deadline"
        )
    }

    /// EXPECTED TO FAIL BEFORE THE CORRECTION. Boundary: the deadline IS today, so `StudyPlanner`
    /// clamps its horizon to a single day (`max(1, daySpan)`) and every session must stay on the
    /// injected day. This is existing planner behaviour, asserted — not a new rule.
    @Test("A deadline of today keeps every session on the injected day")
    func sameDayDeadlineStaysOnTheInjectedDay() async throws {
        let (viewModel, _) = makeWizard()
        configureGeneration(viewModel)
        viewModel.hasDeadline = true
        viewModel.deadline = today

        await viewModel.generate()

        let plan = try #require(viewModel.savedPlan)
        #expect(!plan.sessions.isEmpty, "a one-day horizon still schedules the requested sessions")
        #expect(sessionDays(plan) == [today])
    }

    /// EXPECTED TO FAIL BEFORE THE CORRECTION. Two readings two seconds apart, one either side of
    /// midnight: the deadline is legal against the first and illegal against the second, so validation
    /// and scheduling can only agree if `generate()` snapshotted the clock once — and the schedule uses
    /// that same instant.
    @Test("Validation and scheduling share one clock reading across midnight")
    func generationUsesOneSnapshotAcrossMidnight() async throws {
        let lateEvening = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: today) ?? today
        let nextMorning = calendar.date(bySettingHour: 0, minute: 0, second: 1, of: day(1)) ?? day(1)

        // The fixture's own premises, asserted so the test cannot pass on a mistaken setup.
        #expect(lateEvening < nextMorning, "the second read is on the far side of midnight")
        #expect(calendar.startOfDay(for: lateEvening) == today)
        #expect(calendar.startOfDay(for: nextMorning) == day(1))

        let clock = MovingClock(steady: today)
        let store = InMemoryStudyPlanStore()
        let viewModel = StudyPlanWizardViewModel(store: store, now: { clock.read() })
        configureGeneration(viewModel)
        viewModel.hasDeadline = true
        viewModel.deadline = today

        // The rule at each instant: legal against the first, illegal against the second. This reads
        // the stored `deadline`, not the clock, so it cannot consume the sequence below.
        #expect(viewModel.deadline >= calendar.startOfDay(for: lateEvening))
        #expect(viewModel.deadline < calendar.startOfDay(for: nextMorning))

        // Arm AFTER construction and setup. `init` already spent one read seeding its default
        // deadline, and nothing between this line and `generate()` reads the clock — so `reads`
        // measures the generation alone.
        clock.arm([lateEvening, nextMorning])

        await viewModel.generate()

        #expect(viewModel.savedPlan != nil, "the deadline is legal against the first instant")
        let plan = try #require(viewModel.savedPlan)
        #expect(!plan.sessions.isEmpty, "a non-vacuous schedule, or the day assertion proves nothing")
        #expect(
            sessionDays(plan) == [today],
            "the schedule is anchored at the instant the deadline was judged against"
        )
        #expect(clock.reads == 1, "one clock read for the whole generation")
    }

    /// REGRESSION / STABILISER — EXPECTED to pass both before and after (both runs share one wall
    /// clock), so it is recorded as a guard, not as proof of the correction.
    @Test("Two generations from the same pinned clock agree on every session date")
    func repeatedGenerationIsStable() async throws {
        let (first, _) = makeWizard()
        let (second, _) = makeWizard()
        configureGeneration(first)
        configureGeneration(second)

        await first.generate()
        await second.generate()

        let a = try #require(first.savedPlan)
        let b = try #require(second.savedPlan)

        #expect(!a.sessions.isEmpty, "a non-vacuous plan, or equal empty arrays prove nothing")
        #expect(a.sessions.map(\.scheduledAt) == b.sessions.map(\.scheduledAt))
        #expect(a.sessions.map(\.subject) == b.sessions.map(\.subject))
    }
}
