//
//  StudyPlanDayDetailScreenTests.swift
//  StudyForgeTests
//
//  Tests for F06's G07 Phase D: the Day Detail screen as values.
//
//  WHAT THIS SUITE PROVES
//  ---------------------
//  That the day the student taps is described by FACTS carried straight out of the plan — persisted
//  ids, statuses, start instants — and never by numbers the view recomputed (D2: the day lists
//  everything, not the three dots a cell can draw).
//
//  It builds `DayDetail` directly rather than through a loaded store, because Phase B already proves
//  the view model produces this value from a plan (`StudyPlanMonthViewModelTests`). This suite is
//  about what Phase D DERIVES from it.
//
//  Not proven here: anything visual. Layout, RTL and VoiceOver stay **Not Run** — they need a
//  simulator.
//

import Foundation
import Testing
@testable import StudyForge

@Suite("Study plan day detail screen (F06 · G07 Phase D)")
struct StudyPlanDayDetailScreenTests {

    private func makeCalendar(_ zone: String = "Asia/Bahrain") -> Calendar {
        _ = TimeZone.knownTimeZoneIdentifiers
        guard let timeZone = TimeZone(identifier: zone) else {
            Issue.record("time zone \(zone) did not resolve on this platform")
            return StudyPlanCalendar.make(timeZone: TimeZone(secondsFromGMT: 0)!)
        }
        var calendar = StudyPlanCalendar.make(timeZone: timeZone)
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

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
        at instant: Date,
        minutes: Int = 45,
        status: StudySessionStatus = .pending
    ) -> StudySession {
        StudySession(
            id: id,
            subject: subject,
            estimatedMinutes: minutes,
            scheduledAt: instant,
            status: status
        )
    }

    private let emptyCopy = "No sessions scheduled"
    private let examCopy = "Exam date"

    private func screen(
        _ detail: StudyPlanViewModel.DayDetail,
        calendar: Calendar
    ) -> StudyPlanDayDetailScreen {
        StudyPlanDayDetailScreenBuilder.screen(
            detail: detail,
            calendar: calendar,
            emptyDayText: emptyCopy,
            examMarkerText: examCopy
        )
    }

    @Test("the heading is the whole date, formatted")
    func headingIsTheWholeDate() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 6, in: calendar)
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: [], exams: [])
        let view = screen(detail, calendar: calendar)

        #expect(view.title.contains("October"))
        #expect(view.title.contains("2026"))
        #expect(view.title.contains("Tuesday"))
    }

    @Test("every session is carried, with its persisted identity and status")
    func sessionsAreCarriedNotRecomputed() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 6, in: calendar)
        let sessions = [
            session(id: "s1", at: date(2026, 10, 6, hour: 9, in: calendar), status: .completed),
            session(id: "s2", subject: "Physics", at: date(2026, 10, 6, hour: 17, in: calendar)),
        ]
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: sessions, exams: [])
        let view = screen(detail, calendar: calendar)

        #expect(view.sessions.map(\.id) == ["s1", "s2"])
        #expect(view.sessions.first?.status == .completed)
        #expect(view.sessions.first?.estimatedMinutes == 45)
        #expect(view.sessions.last?.subject == "Physics")
    }

    @Test("Phase A's order is preserved rather than re-sorted")
    func orderIsPreserved() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 6, in: calendar)
        // Deliberately out of chronological order on the way in: the builder must not sort.
        let sessions = [
            session(id: "late", at: date(2026, 10, 6, hour: 17, in: calendar)),
            session(id: "early", at: date(2026, 10, 6, hour: 9, in: calendar)),
        ]
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: sessions, exams: [])
        let view = screen(detail, calendar: calendar)

        #expect(view.sessions.map(\.id) == ["late", "early"])
    }

    @Test("an empty day is described, not left blank (E9)")
    func emptyDayIsDescribed() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 2, in: calendar)
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: [], exams: [])
        let view = screen(detail, calendar: calendar)

        #expect(view.isEmpty)
        #expect(view.sessions.isEmpty)
        #expect(view.hasExams == false)
        #expect(view.accessibilitySummary == emptyCopy)
    }

    @Test("a day with only an exam is not an empty day")
    func examOnlyDayIsNotEmpty() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 20, in: calendar)
        let exam = CourseExam(subject: "Chemistry", date: date(2026, 10, 20, hour: 9, in: calendar))
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: [], exams: [exam])
        let view = screen(detail, calendar: calendar)

        #expect(view.isEmpty == false)
        #expect(view.hasExams)
        #expect(view.exams.first?.subject == "Chemistry")
    }

    @Test("the spoken summary names the times and the exam marker")
    func summaryNamesTimesAndExam() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 20, in: calendar)
        let sessions = [session(id: "s1", at: date(2026, 10, 20, hour: 9, in: calendar))]
        let exam = CourseExam(subject: "Chemistry", date: date(2026, 10, 20, hour: 9, in: calendar))
        let detail = StudyPlanViewModel.DayDetail(date: day, sessions: sessions, exams: [exam])
        let view = screen(detail, calendar: calendar)

        #expect(view.accessibilitySummary.contains("9:00"))
        #expect(view.accessibilitySummary.contains(examCopy))
    }

    @Test("two exams with the same subject and instant still get distinct identities")
    func duplicateExamsKeepDistinctIdentities() {
        let calendar = makeCalendar()
        let day = date(2026, 10, 20, in: calendar)
        let instant = date(2026, 10, 20, hour: 9, in: calendar)
        // `CourseExam` carries no id and de-duplicates nothing, so a hand-written or imported plan can
        // hold two identical records. Keying a row on the subject alone would collapse them.
        let detail = StudyPlanViewModel.DayDetail(
            date: day,
            sessions: [],
            exams: [
                CourseExam(subject: "Chemistry", date: instant),
                CourseExam(subject: "Chemistry", date: instant),
            ]
        )
        let view = screen(detail, calendar: calendar)

        #expect(view.exams.count == 2)
        #expect(Set(view.exams.map(\.id)).count == 2)
    }
}

