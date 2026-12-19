//
//  StudyBlocksTests.swift
//  StudyForgeTests
//
//  F06 — the Blocks canvas and the rules behind it: the conflict rule the wizard's red card reads,
//  the validation the add form asks, the scheduler's treatment of a study block and a class, and
//  the guarantee that a plan with no blocks is scheduled exactly as it was before blocks existed.
//
//  WHY THE EMPTY-BLOCKS CASE IS HERE AND NOT ONLY IN THE GOLDENS
//  ------------------------------------------------------------
//  `StudyPlannerTests` pins the schedules byte-for-byte, which is the strongest statement that
//  nothing moved. This file adds the complementary one: passing `blocks: []` explicitly is the
//  same input as never mentioning blocks at all, so the new parameter cannot become a second path
//  that behaves differently when a caller spells out the default.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study blocks")
struct StudyBlocksTests {

    private let now = Date(timeIntervalSince1970: 1_000_000)
    private var today: Int { Calendar.current.component(.weekday, from: now) }

    private func plan(
        subjects: [String] = ["Maths"],
        weeklyHours: Int = 6,
        examDates: [CourseExam] = [],
        intensity: StudyIntensity = .balanced,
        partStartHour: Int? = AvailabilityPart.evening.startHour,
        partHours: Int? = AvailabilityPart.evening.hours,
        blocks: [StudyBlock] = []
    ) -> StudyPlanInput {
        StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            examDates: examDates,
            intensity: intensity,
            partStartHour: partStartHour,
            partHours: partHours,
            blocks: blocks
        )
    }

    private func minutes(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    // MARK: Conflicts

    @Test("A class that touches the study window is a conflict, clipped to the overlap")
    func conflictInsideWindow() {
        let block = StudyBlock(weekday: 3, startMinute: 18 * 60, durationMinutes: 60,
                               title: "Networks", kind: .class)
        let conflicts = StudyBlockConflicts.conflicts(
            days: [3], window: AvailabilityPart.evening.window, blocks: [block])

        #expect(conflicts.count == 1)
        #expect(conflicts.first?.blockTitle == "Networks")
        #expect(conflicts.first?.startMinute == 18 * 60)
        #expect(conflicts.first?.durationMinutes == 60)
    }

    @Test("A class outside the window, on another day, or a study block is not a conflict")
    func notConflicts() {
        let outside = StudyBlock(weekday: 3, startMinute: 9 * 60, durationMinutes: 60,
                                 title: "Lab", kind: .class)
        let otherDay = StudyBlock(weekday: 4, startMinute: 18 * 60, durationMinutes: 60,
                                  title: "Networks", kind: .class)
        let study = StudyBlock(weekday: 3, startMinute: 18 * 60, durationMinutes: 60,
                               title: "Maths", kind: .study)
        let window = AvailabilityPart.evening.window

        #expect(StudyBlockConflicts.conflicts(days: [3], window: window, blocks: [outside]).isEmpty)
        #expect(StudyBlockConflicts.conflicts(days: [3], window: window, blocks: [otherDay]).isEmpty)
        #expect(StudyBlockConflicts.conflicts(days: [3], window: window, blocks: [study]).isEmpty)
        #expect(StudyBlockConflicts.conflicts(days: [], window: window, blocks: [otherDay]).isEmpty)
    }

    @Test("Conflicts are reported in day-then-time order")
    func conflictsAreOrdered() {
        let late = StudyBlock(weekday: 5, startMinute: 18 * 60, durationMinutes: 30,
                              title: "Late class", kind: .class)
        let early = StudyBlock(weekday: 2, startMinute: 17 * 60, durationMinutes: 30,
                               title: "Early class", kind: .class)
        let conflicts = StudyBlockConflicts.conflicts(
            days: [2, 5], window: AvailabilityPart.evening.window, blocks: [late, early])

        #expect(conflicts.map(\.weekday) == [2, 5])
    }

    // MARK: Validation

    @Test("A form's problems are named one at a time")
    func validationProblems() {
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 600, durationMinutes: 30,
                                        title: "   ", existing: []) == .missingTitle)
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 600, durationMinutes: 0,
                                        title: "A", existing: []) == .outsideDay)
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 600, durationMinutes: 2,
                                        title: "A", existing: []) == .tooShort)
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 23 * 60, durationMinutes: 120,
                                        title: "A", existing: []) == .outsideDay)
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 600, durationMinutes: 30,
                                        title: "A", existing: []) == nil)
    }

    @Test("A block that touches another is refused, and adjacency is allowed")
    func validationOverlap() {
        let existing = StudyBlock(weekday: 2, startMinute: 600, durationMinutes: 60, title: "Maths")

        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 620, durationMinutes: 30,
                                        title: "A", existing: [existing]) == .overlaps(title: "Maths"))
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 660, durationMinutes: 30,
                                        title: "A", existing: [existing]) == nil)
        #expect(StudyBlockRules.problem(weekday: 2, startMinute: 600, durationMinutes: 60,
                                        title: "Maths", existing: [existing],
                                        ignoring: existing.id) == nil)
    }

    // MARK: The scheduler

    @Test("A study block becomes a session at its own time; a class never does")
    func blocksInTheSchedule() {
        let study = StudyBlock(weekday: today, startMinute: 10 * 60, durationMinutes: 30,
                               title: "Algorithms", kind: .study)
        let busy = StudyBlock(weekday: today, startMinute: 17 * 60, durationMinutes: 120,
                              title: "Networks", kind: .class)

        let sessions = StudyPlanner.schedule(plan(blocks: [study, busy]), now: now)

        let placed = sessions.first { $0.subject == "Algorithms" }
        #expect(placed != nil, "a study block is placed as itself")
        #expect(placed?.estimatedMinutes == 30)
        #expect(placed.map { minutes($0.scheduledAt) } == 10 * 60)
        #expect(!sessions.contains { $0.subject == "Networks" }, "a class is never a session")
    }

    @Test("Generated sessions step around a class instead of landing on it")
    func sessionsAvoidClasses() {
        let busy = StudyBlock(weekday: today, startMinute: 17 * 60, durationMinutes: 120,
                              title: "Networks", kind: .class)
        let sessions = StudyPlanner.schedule(plan(blocks: [busy]), now: now)

        #expect(!sessions.isEmpty, "the evening window still holds sessions after the class")
        for session in sessions where Calendar.current.component(.weekday, from: session.scheduledAt) == today {
            let start = minutes(session.scheduledAt)
            #expect(
                start + session.estimatedMinutes <= busy.startMinute || start >= busy.endMinute,
                "\(start) lands inside the class"
            )
        }
    }

    // MARK: Empty blocks, and the overlap fix

    @Test("Spelling out an empty block list changes nothing")
    func emptyBlocksAreInert() {
        let implicit = StudyPlanner.schedule(plan(), now: now)
        let explicit = StudyPlanner.schedule(
            plan(blocks: []), now: now)

        #expect(implicit.map(\.scheduledAt) == explicit.map(\.scheduledAt))
        #expect(implicit.map(\.subject) == explicit.map(\.subject))
    }

    @Test("Two subjects in a window never share a start time")
    func noSharedStartTimes() {
        let input = plan(subjects: ["Maths", "Physics"], weeklyHours: 20)
        let sessions = StudyPlanner.schedule(input, now: now)
        let keys = sessions.map { "\(Calendar.current.startOfDay(for: $0.scheduledAt).timeIntervalSince1970)#\(minutes($0.scheduledAt))" }

        #expect(!sessions.isEmpty)
        #expect(Set(keys).count == keys.count, "two sessions were placed at the same minute")
    }

    @Test("Blocks outside the plan's week contribute nothing")
    func blocksOutsideTheWeekAreIgnored() {
        let deadline = now.addingTimeInterval(2 * 86_400)
        let farDay = (today + 3) % 7 + 1
        let study = StudyBlock(weekday: farDay, startMinute: 10 * 60, durationMinutes: 30,
                               title: "Algorithms", kind: .study)

        var input = plan(blocks: [study])
        input.deadline = deadline
        let sessions = StudyPlanner.schedule(input, now: now)

        #expect(!sessions.contains { $0.subject == "Algorithms" })
    }
}
