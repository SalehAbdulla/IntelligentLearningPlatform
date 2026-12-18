//
//  DemoFixtures+Edge.swift
//  StudyForge
//
//  The Edge-case profile: long titles, no-space titles, an RTL title, a short profile, a plan with
//  eight sessions today (one completed), 104 unread notifications for the 99+ badge, and an item
//  with every optional field missing.
//

import Foundation

#if DEBUG
extension DemoFixtures {

    static func edge(now: Date) -> DemoFixtureSet {
        let cal = Calendar.current
        let day = cal.startOfDay(for: now)

        let longTitle = String(repeating: "A", count: 90)
        let noSpaces = "Supercalifragilisticexpialidocious" + String(repeating: "x", count: 40)
        let rtl = "مقدمة في الخوارزميات"

        let materials = [
            Material(id: id("e_long"), title: longTitle, courseId: "it8108", source: .pdf,
                     text: "A very long title exercises the two-line clamp.",
                     pageCount: 1, tags: ["edge"], createdAt: now.addingTimeInterval(-3_600),
                     storagePath: "pub_long"),
            Material(id: id("e_nospace"), title: noSpaces, source: .text,
                     text: "A long word with no spaces bisects.",
                     createdAt: now.addingTimeInterval(-7_200)),
            Material(id: id("e_rtl"), title: rtl, source: .text,
                     text: "An Arabic title exercises right-to-left layout.",
                     createdAt: now.addingTimeInterval(-10_800)),
            // Every optional field absent: no course, no pages, no tags, no storage path.
            Material(id: id("e_minimal"), title: "Minimal item", source: .link,
                     text: "https://example.edu/minimal",
                     createdAt: now.addingTimeInterval(-86_400)),
        ]

        // Eight sessions today — the first already completed, the rest pending — plus one tomorrow.
        var sessions: [StudySession] = (0..<8).map { i in
            StudySession(id: id("e_sess_\(i)"),
                         subject: i == 0 ? "Completed block" : "Session \(i + 1)",
                         estimatedMinutes: 45,
                         scheduledAt: cal.date(bySettingHour: 8 + i, minute: 0, second: 0, of: day) ?? day,
                         status: i == 0 ? .completed : .pending)
        }
        sessions.append(StudySession(id: id("e_sess_tomorrow"), subject: "Tomorrow",
                                     estimatedMinutes: 30,
                                     scheduledAt: day.addingTimeInterval(86_400 + 9 * 3_600)))
        let plan = StudyPlan(id: id("e_plan"),
                              input: StudyPlanInput(subjects: ["Everything"], weeklyHours: 20,
                                                    intensity: .intensive),
                              sessions: sessions, createdAt: now.addingTimeInterval(-86_400),
                              updatedAt: now)

        // 104 unread rows, so the badge caps at "99+".
        let notifications = (0..<104).map { i in
            StudyNotification(id: id("e_notif_\(i)"), kind: .studyReminder,
                              title: "Reminder \(i + 1)",
                              body: "A long list to test the 99+ badge.",
                              isRead: false,
                              createdAt: now.addingTimeInterval(-Double(i) * 60))
        }

        return .init(materials: materials, plan: plan, notifications: notifications,
                     weeklyGoalHours: 20)
    }
}
#endif
