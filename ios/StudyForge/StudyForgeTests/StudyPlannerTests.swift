//
//  StudyPlannerTests.swift
//  StudyForgeTests
//
//  Tests for the study-plan scheduler — the maths the week view trusts.
//
//  The load-bearing one is `isDeterministic`: the whole "re-plan" promise rests on the same input
//  producing the same schedule, and a scheduler that drifted would make the calendar jump every
//  time a student opened it.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study planner")
struct StudyPlannerTests {

    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func input(
        subjects: [String] = ["Maths", "Physics"],
        weeklyHours: Int = 8,
        deadline: Date? = nil,
        examDates: [CourseExam] = [],
        intensity: StudyIntensity = .light,
        partStartHour: Int? = nil,
        partHours: Int? = nil
    ) -> StudyPlanInput {
        StudyPlanInput(
            subjects: subjects,
            weeklyHours: weeklyHours,
            deadline: deadline,
            examDates: examDates,
            intensity: intensity,
            partStartHour: partStartHour,
            partHours: partHours
        )
    }

    @Test("The same input produces the same schedule")
    func isDeterministic() {
        let first = StudyPlanner.schedule(input(), now: now)
        let second = StudyPlanner.schedule(input(), now: now)
        #expect(first.map(\.scheduledAt) == second.map(\.scheduledAt))
        #expect(first.map(\.subject) == second.map(\.subject))
    }

    @Test("The weekly hours split into sessions of the intensity's length")
    func sessionCountFollowsIntensity() {
        let sessions = StudyPlanner.schedule(input(weeklyHours: 8, intensity: .light), now: now)
        #expect(sessions.count == 16, "8 h × 60 min ÷ 30 min")
        #expect(sessions.allSatisfy { $0.estimatedMinutes == 30 })
    }

    @Test("Subjects are cycled evenly across the sessions")
    func subjectsCycleEvenly() {
        let sessions = StudyPlanner.schedule(input(weeklyHours: 8, intensity: .light), now: now)
        #expect(sessions.filter { $0.subject == "Maths" }.count == 8)
        #expect(sessions.filter { $0.subject == "Physics" }.count == 8)
    }

    @Test("No subjects, or no hours, produces no sessions")
    func noInputProducesNothing() {
        #expect(StudyPlanner.schedule(input(subjects: []), now: now).isEmpty)
        #expect(StudyPlanner.schedule(input(weeklyHours: 0), now: now).isEmpty)
    }

    @Test("A deadline shortens the horizon the sessions are spread over")
    func deadlineShortensHorizon() {
        let deadline = now.addingTimeInterval(3 * 86_400)
        let sessions = StudyPlanner.schedule(input(weeklyHours: 8, deadline: deadline, intensity: .light), now: now)

        let days = Set(sessions.map { Calendar.current.startOfDay(for: $0.scheduledAt) })
        #expect(days.count == 3)
    }

    @Test("Session length follows the intensity")
    func sessionLengthFollowsIntensity() {
        #expect(StudyPlanner.schedule(input(intensity: .balanced), now: now).first?.estimatedMinutes == 45)
        #expect(StudyPlanner.schedule(input(intensity: .intensive), now: now).first?.estimatedMinutes == 60)
    }

    // MARK: Exam dates (F06)

    /// A date whole days from `now`, so the horizon is `days` whichever timezone runs the suite.
    private func exam(in days: Int) -> Date {
        now.addingTimeInterval(Double(days) * 86_400)
    }

    private func dayCount(of subject: String, in sessions: [StudySession]) -> Int {
        Set(sessions.filter { $0.subject == subject }.map { Calendar.current.startOfDay(for: $0.scheduledAt) }).count
    }

    @Test("No session for a subject lands on or after that subject's exam")
    func examDateIsNeverBreached() {
        let examDate = exam(in: 4)
        let sessions = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: examDate)]),
            now: now
        )

        let maths = sessions.filter { $0.subject == "Maths" }
        let examDay = Calendar.current.startOfDay(for: examDate)

        #expect(!maths.isEmpty, "the subject with an exam must still be given sessions")
        for session in maths {
            #expect(
                Calendar.current.startOfDay(for: session.scheduledAt) < examDay,
                "\(session.scheduledAt) is on or after the Maths exam"
            )
        }
    }

    @Test("A nearer exam changes the plan")
    func nearerExamChangesThePlan() {
        let near = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 3))]),
            now: now
        )
        let far = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 6))]),
            now: now
        )

        #expect(near.map(\.scheduledAt) != far.map(\.scheduledAt))
    }

    /// The student MOVES a date on an existing plan — the re-plan case, not just two plans that
    /// happen to differ. Moving it earlier must pull every session behind the new date, and the
    /// subject with no exam is placed by the ordinary week horizon, which the change does not
    /// touch — so its sessions must be identical in both runs.
    @Test("Moving a subject's exam earlier pulls every session behind the new date")
    func movingAnExamEarlierRepullsItsSessions() {
        let original = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 6))]),
            now: now
        )
        let changed = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 3))]),
            now: now
        )

        #expect(original.map(\.scheduledAt) != changed.map(\.scheduledAt), "changing the date must change the plan")

        let newExamDay = Calendar.current.startOfDay(for: exam(in: 3))
        let maths = changed.filter { $0.subject == "Maths" }
        #expect(!maths.isEmpty, "the subject whose exam moved still gets sessions")
        for session in maths {
            #expect(
                Calendar.current.startOfDay(for: session.scheduledAt) < newExamDay,
                "\(session.scheduledAt) is on or after the moved Maths exam"
            )
        }

        #expect(
            original.filter { $0.subject == "Physics" }.map(\.scheduledAt)
                == changed.filter { $0.subject == "Physics" }.map(\.scheduledAt),
            "moving one course's exam must not disturb a course without one"
        )
    }

    @Test("Moving a subject's exam later frees the days it used to shadow")
    func movingAnExamLaterFreesTheOldDays() {
        let original = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 2))]),
            now: now
        )
        let changed = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 5))]),
            now: now
        )

        // Two days before the old date, five before the new one — the plan visibly re-spreads.
        #expect(dayCount(of: "Maths", in: original) == 2, "confined to the two days before the old exam")
        #expect(dayCount(of: "Maths", in: changed) == 5, "five days open up under the later exam")

        let newExamDay = Calendar.current.startOfDay(for: exam(in: 5))
        for session in changed.filter({ $0.subject == "Maths" }) {
            #expect(
                Calendar.current.startOfDay(for: session.scheduledAt) < newExamDay,
                "\(session.scheduledAt) is on or after the moved Maths exam"
            )
        }
    }

    @Test("A near exam packs that subject into fewer days than a subject without one")
    func nearExamConcentratesSessions() {
        let sessions = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 3))]),
            now: now
        )

        #expect(dayCount(of: "Maths", in: sessions) == 3, "the three days before the exam")
        #expect(
            dayCount(of: "Physics", in: sessions) > dayCount(of: "Maths", in: sessions),
            "the subject with no exam keeps the whole week"
        )
    }

    @Test("An exam date that has already passed does not constrain the plan")
    func staleExamDateIsIgnored() {
        let stale = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: now.addingTimeInterval(-3 * 86_400))]),
            now: now
        )
        let plain = StudyPlanner.schedule(input(), now: now)

        #expect(stale.map(\.scheduledAt) == plain.map(\.scheduledAt))
        #expect(stale.map(\.subject) == plain.map(\.subject))
    }

    @Test("An exam beyond the plan's own window leaves the week laid out as usual")
    func distantExamDoesNotStretchThePlan() {
        let distant = StudyPlanner.schedule(
            input(examDates: [CourseExam(subject: "Maths", date: exam(in: 30))]),
            now: now
        )
        let plain = StudyPlanner.schedule(input(), now: now)

        // Compared by WHAT the schedule says, not by identity: `StudySession.id` is a fresh
        // UUID on every call, so `distant == plain` could never be true no matter how correct
        // the planner is — the same reason `isDeterministic` and `staleExamDateIsIgnored`
        // compare these two maps rather than whole sessions.
        #expect(
            distant.map(\.scheduledAt) == plain.map(\.scheduledAt),
            "a month-away exam must not reshape a one-week plan"
        )
        #expect(distant.map(\.subject) == plain.map(\.subject))
    }

    @Test("Exam dates do not make the schedule nondeterministic")
    func isDeterministicWithExamDates() {
        let examDates = [
            CourseExam(subject: "Maths", date: exam(in: 2)),
            CourseExam(subject: "Physics", date: exam(in: 5))
        ]

        // `StudySession.id` is a fresh UUID per call, so identity comparison would fail
        // even when the schedule says exactly the same thing. Compare the schedule's
        // content, exactly as `isDeterministic` does.
        let first = StudyPlanner.schedule(input(examDates: examDates), now: now)
        let second = StudyPlanner.schedule(input(examDates: examDates), now: now)
        #expect(first.map(\.scheduledAt) == second.map(\.scheduledAt))
        #expect(first.map(\.subject) == second.map(\.subject))
    }

    // MARK: The part of the day (F06 step 2)

    @Test("Sessions begin at the part of the day the student chose")
    func startHourFollowsThePart() {
        for part in AvailabilityPart.allCases {
            let sessions = StudyPlanner.schedule(input(partStartHour: part.startHour), now: now)
            let first = sessions.first

            #expect(first != nil, "a \(part.rawValue) plan must still schedule sessions")
            #expect(
                Calendar.current.component(.hour, from: first?.scheduledAt ?? now) == part.startHour,
                "a \(part.rawValue) plan must begin at \(part.startHour):00"
            )
        }
    }

    @Test("A plan with no part still begins at 17:00, exactly as it always did")
    func missingPartKeepsSeventeen() {
        let legacy = StudyPlanner.schedule(input(), now: now)
        let explicit = StudyPlanner.schedule(
            input(partStartHour: AvailabilityPart.evening.startHour),
            now: now
        )

        #expect(!legacy.isEmpty)
        #expect(
            Calendar.current.component(.hour, from: legacy.first?.scheduledAt ?? now) == 17,
            "a plan written before parts existed keeps the 17:00 start"
        )
        #expect(
            legacy.map(\.scheduledAt) == explicit.map(\.scheduledAt),
            "no part and the evening part are the same schedule"
        )
    }

    // MARK: The window's width (F06 step 2)

    /// Minutes from midnight, read through the same local calendar the planner uses.
    private func minutesIntoDay(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// A session identified by the day it sits on and the minute it starts at.
    private func startKey(_ session: StudySession) -> String {
        let day = Calendar.current.startOfDay(for: session.scheduledAt).timeIntervalSince1970
        return "\(day)#\(minutesIntoDay(session.scheduledAt))"
    }

    @Test("No session leaves the chosen part of the day — every part, intensity and subject count")
    func sessionsStayInsideTheChosenPart() {
        for part in AvailabilityPart.allCases {
            for intensity in StudyIntensity.allCases {
                for subjects in [["Maths"], ["Maths", "Physics"]] {
                    let weeklyHours = 7 * part.hours
                    let sessions = StudyPlanner.schedule(
                        input(
                            subjects: subjects,
                            weeklyHours: weeklyHours,
                            intensity: intensity,
                            partStartHour: part.startHour,
                            partHours: part.hours
                        ),
                        now: now
                    )

                    let requested = max(1, weeklyHours * 60 / intensity.sessionMinutes)
                    // n sessions need n × session + (n − 1) × break minutes, so a window holds
                    // (window + break) ÷ (session + break) of them. Written out here rather than
                    // called from the planner, so the expectation is independent of the code it
                    // checks — the break's length is the one thing taken from the source.
                    let slot = intensity.sessionMinutes + StudyPlanner.breakMinutes
                    let slotsPerDay = max(1, (part.hours * 60 + StudyPlanner.breakMinutes) / slot)
                    #expect(
                        sessions.count == min(requested, slotsPerDay * 7),
                        "\(part.rawValue)/\(intensity), \(subjects.count) subject(s)"
                    )

                    for session in sessions {
                        let start = minutesIntoDay(session.scheduledAt)
                        #expect(
                            start >= part.startHour * 60,
                            "\(part.rawValue)/\(intensity): \(start) starts before the window"
                        )
                        #expect(
                            start + session.estimatedMinutes <= part.endHour * 60,
                            "\(part.rawValue)/\(intensity): \(start) + \(session.estimatedMinutes) ends after the window"
                        )
                    }
                }
            }
        }
    }

    @Test("One subject never sits on the same day twice at the same time")
    func oneSubjectHasNoDuplicateStarts() {
        for part in AvailabilityPart.allCases {
            for intensity in StudyIntensity.allCases {
                let sessions = StudyPlanner.schedule(
                    input(
                        subjects: ["Maths"],
                        weeklyHours: 7 * part.hours,
                        intensity: intensity,
                        partStartHour: part.startHour,
                        partHours: part.hours
                    ),
                    now: now
                )

                let keys = sessions.map(startKey)
                #expect(
                    Set(keys).count == keys.count,
                    "\(part.rawValue)/\(intensity) double-books one subject"
                )
            }
        }
    }

    @Test("Two subjects: the count, the window, and one slot each")
    func twoSubjectsStayInsideTheWindow() {
        // Two subjects currently land in the SAME start slot on the same day: `subject =
        // subjects[index % subjectCount]` alternates the subject while `occurrence = index /
        // subjectCount` keeps the occurrence. That predates this branch. The assertions below cover
        // only what this change is responsible for: how many sessions the window holds, that each
        // one stays inside it, and that neither subject is ever placed twice in one slot.
        let sessions = StudyPlanner.schedule(
            input(
                subjects: ["Maths", "Physics"],
                weeklyHours: 28,
                intensity: .balanced,
                partStartHour: AvailabilityPart.evening.startHour,
                partHours: AvailabilityPart.evening.hours
            ),
            now: now
        )

        #expect(sessions.count == 28, "min(37 requested, 4 slots × 7 days)")

        for subject in ["Maths", "Physics"] {
            let keys = sessions.filter { $0.subject == subject }.map(startKey)
            #expect(Set(keys).count == keys.count, "\(subject) is never placed twice in one slot")
        }

        for session in sessions {
            let start = minutesIntoDay(session.scheduledAt)
            #expect(start >= AvailabilityPart.evening.startHour * 60, "a session starts before 17:00")
            #expect(
                start + session.estimatedMinutes <= AvailabilityPart.evening.endHour * 60,
                "a session ends after 21:00"
            )
        }
    }

    @Test("A custom 22:00 + 2 h window ends by 24:00")
    func customWindowEndsByMidnight() {
        let sessions = StudyPlanner.schedule(
            input(subjects: ["Maths"], weeklyHours: 14, intensity: .balanced, partStartHour: 22, partHours: 2),
            now: now
        )

        #expect(sessions.count == 14, "min(18 requested, 2 slots × 7 days)")
        #expect(sessions.allSatisfy { minutesIntoDay($0.scheduledAt) >= 22 * 60 })
        #expect(sessions.allSatisfy { minutesIntoDay($0.scheduledAt) + $0.estimatedMinutes <= 24 * 60 })
    }

    @Test("With no window, the legacy day/slot layout holds — one break apart")
    func noWindowKeepsTheLegacyLayout() {
        // 8 h of 45-minute sessions, one subject, no window: the old layout — day = occurrence % 7,
        // slot = occurrence / 7, starting at 17:00 — which is 10 sessions. The one difference from
        // the schedule develop produced is the break the planner now puts between two sessions of
        // the same day: the second lap starts at 17:55, not 17:45.
        let sessions = StudyPlanner.schedule(
            input(subjects: ["Maths"], weeklyHours: 8, intensity: .balanced),
            now: now
        )

        #expect(sessions.count == 10)

        let baseDay = Calendar.current.startOfDay(for: now)
        let slot = 45 + StudyPlanner.breakMinutes
        for (occurrence, session) in sessions.enumerated() {
            let expected = Calendar.current
                .date(byAdding: .day, value: occurrence % 7, to: baseDay)
                .flatMap {
                    Calendar.current.date(
                        bySettingHour: 17, minute: (occurrence / 7) * slot, second: 0, of: $0
                    )
                }
            #expect(session.scheduledAt == expected, "occurrence \(occurrence) moved")
        }
    }

    @Test("An exam that shortens a subject's days cannot push its sessions out of the window")
    func examHorizonStaysInsideTheWindow() {
        // Evening 17:00–21:00, balanced (45 min + a 10-minute break), one subject, 7 days, 28 h.
        // The plan-wide cap is 4 slots × 7 days = 28 sessions, but this subject's exam is 2 days
        // out, so it may only use 2 days: 4 × 2 = 8 sessions. The other occurrences are skipped
        // rather than stacked past 21:00 — they are not re-parked on a later day either, because
        // the exam ends the subject's horizon.
        let sessions = StudyPlanner.schedule(
            input(
                subjects: ["Maths"],
                weeklyHours: 28,
                examDates: [CourseExam(subject: "Maths", date: exam(in: 2))],
                intensity: .balanced,
                partStartHour: AvailabilityPart.evening.startHour,
                partHours: AvailabilityPart.evening.hours
            ),
            now: now
        )

        #expect(sessions.count == 8, "4 slots × the 2 days the exam leaves")

        let baseDay = Calendar.current.startOfDay(for: now)
        for session in sessions {
            let start = minutesIntoDay(session.scheduledAt)
            #expect(start >= 17 * 60, "a session starts before 17:00")
            #expect(start + session.estimatedMinutes <= 21 * 60, "a session ends after 21:00")

            let day = Calendar.current.startOfDay(for: session.scheduledAt)
            let offset = Calendar.current.dateComponents([.day], from: baseDay, to: day).day ?? -1
            #expect((0...1).contains(offset), "a session landed on the day after its exam horizon")
        }
    }

    @Test("A custom window with an exam tomorrow keeps its sessions on that day, inside 22:00–24:00")
    func customWindowWithExamStaysInsideTheWindow() {
        // 22:00 + 2 h at 45 minutes holds 2 slots, and an exam tomorrow leaves the subject 1 day:
        // 22:00 and 22:55 (the 10-minute break after the first), and nothing after 24:00.
        let sessions = StudyPlanner.schedule(
            input(
                subjects: ["Maths"],
                weeklyHours: 14,
                examDates: [CourseExam(subject: "Maths", date: exam(in: 1))],
                intensity: .balanced,
                partStartHour: 22,
                partHours: 2
            ),
            now: now
        )

        #expect(sessions.count == 2, "2 slots × the 1 day the exam leaves")
        #expect(sessions.allSatisfy { minutesIntoDay($0.scheduledAt) >= 22 * 60 })
        #expect(sessions.allSatisfy { minutesIntoDay($0.scheduledAt) + $0.estimatedMinutes <= 24 * 60 })

        let baseDay = Calendar.current.startOfDay(for: now)
        #expect(sessions.allSatisfy { Calendar.current.startOfDay(for: $0.scheduledAt) == baseDay })
    }

    // MARK: The break between sessions

    @Test("Two sessions on one day are one break apart, and the break is not study time")
    func sessionsAreOneBreakApart() {
        // Evening, 45-minute sessions, 14 h a week: 18 sessions over seven days, so most days hold
        // more than one and the gap between two neighbours is measurable.
        let sessions = StudyPlanner.schedule(
            input(
                subjects: ["Maths"],
                weeklyHours: 14,
                intensity: .balanced,
                partStartHour: AvailabilityPart.evening.startHour,
                partHours: AvailabilityPart.evening.hours
            ),
            now: now
        )

        #expect(sessions.allSatisfy { $0.estimatedMinutes == 45 }, "the break is not study time")

        let ordered = sessions.sorted { $0.scheduledAt < $1.scheduledAt }
        let byDay = Dictionary(grouping: ordered) { Calendar.current.startOfDay(for: $0.scheduledAt) }
        #expect(byDay.values.contains { $0.count > 1 }, "fixture sanity: a day holding two sessions")

        for (day, daySessions) in byDay {
            for (first, second) in zip(daySessions, daySessions.dropFirst()) {
                let gap = Int(second.scheduledAt.timeIntervalSince(first.scheduledAt) / 60)
                    - first.estimatedMinutes
                #expect(
                    gap == StudyPlanner.breakMinutes,
                    "\(day): \(gap) minutes between two sessions, not \(StudyPlanner.breakMinutes)"
                )
            }
        }
    }

    @Test("A window of H hours holds (H × 60 + break) ÷ (session + break) sessions, at least one")
    func windowCapacityCountsTheBreak() {
        // n sessions need n × session + (n − 1) × break, so the figures below are the largest n
        // that still ends inside the window — checkable on a calendar, not just in the formula.
        #expect(StudyPlanner.sessions(inWindowOf: 4 * 60, sessionMinutes: 30) == 6)  // …ends 20:20
        #expect(StudyPlanner.sessions(inWindowOf: 4 * 60, sessionMinutes: 45) == 4)  // …ends 20:30
        #expect(StudyPlanner.sessions(inWindowOf: 4 * 60, sessionMinutes: 60) == 3)  // …ends 20:20
        #expect(StudyPlanner.sessions(inWindowOf: 2 * 60, sessionMinutes: 45) == 2)  // …ends 23:40
        #expect(StudyPlanner.sessions(inWindowOf: 45, sessionMinutes: 45) == 1, "one session needs no break")
        #expect(StudyPlanner.sessions(inWindowOf: 30, sessionMinutes: 45) == 1, "never zero")

        // The schedule agrees with the table: 4 h of 45-minute sessions is 4 a day, and the deepest
        // starts at 19:45 and ends at 20:30 — inside 21:00.
        let sessions = StudyPlanner.schedule(
            input(subjects: ["Maths"], weeklyHours: 28, intensity: .balanced, partStartHour: 17, partHours: 4),
            now: now
        )
        #expect(sessions.count == 28)
        #expect(sessions.map { minutesIntoDay($0.scheduledAt) }.max() == 19 * 60 + 45)
        #expect(sessions.allSatisfy { minutesIntoDay($0.scheduledAt) + $0.estimatedMinutes <= 21 * 60 })
    }

    @Test("A plan with no window has no per-day cap, but still stops at midnight")
    func noWindowStopsAtMidnight() {
        // 60 h of 30-minute sessions is 120 requested, one subject, no window: the legacy layout
        // stacks them 17 slots deep on each day (occurrence ÷ 7), and a day now holds 10 of those
        // (17:00 → 23:30 once each session carries its break). So 10 × 7 = 70 are placed and the
        // overrun is dropped, instead of running onto the next day past midnight.
        let sessions = StudyPlanner.schedule(
            input(subjects: ["Maths"], weeklyHours: 60, intensity: .light),
            now: now
        )

        #expect(sessions.count == 70)
        for session in sessions {
            let start = minutesIntoDay(session.scheduledAt)
            #expect(start >= 17 * 60, "a session starts before 17:00")
            #expect(start + session.estimatedMinutes <= 24 * 60, "a session runs past midnight")
        }
    }
}
