//
//  StudyPlanAvailabilityFlowTests.swift
//  StudyForgeTests
//
//  F06-A / F06-B / F06-C — the flow from the availability grid to a saved plan.
//
//  WHAT IS ACTUALLY BEING PROVEN HERE
//  ----------------------------------
//  Until now the grid, the capacity arithmetic and the warning existed as separate, tested parts
//  that nothing joined together: the view was not in the wizard, `StudyPlanInput.timeBlocks` was
//  written by nobody, and the eight warning keys had no consumer. These cases check the JOIN — that
//  a tap reaches the model, the model reaches the planner, and the planner's shortfall reaches the
//  student without writing anything.
//
//  Every case is clock-pinned (CONTRIBUTING §7) and every assertion is about observable state:
//  what the view model exposes, and what the store holds.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Availability flow: grid → plan (F06 A/B/C)")
@MainActor
struct StudyPlanAvailabilityFlowTests {

    /// A pinned instant — never `Date.now`.
    private let now = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_773_000_000))

    private var calendar: Calendar { .current }
    private var baseDay: Date { calendar.startOfDay(for: now) }
    private var today: Int { calendar.component(.weekday, from: baseDay) }

    private func slot(_ hour: Int, onWeekday weekday: Int? = nil) -> TimeSlot {
        TimeSlot(weekday: weekday ?? today, startMinute: hour * 60)
    }

    /// An evening run on today's weekday: 18:00 and 19:00 → one contiguous two-hour run.
    private var eveningToday: [TimeSlot] { [slot(18), slot(19)] }

    private func makeWizard(
        requirement: StudyPlanWizardViewModel.AvailabilityRequirement = .atLeastOneWeekday,
        policy: StudyPlanWizardViewModel.PartialPlanPolicy = .pendingBusinessDecision,
        seededWith plan: StudyPlan? = nil
    ) -> (StudyPlanWizardViewModel, InMemoryStudyPlanStore) {
        let store = plan.map { InMemoryStudyPlanStore(seededWith: [$0]) } ?? InMemoryStudyPlanStore()
        // Captured as a plain local, so the closure does not reach into the @MainActor test type.
        let pinned = now
        let viewModel = StudyPlanWizardViewModel(
            store: store,
            now: { pinned },
            availabilityRequirement: requirement,
            partialPlanPolicy: policy
        )
        viewModel.subjectText = "Maths"
        viewModel.addSubject()
        viewModel.subjectText = "Physics"
        viewModel.addSubject()
        return (viewModel, store)
    }

    // MARK: A — selection state

    @Test("A tap selects, a second tap clears, and the selection survives step navigation")
    func selectionSurvivesNavigation() {
        let (viewModel, _) = makeWizard()
        let cell = slot(18)

        viewModel.toggleTimeSlot(cell)
        #expect(viewModel.isSelected(cell), "the tap reached the model")

        viewModel.step = .availability
        viewModel.next()
        viewModel.next()
        #expect(viewModel.step == .intensity, "walked to the last step")
        viewModel.back()
        viewModel.back()

        #expect(viewModel.step == .availability)
        #expect(viewModel.isSelected(cell), "step navigation must not clear the grid")
        #expect(viewModel.rawSlots == [cell], "and the stored order is canonical")

        viewModel.toggleTimeSlot(cell)
        #expect(viewModel.selection.isEmpty, "a second tap on the same cell clears it")
    }

    @Test("A blocked weekday cannot be painted, and its earlier taps are kept")
    func blockedDayCannotBeSelectedButKeepsWhatWasThere() {
        let (viewModel, _) = makeWizard()
        let cell = slot(18)

        viewModel.toggleTimeSlot(cell)
        #expect(viewModel.isSelected(cell))

        // Blocking the day AFTER the tap: the raw tap survives (P01-B5) but stops being effective.
        viewModel.toggleBlockedDay(today)
        #expect(viewModel.rawSlots == [cell], "the tap is not thrown away")
        #expect(viewModel.effectiveSlots.isEmpty, "but the day is no longer usable")
        #expect(viewModel.selection.isEmpty == false)

        // And a new tap on the now-blocked day is refused.
        viewModel.toggleTimeSlot(slot(20))
        #expect(viewModel.isSelected(slot(20)) == false, "a blocked day never accepts a tap")

        // Unblocking restores the day exactly as it was.
        viewModel.toggleBlockedDay(today)
        #expect(viewModel.effectiveSlots == [cell], "the slots return when the block is lifted")
    }

    @Test("A blocked day is excluded once, however often it is listed")
    func blockedDayIsExcludedOnce() {
        let (viewModel, _) = makeWizard()
        viewModel.toggleTimeSlot(slot(18))
        viewModel.toggleTimeSlot(slot(19))

        #expect(viewModel.effectiveSlots.count == 2)
        viewModel.toggleBlockedDay(today)
        #expect(viewModel.effectiveSlots.isEmpty)
        #expect(viewModel.blockedWeekdaySet == [today], "a set, so it cannot be subtracted twice")
    }

    @Test("The capacity readout separates requested, effective and schedulable minutes")
    func capacitySeparatesTheThreeNumbers() throws {
        let (viewModel, _) = makeWizard()
        viewModel.weeklyHours = 4
        viewModel.intensity = .light            // 30-minute sessions
        viewModel.setSelection(eveningToday)    // one 2-hour run

        let capacity = try #require(viewModel.capacity)
        #expect(capacity.requestedMinutes == 240, "4 h asked for")
        #expect(capacity.effectiveMinutes == 120, "2 h painted")
        #expect(capacity.schedulableMinutes == 90, "three sessions fit with 15-minute breaks")
        #expect(capacity.missingMinutes == 150, "the goal exceeds the usable capacity")
        #expect(capacity.isInsufficient)
    }

    @Test("No selection means no readout — not a zero")
    func noSelectionMeansNoReadout() {
        let (viewModel, _) = makeWizard()
        #expect(viewModel.capacity == nil, "an empty grid reports nothing rather than 0 min")
    }

    // MARK: A — persistence

    @Test("The grid reaches the plan: canonical timeBlocks are saved, not just held")
    func generatePersistsTheCanonicalGrid() async throws {
        let (viewModel, store) = makeWizard()
        viewModel.weeklyHours = 2          // 120 min asked for
        viewModel.intensity = .light       // 30-minute sessions
        // Two hours today = the whole weekly window's capacity for this weekday.
        viewModel.setSelection([slot(20), slot(19), slot(18)])   // deliberately out of order

        await viewModel.generate()

        let saved = try #require(viewModel.savedPlan, "a plan whose capacity is met must save")
        #expect(saved.input.timeBlocks == [slot(18), slot(19), slot(20)], "canonical order, both cells")
        #expect(saved.input.weeklyHours == 2)
        #expect(saved.sessions.count == 4, "four sessions meet the goal with breaks")

        let stored = try await store.all()
        #expect(stored.count == 1)
        #expect(stored.first?.input.timeBlocks == [slot(18), slot(19), slot(20)],
                "what the wizard drew is what disk holds")
    }

    // MARK: C — the shortfall

    private func shortfallWizard(
        policy: StudyPlanWizardViewModel.PartialPlanPolicy = .pendingBusinessDecision,
        seededWith plan: StudyPlan? = nil
    ) -> (StudyPlanWizardViewModel, InMemoryStudyPlanStore) {
        let (viewModel, store) = makeWizard(policy: policy, seededWith: plan)
        viewModel.weeklyHours = 4              // 240 min asked for …
        viewModel.intensity = .light
        viewModel.setSelection(eveningToday)   // … 120 min of capacity
        return (viewModel, store)
    }

    @Test("A shortfall is raised, and NOTHING is written")
    func shortfallBlocksTheWrite() async throws {
        let (viewModel, store) = shortfallWizard()

        await viewModel.generate()

        let shortfall = try #require(viewModel.shortfall, "the student is asked, not told")
        #expect(shortfall.requestedMinutes == 240)
        #expect(shortfall.schedulableMinutes == 90)
        #expect(shortfall.missingMinutes == 150)
        #expect(viewModel.savedPlan == nil, "no plan was saved")
        #expect(try await store.all().isEmpty, "the store was never touched")
    }

    @Test("With the policy pending, accepting a partial plan still writes nothing")
    func pendingPolicyCannotWrite() async throws {
        let (viewModel, store) = shortfallWizard(policy: .pendingBusinessDecision)
        await viewModel.generate()

        await viewModel.acceptPartialPlan()

        #expect(viewModel.savedPlan == nil, "J-4 is not confirmed, so the write is refused")
        #expect(try await store.all().isEmpty)
        #expect(viewModel.shortfall != nil, "and the question stays open")
    }

    @Test("With the policy permitted, accepting saves exactly the plan that was shown")
    func permittedPolicySavesTheShortPlan() async throws {
        let (viewModel, store) = shortfallWizard(policy: .permitted)
        await viewModel.generate()

        // The draft the student was asked about, captured BEFORE acceptance, so the assertion cannot
        // be satisfied by a second, luckier generation.
        let draft = try #require(viewModel.shortfall?.plan)

        await viewModel.acceptPartialPlan()

        let saved = try #require(viewModel.savedPlan)
        #expect(saved.sessions.map(\.id) == draft.sessions.map(\.id),
                "the accepted plan is the one the student was shown, not a re-run")
        #expect(saved.sessions.count == 3, "it holds exactly what could be placed")
        #expect(viewModel.shortfall == nil, "the question closes only after the write")

        // No `partial` flag is persisted while J-4 is unapproved; the shortfall is still derivable
        // from the plan itself, which is the property that matters.
        let scheduledMinutes = saved.sessions.reduce(0) { $0 + $1.estimatedMinutes }
        #expect(scheduledMinutes < saved.input.weeklyHours * 60,
                "the saved plan is short, and that is recoverable from the plan alone")

        let stored = try await store.all()
        #expect(stored.count == 1)
        #expect(stored.first?.sessions.count == 3)
    }

    @Test("An elapsed partial preview cannot be saved")
    func expiredPartialPreviewRefusesSave() async throws {
        let store = InMemoryStudyPlanStore()
        var clock = now
        let wizard = StudyPlanWizardViewModel(
            store: store, now: { clock },
            availabilityRequirement: .atLeastOneEffectiveSlot, partialPlanPolicy: .permitted
        )
        wizard.subjects = ["Maths"]
        wizard.weeklyHours = 4
        wizard.intensity = .light
        wizard.setSelection(eveningToday)
        await wizard.generate()
        let preview = try #require(wizard.shortfall)
        let start = try #require(preview.plan.sessions.first?.scheduledAt)
        clock = start.addingTimeInterval(1)

        await wizard.acceptPartialPlan()

        #expect(wizard.shortfall == nil)
        #expect(wizard.savedPlan == nil)
        #expect(wizard.error != nil)
        #expect(try await store.all().isEmpty)
    }

    @Test("Cancelling writes nothing and leaves the answers intact")
    func cancelWritesNothing() async throws {
        let (viewModel, store) = shortfallWizard()
        await viewModel.generate()

        viewModel.cancelGeneration()

        #expect(viewModel.shortfall == nil, "the sheet is dismissed")
        #expect(try await store.all().isEmpty, "nothing was written")
        #expect(viewModel.subjects == ["Maths", "Physics"], "the wizard kept every answer")
    }

    @Test("Adjust availability returns to step 2 with the selection intact")
    func adjustReturnsToTheGrid() async {
        let (viewModel, _) = shortfallWizard()
        await viewModel.generate()

        viewModel.adjustAvailability()

        #expect(viewModel.shortfall == nil)
        #expect(viewModel.step == .availability)
        #expect(viewModel.selection.isEmpty == false, "the student's taps are still there")
    }

    @Test("A refused generation leaves the existing plan byte-identical")
    func refusalKeepsTheExistingPlan() async throws {
        let existing = StudyPlan(
            id: "existing-plan",
            input: StudyPlanInput(subjects: ["Old"], weeklyHours: 3, intensity: .balanced),
            sessions: [StudySession(subject: "Old", estimatedMinutes: 45, scheduledAt: now)],
            createdAt: now,
            updatedAt: now
        )
        let (viewModel, store) = shortfallWizard(seededWith: existing)

        await viewModel.generate()

        let stored = try await store.all()
        #expect(stored.count == 1, "the old plan is still the only plan")
        #expect(stored.first?.id == "existing-plan")
        #expect(stored.first?.updatedAt == now, "not even the timestamp moved")
        #expect(stored.first?.sessions.count == 1)
    }

    @Test("An empty generation is a failure, never a saved empty plan")
    func emptyGenerationIsNotSuccess() async throws {
        let (viewModel, store) = makeWizard()
        viewModel.weeklyHours = 2
        viewModel.setSelection(eveningToday)
        // The student then blocks the very day they painted: nothing can be placed.
        viewModel.toggleBlockedDay(today)

        await viewModel.generate()

        #expect(viewModel.savedPlan == nil)
        #expect(viewModel.error == .server(reference: "plan-empty-generation"),
                "a stated failure, not a silent success")
        #expect(try await store.all().isEmpty)
    }

    // MARK: J-1 — the strict requirement, isolated

    @Test("The strict availability requirement refuses an empty grid; the default does not")
    func strictRequirementIsIsolated() {
        let (strict, _) = makeWizard(requirement: .atLeastOneEffectiveSlot)
        strict.step = .availability
        #expect(strict.availabilityIsValid == false, "J-1 strict: an empty grid cannot continue")

        strict.toggleTimeSlot(slot(18))
        #expect(strict.availabilityIsValid, "one usable cell is enough")

        let (legacy, _) = makeWizard(requirement: .atLeastOneWeekday)
        legacy.step = .availability
        #expect(legacy.availabilityIsValid, "the approved legacy rule is unchanged by default")
    }

    // MARK: The model still reads old plans

    @Test("A plan written before time blocks existed still decodes, and claims no partial flag")
    func legacyPlanDecodes() throws {
        let legacy = """
        {
          "id" : "p1",
          "input" : { "subjects" : ["Maths"], "weeklyHours" : 8, "intensity" : "balanced" },
          "sessions" : [],
          "createdAt" : 1000000,
          "updatedAt" : 1000000
        }
        """
        let decoded = try JSONDecoder().decode(StudyPlan.self, from: Data(legacy.utf8))
        #expect(decoded.input.timeBlocks.isEmpty, "a missing key means no grid was used")
        #expect(decoded.input.blockedDays.isEmpty, "and no day was blocked")

        // The model carries no `partial` property while J-4 is unapproved — see the note above
        // `StudyPlan`. Encoding must therefore not introduce such a key into every stored plan.
        let encoded = try JSONEncoder().encode(decoded)
        let json = try #require(String(data: encoded, encoding: .utf8))
        #expect(json.contains("\"partial\"") == false, "no unapproved schema key is written")
    }
}
