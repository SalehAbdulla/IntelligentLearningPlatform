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
