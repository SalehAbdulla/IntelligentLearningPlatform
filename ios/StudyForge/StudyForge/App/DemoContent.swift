//
//  DemoContent.swift
//  StudyForge
//
//  The content a `-seedDemo` launch starts with. DEBUG only.
//
//  WHY IT IS A FILE RATHER THAN INLINE IN THE CONTAINER
//  ---------------------------------------------------
//  The container's job is wiring, and a seven-session plan built from a calendar is not
//  wiring. Keeping it here means the demo's dates are one screen of code that reads like the
//  thing it describes, and a screenshot pass can change one number without touching DI.
//
//  `-seedDemo` already supplies the library (`Material.samples`). What it could not supply
//  was a PLAN, so B05's hero card — "Today's plan", three rows — rendered its empty state and
//  the screenshot proved nothing about the card. The sessions below land on TODAY at fixed
//  hours, deliberately named the way `15_Home_Dashboard_Student` names them (Trees,
//  Flashcards, Quiz 2), so the frame and the build can be compared line for line.
//

#if DEBUG
import Foundation

extension StudyPlan {

    /// A one-day plan whose sessions are today, for the demo and its screenshots.
    static var demo: StudyPlan {
        let calendar = Calendar.current
        let midnight = calendar.startOfDay(for: .now)

        func at(hour: Int, minute: Int = 0) -> Date {
            calendar.date(byAdding: .minute, value: hour * 60 + minute, to: midnight) ?? midnight
        }

        return StudyPlan(
            id: "plan_demo",
            input: StudyPlanInput(
                subjects: ["Data Structures", "Chemistry", "Maths"],
                weeklyHours: 8,
                intensity: .balanced
            ),
            sessions: [
                StudySession(
                    id: "session_demo_trees",
                    subject: "Data Structures — Trees",
                    estimatedMinutes: 45,
                    scheduledAt: at(hour: 10)
                ),
                StudySession(
                    id: "session_demo_cards",
                    subject: "Chemistry — Flashcards",
                    estimatedMinutes: 30,
                    scheduledAt: at(hour: 14)
                ),
                StudySession(
                    id: "session_demo_quiz",
                    subject: "Maths — Quiz 2",
                    estimatedMinutes: 45,
                    scheduledAt: at(hour: 18)
                ),
            ]
        )
    }
}
#endif
